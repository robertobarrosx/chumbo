"""CHUMBO audio toolkit: every sound is synthesized from these primitives.

Conventions: 44.1 kHz float64, mono arrays are (N,), stereo arrays are (2, N).
Needs numpy + scipy, and ffmpeg on PATH for encoding.
"""
import os

for _v in ("OMP_NUM_THREADS", "OPENBLAS_NUM_THREADS", "MKL_NUM_THREADS"):
    os.environ.setdefault(_v, "1")

import functools
import subprocess
import tempfile
import zlib

import numpy as np
from scipy import fft as sfft
from scipy import ndimage, signal
from scipy.io import wavfile

SR = 44100
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.normpath(os.path.join(HERE, "..", "..", "assets", "audio"))
TMP = os.environ.get("CHUMBO_AUDIO_TMP") or os.path.join(tempfile.gettempdir(), "chumbo_audio")   # source WAVs, disposable


# ---------------------------------------------------------------- basics
def rng(name):
    """Deterministic generator per sound, so rebuilds are identical."""
    return np.random.default_rng(zlib.crc32(name.encode()))


def ns(sec):
    return int(round(sec * SR))


def tt(N):
    return np.arange(N) / SR


def db(x):
    return 10.0 ** (np.asarray(x) / 20.0)


def todb(x):
    return 20.0 * np.log10(np.maximum(np.abs(x), 1e-12))


def hz(midi):
    return 440.0 * 2.0 ** ((np.asarray(midi) - 69) / 12.0)


def stereo(x):
    x = np.atleast_2d(x)
    return x if x.shape[0] == 2 else np.concatenate([x, x])


def mono(x):
    return x if x.ndim == 1 else x.mean(0)


def pan(x, p):
    """Equal power pan, p in -1..1 (balance when the input is already stereo)."""
    a = (p + 1) * np.pi / 4
    x = stereo(x)
    return np.stack([x[0] * np.cos(a), x[1] * np.sin(a)]) * np.sqrt(2)


def fit(x, N):
    if x.shape[-1] >= N:
        return x[..., :N]
    return np.pad(x, [(0, 0)] * (x.ndim - 1) + [(0, N - x.shape[-1])])


CLOSE = .5 + .5 * np.cos(np.pi * np.arange(1, 111) / 110)


def add(buf, x, at=0.0, gain=1.0):
    """Mix x into buf at time `at` (s). Cropped at the end of buf; a piece that ends inside it closes in 2.5 ms, never cut while ringing."""
    i = ns(at)
    m = min(x.shape[-1], buf.shape[-1] - i)
    if m > 0:
        if buf.ndim == 2 and x.ndim == 1:
            x = stereo(x)
        elif buf.ndim == 1 and x.ndim == 2:
            x = mono(x)
        x = x[..., :m] * gain
        if m > 4 * len(CLOSE) and i + m < buf.shape[-1]:
            x[..., -len(CLOSE):] *= CLOSE
        buf[..., i:i + m] += x
    return buf


def addc(buf, x, at_samples, gain=1.0):
    """Circular add: tails wrap around the loop point."""
    N = buf.shape[-1]
    if buf.ndim == 2 and x.ndim == 1:
        x = stereo(x)
    i = int(round(at_samples)) % N
    pos, L = 0, x.shape[-1]
    while pos < L:
        m = min(L - pos, N - i)
        buf[..., i:i + m] += x[..., pos:pos + m] * gain
        pos += m
        i = 0
    return buf


def fade(x, in_ms=0.0, out_ms=5.0):
    x = x.copy()
    a, b = ns(in_ms / 1000), ns(out_ms / 1000)
    if a > 1:
        x[..., :a] *= 0.5 - 0.5 * np.cos(np.pi * np.arange(a) / a)
    if b > 1:
        x[..., -b:] *= 0.5 + 0.5 * np.cos(np.pi * (np.arange(b) + 1) / b)
    return x


# ---------------------------------------------------------------- envelopes
def exp_env(N, tau, attack=0.0):
    t = tt(N)
    e = np.exp(-t / tau)
    if attack > 0:
        e *= 1 - np.exp(-t / (attack / 3))
    return e


def curve(N, pts, shape="cos"):
    """Breakpoint envelope: pts = [(sec, value), ...]."""
    t = tt(N)
    ts = np.array([p[0] for p in pts], float)
    vs = np.array([p[1] for p in pts], float)
    if shape == "exp":
        return np.exp(np.interp(t, ts, np.log(np.maximum(vs, 1e-6))))
    if shape == "lin":
        return np.interp(t, ts, vs)
    i = np.clip(np.searchsorted(ts, t, side="right") - 1, 0, len(ts) - 2)
    u = np.clip((t - ts[i]) / np.maximum(ts[i + 1] - ts[i], 1e-9), 0, 1)
    u = 0.5 - 0.5 * np.cos(np.pi * u)
    return vs[i] + (vs[i + 1] - vs[i]) * u


def wander(r, N, rate, depth=1.0, periodic=False):
    """Smooth random modulation, unit variance x depth, bandlimited at `rate` Hz."""
    if periodic:
        f = sfft.rfftfreq(N, 1 / SR)
        k = int(np.searchsorted(f, rate * 3)) + 2
        X = np.zeros(len(f), complex)
        X[1:k] = (r.standard_normal(k - 1) + 1j * r.standard_normal(k - 1)) * np.exp(
            -0.5 * (f[1:k] / rate) ** 2)
        y = sfft.irfft(X, N)
    else:
        K = max(8, int(N / SR * rate * 4) + 8)
        y = np.interp(np.linspace(2, K - 3, N), np.arange(K), r.standard_normal(K))
        w = max(3, int(SR / rate / 4))
        y = ndimage.uniform_filter1d(ndimage.uniform_filter1d(y, w, mode="nearest"), w, mode="nearest")
    return y / (y.std() + 1e-9) * depth


# ---------------------------------------------------------------- filters
def _sos(kind, fc, order):
    ny = SR / 2
    fc = np.clip(np.asarray(fc, float) / ny, 1e-4, 0.98)
    return signal.butter(order, fc, kind, output="sos")


def lp(x, fc, order=2):
    return signal.sosfilt(_sos("low", fc, order), x, axis=-1)


def hp(x, fc, order=2):
    return signal.sosfilt(_sos("high", fc, order), x, axis=-1)


def bp(x, lo, hi, order=2):
    return signal.sosfilt(_sos("band", (lo, hi), order), x, axis=-1)


def _rbj(kind, f, g, q):
    A = 10 ** (g / 40)
    w = 2 * np.pi * f / SR
    c, s = np.cos(w), np.sin(w)
    al = s / (2 * q)
    if kind == "peak":
        b = [1 + al * A, -2 * c, 1 - al * A]
        a = [1 + al / A, -2 * c, 1 - al / A]
    else:
        sg = 1 if kind == "low" else -1
        r = 2 * np.sqrt(A) * al
        b = [A * ((A + 1) - sg * (A - 1) * c + r), sg * 2 * A * ((A - 1) - sg * (A + 1) * c),
             A * ((A + 1) - sg * (A - 1) * c - r)]
        a = [(A + 1) + sg * (A - 1) * c + r, sg * -2 * ((A - 1) + sg * (A + 1) * c),
             (A + 1) + sg * (A - 1) * c - r]
    return np.array(b) / a[0], np.array(a) / a[0]


def eq(x, f, g, q=0.9):
    return signal.lfilter(*_rbj("peak", f, g, q), x, axis=-1)


def shelf(x, f, g, side="low"):
    return signal.lfilter(*_rbj(side, f, g, 0.707), x, axis=-1)


def stft_mask(x, mask_fn, win=1024, hop=256):
    """Time-varying filtering: mask_fn(freqs[F,1], times[1,T]) -> gains[F,T]."""
    if x.ndim == 2:
        return np.stack([stft_mask(c, mask_fn, win, hop) for c in x])
    w = np.sqrt(signal.windows.hann(win, sym=False))
    p = np.pad(x, (win, win + hop))
    T = (len(p) - win) // hop + 1
    idx = np.arange(win)[None] + hop * np.arange(T)[:, None]
    X = sfft.rfft(p[idx] * w, axis=1)
    f = sfft.rfftfreq(win, 1 / SR)[:, None]
    t = ((np.arange(T) * hop + win / 2 - win) / SR)[None]
    X *= mask_fn(f, t).T
    fr = sfft.irfft(X, win, axis=1) * w
    y = np.zeros(len(p))
    for k in range(win // hop):
        seg = fr[k::win // hop]
        m = len(seg)
        flat = seg.reshape(-1)
        st = k * hop
        y[st:st + m * win] += flat[: len(y) - st]
    return y[win:win + len(x)] / (win / hop / 2)


def sweep_bp(x, t_pts, f_pts, octaves=1.0, win=1024, hop=256):
    """Moving bell-shaped bandpass, centre frequency interpolated in log-f."""
    def m(f, t):
        fc = np.exp(np.interp(t[0], t_pts, np.log(f_pts)))[None]
        return np.exp(-0.5 * (np.log2(np.maximum(f, 20) / fc) / (octaves / 2)) ** 2)
    return stft_mask(x, m, win, hop)


# ---------------------------------------------------------------- noise
def white(r, N):
    return r.standard_normal(N)


def colored(r, N, slope_db_oct=-3.0, lo=20.0, hi=20000.0):
    """Noise with a spectral slope. Periodic over N by construction (loops)."""
    f = sfft.rfftfreq(N, 1 / SR)
    m = np.zeros(len(f))
    k = f > 0
    m[k] = (np.maximum(f[k], lo) / 1000.0) ** (slope_db_oct / 6.02)
    m[k] *= 1 / np.sqrt(1 + (lo / f[k]) ** 8) / np.sqrt(1 + (f[k] / hi) ** 8)
    X = m * (r.standard_normal(len(f)) + 1j * r.standard_normal(len(f)))
    y = sfft.irfft(X, N)
    return y / y.std()


def grains(r, N, rate, amp_env=None, heavy=1.2):
    """Random micro-impulses (Poisson) with heavy-tailed amplitude: friction, crackle."""
    rate = np.broadcast_to(rate, (N,))
    hit = r.random(N) < rate / SR
    y = np.zeros(N)
    k = int(hit.sum())
    y[hit] = r.lognormal(0, heavy, k) * r.choice([-1, 1], k)
    if k:
        y[hit] = np.clip(y[hit], -6, 6)
    return y if amp_env is None else y * amp_env


def pulses(r, N, rate, jitter=0.08, amp_jit=0.25):
    """Stick-slip pulse train following a rate curve (Hz)."""
    rate = np.broadcast_to(rate, (N,)).astype(float)
    ph = np.cumsum(rate * (1 + jitter * wander(r, N, 40))) / SR
    k = np.flatnonzero(np.diff(np.floor(ph)) > 0)
    y = np.zeros(N)
    y[k] = np.clip(1 + amp_jit * r.standard_normal(len(k)), 0.1, 2)
    return y


# ---------------------------------------------------------------- modal
def hertz(ms):
    """Hertzian contact pulse with unit area: softer hits have longer contact."""
    n = max(1, int(ms / 1000 * SR))
    if n < 2:
        return np.ones(1)
    p = np.sin(np.pi * (np.arange(n) + 0.5) / n) ** 1.5
    return p / p.sum()


def modal(exc, freqs, t60, amps, N=None):
    """Bank of 2-pole resonators driven by an excitation signal."""
    exc = np.atleast_1d(np.asarray(exc, float))
    N = N or len(exc)
    x = fit(exc, N)
    y = np.zeros(N)
    freqs = np.atleast_1d(freqs).astype(float)
    t60 = np.broadcast_to(t60, freqs.shape)
    amps = np.broadcast_to(amps, freqs.shape)
    for f, d, a in zip(freqs, t60, amps):
        if f >= SR * 0.47 or a == 0:
            continue
        w = 2 * np.pi * f / SR
        q = 10 ** (-3.0 / (d * SR))
        y += signal.lfilter([a * np.sin(w)], [1, -2 * q * np.cos(w), q * q], x)
    return y


def hit(r, freqs, t60, amps, N, contact=0.3, noise=0.0, noise_ms=2.0, jit=0.0):
    """Struck object: contact pulse plus a little broadband scuff into the modes."""
    freqs = np.atleast_1d(freqs).astype(float)
    if jit:
        freqs = freqs * (1 + jit * r.standard_normal(freqs.shape))
    e = fit(hertz(contact), N)
    if noise:
        k = ns(noise_ms / 1000 * 5)
        b = r.standard_normal(k) * exp_env(k, noise_ms / 1000)
        e = add(e, b, 0, noise / np.sqrt(noise_ms * SR / 1000))
    return modal(e, freqs, t60, amps, N)


def decay_law(freqs, t_ref, f_ref, slope):
    return t_ref * (np.asarray(freqs, float) / f_ref) ** (-slope)


# materials --------------------------------------------------------------
def chatter(r, N, count=4, span_ms=6.0):
    """Rigid bodies never touch just once: a blow followed by a burst of micro re-contacts."""
    e = np.zeros(N)
    e[0] = 1.0
    if count:
        for at in np.cumsum(r.exponential(span_ms / count, count)):
            i = ns(at / 1000)
            if i < N:
                e[i] += r.uniform(.25, 1) * np.exp(-at / (span_ms * .55)) * r.choice([-1, 1])
    return e


def _dense(r, N, lo, hi, n, t_ref, f_ref, slope, tilt, contact, chat, span, scuff, rms, extra=None):
    """Object with many random modes, excited by a chattering contact plus surface scuff.

    Level is normalised to `rms` over the first 30 ms, so gains mean the same for every material."""
    f = lo * (hi / lo) ** np.sort(r.random(n))
    a = r.rayleigh(.8, n) * (f / np.sqrt(lo * hi)) ** tilt
    t60 = t_ref * (f / f_ref) ** -slope * r.lognormal(0, .30, n)
    if extra is not None:
        f, a, t60 = (np.concatenate([u, v]) for u, v in zip((f, a, t60), extra))
    e = signal.fftconvolve(chatter(r, N, chat, span), hertz(contact))[:N]
    k = min(N, ns(.012))
    e[:k] += r.standard_normal(k) * np.exp(-tt(k) / .0012) * scuff * .12
    y = modal(e, f, t60, a, N)
    m = ns(.030)
    return y * rms / (np.sqrt((y[:m] ** 2).mean()) + 1e-12)


def wood(r, N, size=1.0, vel=1.0, hard=0.5, ring=1.0):
    """Thick wooden table: crowded plate modes, heavy damping."""
    return vel * _dense(r, N, 84 / size, 5600 / size, 46, .092 * ring, 240, .55, -.55 - .55 * (1 - hard),
                        2.6 - 2.2 * hard, 2, 4.0, .9, 1.03)


def steel(r, N, size=1.0, vel=1.0, hard=0.9, ring=1.0, tilt=0.0):
    """Gun-part steel: dozens of hand-damped modes and a rattling contact."""
    return vel * _dense(r, N, 430 / size, 14500, 44, .058 * ring, 1500, .32, -.12 + tilt, .9 - .8 * hard, 5, 7.0, 1.6, 1.21)


def brass(r, N, size=1.0, vel=1.0, ring=1.0, hard=0.95):
    """Thin brass cup (cartridge head): a few clear split modes over a dense bright cloud."""
    f = np.array([2310, 2338, 3520, 5010, 5062, 6880, 9150]) / size * (1 + .015 * r.standard_normal(7))
    sig = (f, np.array([1.5, 1.1, 1.4, 1.0, .8, .7, .4]) * r.uniform(.7, 1.3, 7), .20 * ring * (f / 2300) ** -.6)
    return vel * _dense(r, N, 1700 / size, 14500, 20, .055 * ring, 3000, .4, .05, .5 - .42 * hard, 3, 4.0, .8, .85, sig)


def plastic(r, N, size=1.0, vel=1.0, hard=0.6):
    return vel * _dense(r, N, 430 / size, 7200, 20, .024, 1000, .45, -.35, 1.0 - .8 * hard, 2, 3.0, 1.2, .32)


def glass(r, N, f0=1250.0, vel=1.0, ring=1.0, hard=0.8):
    """Tumbler: circular shell modes split into beating pairs, plus the crisp edge of the contact."""
    k = np.array([1, 2.31, 4.18, 6.55, 9.2])
    f = np.concatenate([f0 * k, f0 * k * (1 + 0.004 * (1 + r.random(5)))])
    a = np.tile([1, .75, .5, .3, .15], 2) * (0.6 + 0.6 * r.random(10))
    y = hit(r, f, decay_law(f, 0.75 * ring, 1250, 0.65), a, N, contact=0.5 - 0.42 * hard, noise=0.12, noise_ms=0.4)
    return vel * (y + _dense(r, N, f0 * 1.6, 15000, 16, .030, 4000, .3, .2, .12, 2, 2.0, 1.0, .35 * hard))


# ---------------------------------------------------------------- space
def _bands(L):
    edges = [0, 90, 180, 360, 720, 1440, 2880, 5760, SR]
    f = sfft.rfftfreq(L, 1 / SR)
    lf = np.log2(np.maximum(f, 1.0))
    out, prev = [], np.ones(len(f))
    for e in edges[1:-1]:
        c = 1 / (1 + np.exp((lf - np.log2(e)) * 9))
        out.append(prev * c)
        prev = prev * (1 - c)
    out.append(prev)
    return out


@functools.lru_cache(maxsize=16)
def room_ir(name="room", seed=7):
    """Synthetic IR: image-source early reflections + multiband diffuse decay."""
    P = {
        # dims, T60 per octave band (<90, 180, 360, 720, 1k4, 2k9, 5k8, up), len, late/early energy, brightness
        "room": ((4.4, 5.2, 2.6), (.55, .55, .5, .45, .4, .33, .25, .18), 0.75, 0.9, 7000),
        "dark": ((6.5, 8.0, 3.2), (2.7, 2.6, 2.3, 1.9, 1.45, 1.0, .6, .32), 3.4, 2.2, 4200),
        "hall": ((11., 15., 6.), (3.6, 3.5, 3.2, 2.9, 2.4, 1.7, 1.0, .5), 4.6, 3.0, 3800),
        "plate": ((3.0, 3.6, 2.2), (1.4, 1.5, 1.6, 1.7, 1.6, 1.3, .9, .5), 2.2, 4.0, 9000),
    }[name]
    dims, t60, length, late_g, bright = P
    r = np.random.default_rng(seed)
    L = ns(length)
    src = np.array([dims[0] * .52, dims[1] * .56, 1.0])
    mic = np.array([dims[0] * .47, dims[1] * .33, 1.25])
    groups = np.zeros((7, 2, L))
    o = 3
    for nx in range(-o, o + 1):
        for ny in range(-o, o + 1):
            for nz in range(-o, o + 1):
                for u in (0, 1):
                    for v in (0, 1):
                        for w in (0, 1):
                            k = abs(nx - u) + abs(nx) + abs(ny - v) + abs(ny) + abs(nz - w) + abs(nz)
                            if k > 6 or k == 0:
                                continue
                            im = np.array([(1 - 2 * u) * src[0] + 2 * nx * dims[0],
                                           (1 - 2 * v) * src[1] + 2 * ny * dims[1],
                                           (1 - 2 * w) * src[2] + 2 * nz * dims[2]])
                            for c, sx in enumerate((-.1, .1)):
                                d = im - mic - np.array([sx, 0, 0])
                                R = np.linalg.norm(d)
                                i = int(R / 343.0 * SR)
                                if i < L - 1:
                                    p = 0.72 + 0.28 * d[0] / R * (1 if c else -1)
                                    groups[k, c, i] += p * 0.78 ** k / R * r.choice([-1, 1], p=[.2, .8])
    direct = np.linalg.norm(src - mic)
    ir = np.zeros((2, L))
    for k in range(1, 7):                                    # rough walls scatter: no clean copies, no metallic comb
        m = ns(.0009 * k ** 1.4 + .0006)
        for c in range(2):
            ker = r.standard_normal(m) * np.exp(-3.0 * np.arange(m) / m)
            ker[0] += 1.2 / k
            ir[c] += lp(signal.fftconvolve(groups[k, c], ker / np.sqrt((ker ** 2).sum()))[:L], bright / (1 + 0.45 * k), 1)
    ir *= direct
    t = tt(L)
    late = np.zeros((2, L))
    for c in range(2):
        X = sfft.rfft(r.standard_normal(L))
        for b, T in zip(_bands(L), t60):
            late[c] += sfft.irfft(X * b, L) * np.exp(-6.908 * t / T)
    late = lp(late, bright, 1)
    pre = ns(0.012)
    late *= np.clip((np.arange(L) - pre) / ns(0.030), 0, 1) ** 1.5
    late *= np.sqrt(late_g * (ir ** 2).sum() / (late ** 2).sum())
    ir = ir + late
    ir = ir[:, ns(direct / 343):]  # time zero = arrival of the direct sound
    ir = fade(ir, 0, 120)
    return ir / np.sqrt((ir ** 2).sum(-1).mean())


@functools.lru_cache(maxsize=8)
def diffuse_ir(length, t60, bright, onset=.002, seed=3):
    """Purely diffuse field: what a violent blast excites, with no countable echoes."""
    r = np.random.default_rng(seed)
    L = ns(length)
    t = tt(L)
    out = np.zeros((2, L))
    for c in range(2):
        X = sfft.rfft(r.standard_normal(L))
        for b, T in zip(_bands(L), t60):
            out[c] += sfft.irfft(X * b, L) * np.exp(-6.908 * t / T)
    out = lp(out, bright, 1) * np.clip(t / onset, 0, 1)
    return out / np.sqrt((out ** 2).sum(-1).mean())


def verb(x, name="room", wet_db=-12.0, dry_db=0.0, pre_ms=0.0, tail=None, seed=7, hp_f=0.0, lp_f=0.0):
    """Convolution reverb. Returns stereo, length = input + tail."""
    ir = room_ir(name, seed)
    if tail is not None:
        ir = fade(fit(ir, ns(tail)), 0, min(200, tail * 400))
    s = stereo(x)
    w = signal.fftconvolve(s, ir, axes=-1)
    if hp_f:
        w = hp(w, hp_f)
    if lp_f:
        w = lp(w, lp_f)
    N = w.shape[-1] + ns(pre_ms / 1000)
    y = np.zeros((2, N))
    add(y, w, pre_ms / 1000, db(wet_db))
    if dry_db is not None:
        add(y, s, 0, db(dry_db))
    return y


def conv_circ(x, ir, wet_db=0.0):
    """Circular convolution for seamless loops."""
    N = x.shape[-1]
    L = ir.shape[-1]
    if L > N:
        w = np.zeros((2, N))
        for k in range(0, L, N):
            seg = ir[..., k:k + N]
            w[..., : seg.shape[-1]] += seg
        ir = w
    X = sfft.rfft(stereo(x), N, axis=-1)
    H = sfft.rfft(ir, N, axis=-1)
    return sfft.irfft(X * H, N, axis=-1) * db(wet_db)


def filt_circ(x, gain_fn):
    """Zero-phase circular EQ: gain_fn(freqs) -> linear gains."""
    N = x.shape[-1]
    f = sfft.rfftfreq(N, 1 / SR)
    return sfft.irfft(sfft.rfft(x, axis=-1) * gain_fn(np.maximum(f, 1e-3)), N, axis=-1)


# ---------------------------------------------------------------- dynamics
def _blocks(N, size=1 << 20, pad=256):
    """Long music in pieces that overlap enough for the short filters: same samples out, a tenth of the memory."""
    for a in range(0, N, size):
        b = min(N, a + size)
        lo = max(0, a - pad)
        yield a, b, lo, min(N, b + pad)


def sat(x, drive=2.0, bias=0.0, os=4, mix=1.0):
    """Oversampled tanh saturation, small-signal gain = 1 when drive -> 0."""
    N = x.shape[-1]
    if N > 1 << 21:
        out = np.empty(x.shape)
        for c in np.ndindex(x.shape[:-1]):
            for a, b, lo, hi in _blocks(N):
                out[c][a:b] = sat(x[c][lo:hi], drive, bias, os, mix)[a - lo:b - lo]
        return out
    u = signal.resample_poly(x, os, 1, axis=-1)
    y = np.tanh(u * drive + bias) - np.tanh(bias)
    y /= max(np.tanh(drive), 1e-6)
    y = signal.resample_poly(y, 1, os, axis=-1)[..., :N]
    return y if mix == 1 else x * (1 - mix) + y * mix


def _peaks(x):
    x = np.atleast_2d(x)
    N = x.shape[-1]
    out = np.zeros(N)
    for c in x:
        for a, b, lo, hi in _blocks(N):
            u = np.abs(signal.resample_poly(c[lo:hi], 4, 1)[(a - lo) * 4:(b - lo) * 4])
            np.maximum(out[a:b], u.reshape(-1, 4).max(1), out=out[a:b])
    return out


def limit(x, ceil_db=-1.6, look_ms=1.2, rel_ms=70.0, circ=False):
    """True-peak lookahead limiter with exponential release."""
    N = x.shape[-1]
    if circ:
        y = limit(np.concatenate([x, x, x], -1), ceil_db, look_ms, rel_ms)
        return y[..., N:2 * N]
    c = db(ceil_db)
    pk = _peaks(x)
    if pk.max() <= c:
        return x
    g = np.minimum(1.0, c / np.maximum(pk, 1e-9))
    L = max(2, ns(look_ms / 1000))
    g = ndimage.minimum_filter1d(g, 2 * L + 1, mode="nearest")
    # release on a decimated control signal
    D = 8
    m = len(g) // D * D
    gd = np.append(g[:m].reshape(-1, D).min(1), g[m:].min() if m < len(g) else 1.0)
    k = 1 - np.exp(-D / (rel_ms / 1000 * SR))
    out = np.empty(len(gd))
    s = 1.0
    for i, v in enumerate(gd.tolist()):
        s = v if v < s else s + (v - s) * k
        out[i] = s
    env = np.interp(np.arange(N), np.arange(len(out)) * D + D / 2, out)
    env = np.minimum(env, g)
    w = signal.windows.hann(2 * L + 1)
    env = ndimage.convolve1d(env, w / w.sum(), mode="nearest")
    return x * env


def compress(x, thr_db=-20.0, ratio=3.0, att_ms=8.0, rel_ms=120.0, makeup=0.0, circ=False, side=None):
    N = x.shape[-1]
    if circ:
        s3 = None if side is None else np.concatenate([side] * 3, -1)
        y = compress(np.concatenate([x, x, x], -1), thr_db, ratio, att_ms, rel_ms, makeup, False, s3)
        return y[..., N:2 * N]
    k = np.atleast_2d(x if side is None else side)
    D = 16
    M = N // D + 1
    p = np.pad((k ** 2).mean(0), (0, M * D - N)).reshape(-1, D).mean(1)
    lev = 10 * np.log10(p + 1e-12)
    red = np.minimum(0.0, (thr_db - lev) * (1 - 1 / ratio))
    ka = 1 - np.exp(-D / (att_ms / 1000 * SR))
    kr = 1 - np.exp(-D / (rel_ms / 1000 * SR))
    out = np.empty(M)
    s = 0.0
    for i, v in enumerate(red.tolist()):
        s += (v - s) * (ka if v < s else kr)
        out[i] = s
    g = np.interp(np.arange(N), np.arange(M) * D + D / 2, out)
    return x * db(g + makeup)


# ---------------------------------------------------------------- loudness
def _kfilt(x):
    K = np.tan(np.pi * 1681.974450955533 / SR)
    Vh, Q = 10 ** (3.999843853973347 / 20), 0.7071752369554196
    Vb = Vh ** 0.4996667741545416
    a0 = 1 + K / Q + K * K
    x = signal.lfilter([(Vh + Vb * K / Q + K * K) / a0, 2 * (K * K - Vh) / a0, (Vh - Vb * K / Q + K * K) / a0],
                       [1, 2 * (K * K - 1) / a0, (1 - K / Q + K * K) / a0], x, axis=-1)
    K = np.tan(np.pi * 38.13547087602444 / SR)
    Q = 0.5003270373238773
    a0 = 1 + K / Q + K * K
    return signal.lfilter([1, -2, 1], [1, 2 * (K * K - 1) / a0, (1 - K / Q + K * K) / a0], x, axis=-1)


def lfast(x, win=0.125):
    """Loudest K-weighted moment over `win` seconds (LUFS scale, mono counted as dual mono)."""
    k = _kfilt(np.pad(stereo(x), ((0, 0), (0, ns(win)))))
    p = (k ** 2).sum(0)
    w = ns(win)
    c = np.cumsum(np.insert(p, 0, 0.0))
    return -0.691 + 10 * np.log10(np.max(c[w:] - c[:-w]) / w + 1e-12)


def lufs(x):
    """Gated integrated loudness (BS.1770)."""
    k = _kfilt(stereo(x))
    p = (k ** 2).sum(0)
    w, h = ns(0.4), ns(0.1)
    if len(p) < w:
        p = np.pad(p, (0, w - len(p)))
    c = np.cumsum(np.insert(p, 0, 0.0))
    b = (c[w::h] - c[:-w:h][: len(c[w::h])]) / w
    L = -0.691 + 10 * np.log10(b + 1e-12)
    g = b[L > -70]
    if not len(g):
        return -99.0
    thr = -0.691 + 10 * np.log10(g.mean()) - 10
    g = b[(L > -70) & (L > thr)]
    return -0.691 + 10 * np.log10(g.mean())


# ---------------------------------------------------------------- files
def ffdecode(path, ch):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-f", "f32le", "-ac", str(ch), "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, "<f4").reshape(-1, ch).T.astype(float)


def export(name, x, q=5, ceil_db=-1.0):
    """Write temp WAV, encode Vorbis, and re-trim if the decoded file overshoots the ceiling."""
    os.makedirs(TMP, exist_ok=True)
    os.makedirs(OUT, exist_ok=True)
    x = np.atleast_2d(np.asarray(x, float))
    assert np.isfinite(x).all(), name + ": non-finite samples"
    ch = x.shape[0]
    wav = os.path.join(TMP, name + ".wav")
    tmp = os.path.join(TMP, name + ".enc.ogg")
    g = 1.0
    for _ in range(4):
        wavfile.write(wav, SR, (x * g).T.astype(np.float32))
        subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", wav, "-map_metadata", "-1", "-fflags", "+bitexact",
                        "-flags:a", "+bitexact", "-c:a", "libvorbis", "-q:a", str(q), "-ar", str(SR), tmp], check=True)
        d = ffdecode(tmp, ch)
        pk = todb(np.abs(d).max())
        if pk <= ceil_db:
            break
        g *= db(ceil_db - pk - 0.15)
    dst = os.path.join(OUT, name + ".ogg")
    with open(tmp, "rb") as a, open(dst, "wb") as b:
        b.write(a.read())
    return dict(name=name, ch=ch, n=d.shape[-1], n_in=x.shape[-1], peak=float(pk), heard=float(lfast(d)), gain=float(todb(g)),
                kb=os.path.getsize(dst) / 1024)


def finish(x, target, ceil_db=-1.6, dc=22.0, out_ms=12.0, in_ms=0.0):
    """Common mastering for one-shots: DC block, loudness target, limiter, clean edges."""
    x = hp(x, dc, 2)
    c = db(ceil_db + 2.0)
    for _ in range(3):
        x = x * db(target - lfast(x))
        if np.abs(x).max() > c:                                  # shave needle transients before the limiter has to duck
            x = c * sat(x / c, 1.0) * np.tanh(1.0)
        x = limit(x, ceil_db)
        if abs(lfast(x) - target) < 0.3:
            break
    return fade(x, in_ms, out_ms)


def slam(x, target, ceil_db=-1.4, out_ms=200.0, max_drive_db=16.0):
    """Mastering for the guns: soft clipping into the ceiling until the loudness target is reached.

    Nothing with phase shift may follow the clipper, or the peaks would grow back."""
    x = hp(x, 28, 2)
    x = x / np.abs(x).max()
    c = db(ceil_db)
    lo, hi = 0.0, max_drive_db
    for _ in range(9):
        g = (lo + hi) / 2
        y = c * sat(x, db(g)) / 1.0
        lo, hi = (g, hi) if lfast(y) < target else (lo, g)
    y = y - y.mean(-1, keepdims=True)
    return fade(limit(y, ceil_db, .6, 25), 0, out_ms)

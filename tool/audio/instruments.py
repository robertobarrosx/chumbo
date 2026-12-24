"""CHUMBO instruments, shared by the music and the musical stingers.

Palette: a neglected bar piano, bowed metal, table batucada (palm, matchbox,
knife on plate), a slowed cuica, dark low brass, clock escapement.
"""
from dsp import *


# leitmotif (D minor): the question ends on the tritone, the answer resolves.
QUESTION = (62, 69, 70, 68)  # D  A  Bb G#
ANSWER = (69, 65, 64, 62)    # A  F  E  D


def piano(r, midi, dur, vel=0.7, rot=7.0, release=0.35, bright=1.0):
    """Neglected upright: inharmonic partials, 3 drifting strings, hammer knock, two-stage decay."""
    f0 = float(hz(midi))
    N = ns(dur + release)
    B = 0.00042 * 2 ** ((midi - 57) / 14.0)
    roll = (2.3 - 1.0 * vel) / bright
    strings = 3 if midi > 48 else 2
    out = np.zeros((2, N))
    exc = hertz(.62 - .42 * vel)
    det = np.array([-.9, .12, 1.0])[:strings] * rot + r.normal(0, 1.2, strings)
    for s in range(strings):
        fs = f0 * 2 ** (det[s] / 1200)
        n = np.arange(1, min(44, int(13000 / f0)) + 1)
        f = n * fs * np.sqrt(1 + B * n * n)
        ok = f < 15000
        n, f = n[ok], f[ok]
        strike = np.abs(np.sin(np.pi * n * 0.121)) + 0.05
        a = strike * n ** -0.35 * np.exp(-n * roll * (f0 / 262) ** 0.55 / 7.5) * (0.75 + 0.5 * r.random(len(n)))
        t60 = np.clip(9.5 * (110 / f0) ** 0.55, 0.8, 14) / (1 + 0.16 * (n - 1) ** 0.9)
        y = modal(exc, f, t60 * 0.42, a * 0.74, N) + modal(exc, f * 2 ** (0.6 / 1200), t60 * 1.35, a * 0.26, N)
        out += pan(y, (s - (strings - 1) / 2) * 0.35 + (midi - 62) / 90)
    kn = hit(r, [82, 133, 211, 304, 428, 690, 1130], [.16, .14, .11, .09, .07, .04, .025],
             [1, .9, .8, .6, .4, .2, .12], N, contact=2.4, noise=0.5, noise_ms=2.5)
    out += kn * (0.10 + 0.24 * vel) * 1.6
    g = np.ones(N)
    k = ns(dur)
    g[k:] = np.exp(-tt(N - k) / (release / 4))
    return fade(out * g * vel / strings, 0, 15)


def bowed(r, midi, dur, attack=0.9, release=1.2, bright=0.5, ratios=(1, 2.756, 5.404, 8.933), shimmer=0.55, width=0.5):
    """Bowed metal bar: noise-excited narrow resonances around a jittering tone."""
    f0 = float(hz(midi))
    N = ns(dur + release)
    env = curve(N, [(0, 0), (attack, 1), (max(dur, attack + .01), .85), (dur + release, 0)])
    out = np.zeros((2, N))
    amps = np.array([1, .38, .2, .1, .06, .04])[: len(ratios)] * np.array([1] + [0.5 + bright] * 5)[: len(ratios)]
    for k, (q, a) in enumerate(zip(ratios, amps)):
        f = f0 * q
        if f > 12000:
            continue
        for c in range(2):
            fm = f * 2 ** ((wander(r, N, 3.1, 2.2) + (c - .5) * 5) / 1200)
            am = np.clip(1 + wander(r, N, 2.2 + k, 0.30 + .1 * k), 0.05, 2.2)
            tone = np.sin(2 * np.pi * np.cumsum(fm) / SR + r.random() * 6.28)
            nz = modal(r.standard_normal(N), [f * 2 ** (r.normal(0, 3) / 1200)], [2.2 / (1 + .6 * k)], [1.0], N)
            nz /= nz[ns(.25):].std() * 1.41 + 1e-9 if N > ns(.4) else nz.std() * 1.41 + 1e-9
            y = (tone * (1 - shimmer) + nz * shimmer) * am * a
            p = (c - .5) * 2 * width * (1 if k % 2 == 0 else -.7)
            out += pan(y, p)
    rosin = bp(r.standard_normal(N), f0 * 2.2, min(f0 * 11, 11000)) * np.clip(1 + wander(r, N, 9, .5), 0, 3)
    out += rosin * 0.035 * bright
    sag = np.exp(-tt(N) / (dur * 6))
    return out * env * sag * 0.33


def low_brass(r, midi, dur, attack=0.12, release=0.5, bright=0.6, growl=0.25, swell=0.0):
    """Dark ensemble brass: 3 detuned band-limited saws, dynamics open the filter, light growl."""
    f0 = float(hz(midi))
    N = ns(dur + release)
    env = curve(N, [(0, 0), (attack, 1 - swell), (max(dur, attack + .01), 1.0), (dur + release, 0)])
    out = np.zeros((2, N))
    K = min(40, int(9000 / f0))
    for v in range(3):
        cents = (v - 1) * 7 + r.normal(0, 1.5)
        fm = f0 * 2 ** ((cents + wander(r, N, 4.5, 3.0) - 35 * np.exp(-tt(N) / 0.035)) / 1200)
        ph = 2 * np.pi * np.cumsum(fm) / SR
        y = np.zeros(N)
        fc = 220 + bright * 2600 * env ** 1.8
        for h in range(1, K + 1):
            y += np.sin(h * ph + h * h * .37 + v) / h / np.sqrt(1 + (h * f0 / fc) ** 4)
        out += pan(y, (v - 1) * .6)
    am = 1 + growl * np.sin(2 * np.pi * np.cumsum(27 + wander(r, N, 5, 2.5)) / SR) * env
    y = out * env * am / 3
    y = sat(y * 1.4, 1.6)
    y += bp(r.standard_normal((2, N)), 500, 3200) * env ** 2 * 0.012
    return eq(y, 480, 2.5, 1.2)


def big_drum(r, dur=2.2, f0=52.0, vel=1.0, skin=0.5):
    """Large low drum: membrane modes with pitch drop, slap and saturation for small speakers."""
    N = ns(dur)
    t = tt(N)
    k = np.array([1, 1.593, 2.136, 2.296, 2.653, 2.918, 3.6])
    y = np.zeros(N)
    for i, q in enumerate(k):
        f = f0 * q * (1 + 0.35 * np.exp(-t / 0.045))
        y += np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / (0.42 / (1 + .55 * i))) * [1, .75, .55, .4, .3, .22, .15][i]
    slap = bp(r.standard_normal(N), 250, 2600) * exp_env(N, 0.013) * skin
    y = sat(y * 0.8 * vel + slap * 0.9, 2.4, bias=0.12)
    return fade(y * exp_env(N, dur * .45), .5, 30)


def bell(r, midi, dur=4.0, vel=0.7, rough=1.0, hard=0.9):
    """Old church/bar bell: hum, prime, minor tierce, quint, nominal, uppers, all split."""
    f0 = float(hz(midi))
    q = np.array([0.5, 1.0, 1.19, 1.5, 2.0, 2.51, 2.67, 3.01, 4.16, 5.43, 6.79, 8.21])
    t60 = np.array([9, 5.5, 4.4, 3.4, 3.0, 1.9, 1.7, 1.4, .95, .65, .45, .3]) * dur / 5
    a = np.array([.6, .8, .75, .4, 1, .45, .5, .45, .35, .28, .2, .13])
    f = np.concatenate([f0 * q, f0 * q * (1 + .0016 * rough * (1 + r.random(12)))])
    N = ns(dur)
    y = [hit(r, f * (1 + (c - .5) * .0006), np.tile(t60, 2), np.tile(a, 2) * (.7 + .6 * r.random(24)) * .5, N,
             contact=.9 - .8 * hard, noise=.15, noise_ms=.8) for c in range(2)]
    return fade(np.stack(y) * vel, 0, 200)


def pipe(r, f0=310.0, dur=1.6, vel=0.7, ring=1.0, hard=0.8):
    """Struck iron pipe / railing: free-free bar modes, split and slightly rusty."""
    q = np.array([1, 2.757, 5.404, 8.933, 13.34, 18.64])
    f = np.concatenate([f0 * q, f0 * q * (1 + .006 * r.random(6)), f0 * np.array([1.63, 3.9, 6.7])])
    a = np.concatenate([[1, .9, .7, .5, .3, .18], [.6, .5, .4, .3, .2, .1], [.35, .3, .2]])
    N = ns(dur)
    return fade(vel * hit(r, f, decay_law(f, 1.5 * ring, 400, .55), a, N, contact=.8 - .7 * hard,
                          noise=.4, noise_ms=1.2, jit=.012), 0, 40)


def palm(r, vel=1.0, low=1.0, dur=0.5):
    """Open palm on a wooden bar table."""
    N = ns(dur)
    y = hit(r, np.array([74, 109, 158, 226, 317, 446, 640, 910, 1350]) / low,
            [.30, .26, .19, .14, .10, .075, .05, .035, .025], [1, .95, .8, .6, .45, .32, .2, .13, .08], N,
            contact=3.2, noise=.5, noise_ms=4, jit=.02)
    sl = bp(r.standard_normal(N), 700, 4200) * exp_env(N, .006) * .10
    return fade(sat((y + sl) * vel * 1.1, 1.6), 0, 20)


def knuckle(r, vel=1.0, size=1.0, dur=0.28):
    N = ns(dur)
    return fade(wood(r, N, size=.62 * size, vel=vel, hard=.75, ring=.8), 0, 15)


def matchbox(r, vel=1.0, dur=0.075, accent=0.5):
    """Matchbox shake: sticks hitting cardboard, the samba table shaker."""
    N = ns(dur * 2.4)
    t = tt(N)
    dens = 2600 * np.exp(-0.5 * ((t - dur * .45) / (dur * .33)) ** 2)
    g = grains(r, N, dens, heavy=.55)
    y = modal(g, [1850, 2750, 3900, 5400, 7300], [.010, .008, .007, .006, .005], [.35, .6, 1, .85, .5], N)
    y += modal(g, [420, 760], [.02, .015], [.25 * accent, .3 * accent], N)
    return fade(y * vel * .5, .5, 10)


def plate_scrape(r, vel=1.0, dur=0.28, up=True):
    """Knife dragged over a plate edge (prato-e-faca)."""
    N = ns(dur + .5)
    t = tt(N)
    e = curve(N, [(0, 0), (dur * .25, .7), (dur * .85, 1), (dur, 0), (dur + .5, 0)])
    rate = np.interp(t, [0, dur], [48, 105] if up else [105, 48])
    p = pulses(r, N, rate, .12, .4) + .12 * r.standard_normal(N)
    y = modal(p * e, [1490, 2480, 3710, 5230, 7100], [.28, .22, .16, .11, .07], [.4, .9, 1, .6, .35], N)
    return fade(y * vel * .28, 1, 60)


def tick(r, vel=1.0, tock=False, dur=0.09):
    """Clock escapement: pallet on brass wheel inside a wooden case."""
    N = ns(dur)
    s = 1.0 if not tock else 1.19
    y = steel(r, N, size=.82 * s, vel=.5, ring=.28) + wood(r, N, size=.33 * s, vel=.8, hard=.95, ring=.35)
    y = add(y, steel(r, N, size=.6 * s, vel=.18, ring=.2), .011)
    return fade(y * vel, 0, 10)


def cuica(r, midi_pts, dur, vel=0.7, rasp=0.5):
    """Friction drum slowed to a groan: stick-slip pulses into a drum body with a moving formant."""
    N = ns(dur)
    t = tt(N)
    m = np.interp(t, [p[0] for p in midi_pts], [p[1] for p in midi_pts])
    f = hz(ndimage.uniform_filter1d(m, ns(.06), mode="nearest") + wander(r, N, 6, .16))
    ph = np.cumsum(f) / SR
    sawt = np.zeros(N)
    for h in range(1, 26):
        sawt += np.sin(2 * np.pi * h * ph + .3 * h) / h ** .9 * (f.max() * h < 9000)
    n = pulses(r, N, f, .02, .35)
    n = lp(n, 3500, 1) * 3
    x = sawt * (1 - rasp * .5) + n * rasp + r.standard_normal(N) * .06 * rasp
    e = curve(N, [(0, 0), (dur * .22, .8), (dur * .6, 1), (dur, 0)])
    lo = sweep_bp(x, [0, dur * .5, dur], [420, 760, 380], 1.3)
    hi = sweep_bp(x, [0, dur * .5, dur], [1150, 1750, 1000], .8) * .35
    y = (lo + hi + lp(x, 260) * .35) * e * np.clip(1 + wander(r, N, 11, .18), .2, 2)
    return fade(y * vel * .4, 5, 20)


def sub(r, midi, dur, attack=.02, release=.25, drive=2.6, drop=0.0, harm=1.0):
    """Sub bass whose harmonics survive on a phone speaker."""
    f0 = float(hz(midi))
    N = ns(dur + release)
    t = tt(N)
    f = f0 * 2 ** (drop * np.exp(-t / .05) / 12)
    ph = 2 * np.pi * np.cumsum(f) / SR
    e = curve(N, [(0, 0), (attack, 1), (max(dur, attack + .01), .75), (dur + release, 0)])
    x = np.sin(ph) + .35 * np.sin(2 * ph + .4) + .16 * np.sin(3 * ph + 1.1)
    y = sat(x * e * .8, drive, bias=.18)
    y = lp(y, 900, 1) * (1 - .4 * harm) + bp(y, f0 * 1.8, 1100) * harm * .9
    return fade(y * .7, 2, 10)


def reverse_swell(x, out_ms=8):
    """Time-reversed tail used as a suck-in before a downbeat."""
    return fade(x[..., ::-1], 5, out_ms)


def cluster(r, lo, hi, n, dur, glide=1.0, trem=.5):
    """A dozen old strings crowding into the same small gap, each on its own way up or down."""
    N = ns(dur + 1.0)
    out = np.zeros((2, N))
    env = curve(N, [(0, 0), (dur * .7, 1), (dur, .55), (dur + 1.0, 0)])
    late = curve(N, [(0, 0), (dur * .4, 0), (dur, 1), (dur + 1.0, 1)])               # bows start to shake towards the end
    for k in range(n):
        m0 = lo + (hi - lo) * (k + r.uniform(-.3, .3)) / max(1, n - 1)
        m = m0 + glide * r.uniform(-1, 1) * curve(N, [(0, 0), (dur, 1), (dur + 1.0, 1)]) + wander(r, N, 5.2, .10) + wander(r, N, .6, .12)
        ph = 2 * np.pi * np.cumsum(hz(m)) / SR + r.random() * 6
        f = float(hz(m0))
        s = sum(np.sin(h * ph + h) / h ** 1.15 / np.sqrt(1 + (h * f / 3400) ** 4) for h in range(1, 8) if h * f < 9000)
        shake = 1 - trem * late * (.5 + .5 * np.sin(2 * np.pi * np.cumsum(7.5 + 1.5 * wander(r, N, 2)) / SR + r.random() * 6))
        s = s + bp(r.standard_normal(N), f * 1.5, min(9 * f, 9500)) * .05
        out += pan(s * np.clip(1 + wander(r, N, 1.7, .4), .1, 2) * shake, r.uniform(-.9, .9))
    return out * env / np.sqrt(n) * .3

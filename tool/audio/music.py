"""CHUMBO: the menu, the first table and the room tone.  python build.py music_menu amb_room

Everything is written into circular buffers (notes, tails, reverb, filters, tape, limiter), so the
last sample flows into the first one by construction.

music_table and music_tension are the Duelo: music_modes.py writes them out as music_classic_a and music_classic_t.
They share tempo, key, harmony and exact length: 18 bars of 5/4 at 84 BPM, a sixteenth is exactly 7875 samples.
Pulse is a limping 3+3+4 twice per bar.
"""
from instruments import *

STEP = 7875                      # sixteenth at 84 BPM
BAR = STEP * 20                  # 5/4
BARS = 18
N_TABLE = BAR * BARS             # 2 835 000 samples = 64.286 s
LEAD = 1200                      # files start 27 ms before the downbeat, so the loop point never cuts an attack
#            1..6 D      7..9 Bb   10..12 A   13..15 D  16 G#  17 G  18 A
ROOTS = [26] * 6 + [34] * 3 + [33] * 3 + [26] * 3 + [32, 31, 33]


def circ(fn, x):
    """Run a causal process over two laps and keep the second: periodic steady state."""
    N = x.shape[-1]
    return fn(np.concatenate([x, x], -1))[..., N:]


def tape(x, r, cents=9.0, flutter=2.2, wow_hz=.55, flut_hz=7.3):
    """Worn transport: periodic wow and flutter by circular cubic resampling."""
    N = x.shape[-1]
    T = N / SR
    n = np.arange(N)
    d = np.zeros(N)
    for fw, c in ((wow_hz, cents), (wow_hz * 1.83, cents * .45), (wow_hz * .37, cents * .7), (flut_hz, flutter),
                  (flut_hz * 1.41, flutter * .6)):
        k = max(1, round(fw * T))
        A = (c / 1731.0) / (2 * np.pi * k / T) * SR
        d += A * np.sin(2 * np.pi * k * n / N + r.random() * 6.28)
    p = n + d
    i = np.floor(p).astype(np.int64)
    u = p - i
    out = np.empty_like(x)
    for c in range(x.shape[0]):
        a, b, e, f = (x[c].take(i + k, mode="wrap") for k in (-1, 0, 1, 2))
        out[c] = b + .5 * u * (e - a + u * (2 * a - 5 * b + 4 * e - f + u * (3 * (b - e) + f - a)))
    return out


def echo(x, delay_s, fb=.42, taps=5, fc=2600.0, lo=260.0):
    """Tape echo: each repeat is darker and thinner, ping-ponging."""
    out = np.zeros_like(x)
    y = x
    for _ in range(taps):
        y = filt_circ(np.roll(y, ns(delay_s), -1)[::-1], lambda f: 1 / np.sqrt(1 + (f / fc) ** 4) / np.sqrt(1 + (lo / f) ** 4)) * fb
        out += y
    return out


def vinyl(r, N, pops=9.0, crackle=60.0, turns=27):
    """Surface noise: rumble, crackle that repeats with the platter, a few honest pops."""
    y = np.zeros((2, N))
    for c in range(2):
        g = grains(r, N, crackle, heavy=.9) * .10 + grains(r, N, pops, heavy=1.1) * .35
        y[c] = circ(lambda v: modal(v, [1350, 2700, 4600, 7200], [.006, .005, .004, .003], [.6, 1, .9, .5]), g)
    per = N // turns
    tick_ = np.zeros(N)
    for k in range(turns):
        if k % 9 < 5:
            tick_[(k * per + 9000 + int(r.normal(0, 60))) % N] = r.uniform(.4, 1)
    y += stereo(circ(lambda v: modal(v, [900, 2100, 3900], [.008, .006, .004], [1, .9, .5]), tick_)) * .5
    t = np.arange(N) / N
    sw = 1 + .35 * np.sin(2 * np.pi * turns * t)
    hiss = np.stack([filt_circ(colored(r, N, -1.5), lambda f: 1 / np.sqrt(1 + (900 / f) ** 4) / np.sqrt(1 + (f / 9000) ** 4))
                     for _ in range(2)])
    y += hiss / hiss.std() * .030 * sw
    return y


def drone(r, N, partials, spread=.6, rate=.09, drive=1.2):
    """Bed of slowly breathing partials, half tone and half resonant noise."""
    T = N / SR
    n = np.arange(N)
    y = np.zeros((2, N))
    for f, a in partials:
        for det in (-.12, .12):
            k = round((f + det * f / 110) * T)                                       # integer cycles per loop
            for c in range(2):
                am = np.clip(1 + wander(r, N, rate * r.uniform(.7, 1.5), .42, periodic=True), .05, 2.4)
                pm = wander(r, N, .35, .9, periodic=True)
                w = 1 + (c - .5) * 2 * spread * r.uniform(-1, 1)
                y[c] += np.sin(2 * np.pi * k * n / N + pm + r.random() * 6.28) * a * am * w * .5
    fs = np.array([p[0] for p in partials])
    am = np.array([p[1] for p in partials])
    for c in range(2):
        X = sum(a * np.exp(-.5 * ((sfft.rfftfreq(N, 1 / SR) - f) / (1.2 + f * .004)) ** 2) for f, a in zip(fs, am))
        nz = sfft.irfft(X * (r.standard_normal(N // 2 + 1) + 1j * r.standard_normal(N // 2 + 1)), N)
        y[c] += nz / nz.std() * y[c].std() * .8
    return np.tanh(y * drive) / drive


def lvl(x, target):
    """Set a bus to an integrated loudness."""
    return x * db(target - lufs(x))


def duck(N, times, depth=.35, tau=.16):
    """Sidechain breathing under the pulse."""
    e = np.zeros((1, N))
    k = 1 - np.exp(-tt(ns(.012)) / .004)
    shape = np.concatenate([k, np.exp(-tt(ns(tau * 6)) / tau)])
    for at, v in times:
        addc(e, shape[None] * v, at - len(k) * 0)
    return 1 - depth * np.clip(e[0], 0, 1)


def master(x, target, ceil=-3.0, drive=1.15, air=0.0):
    x = x - x.mean(-1, keepdims=True)
    x = lvl(x, -17)
    x = compress(x, -19, 1.8, 25, 260, circ=True)
    x = circ(lambda v: sat(v * 1.6, drive), x) / 1.6
    x = filt_circ(x, lambda f: 1 / np.sqrt(1 + (26 / f) ** 6) * 10 ** (air / 20 / (1 + (4500 / f) ** 2)))
    x = lvl(x, target)
    x = limit(x, ceil, 2.0, 140, circ=True)
    x = lvl(x, target) if lufs(x) > target else x
    return np.roll(x, LEAD, -1)


# ---------------------------------------------------------------- menu
def music_menu(r):
    """Slow waltz in D minor, 16 bars of 3/4 at 60 BPM. A lament bass walks down under D A Bb G#."""
    N = SR * 48
    pno, met, low, fx, clu = (np.zeros((2, N)) for _ in range(5))

    def P(bar, beat, m, v, d=2.4, g=1.0):
        at = ((bar - 1) * 3 + beat) * SR + r.normal(0, .010) * SR
        addc(pno, piano(r, m, d, v, rot=8.5, release=.5, bright=.95), at, g)

    bass = [38, 37, 36, 35, 34, 33, 32, 33]
    inner = [(53, 57), (53, 57), (53, 57), (53, 57), (50, 53), (50, 57), (50, 52), (49, 55)]
    for rep in (0, 8):
        for i in range(8):
            b = rep + i + 1
            soft = .85 if rep == 0 else 1.0
            P(b, 0, bass[i], .56 * soft, 3.3)
            P(b, .02, bass[i] + 12, .30 * soft, 2.6, .8)
            a, c = inner[i]
            P(b, 1, a, .27 * soft, 1.9)
            P(b, 1.015, c, .24 * soft, 1.9)
            if (i % 4) != 3 or rep:
                P(b, 2, a, .22 * soft, 1.3)
                P(b, 2.02, c, .20 * soft, 1.3)
    # the question, and a first half-answer
    mel = [(1, 0, 62, .60, 2.2), (1, 2, 69, .55, 1.3), (2, 0, 70, .66, 2.2), (2, 2, 68, .52, 1.3), (3, 0, 69, .60, 3.4),
           (4, 1, 65, .46, 1.2), (4, 2, 64, .44, 1.3), (5, 0, 62, .56, 2.2), (5, 2, 69, .54, 1.3), (6, 0, 70, .62, 2.2),
           (6, 2, 69, .50, 1.3), (7, 0, 68, .60, 2.2), (7, 2, 65, .48, 1.2), (8, 0, 64, .55, 3.0), (8, 1.5, 61, .34, 1.8)]
    for b, bt, m, v, d in mel:
        P(b, bt, m, v, d, 1.15)
    # second time: metal sings it, piano only answers, hesitating
    sing = [(9, 0, 74, 2.0), (9, 2, 81, 1.0), (10, 0, 82, 2.0), (10, 2, 80, 1.0), (11, 0, 81, 3.1), (12, 1, 77, 1.0), (12, 2, 76, 1.0),
            (13, 0, 74, 2.0), (13, 2, 81, 1.0), (14, 0, 82, 1.9), (14, 2, 81, 1.0), (15, 0, 80, 2.6), (16, 0, 81, 2.4)]
    for b, bt, m, d in sing:
        at = ((b - 1) * 3 + bt - .12) * SR
        addc(met, bowed(r, m, d, min(.55, d * .4), 1.1, bright=.45, ratios=(1, 2.0, 2.756, 5.404), shimmer=.5), at, .8)
        addc(met, bowed(r, m - 12, d, min(.7, d * .5), 1.1, bright=.5, shimmer=.6), at, .5)
    ans = [(9, 1.5, 62, .34), (9, 2.5, 69, .30), (10, 1.5, 70, .34), (11, 1, 69, .36), (11, 1.5, 65, .30), (11, 2, 64, .30), (11, 2.5, 62, .32),
           (13, 1.5, 62, .34), (13, 2.5, 65, .30), (14, 1.5, 65, .30), (15, 1, 68, .40), (15, 2, 71, .36), (15, 2.5, 74, .34),
           (16, 1, 73, .42), (16, 1.75, 69, .34), (16, 2.5, 64, .30)]
    for b, bt, m, v in ans:
        P(b, bt, m, v, 1.6, 1.0)
    # low bowed bed following the harmony
    for b, d, notes in ((1, 11.4, (38, 45, 50)), (5, 5.6, (38, 46, 53)), (7, 2.9, (40, 44, 50)), (8, 2.9, (45, 49, 52)),
                        (9, 11.4, (38, 45, 53)), (13, 5.6, (38, 46, 50)), (15, 2.9, (44, 50, 53)), (16, 2.9, (45, 49, 52))):
        for m in notes:
            addc(low, bowed(r, m, d, 1.6, 1.8, bright=.35, ratios=(1, 2, 3.0, 4.1, 5.4), shimmer=.6), ((b - 1) * 3 - .5) * SR, .55)
    dr = drone(r, N, [(36.7, .6), (73.4, 1), (110, .55), (146.8, .5), (220.2, .22), (293.7, .12), (311.1, .05)])
    # something moves in the room, once per half
    for at, v in ((0, .5), (12, .32), (24, .5), (36, .35)):
        addc(fx, big_drum(r, 2.4, 47, v, .15), at * SR, .7)
    for at, f0 in ((10.6, 233), (22.4, 311), (34.7, 207.6), (45.9, 155.5)):
        addc(fx, pan(pipe(r, f0, 2.4, .35, ring=1.6, hard=.55), r.uniform(-.7, .7)), at * SR, .35)
    for at in (17.6, 41.3):
        addc(fx, pan(cuica(r, [(0, 45), (1.0, 50), (2.2, 44)], 2.2, .4, .4), .5 if at < 20 else -.5), at * SR, .30)
    for s, lo, hi, n, d in ((18.4, 74, 77, 9, 5.4), (42.2, 73, 78, 11, 5.6)):         # strings crowd in before each return
        addc(clu, cluster(r, lo, hi, n, d), s * SR)
    sw = verb(piano(r, 62, .8, .6), "hall", 0, None, tail=3.0)
    sw = reverse_swell(sw[:, : ns(2.6)])
    addc(fx, sw / np.abs(sw).max(), 48 * SR - sw.shape[-1], .11)                     # inhales into bar one
    addc(fx, sw / np.abs(sw).max(), 24 * SR - sw.shape[-1], .08)

    pno = filt_circ(pno, lambda f: 1 / np.sqrt(1 + (f / 7500) ** 4) * (1 + .35 * np.exp(-.5 * (np.log2(f / 420) / .7) ** 2)))
    pno = circ(lambda v: sat(v, 1.35), lvl(pno, -20) * 1.4) / 1.4
    pno = pno + echo(pno, .75, .30, 3, 1900) * .8
    dry = lvl(pno, -19) + lvl(met, -29.5) + lvl(low, -30.5) + lvl(fx, -29) + lvl(clu, -28)
    dry = tape(dry, r, 18, 3.5)
    y = dry + conv_circ(filt_circ(dry, lambda f: 1 / np.sqrt(1 + (170 / f) ** 4)), room_ir("hall"), -9)
    y += tape(lvl(dr, -27), r, 6, 0)
    y += lvl(vinyl(r, N, 3, 18), -45)
    return master(y, -18.0, -4.5, 1.2)


# ---------------------------------------------------------------- shared by the two table layers
def at(bar, step, r=None, hum=0.0):
    return (bar - 1) * BAR + step * STEP + (r.normal(0, hum) * SR if r is not None else 0)


def stab(r, midi, dur=.15, vel=.8, bright=.6):
    """Short low string attack: three detuned saws, bow bite, wooden body."""
    f0 = float(hz(midi))
    N = ns(dur + .28)
    t = tt(N)
    e = (1 - np.exp(-t / .004)) * np.where(t < dur, np.exp(-t / (dur * 1.5)), np.exp(-dur / (dur * 1.5)) * np.exp(-(t - dur) / .045))
    fc = 260 + 2600 * bright * vel * np.exp(-t / .07) + 500 * bright
    y = np.zeros((2, N))
    for v in range(3):
        ph = 2 * np.pi * np.cumsum(f0 * 2 ** (((v - 1) * 9 + r.normal(0, 2) + 22 * np.exp(-t / .012)) / 1200)) / SR
        s = np.zeros(N)
        for h in range(1, min(44, int(9000 / f0))):
            s += np.sin(h * ph + h * v) / h ** .9 / np.sqrt(1 + (h * f0 / fc) ** 4) * np.abs(np.sin(np.pi * h * .13)) ** .4
        y += pan(s, (v - 1) * .5)
    y += pan(bp(r.standard_normal(N), 900, 4200) * np.exp(-t / .014), 0) * .28 * vel
    y = eq(eq(y * e, 205, 3.5, 1.4), 430, 3.0, 1.2)
    return fade(sat(y * vel * .55, 1.5), 0, 25)


# ---------------------------------------------------------------- table: sparse dread
def music_table(r):
    N = N_TABLE
    pul, bas, per, pno, met, far, clu = (np.zeros((2, N)) for _ in range(7))
    hits = []
    dens = [.30, .35, .45, .55, .6, .5, .7, .75, .8, .8, .85, .7, .9, .95, 1.0, .9, .7, .25]
    palms = [[palm(r, v, 1.15) for _ in range(3)] for v in (1.0, .72, .42)]
    for b in range(1, BARS + 1):
        root, d = ROOTS[b - 1], dens[b - 1]
        # heart of the table: one strong, one weak, sometimes a stumble
        for st, v, k in ((0, 1.0, 0), (2, .34, 2), (10, .70, 1)):
            if st == 2 and d < .4:
                continue
            p = at(b, st)
            addc(pul, palms[k][b % 3], p, v)
            hits.append((p, v))
        if b % 3 == 0 and d > .4:
            addc(pul, palms[2][0], at(b, 16, r, .004), .55)
        if b in (1, 7, 13):
            addc(far, big_drum(r, 2.6, 46, .9, .3), at(b, 0), .60)
        # sub: long breath, short breath
        addc(bas, sub(r, root, 4.2 * STEP / SR, .012, .30, harm=1.1, drop=1.5), at(b, 0), 1.0)
        addc(bas, sub(r, root, 1.8 * STEP / SR, .012, .22, harm=1.1), at(b, 10), .72)
        if d > .55:
            addc(bas, sub(r, root + (1 if b % 2 else 0), 1.2 * STEP / SR, .012, .16, harm=1.1), at(b, 16), .50)
        if d > .8 and b % 2 == 0:
            addc(bas, sub(r, root - 1 if root > 30 else root + 11, 1.2 * STEP / SR, .012, .16, harm=1.1), at(b, 18), .42)
        # matchbox on the limping offbeats
        for st, v in ((3, .55), (6, .85), (13, .5), (16, .9), (18, .35)):
            if r.random() < d + .15:
                addc(per, pan(matchbox(r, v, .06 + .03 * r.random(), v), .35 + r.normal(0, .08)), at(b, st, r, .005), .55 * (.4 + .6 * d))
        if d > .7:
            for st in (6, 16):
                addc(per, pan(knuckle(r, .6, 1.0 if st == 6 else .86), -.4), at(b, st, r, .004), .30)
        # knife on plate, every other bar
        if b % 2 == 0 and d > .4:
            addc(far, pan(plate_scrape(r, .9, 1.7 * STEP / SR, b % 4 == 0), -.6), at(b, 8), .40)
    # iron somewhere behind the wall
    for b, st, f0, v, p in ((1, 13, 146.8, .8, -.7), (2, 6, 207.7, .5, .6), (3, 16, 146.8, .6, .8), (4, 13, 311.1, .4, -.4), (5, 6, 146.8, .7, .5),
                            (6, 16, 207.7, .6, -.8), (6, 18, 196.0, .45, -.7), (7, 13, 233.1, .8, .7), (8, 6, 174.6, .55, -.5), (9, 16, 233.1, .6, .4),
                            (10, 13, 220.0, .8, -.7), (11, 6, 311.1, .5, .8), (12, 13, 207.7, .6, -.3), (12, 16, 220.0, .7, .5), (13, 13, 146.8, .9, -.8),
                            (14, 6, 155.6, .6, .6), (14, 16, 146.8, .6, -.4), (15, 13, 311.1, .5, .3), (16, 6, 207.7, .9, -.6), (16, 16, 207.7, .5, .7),
                            (17, 13, 196.0, .7, .5), (18, 6, 220.0, .5, -.6)):
        addc(far, pan(pipe(r, f0, 1.9, v, ring=1.3, hard=.7), p), at(b, st, r, .006), .80)
    # the question on a damped piano, one word at a time
    q = [(2, 10, 62, .55), (3, 10, 69, .50), (4, 10, 70, .56), (5, 10, 68, .52), (8, 3, 65, .46), (8, 13, 62, .44), (9, 10, 58, .50),
         (11, 3, 64, .46), (11, 13, 61, .42), (12, 10, 57, .5), (13, 10, 62, .60), (14, 0, 69, .54), (14, 10, 70, .62), (15, 0, 68, .60),
         (15, 13, 69, .46), (16, 10, 65, .52), (17, 3, 64, .46), (17, 10, 62, .42)]
    for b, st, m, v in q:
        addc(pno, pan(piano(r, m, 1.7, v, rot=10, release=.5, bright=.8), .12), at(b, st, r, .006), 1.0)
        if b >= 13:
            addc(pno, piano(r, m - 12, 1.7, v * .8, rot=8, release=.5, bright=.7), at(b, st, r, .008), .7)
    for b, m in ((1, 26), (7, 34), (10, 33), (13, 26), (16, 32)):
        addc(pno, piano(r, m, 4.5, .85, rot=6, release=1.2, bright=.8), at(b, 0), .8)
    # bowed iron, long phrases
    for b, bars, notes in ((1, 3, (50, 57)), (4, 3, (50, 57, 63)), (7, 3, (46, 53, 62)), (10, 2, (45, 52, 61)), (12, 1, (45, 55, 61)),
                           (13, 3, (50, 57, 65)), (16, 1, (44, 53, 62)), (17, 1, (43, 50, 58)), (18, 1, (45, 49, 55))):
        L = bars * BAR / SR
        for i, m in enumerate(notes):
            addc(met, bowed(r, m, L * .82, min(2.2, L * .4), min(2.4, L * .5), bright=.45, shimmer=.65), at(b, 0) - .3 * SR, .8 if i < 2 else .5)
    for b, m, d in ((5, 82, 3.0), (6, 80, 2.4), (14, 81, 2.4), (15, 82, 1.8), (16, 80, 2.2)):
        addc(met, pan(bowed(r, m, d, d * .5, 1.4, bright=.5, ratios=(1, 2, 2.756), shimmer=.7), .4), at(b, 10), .26)
    for b, st, pts, p in ((6, 6, [(0, 44), (1.1, 50), (2.4, 45)], .7), (12, 3, [(0, 49), (.9, 45), (2.2, 51)], -.7), (17, 6, [(0, 50), (1.6, 43)], .5)):
        addc(far, pan(cuica(r, pts, pts[-1][0], .7, .5), p), at(b, st), .55)
    for b, lo, hi, n in ((5, 74, 77, 9), (11, 73, 76, 9), (17, 74, 80, 12)):          # strings crowd in before each change of harmony
        addc(clu, cluster(r, lo, hi, n, 6.6), at(b, 0))
    sw = verb(pipe(r, 146.8, 1.5, .8), "hall", 0, None, tail=3.0)[:, : ns(2.2)]
    sw = reverse_swell(sw)
    for b in (7, 13, 19):
        addc(far, sw / np.abs(sw).max(), at(b, 0) - sw.shape[-1], .30)
    dr = drone(r, N, [(36.7, .5), (73.4, 1), (110.0, .45), (146.8, .45), (155.6, .10), (220.0, .22), (293.7, .12)])

    g = duck(N, hits, .30, .20)
    pno = filt_circ(lvl(pno, -20), lambda f: 1 / np.sqrt(1 + (f / 3800) ** 4))
    pno = tape(pno + echo(pno, 3 * STEP / SR, .46, 5, 1700) * .9, r, 10, 2)
    far = filt_circ(far, lambda f: 1 / np.sqrt(1 + (f / 4600) ** 2) / np.sqrt(1 + (90 / f) ** 4))
    y = lvl(pul, -24.5) + lvl(bas, -22.5) + lvl(per, -31) + lvl(pno, -25.5) + tape(lvl(met, -27.5), r, 7, 0) * g
    hall = room_ir("hall")
    back = lvl(far, -24) + lvl(clu, -28)
    y += conv_circ(back, hall, 0) * .80 + back * .22
    y += conv_circ(filt_circ(lvl(pno, -25.5) + lvl(met, -28) + lvl(per, -31) + lvl(pul, -28), lambda f: 1 / np.sqrt(1 + (190 / f) ** 4)), hall, -9)
    y += lvl(dr, -29.5) * g
    y += lvl(vinyl(r, N, 5, 30, 36), -46)
    return master(y, -18.5, -5.5, 1.2)


# ---------------------------------------------------------------- tension: same map, no mercy
def music_tension(r):
    N = N_TABLE
    ost, bas, tik, per, drm, met, far, shp = (np.zeros((2, N)) for _ in range(8))
    acc = {0: 1.0, 3: .82, 6: .92, 10: .95, 13: .80, 16: .92}
    palms = [palm(r, .95, 1.0) for _ in range(4)]
    knk = [knuckle(r, .8, s) for s in (1, 1, .86, .86, .74)]
    ticks = [tick(r, 1, False) for _ in range(4)]
    tocks = [tick(r, 1, True) for _ in range(4)]
    boxes = {a: [matchbox(r, 1, .05 if not a else .075, .3 + .6 * a) for _ in range(6)] for a in (0, 1)}
    cache = {}

    def S(m, v, br):
        k = (m, round(v, 1), round(br, 1))
        cache.setdefault(k, [stab(r, m, .13, k[1], k[2]) for _ in range(2)])
        return cache[k][int(r.integers(2))]

    hits = []
    for b in range(1, BARS + 1):
        root = ROOTS[b - 1] + (12 if ROOTS[b - 1] < 30 else 0)
        sec = (b - 1) // 6
        ph = ((b - 1) % 6) / 5                                                       # builds inside each six-bar arch
        heat = .55 + .12 * sec + .28 * ph
        # figure: root root b3 / root root b2, closing on the leading tone
        fig = {0: 0, 3: 0, 6: 3, 10: 0, 13: 0, 16: 1}
        if b % 3 == 0:
            fig[16], fig[18] = 1, -1
        if b % 6 == 0:
            fig[13] = 6
        for st in range(0, 20, 1 if ph > .75 else 2):
            on = st in fig
            m = root + fig.get(st, 0)
            v = acc.get(st, .8) * heat if on else .30 * heat
            addc(ost, S(m, v, .55 if on else .25), at(b, st, r, .002), 1.0)
            if on and sec > 0:
                addc(ost, S(m + 12, v * .8, .6), at(b, st, r, .003), .45)
        for st, L in ((0, 2.4), (6, 1.6), (10, 2.4), (16, 1.6)):
            addc(bas, sub(r, ROOTS[b - 1] + (0 if st != 16 else 1), L * STEP / SR, .008, .12, harm=1.2), at(b, st), acc[st])
        # clock
        for st in range(0, 20, 2 if ph < .8 else 1):
            tk = (ticks if (st // 2) % 2 == 0 else tocks)[int(r.integers(4))]
            addc(tik, pan(tk, -.25 if (st // 2) % 2 == 0 else .25), at(b, st), (1.0 if st % 4 == 0 else .62) * (.6 if st % 2 else 1))
        # matchbox sixteenths, table hands
        for st in range(20):
            a = st in acc
            if a or r.random() < .45 + .5 * heat:
                addc(per, pan(boxes[int(a)][int(r.integers(6))], .4), at(b, st, r, .003), (.95 if a else .38) * heat)
        for st, k, v in ((0, 0, 1), (3, 1, .5), (6, 0, .7), (10, 0, .9), (13, 1, .55), (16, 1, .75), (18, 1, .45), (19, 1, .35)):
            if st >= 18 and ph < .4:
                continue
            s = palms[int(r.integers(4))] if k == 0 else pan(knk[int(r.integers(5))], .3 if st % 2 else -.3)
            addc(drm, s, at(b, st, r, .003), v * heat * (1 if k == 0 else .8))
            if k == 0:
                hits.append((at(b, st), v))
        if b % 3 == 1:
            addc(far, big_drum(r, 2.4, 48, 1.0, .5), at(b, 0), .9)
        if b % 6 == 0:
            for k in range(8):
                addc(far, big_drum(r, .6, 60, .3 + .08 * k, .4), at(b, 12 + k), .5)
        for st, f0, v in (((16, 311.1, .5),) if b % 2 else ((6, 207.7, .6), (13, 466.2, .35))):
            addc(far, pan(pipe(r, f0, 1.3, v, ring=.9, hard=.85), r.uniform(-.8, .8)), at(b, st, r, .004), .60)
        if b % 2 == 0:
            addc(far, pan(plate_scrape(r, 1, 2 * STEP / SR, True), -.6), at(b, 18), .5)
    # high iron tightening over each arch
    for b0, notes in ((1, (69, 74, 75)), (7, (70, 74, 77)), (13, (69, 74, 80))):
        for k, m in enumerate(notes):
            L = (6 - 1.6 * k) * BAR / SR
            z = bowed(r, m, L * .93, L * .80, 1.2, bright=.6 + .15 * k, shimmer=.55)
            tr = 1 - .45 * (.5 + .5 * np.sin(2 * np.pi * 4 / (STEP * 4 / SR) * tt(z.shape[-1])))
            addc(met, z * tr * np.linspace(.35, 1, z.shape[-1]), at(b0 + 6, 0) - L * SR, .55 - .1 * k)
    for b, pts, p in ((3, [(0, 45), (.7, 51), (1.5, 46)], .7), (6, [(0, 46), (1.7, 57)], -.7), (9, [(0, 53), (.8, 47), (1.6, 54)], .6),
                      (12, [(0, 45), (1.7, 57)], -.6), (15, [(0, 50), (.7, 57), (1.5, 49)], .7), (18, [(0, 45), (1.8, 58)], -.5)):
        addc(far, pan(cuica(r, pts, pts[-1][0], .9, .6), p), at(b, 10), .85)
    # endless climb: voices one octave apart, launched every three bars, each fades in and out
    D = int(12 * BAR)
    t = np.arange(D) / D
    f = 98.0 * 2 ** (4 * t)
    e = np.sin(np.pi * t) ** 2
    for c, det in ((0, -.35), (1, .35)):
        ph = 2 * np.pi * np.cumsum(f * 2 ** (det * 9 / 1200)) / SR
        v = sum(np.sin(h * ph + h) / h ** 1.1 * (h * f < 7000) for h in range(1, 8))
        v = v * e * (1 - .4 * (.5 + .5 * np.sin(2 * np.pi * np.arange(D) / STEP * .5)))
        z = np.zeros((2, D))
        z[c] = v
        for k in range(6):
            addc(shp, z, k * 3 * BAR)
    g = duck(N, hits, .38, .11)
    hall = room_ir("hall")
    y = lvl(ost, -21.5) * (.4 + .6 * g) + lvl(bas, -22.5) + lvl(tik, -30) + lvl(per, -29.5) + lvl(drm, -23.5)
    y += lvl(met, -28) * g + lvl(shp, -33) * g + lvl(far, -26) * .35
    send = lvl(ost, -30) + lvl(far, -25) + lvl(met, -29) + lvl(drm, -31) + lvl(tik, -38) + lvl(shp, -35)
    y += conv_circ(filt_circ(send, lambda f: 1 / np.sqrt(1 + (170 / f) ** 4)), hall, -2)
    return master(y, -16.5, -5.5, 1.45)


# ---------------------------------------------------------------- the room itself
def amb_room(r):
    N = SR * 20
    n = np.arange(N)
    y = np.zeros((2, N))
    com = colored(r, N, -5.0, lo=28)
    modes = ((43, 1.0), (61, .9), (78, .8), (97, .8), (122, .7), (171, .5), (243, .4), (355, .25))
    for c in range(2):
        z = com * .5 + colored(r, N, -5.0, lo=28) * .8
        y[c] = filt_circ(z, lambda f: .25 + sum(a * np.exp(-.5 * ((f - m) / (5 + m * .05)) ** 2) for m, a in modes))
    y /= y.std()
    air = np.stack([filt_circ(colored(r, N, -3), lambda f: np.exp(-.5 * (np.log2(f / 700) / 1.3) ** 2)) for _ in range(2)])
    y += air / air.std() * .16 * np.clip(1 + wander(r, N, .25, .25, periodic=True), .3, 2)
    hum = np.zeros((2, N))                                                           # old fridge behind the wall, 60 Hz mains
    for h, a in ((1, .5), (2, 1), (3, .35), (4, .55), (5, .2), (6, .32), (8, .20), (10, .12), (12, .08), (15, .05)):
        am = np.clip(1 + wander(r, N, .4, .16, periodic=True), .3, 2)
        hum += pan(np.sin(2 * np.pi * 60 * h * n / SR + r.random() * 6) * a * am, .25)
    y += hum * .34
    ev = np.zeros((2, N))
    import sfx as fx
    for s, d, rates, size, p, v in ((5.3, .75, [26, 58, 41, 19], 1.0, -.6, 1.0), (13.4, .42, [48, 90, 62], .8, .5, .65), (16.9, .9, [15, 22, 13], 1.25, .1, .45)):
        k = fx.creak(r, d, rates, np.array([238, 391, 622, 960, 1460, 2150]) / size, [.10, .09, .07, .05, .035, .025], [.8, 1, .9, .55, .3, .15], .18)
        addc(ev, pan(k, p), s * SR, v)
    addc(ev, pan(knuckle(r, .5, 1.6), .8), 9.6 * SR, .5)                             # wood settling
    y += conv_circ(ev, room_ir("room"), -6) * 1.2 + ev * .64
    act = np.clip(.5 + wander(r, N, .5, .8, periodic=True), .05, 3)
    cr = np.zeros((2, N))
    for c in range(2):                                                               # two candles, two sides of the table
        g = grains(r, N, 2.5 * act, heavy=.8)
        cr[c] = circ(lambda v: modal(v, [1450, 2600, 4300, 6800], [.010, .008, .006, .004], [.6, 1, .8, .5]), g)
    y += cr * .50 + cr[::-1] * .15                                                   # evenly scattered: bursts or denser crackle turn into chewing
    y = y - y.mean(-1, keepdims=True)
    y = lvl(y, -31.0)
    return limit(y, -8.0, 2, 80, circ=True)


TRACKS = dict(music_menu=music_menu, amb_room=amb_room)

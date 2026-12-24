"""CHUMBO: one music for each table.  python build.py music_quick_a music_quick_b ...

classic  Duelo          5/4 at 84, D minor, 18 bars                 damaged piano, bowed iron (a and t live in music.py)
quick    Pavio Curto    7/8 at 140, E phrygian, 40 bars             matchbox, muted cavaquinho, seven-string guitar
bluff    Olho no Olho   4/4 at 50, B minor, 12 bars                 musical saw, rubbed glass, two hearts
chaos    Lei da Casa    waltz at 115 in phrases of 11 beats, G minor, 12 phrases    a street organ falling apart
wager    Duvido         milonga in 4/4 at 94.5, A minor, 28 bars    bandoneon, double bass, knuckles that count
house    A Casa Joga    3/4 at 60, D minor, 24 bars, 12 breaths     two blown bottles, a lead pipe that growls, brass cups

Three parts per table on one grid and one harmony: a and b take turns, t lies over either of them. Everything is
circular and starts LEAD samples before the first downbeat, like the rest of the music; only the house starts right on
it, because its question counts beats from the beginning of the file.
The question of the menu (root, fifth, flat sixth, sharp fourth) is hidden once in each of them.
"""
import music as M
from music import *
from voices import *
from sfx import beat, creak, leather, scrape, swish


class Grid:
    """Bars of `steps` steps; a step is a whole number of samples, so nothing ever drifts."""

    def __init__(s, step, steps, bars):
        s.step, s.steps, s.bars, s.bar, s.N = step, steps, bars, step * steps, step * steps * bars

    def at(s, bar, st=0.0):
        return (bar - 1) * s.bar + st * s.step

    def sec(s, steps):
        return steps * s.step / SR


class Takes(dict):
    """Renders a few takes of each note and deals them out: a repeated note is never a copy, and the build stays fast."""

    def __init__(s, r, n=3):
        super().__init__()
        s.r, s.n = r, n

    def __call__(s, key, fn):
        if key not in s:
            s[key] = [fn() for _ in range(s.n)]
        return s[key][int(s.r.integers(s.n))]


def buses(N, n):
    return (np.zeros((2, N)) for _ in range(n))


def boxed(x, kind):
    """A bus played through the wooden body of its instrument."""
    return conv_circ(x, body(kind))


def soft(x, fc, order=4):
    return filt_circ(x, lambda f: 1 / np.sqrt(1 + (f / fc) ** order))


def thin(x, fc, order=4):
    return filt_circ(x, lambda f: 1 / np.sqrt(1 + (fc / f) ** order))


def bend(x, cents):
    """Circular resampling along a pitch curve in cents; its mean is taken out, so the loop still closes."""
    N = x.shape[-1]
    d = 2 ** (cents / 1200) - 1
    d = np.cumsum(d - d.mean())
    p = np.arange(N) + d - d.mean()
    i = np.floor(p).astype(np.int64)
    u = p - i
    out = np.empty_like(x)
    for c in range(x.shape[0]):
        a, b, e, f = (x[c].take(i + k, mode="wrap") for k in (-1, 0, 1, 2))
        out[c] = b + .5 * u * (e - a + u * (2 * a - 5 * b + 4 * e - f + u * (3 * (b - e) + f - a)))
    return out


def blend(parts, room, back=0.0, low=170):
    """parts = [(bus, loudness, share of the room in dB or None), ...]: everybody in the same back room, some closer."""
    y = send = 0.0
    for x, L, s in parts:
        if not x.any():
            continue
        x = lvl(x, L)
        y = y + x
        if s is not None:
            send = send + x * db(s)
    return y if np.ndim(send) == 0 else y + conv_circ(thin(send, low), room_ir(room), back)


def ease(x, target, ceil=-5.5, drive=1.2, ratio=1.3, lead=LEAD):
    """Like `master`, with a lighter hand: the holes between the notes stay holes."""
    x = compress(lvl(x - x.mean(-1, keepdims=True), -17), -17, ratio, 45, 300, circ=True)
    x = circ(lambda v: sat(v * 1.6, drive), x) / 1.6
    x = thin(x, 26, 6)
    for _ in range(4):                                                               # the limiter takes a little away each time; the rest is made up
        x = limit(lvl(x, target), ceil, 2.0, 140, circ=True)
    return np.roll(x, -lead, -1)


def pedal(r, G, harm, roots, partials=((1, 1.0), (2, .50), (3, .22), (4, .12)), over=.7):
    """A low held note that moves with the harmony, one breath into the next."""
    y, b, k = np.zeros((2, G.N)), 0, ns(over)
    while b < G.bars:
        e = b
        while e < G.bars and harm[e] == harm[b]:
            e += 1
        L = (e - b) * G.bar + k
        f = float(hz(roots[harm[b]]))
        w = np.minimum(1, np.minimum(np.arange(L), np.arange(L)[::-1]) / k)
        addc(y, drone(r, L, [(f * n, a) for n, a in partials]) * np.sin(np.pi / 2 * w), b * G.bar - k // 2)
        b = e
    return y


# ================================================================ classic, part b
def wire(r, midi, dur, vel=1.0):
    """A nail dragged along a wound bass string inside the piano."""
    N = ns(dur + 1.6)
    t = tt(N)
    f0 = float(hz(midi))
    e = curve(N, [(0, 0), (dur * .3, .55), (dur * .9, 1), (dur, 0), (dur + 1.6, 0)])
    p = pulses(r, N, np.interp(t, [0, dur * .6, dur], [70, 180, 420]), .16, .5) + .10 * r.standard_normal(N)
    n = np.arange(2, 40)
    f = n * f0 * np.sqrt(1 + 3e-4 * n * n)
    y = np.stack([modal(p * e, f * 2 ** (r.normal(0, 3, len(n)) / 1200), 2.4 / (1 + n * .09), n ** -.25 * r.uniform(.5, 1.2, len(n)), N) for _ in range(2)])
    return fade(y / np.abs(y).max() * vel, 2, 200)


def fingers(r, vel=1.0):
    """Four fingers drumming once on the table, little finger first: somebody is waiting."""
    y = np.zeros((2, ns(.55)))
    for k, (at_, v) in enumerate(((0, .42), (.064, .55), (.126, .66), (.194, 1.0))):
        tip = wood(r, ns(.16), size=.52 - .05 * k, vel=.8, hard=.42, ring=.7) + bp(r.standard_normal(ns(.16)), 1800, 5200) * exp_env(ns(.16), .0022) * .10
        add(y, pan(tip, .30 - .12 * k), .008 + at_ + r.uniform(-.006, .006), v * vel)
    return y


def classic_b(r):
    """The iron asks this time, long and low; the piano has a hand on its strings and only knocks. A bell somewhere counts."""
    N = N_TABLE
    pno, bas, iron, per, far, wir, tap = buses(N, 7)
    dens = [.75, .6, .7, .8, .75, .55, .45, .35, .3, .4, .5, .6, .8, .7, .6, .9, 1.0, .75]
    T = Takes(r, 2)
    hits = []
    for b in range(1, BARS + 1):
        root, d = ROOTS[b - 1], dens[b - 1]
        low = root + 12 if root < 30 else root
        fifth = 6 if root == 32 else 7
        for st, m, v in ((0, low, 1.0), (6, low, .50), (10, low + fifth - 12, .85), (16, low + 1, .55)):
            if v < .6 and d < .5:
                continue
            addc(pno, T((m, v), lambda: piano(r, m, .10, .55 + .4 * v, rot=9, release=.24, bright=.72)), at(b, st, r, .004), v)
            if v > .8:
                addc(pno, T((m + 12, v), lambda: piano(r, m + 12, .07, .5, rot=9, release=.18, bright=.7)), at(b, st, r, .005), .45)
                hits.append((at(b, st), v))
        addc(bas, sub(r, root, 5.2 * STEP / SR, .016, .40, harm=1.1, drop=1.0), at(b, 0), 1.0)
        if d > .5:
            addc(bas, sub(r, root, 2.4 * STEP / SR, .012, .24, harm=1.1), at(b, 13), .55)
        for st in (3, 13):
            if r.random() < d:
                addc(per, pan(T(("knife", st), lambda: plate_scrape(r, .8, 1.3 * STEP / SR, st == 3)), .5 if st == 3 else -.5), at(b, st, r, .006), .35 + .4 * d)
        if b in (2, 4, 6, 9, 11, 13, 15, 17, 18):
            addc(tap, fingers(r, .55 + .45 * d), at(b, 18.7, r, .006))
        if b in (8, 10):
            addc(tap, fingers(r, .5), at(b, 7.6, r, .006))
    for b in (1, 4, 7, 13, 16):                                                      # one bell, one pitch: D
        addc(far, pan(bell(r, 50, 7.0, .8, rough=1.8, hard=.35), -.35), at(b, 0, r, .01), 1.0 if b in (1, 13) else .7)
    q = [(1, 8, 62, 22, .8), (2, 13, 69, 16, .8), (3, 13, 70, 17, .95), (4, 13, 68, 30, .9),
         (7, 6, 65, 16, .7), (8, 6, 64, 16, .65), (9, 6, 62, 14, .6),
         (10, 6, 61, 15, .7), (11, 3, 67, 12, .65), (11, 16, 64, 12, .65), (12, 10, 70, 8, .8), (12, 18, 69, 7, .7),
         (13, 6, 74, 11, .8), (13, 17, 81, 8, .75), (14, 6, 82, 11, .95), (14, 17, 80, 14, 1.0), (15, 13, 81, 10, .8),
         (16, 6, 77, 13, .9), (17, 3, 74, 11, .8), (17, 15, 70, 10, .8), (18, 6, 73, 15, .7)]
    for b, st, m, L, v in q:
        d = L * STEP / SR
        w = -.28 if m < 72 else .22
        addc(iron, pan(bowed(r, m, d, min(.75, d * .35), min(1.5, d * .7), bright=.42, ratios=(1, 2.0, 2.756, 5.404), shimmer=.55), w), at(b, st) - .10 * SR, v)
        addc(iron, pan(bowed(r, m - 12, d, min(.9, d * .4), min(1.7, d * .7), bright=.5, shimmer=.65), w), at(b, st) - .10 * SR, v * .62)
    for b, st, v in ((5, 13, .40), (6, 3, .34), (6, 13, .28), (9, 13, .34), (10, 3, .28), (15, 6, .42), (16, 0, .36), (18, 13, .34), (18, 19, .26)):
        addc(pno, pan(piano(r, 86, .16, v, rot=16, release=.30, bright=.9), .45), at(b, st, r, .008), 1.3)
    for b, st, m in ((6, 6, 26), (12, 2, 33), (18, 4, 33)):
        addc(wir, pan(wire(r, m, 1.7), -.5 if b != 12 else .5), at(b, st))
    dr = drone(r, N, [(36.7, .5), (73.4, 1), (110.0, .45), (146.8, .40), (174.6, .10), (220.0, .16), (293.7, .10)])
    g = duck(N, hits, .26, .22)
    pno = circ(lambda v: sat(v, 1.5), soft(lvl(pno, -20), 3000) * 1.5) / 1.5
    far = thin(soft(far, 2600, 2), 90)
    y = blend([(pno, -23.0, -11), (bas, -23.5, None), (tape(lvl(iron, -25), r, 7, 0) * g, -24.5, -5), (per, -33, -6), (tap, -28.5, -9), (wir, -31, -2)], "hall")
    y += conv_circ(lvl(far, -27), room_ir("hall"), 0) * .85 + lvl(far, -27) * .12
    y += lvl(dr, -29.5) * g
    y += lvl(vinyl(r, N, 5, 30, 36), -46)
    return master(y, -18.5, -5.5, 1.2)


# ================================================================ quick: seven eighths and a fuse
Q = Grid(4725, 14, 40)                                                               # 2 + 2 + 3 eighths, sixteenths of 107 ms
Q_HARM = "Em Em Em Em Em Em Em Em F F F F Em Em Em Em Am Am Am Am F#o F#o B7 B7 Em Em Em Em C7 C7 C7 C7 F F F F B7 B7 B7 B7".split()
Q_ROOT = {"Em": 40, "F": 41, "Am": 45, "F#o": 42, "B7": 35, "C7": 36}
Q_FIFTH = {"F#o": 6}
Q_CAV = {"Em": (64, 67, 71), "F": (65, 69, 72), "Am": (64, 69, 72), "F#o": (66, 69, 72), "B7": (63, 69, 71), "C7": (64, 70, 72)}
Q_SW = np.array([0, 3, -7, -12, 0, 3, -7, -12, 0, 3, -7, -3, 0, -9]) * .001 * SR      # samba leans forward inside the beat
# what the seven-string says at the end of each phrase, towards the next root
Q_RUNS = {4: [(6, 47), (7, 46), (8, 47), (9, 46), (10, 45), (11, 43), (12, 42), (13, 41)], 8: [(6, 40), (7, 43), (8, 45), (9, 47), (10, 48), (11, 45), (12, 43), (13, 42)],
          12: [(6, 48), (7, 47), (8, 45), (9, 43), (10, 41), (11, 43), (12, 42), (13, 41)], 16: [(8, 47), (9, 45), (10, 43), (11, 42), (12, 43), (13, 44)],
          20: [(8, 45), (9, 47), (10, 48), (11, 47), (12, 45), (13, 43)], 22: [(8, 42), (9, 40), (10, 39), (11, 40), (12, 38), (13, 36)],
          24: [(8, 35), (9, 37), (10, 39), (11, 40), (12, 42), (13, 39)], 28: [(8, 40), (9, 43), (10, 42), (11, 40), (12, 38), (13, 37)],
          32: [(8, 36), (9, 38), (10, 40), (11, 41), (12, 43), (13, 40)], 36: [(8, 41), (9, 40), (10, 38), (11, 36), (12, 38), (13, 36)]}


def q_at(b, st, r=None, hum=.0025):
    k = int(st) % 14
    return Q.at(b, st) + Q_SW[k] + (r.normal(0, hum) * SR if r is not None else 0)


def tremble(T, r, bus, b, st, m, L, vel, kind="cavaco", mute=.20, fade_=.45):
    """A long note on a string that cannot hold one: the pick goes back and forth, twice for every sixteenth."""
    n = int(L * 2)
    for k in range(n):
        v = vel * (1 - (1 - fade_) * k / n) * (1.0 if k % 2 == 0 else .72)
        addc(bus, T(("tr", kind, m, k % 2), lambda: pluck(r, m, .075, .85 if k % 2 == 0 else .7, kind, mute, pos=.12)), Q.at(b, st + k / 2) + r.normal(0, .0018) * SR, v)


def rasgueado(r, notes, vel=1.0, mute=.10, kind="cavaco"):
    """Four nails thrown at the strings one after the other, the last one hardest."""
    y = np.zeros(ns(.62))
    for f_, (at_, v) in enumerate(((0, .45), (.024, .55), (.047, .70), (.074, 1.0))):
        order = notes if f_ != 2 else notes[::-1]
        for k, m in enumerate(order):
            add(y, pluck(r, m, .05 if f_ < 3 else .34, .9, kind, .5 if f_ < 3 else mute, pos=.10), .004 + at_ + k * .0042 + r.uniform(-.0015, .0015), v * .5)
    return y * vel


def slapped(r, vel=1.0):
    """The hand falls flat on the strings: no note, only frets and wood."""
    y = np.zeros(ns(.12))
    for k, m in enumerate((62, 67, 71, 74)):
        add(y, pluck(r, m, .035, .9, "cavaco", 1.0, pos=.09, release=.03), .001 + k * .0022, .6)
    add(y, wood(r, ns(.10), size=.42, vel=.55, hard=.55, ring=.6), .002)
    return y * vel


def q_say(T, r, tune, bus, kind, shift=0, vel=1.0, bite=True, soft_=None):
    """Plays a line written as 'midi step length|...'. Long notes tremble; strong ones drag the semitone below with them."""
    for b, s in tune:
        for w in s.split("|"):
            m, st, L = (int(v) for v in w.split())
            m += shift
            v = (.95 if st in (0, 4, 8) else .74) * vel
            if L >= 5:
                tremble(T, r, bus, b, st, m, L, v, kind)
                continue
            addc(bus, pluck(r, m, Q.sec(L * .92), min(v, 1), kind, .12 if L > 2 else .24, pos=soft_), q_at(b, st, r), v)
            if bite and st in (0, 8) and L >= 2:
                addc(bus, pluck(r, m - 1, .05, .8, kind, .5, release=.03), q_at(b, st, r) - .022 * SR, .60 * vel)


def quick_a(r):
    """Matches rattling in their box, a clock, and a tune that keeps biting the same note: low on the guitar, then up on the cavaquinho."""
    N = Q.N
    box, cav, lead, low, bas, tik, hand, fx, iron, ras = buses(N, 10)
    dens = [.38, .66, .55, .85, .92, 1.0, .58, .42, .88, 1.0]
    T = Takes(r, 4)
    shake = [1, .28, .36, .70, .90, .26, .40, .62, 1, .26, .42, .78, .30, .55]
    stop = {16: 8, 32: 6, 40: 5}                                                     # the fuse goes out for a moment, and at the end for good
    for b in range(1, Q.bars + 1):
        d, ch = dens[(b - 1) // 4], Q_HARM[b - 1]
        root, voice = Q_ROOT[ch], Q_CAV[ch]
        last = stop.get(b, 14)
        for st in range(last):
            v = shake[st]
            if v < .3 and r.random() > d + .2:
                continue
            big = v > .6
            addc(box, pan(T(("m", big), lambda: matchbox(r, 1, .070 if big else .045, .75 if big else .25)), .32), q_at(b, st, r), v * (.55 + .45 * d))
        for st, v in ((0, .8), (4, .6), (8, 1.0), (11, .55)):
            if st < last and (v > .7 or d > .55):
                addc(box, pan(T("lid", lambda: boxtap(r, 1, r.uniform(.92, .98))), .32), q_at(b, st, r), v * .75)
        for st, k, v in ((0, 0, 1.0), (3, 0, .58), (4, 1, .82), (6, 0, .55), (8, 2, 1.0), (10, 1, .58), (11, 0, .80), (13, 0, .50)):
            if st >= last or b < 3 or (d < .6 and v < .6):
                continue
            m = voice[k]
            addc(cav, T((m, v > .7), lambda: pluck(r, m, .13, .95 if v > .7 else .65, "cavaco", .80, pos=.07, bright=1.25)), q_at(b, st, r), v)
        fifth = root + Q_FIFTH.get(ch, 7)
        run = Q_RUNS.get(b) if b not in (16, 32) else None
        line = [(0, root, 3.2, 1.0)] + ([(8, fifth, 1.8, .72)] if not run else []) + ([(12, root + 12 if b % 2 else fifth, 1.4, .55)] if not run and d > .6 else [])
        line += [(st, m, .95, .62 + .05 * (st - 6)) for st, m in run or []]
        for st, m, L, v in line:
            if st < last:
                addc(bas, T((m, L, v > .7), lambda: pluck(r, m, Q.sec(L), .92 if v > .7 else .75, "seven", .10)), q_at(b, st, r), v)
        for st in range(0, 14 if b != 40 else 6, 2):                                 # seven to the bar: the tick becomes a tock at every barline
            k = ((b - 1) * 7 + st // 2) % 2
            addc(tik, pan(T(("tick", k), lambda: tick(r, 1, bool(k))), -.45), Q.at(b, st), (1.0 if st in (0, 4, 8) else .6) * (1.35 if st >= last else 1))
        addc(hand, T("palm", lambda: palm(r, .9, 1.1)), q_at(b, 0, r), .9)
        if d > .55 and last == 14:
            addc(hand, T("palm", None), q_at(b, 8, r), .5)
        if b in (1, 9, 17, 25, 33):
            addc(fx, big_drum(r, 2.4, 45, .9, .2), Q.at(b, 0), .9)
    first = [(1, "76 0 3|76 3 1|77 4 2|76 6 2|74 8 2|72 10 2|71 12 2"), (2, "72 0 3|72 3 1|74 4 2|72 6 2|71 8 5"),
             (3, "76 0 3|76 3 1|77 4 2|79 6 2|77 8 2|76 10 2|74 12 2"), (4, "76 0 5")]
    for b0, part in ((4, first), (12, first[:2] + [(3, "79 0 3|79 3 1|77 4 2|76 6 2|74 8 2|72 10 2|71 12 2"), (4, "71 0 3|72 3 1|71 4 2|70 6 2")])):
        q_say(T, r, [(b0 + b, s_) for b, s_ in part], low, "seven", -24)             # under the hand, two octaves down
        q_say(T, r, [(b0 + b, s_) for b, s_ in part], lead, "seven", -12, .35 if b0 == 4 else .70, False)
    q_say(T, r, [(17, "81 0 3|81 3 1|83 4 2|81 6 2|79 8 2|77 10 2|76 12 2"), (18, "77 0 3|77 3 1|79 4 2|77 6 2|76 8 5"),
                 (19, "74 0 3|74 3 1|76 4 2|74 6 2|72 8 2|71 10 2|69 12 2"), (20, "72 0 3|76 3 3|69 6 2"),
                 (21, "69 0 3|72 3 3|76 6 2|78 8 5"), (22, "76 0 2|72 2 2|69 4 2|72 6 2|66 8 5"), (23, "71 0 3|75 3 3|78 6 2|81 8 5"),
                 (24, "78 0 2|75 2 2|71 4 2|69 6 2|66 8 2|69 10 2|63 12 2"),
                 (25, "64 0 3|71 3 3|72 6 2|70 8 6"), (27, "64 0 3|71 3 3|72 6 2|70 8 3|71 11 3"),
                 (33, "77 0 3|77 3 1|79 4 2|77 6 2|81 8 2|79 10 2|77 12 2"), (34, "76 0 3|77 3 1|76 4 2|74 6 2|72 8 5"),
                 (35, "77 0 3|77 3 1|79 4 2|81 6 2|84 8 2|81 10 2|77 12 2"), (36, "81 0 3|79 3 1|77 4 2|76 6 2|74 8 5"),
                 (37, "75 0 3|75 3 1|76 4 2|75 6 2|78 8 2|75 10 2|71 12 2"), (38, "81 0 3|81 3 1|79 4 2|78 6 2|75 8 5"),
                 (39, "78 0 1|81 1 1|78 2 1|75 3 1|78 4 1|75 5 1|72 6 1|75 7 1|72 8 1|69 9 1|72 10 1|69 11 1|66 12 1|69 13 1"), (40, "71 0 2|71 4 1")], lead, "seven", -12)
    crush = {"F": (64, 65, 69, 72), "Em": (64, 65, 71, 76), "C7": (64, 70, 72, 73), "B7": (63, 66, 69, 72), "Am": (64, 69, 71, 76), "F#o": (66, 69, 72, 76)}
    for b, st, v in ((9, 0, 1.0), (10, 8, .8), (11, 0, .9), (11, 11, .7), (16, 7, 1.0), (21, 0, .7), (23, 0, .8), (29, 0, .9), (31, 0, .7), (32, 5, 1.0), (33, 0, .7), (35, 0, .8), (37, 0, .9), (40, 4, 1.0)):
        addc(ras, rasgueado(r, crush[Q_HARM[b - 1]], v), q_at(b, st) - .074 * SR, 1.0)
    for b in (9, 17, 25, 33):
        z = verb(T("lid", None), "hall", 0, None, tail=1.6)[:, : ns(1.3)]
        z = reverse_swell(z)
        addc(fx, z / np.abs(z).max(), Q.at(b, 0) - z.shape[-1], .35)
    for b, bars, notes in ((3, 6, (40, 52)), (9, 4, (41, 53, 60)), (13, 4, (40, 52, 59)), (17, 4, (45, 52, 57)), (21, 4, (42, 51, 57)), (25, 7, (40, 52, 58)), (33, 4, (41, 53, 57)), (37, 4, (35, 51, 54))):
        d = bars * Q.bar / SR                                                        # what waits under the hurry: iron on iron, very slow
        for m in notes:
            addc(iron, bowed(r, m, d * .85, d * .55, d * .35, bright=.40, shimmer=.65), Q.at(b, 0), 1.0 if m < 50 else .7)
    dr = drone(r, N, [(41.2, .5), (82.4, 1), (123.5, .40), (164.8, .45), (246.9, .20), (349.2, .07)])
    grit = lambda x, L, k: circ(lambda v: sat(v, k), lvl(x, -18) * 1.6) / 1.6 * db(L + 18)
    up = soft(boxed(lead, "violao"), 5200, 2)
    y = blend([(box, -28.0, -9), (soft(boxed(cav, "cavaco"), 4500, 2), -29.5, -9), (grit(up, -23, 1.9), -24.0, -8), (grit(boxed(low, "violao"), -22, 1.9), -22.5, -9), (boxed(bas, "violao"), -22.0, -14),
               (boxed(ras, "cavaco"), -27.0, -6), (tik, -33, -8), (hand, -25.0, -10), (fx, -30, -4), (iron, -21.5, -5)], "room", -1)
    y += conv_circ(thin(lvl(up, -30) + lvl(box, -36) + lvl(hand, -34) + lvl(ras, -31), 200), room_ir("dark"), 0)
    y += lvl(dr, -29)
    y += lvl(vinyl(r, N, 4, 20, 30), -48)
    return ease(tape(y, r, 5, 1.2), -18.5)


def quick_b(r):
    """The bass takes the word: long choro lines on the low strings, a hand slapping them dead in the gaps, one harmonic ringing like a clock."""
    N = Q.N
    box, slp, lead, ped, tik, hand, bel, iron, ras = buses(N, 9)
    dens = [.75, .85, .90, .30, .80, 1.0, .40, .60, .85, .95]
    T = Takes(r, 4)
    stop = {16: 8, 28: 7, 40: 5}
    for b in range(1, Q.bars + 1):
        d, ch = dens[(b - 1) // 4], Q_HARM[b - 1]
        last = stop.get(b, 14)
        for st, v in ((0, 1.0), (3, .55), (6, .75), (8, .95), (11, .70)):            # 3+3+2+3+3 against the 2+2+3 of the guitar
            if st < last:
                addc(box, pan(T(("lid", v > .7), lambda: boxtap(r, 1, r.uniform(.90, .96) * (1 if v > .7 else 1.12))), .30), q_at(b, st, r), v)
                if v > .7 and d > .5:
                    addc(box, pan(T("m", lambda: matchbox(r, 1, .06, .7)), .30), q_at(b, st, r), .55 * v)
        if d > .7 and last == 14:
            addc(box, pan(T("m", lambda: matchbox(r, 1, .06, .7)), .30), q_at(b, 13, r), .35)
        for st, v in ((4, .9), (10, .55), (12, .8)):
            if st < last and r.random() < d:
                addc(slp, T("slap", lambda: slapped(r)), q_at(b, st, r), v)
        for st in (0, 4, 8):
            if st < 14 if b != 40 else st < 6:
                addc(tik, pan(T(("tick", st == 8), lambda: tick(r, 1, st == 8)), -.45), Q.at(b, st), .9 if st < last else 1.3)
        addc(hand, T("palm", lambda: palm(r, .9, 1.15)), q_at(b, 0, r), .8)
        if b % 2 == 0 and last == 14:
            addc(hand, pan(T("kn", lambda: knuckle(r, .8, 1.1)), -.3), q_at(b, 11, r), .55)
        if b % 2 == 1:                                                               # harmonics of the open strings: they fit under every chord
            m = {"Em": 83, "F": 81, "Am": 88, "F#o": 81, "B7": 83, "C7": 88}[ch]
            addc(bel, pluck(r, m, 1.6, .7, "seven", 0, harmonic=4, release=.4), q_at(b, 4, r), 1.0)
            addc(bel, pluck(r, m - 7 if m != 81 else m - 5, 1.3, .6, "seven", 0, harmonic=3, release=.4), q_at(b, 11, r), .7)
    song = [(1, "40 0 4|47 4 2|52 6 2|53 8 3|52 11 3"), (2, "50 0 3|52 3 1|50 4 2|48 6 2|47 8 6"), (3, "40 0 4|47 4 2|52 6 2|55 8 3|53 11 3"),
            (4, "52 0 2|50 2 2|48 4 2|47 6 2|45 8 1|47 9 1|45 10 1|43 11 1|42 12 1|41 13 1"),
            (5, "40 0 4|52 4 4|51 8 3|52 11 3"), (6, "55 0 3|53 3 1|52 4 2|50 6 2|52 8 6"), (7, "48 0 2|47 2 2|45 4 2|43 6 2|45 8 2|43 10 2|42 12 2"),
            (8, "43 0 2|45 2 2|47 4 2|48 6 2|47 8 1|45 9 1|43 10 1|42 11 1|43 12 1|42 13 1"),
            (9, "41 0 4|48 4 2|53 6 2|57 8 3|55 11 3"), (10, "53 0 3|55 3 1|53 4 2|52 6 2|48 8 6"), (11, "41 0 4|45 4 2|48 6 2|53 8 2|52 10 2|50 12 2"),
            (12, "48 0 2|47 2 2|45 4 2|43 6 2|41 8 1|43 9 1|45 10 1|43 11 1|42 12 1|41 13 1"),
            (13, "40 0 6|40 8 3"), (14, "40 0 6|52 11 2"), (15, "40 0 6|40 8 3"), (16, "40 0 3|41 4 2|40 6 2"),
            (17, "45 0 4|52 4 2|57 6 2|60 8 3|59 11 3"), (18, "57 0 3|59 3 1|57 4 2|55 6 2|53 8 6"), (19, "45 0 4|48 4 2|52 6 2|57 8 2|55 10 2|53 12 2"),
            (20, "52 0 2|50 2 2|48 4 2|47 6 2|45 8 2|43 10 2|45 12 2"),
            (21, "42 0 4|45 4 2|48 6 2|52 8 6"), (22, "54 0 2|52 2 2|48 4 2|45 6 2|42 8 2|40 10 2|37 12 2"), (23, "35 0 4|42 4 2|45 6 2|51 8 6"),
            (24, "54 0 2|51 2 2|47 4 2|45 6 2|42 8 1|45 9 1|42 10 1|39 11 1|37 12 1|39 13 1"),
            (25, "40 0 6|47 6 2|48 8 6"), (26, "46 0 12"), (27, "40 0 6|47 6 2|48 8 3|46 11 3"), (28, "47 0 4|46 6 1"),
            (29, "36 0 4|43 4 2|48 6 2|52 8 3|50 11 3"), (30, "48 0 3|50 3 1|48 4 2|46 6 2|43 8 6"), (31, "36 0 4|40 4 2|43 6 2|48 8 2|46 10 2|45 12 2"),
            (32, "43 0 2|41 2 2|40 4 2|38 6 2|36 8 1|38 9 1|40 10 1|41 11 1|43 12 1|40 13 1"),
            (33, "41 0 4|48 4 2|53 6 2|57 8 3|55 11 3"), (34, "53 0 3|52 3 1|53 4 2|55 6 2|57 8 6"), (35, "60 0 2|57 2 2|53 4 2|52 6 2|53 8 2|48 10 2|45 12 2"),
            (36, "41 0 2|43 2 2|45 4 2|48 6 2|47 8 1|45 9 1|43 10 1|41 11 1|40 12 1|38 13 1"),
            (37, "35 0 4|42 4 2|47 6 2|51 8 3|48 11 3"), (38, "47 0 3|48 3 1|47 4 2|45 6 2|42 8 6"),
            (39, "35 0 1|39 1 1|42 2 1|45 3 1|47 4 1|45 5 1|42 6 1|45 7 1|47 8 1|51 9 1|54 10 1|57 11 1|59 12 1|57 13 1"), (40, "59 0 2|47 4 1")]
    for b, s in song:
        for w in s.split("|"):
            m, st, L = (int(v) for v in w.split())
            v = (1.0 if st in (0, 8) else .82 if L > 1 else .70)
            if L >= 6 and m > 45:                                                    # the long ones tremble here too, on two strings
                tremble(T, r, lead, b, st, m, L, v * .85, "seven", .12, .35)
                addc(lead, pluck(r, m, Q.sec(L * .8), v, "seven", .04, slide=1.0), q_at(b, st, r), v * .8)
                continue
            addc(lead, pluck(r, m, Q.sec(L * .94), v, "seven", .04 if L > 2 else .12, slide=1.0 if L >= 6 and st else 0, bright=1.15), q_at(b, st, r), v)
    crush = {"F": (64, 65, 69, 72), "Em": (64, 65, 71, 76), "C7": (64, 70, 72, 73), "B7": (63, 66, 69, 72), "Am": (64, 69, 71, 76), "F#o": (66, 69, 72, 76)}
    for b, st, v in ((4, 0, .6), (8, 0, .7), (12, 0, .6), (13, 8, .8), (14, 8, .9), (15, 8, 1.0), (16, 7, 1.0), (24, 0, .7), (28, 6, 1.0), (32, 0, .7), (36, 0, .8), (38, 8, .9), (40, 4, 1.0)):
        addc(ras, rasgueado(r, crush[Q_HARM[b - 1]], v), q_at(b, st) - .074 * SR)
    for b in range(1, Q.bars + 1):                                                   # low string left alone under the high phrases
        if b not in (13, 14, 15, 16, 26, 39, 40) and Q_ROOT[Q_HARM[b - 1]] > 38:
            m = Q_ROOT[Q_HARM[b - 1]] - 12
            addc(ped, T(("sub", m), lambda: sub(r, m, Q.sec(5), .012, .25, harm=1.0)), Q.at(b, 0), .8)
    for b, bars, notes in ((5, 4, (52, 59)), (9, 4, (53, 57)), (13, 4, (40, 53, 59)), (21, 4, (51, 60)), (25, 4, (40, 52, 58)), (29, 4, (48, 58)), (37, 4, (51, 54, 60))):
        d = bars * Q.bar / SR
        for m in notes:
            addc(iron, bowed(r, m, d * .85, d * .55, d * .35, bright=.45, shimmer=.65), Q.at(b, 0), 1.0 if m < 50 else .7)
    dr = drone(r, N, [(41.2, .5), (82.4, 1), (123.5, .40), (164.8, .30), (246.9, .12)])
    grit = lambda x, L, k: circ(lambda v: sat(v, k), lvl(x, -18) * 1.6) / 1.6 * db(L + 18)
    line = grit(boxed(lead, "violao"), -20.5, 2.0)
    y = blend([(box, -26, -8), (boxed(slp, "cavaco"), -30, -9), (line, -20.5, -11), (ped, -27, None), (tik, -33.5, -8), (hand, -27, -11),
               (boxed(bel, "violao"), -31, -3), (iron, -23.5, -5), (boxed(ras, "cavaco"), -27.5, -6)], "room", -1)
    y += conv_circ(thin(lvl(line, -31) + lvl(box, -36) + lvl(bel, -34) + lvl(ras, -32), 220), room_ir("dark"), 0)
    y += lvl(dr, -29.5)
    y += lvl(vinyl(r, N, 4, 20, 30), -48)
    return ease(tape(y, r, 5, 1.2), -18.5)


def shiver(T, r, bus, G, b, st, steps, notes, lo, hi, kind="seven", rate=(11.5, 14.5), mute=.20):
    """Free tremolo: the wrist goes as fast as it can, not as fast as the clock says, and faster as it gets louder."""
    t0, end, k = G.at(b, st), G.at(b, st) + steps * G.step, 0
    t = t0
    while t < end:
        u, down = (t - t0) / (end - t0), k % 2 == 0
        v = (lo + (hi - lo) * u ** 1.7) * (1 if down else .68) * r.uniform(.84, 1.10)
        for j, m in enumerate(notes if down else notes[::-1]):
            addc(bus, T(("sh", kind, m, down), lambda: pluck(r, m, .10, .85 if down else .65, kind, mute, pos=.13)), t + j * .0038 * SR * r.uniform(.6, 1.5), v)
        t += SR / (rate[0] + (rate[1] - rate[0]) * u) * r.uniform(.92, 1.08)
        k += 1


#           what the thumb does with one low string: (step, semitones over the root, length, weight)
Q_RIFF = {"-": [(0, 0, 7, 1.0)],
          "A": [(0, 0, 2.6, 1.0), (4, 0, 1.6, .78), (8, 0, 2.4, .95), (11, 1, 2.4, .70)],
          "B": [(0, 0, 1.4, 1.0), (3, 0, .8, .52), (4, 0, 2.4, .85), (8, 0, 1.2, .95), (10, 0, .8, .50), (11, 1, 2.2, .78)],
          "C": [(0, 0, .9, 1.0), (1, 0, .8, .42), (3, 0, .8, .60), (4, 6, 1.2, .85), (6, 0, .8, .50), (8, 0, .9, 1.0), (9, 0, .8, .42), (11, 1, 1.4, .85), (13, -1, .8, .60)],
          "D": [(0, 0, 1.6, 1.0), (4, 1, 1.5, .85), (6, 0, 1.2, .60), (8, 0, .9, .95), (9, 0, .8, .45), (10, 0, .8, .55), (11, 6, .9, .85), (13, 1, .8, .65)]}


def quick_t(r):
    """No clock any more, only nerves: fingers drumming on the wood, a thumb worrying one low string, and a wrist that trembles until it has to stop."""
    N = Q.N
    hand, fin, gal, trem, tam, box, iron, low, fx = buses(N, 9)
    T = Takes(r, 4)
    plan = "-AABADCC" + "ABDCABC-" + "-ABDABCC" + "ABDCBDC-" + "BDCDCDC-"
    hits = []
    for b in range(1, Q.bars + 1):
        cell, arc = plan[b - 1], ((b - 1) % 8) / 7
        root = Q_ROOT[Q_HARM[b - 1]]
        heat = .66 + .08 * ((b - 1) // 8) / 4 + .26 * arc
        last = 6 if b == Q.bars else 14
        for st, up, L, v in Q_RIFF[cell]:
            if st < last:
                m = root + up
                addc(gal, T((m, L, v > .7), lambda: pluck(r, m, Q.sec(L), .98 if v > .7 else .72, "seven", .16 if L > 1 else .34, bright=1.1)), q_at(b, st, r, .004), v * heat)
                if v > .9:
                    addc(gal, T((m - 1, "x"), lambda: pluck(r, m - 1, .05, .8, "seven", .5, release=.03)), q_at(b, st, r) - .024 * SR, .5 * heat)
                    addc(low, T(("sub", root), lambda: sub(r, root - 12 if root > 38 else root, Q.sec(2.2), .010, .12, harm=1.3)), Q.at(b, st), .9 * v)
                    hits.append((Q.at(b, st), v))
        #  the other person's hand: palm, heel, knuckles, never the same bar twice
        for st, k, v in ((0, "palm", 1.0), (4, "heel", .55), (6, "kn", .40), (8, "palm", .85), (11, "kn", .62), (12, "heel", .34)):
            if st >= last or (cell == "-" and st) or (v < .6 and r.random() > .35 + .65 * arc):
                continue
            fn = dict(palm=lambda: palm(r, 1.0, 1.0), heel=lambda: palm(r, .8, 1.3), kn=lambda: knuckle(r, .9, 1.0))[k]
            addc(hand, pan(T(k, fn), dict(palm=0, heel=.22, kn=-.25)[k]), q_at(b, st, r, .005), v * heat)
        if b % 2 == 0 or arc > .7:                                                   # four fingers into the next barline
            addc(fin, T("f", lambda: fingers(r)), Q.at(b, 12.1) + r.normal(0, .004) * SR, .6 + .4 * arc)
        if cell in "BCD":
            for st, v in (((0, .9), (3, .7), (4, .35), (7, .75), (8, .4), (10, .9), (13, .6)) if b % 2 else ((1, .7), (4, .9), (6, .4), (8, .95), (9, .35), (11, .8))):
                addc(tam, pan(T(("t", v > .5), lambda: tamborim(r, 1 if v > .5 else .5, r.uniform(.60, .64), 0 if v > .5 else 1)), .5), q_at(b, st, r, .004), v * heat)
        if cell in "CD":
            for st in (2, 3, 6, 7, 11, 12, 13):
                addc(box, pan(T("m", lambda: matchbox(r, 1, .055, .6)), -.45), q_at(b, st, r, .004), (.55 + .45 * (st in (3, 7, 13))) * heat)
        if b % 8 == 0:                                                               # the stick runs away
            t = Q.at(b, 2 if cell == "-" else 9)
            gap, k = .150 * SR, 0
            while t < Q.at(b, 13.6 if b != Q.bars else 6):
                addc(tam, pan(T(("t", True), lambda: tamborim(r, 1, .62, 0)), .5), t + r.normal(0, .002) * SR, .35 + .05 * k)
                t, gap, k = t + gap, max(gap * .90, .052 * SR), k + 1
        if b % 8 == 1:
            addc(fx, big_drum(r, 2.2, 45, 1.0, .25), Q.at(b, 0), 1.0)
    #      bar, step, steps, strings, loudness from, to: fifth against flat sixth wherever the harmony allows
    for b, st, L, notes, lo, hi, kind in (
            (3, 0, 26, (47, 48), .25, .75, "seven"), (5, 4, 49, (59, 60), .25, 1.0, "seven"), (7, 0, 25, (71, 72), .15, .80, "cavaco"),
            (9, 4, 24, (53, 60), .30, .80, "seven"), (12, 0, 55, (59, 60), .20, 1.0, "seven"), (14, 0, 34, (64, 65), .15, .85, "cavaco"),
            (18, 0, 27, (52, 60), .25, .80, "seven"), (20, 6, 49, (54, 60), .25, 1.0, "seven"), (22, 6, 21, (66, 72), .20, .85, "cavaco"),
            (25, 8, 34, (47, 48), .30, .90, "seven"), (28, 8, 60, (58, 60), .20, 1.0, "seven"), (30, 8, 32, (64, 70), .15, .90, "cavaco"),
            (33, 4, 48, (53, 60), .25, .90, "seven"), (36, 8, 60, (59, 60), .35, 1.1, "seven"), (37, 0, 60, (71, 72), .15, 1.0, "cavaco")):
        shiver(T, r, trem, Q, b, st, L, notes, lo, hi, kind)
    for b, bars, notes in ((1, 8, (64, 65)), (9, 8, (65, 71)), (17, 8, (60, 66)), (25, 8, (64, 70)), (33, 7.4, (65, 71, 72))):
        d = bars * Q.bar / SR
        for k, m in enumerate(notes):
            addc(iron, pan(bowed(r, m, d, d * .9, .25, bright=.55, shimmer=.75), (-.4, .4, 0)[k]), Q.at(b, 0), 1.0)
    g = duck(N, hits, .28, .10)
    y = blend([(hand, -21.5, -11), (fin, -27.5, -9), (boxed(gal, "violao"), -20.5, -13), (boxed(trem, "violao"), -24.0, -6), (tam, -29, -8), (box, -32, -8),
               (iron * g, -22.0, -5), (low, -26.5, None), (fx, -29, -6)], "room", -1)
    y += conv_circ(thin(lvl(tam, -35) + lvl(trem, -31) + lvl(hand, -34), 200), room_ir("dark"), 0)
    return ease(tape(y, r, 5, 1.2), -16.5, -5.5, 1.35)


# ================================================================ bluff: two people, one lie
B = Grid(13230, 16, 12)                                                              # a step is a quarter of a beat, 0.3 s


def heart(r, vel=1.0, pitch=1.0):
    y = np.zeros(ns(.80))
    add(y, beat(r, 1.0, pitch), 0)
    add(y, beat(r, .62, 1.18 * pitch, .30), .285)
    return y * vel


def b_bed(r, N, amount):
    """Two low notes that breathe, and the air of the room above speech."""
    dr = drone(r, N, [(61.74, 1.0), (92.50, .42), (123.47, .16)], rate=.06)
    t = np.arange(N) / N
    return dr * (amount + (1 - amount) * (.5 - .5 * np.cos(2 * np.pi * 3 * t + .8)))


def bluff_a(r):
    """One heart, one saw. It asks, slides towards the answer and never lands on it. Two glasses know."""
    N = B.N
    hrt, sng, gls, far = buses(N, 4)
    T = Takes(r, 4)
    level = [.55, .75, .85, .80, .90, .45, 0, .75, 1.0, .85, .60, .35]
    for b in range(1, B.bars + 1):
        for k in range(4):
            if level[b - 1] and not (b in (6, 12) and k > 1):
                addc(hrt, T("h", lambda: heart(r)), B.at(b, 4 * k) + r.normal(0, .012) * SR, level[b - 1] * (1 if k % 2 == 0 else .86))
    s = B.sec(4)                                                                     # one beat
    for b, st, notes, p in (
            (2, 2, [(.05, 71, .1, .75), (1.5 * s, 78, .42, .9), (3.0 * s, 79, .30, 1.0), (4.6 * s, 77, .75, .85), (7.0 * s, 77.25, .8, .5)], -.12),
            (5, 2, [(.05, 74, .1, .75), (1.6 * s, 73, .35, .85), (3.2 * s, 70, .60, .9), (5.0 * s, 70.6, 1.2, .5)], -.05),
            (8, 0, [(.05, 78, .1, .8), (1.5 * s, 83, .55, .95), (3.9 * s, 84, .35, 1.0), (6.0 * s, 82, .80, .85), (8.0 * s, 82.7, .9, .9), (10.4 * s, 82.4, .8, .45)], -.10),
            (11, 1, [(.05, 66, .1, .75), (1.4 * s, 67, .35, .85), (3.0 * s, 65, .70, .8), (4.8 * s, 64.6, .9, .4)], .0)):
        addc(sng, pan(saw(r, notes, ring=1.5), p), B.at(b, st))
    for b, st, m, L, v in ((4, 4, 83, 6, .7), (4, 6, 79, 5, .6), (7, 0, 79, 7, .75), (7, 3, 78, 5, .65), (10, 14, 86, 5, .55), (12, 5, 78, 6, .6), (12, 7, 85, 4, .45)):
        addc(gls, pan(rub(r, m, B.sec(L), v, attack=.6, release=1.0, turn=1.45 + .02 * (m - 78)), .35 if m % 2 else -.35), B.at(b, st))
    for b, st, f0, v, p in ((1, 6, 155.6, .5, .7), (7, 12, 116.5, .6, -.7), (12, 10, 138.6, .4, .6)):
        addc(far, pan(pipe(r, f0, 2.6, v, ring=1.7, hard=.4), p), B.at(b, st))
    for b, v in ((1, .8), (8, 1.0)):
        addc(far, big_drum(r, 2.6, 44, v, .10), B.at(b, 0), .8)
    y = blend([(hrt, -21.0, -15), (sng, -25.0, -9), (gls, -30.0, -7), (far, -33, -4)], "dark", 0, 200)
    y += lvl(b_bed(r, N, .25), -26)
    y += lvl(vinyl(r, N, 5, 14, 28), -47)
    return master(y, -18.5, -5.5, 1.15)


def bluff_b(r):
    """Two saws, two hearts. The left one says a thing; the right one repeats it with one note made sweeter, and that is the lie."""
    N = B.N
    hrt, one, two, gls, far = buses(N, 5)
    T = Takes(r, 4)
    L_, R_ = lambda: heart(r), lambda: heart(r, .9, 1.17)
    for b, who, v in ((1, "L", .8), (2, "R", .7), (3, "L", .5), (4, "L", .8), (5, "R", .75), (6, "R", .45), (7, "LR", .9), (8, "LR", 1.0), (9, "LR", .6), (10, "L", .8), (11, "R", .8)):
        for w in who:
            n = 4 if w == "L" or who != "LR" else 5                                  # together they do not agree: four against five
            for k in range(n):
                addc(hrt, pan(T(w, L_ if w == "L" else R_), -.30 if w == "L" else .30), B.at(b, 16 * k / n) + r.normal(0, .010) * SR, v * (.9 if k % 2 else 1))
    s = B.sec(4)
    # minor in the left hand, major in the right one: 74 becomes 75, 79 becomes 80, 81 becomes 82
    says = [(1, 2, (71, 74, 78, 76), 0), (4, 2, (79, 78, 74, 73), 0), (7, 0, (83, 81, 78, 79), 0), (10, 2, (74, 73, 71, 70), 0)]
    lies = [(2, 2, (71, 75, 78, 76), 0), (5, 2, (80, 78, 74, 73), 0), (8, 0, (83, 82, 78, 80), 0), (11, 2, (75, 73, 71, 70.7), 0)]
    for bus, who, p in ((one, says, -.42), (two, lies, .42)):
        for b, st, (a, c, d, e), _ in who:
            line = [(.05, a, .1, .75), (.95 * s, c, .28, .90), (1.95 * s, d, .28, .95), (2.9 * s, e, .40, .80), (4.1 * s, e - (.0 if bus is one else .15), .5, .35)]
            addc(bus, pan(saw(r, line, vib=.9 if bus is one else 1.25, ring=1.2), p), B.at(b, st) + (0 if bus is one else .012 * SR))
    for b, st, m, L, v in ((3, 9, 66, 5, .7), (6, 8, 67, 6, .7), (6, 10, 71, 4, .5), (9, 8, 66, 6, .75), (9, 10, 70, 5, .6), (12, 7, 71, 7, .7), (12, 8, 71.22, 6, .7)):
        addc(gls, pan(rub(r, m, B.sec(L), v, attack=.7, release=1.1, turn=1.2), .45 if st % 2 else -.45), B.at(b, st))      # at the end two glasses try to be the same note
    for b, st, f0, v, p in ((3, 10, 123.5, .5, -.7), (6, 11, 92.5, .6, .7), (12, 12, 116.5, .4, -.6)):
        addc(far, pan(pipe(r, f0, 2.6, v, ring=1.7, hard=.4), p), B.at(b, st))
    addc(far, big_drum(r, 2.6, 44, 1.0, .10), B.at(7, 0), .8)
    y = blend([(hrt, -21.0, -15), (one, -26.0, -9), (two, -26.5, -8), (gls, -29.5, -7), (far, -33, -4)], "dark", 0, 200)
    y += lvl(b_bed(r, N, .25), -26)
    y += lvl(vinyl(r, N, 5, 14, 28), -47)
    return master(y, -18.5, -5.5, 1.15)


def bluff_t(r):
    """The two hearts run into each other, two rims a semitone apart beat faster and faster, and somebody starts to saw."""
    N = B.N
    hrt, rim, cut, low, hi = buses(N, 5)
    T = Takes(r, 4)
    hits = []
    for b in range(1, B.bars + 1):
        arc = ((b - 1) % 6) / 5
        for k in range(8):
            left = k % 2 == 0
            v = (.80 + .20 * arc) if left else (.45 + .50 * arc)
            late = 0 if left else -.10 * arc * B.step * 2                            # the second heart gains on the first
            addc(hrt, pan(T(left, (lambda: heart(r, 1, 1.0)) if left else (lambda: heart(r, .95, 1.17))), -.28 if left else .28), B.at(b, 2 * k) + late + r.normal(0, .006) * SR, v)
            if left:
                hits.append((B.at(b, 2 * k), v))
        if b % 2 == 1:
            addc(low, big_drum(r, 2.4, 43, .9, .15), B.at(b, 0), .9)
        addc(low, T(("s", b % 6 == 5), lambda: sub(r, 35 if b % 6 != 5 else 36, B.sec(3), .02, .5, harm=1.1)), B.at(b, 0), .8)
        addc(low, T("s8", lambda: sub(r, 35, B.sec(2), .02, .4, harm=1.1)), B.at(b, 8), .6)
    for b0, (m1, m2) in ((1, (78, 79)), (7, (82, 83))):                              # pairs of rims: fifth and sixth, leading note and root
        d = 6 * B.bar / SR
        K = ns(d)
        t = tt(K)
        rate = 1.2 * (11 / 1.2) ** (t / d) ** 1.0
        e = curve(K, [(0, 0), (d * .25, .45), (d * .93, 1), (d, 0)])
        for m, p in ((m1, -.4), (m2, .4)):
            ph = 2 * np.pi * np.cumsum(float(hz(m)) * 2 ** (wander(r, K, 1.4, 2.0) / 1200)) / SR
            half = np.pi * np.cumsum(rate) / SR
            z = (np.sin(ph + half) + np.sin(ph - half + .6)) * .5 + .04 * np.sin(2.32 * ph)
            z = z * (1 + .10 * lp(r.standard_normal(K), 25, 2) * 18)
            addc(rim, pan(z * e, p), B.at(b0, 0), 1.0 if m == m1 else .75)
    for b, st, dur, v, p in ((2, 8, 1.25, .5, -.6), (4, 8, 1.15, .65, .6), (5, 8, 1.05, .7, -.6), (6, 4, .95, .8, .6), (6, 9, .95, .9, -.6),
                             (8, 8, 1.2, .6, .6), (10, 4, 1.05, .75, -.6), (10, 9, 1.0, .8, .6), (11, 4, .95, .8, -.6), (11, 9, .95, .9, .6), (12, 3, .85, 1.0, -.6), (12, 7, .8, 1.0, .6), (12, 11, .75, 1.0, -.6)):
        k = ns(dur)                                                                  # teeth going through hard wood, one slow stroke at a time
        e = curve(k, [(0, 0), (dur * .2, .7), (dur * .8, 1), (dur, 0)])
        teeth = pulses(r, k, np.interp(tt(k), [0, dur * .4, dur], [38, 74, 52]), .10, .4)
        z = modal(teeth * e, [148, 236, 391, 720, 3300, 4700], [.05, .045, .035, .02, .012, .010], [1.0, .9, .55, .22, .30, .22], k)
        z = z / np.abs(z).max() + bp(r.standard_normal(k), 3600, 8000) * e * .05 * (.4 + lp(teeth, 60) * 14)
        addc(cut, pan(z, p), B.at(b, st), v)
    for b, m, L in ((4, 95, 11.0), (10, 98, 11.0)):                                  # far above the voices
        z = bowed(r, m, L, L * .85, 1.0, bright=.4, ratios=(1, 2.0), shimmer=.6)
        addc(hi, pan(z, .3), B.at(b, 0))
    g = duck(N, hits, .30, .18)
    y = blend([(hrt, -19.0, -14), (rim * g, -26.0, -5), (cut, -26.0, -6), (low, -23.0, -20), (hi * g, -33.0, -2)], "dark", 0, 190)
    y += lvl(b_bed(r, N, .8), -28)
    return master(y, -16.5, -5.5, 1.4)


# ================================================================ chaos: a street organ and its own law
C = Grid(23000, 11, 12)                                                              # a step is a beat; a phrase has eleven, however they fall
C_GROUP = [(3, 3, 3, 2), (3, 3, 3, 2), (3, 3, 3, 2), (3, 2, 3, 3), (3, 3, 3, 2), (3, 3, 3, 2),
           (4, 3, 2, 2), (3, 3, 3, 2), (3, 3, 3, 2), (3, 2, 3, 3), (3, 3, 3, 2), (4, 4, 3)]
C_HARM = ["Gm Gm Gm D7", "D7 D7 D7 Gm", "Gm G7 Cm Cm", "Cm Gm D7 Gm", "Eb Eb Bb Bb", "F#o F#o Gm Gm",
          "Cm Ab Ab D7", "D7 D7 D7 D7", "Gm Gm Gm D7", "D7 Gm D7 Gm", "Ab Ab Gm Gm", "Ao D7 D7"]
#              bass, its other foot, the three pipes of the chord
C_CHORD = {"Gm": (43, 38, (58, 62, 67)), "G7": (43, 47, (59, 62, 65)), "D7": (38, 45, (57, 60, 66)), "Cm": (36, 43, (60, 63, 67)), "Eb": (39, 46, (58, 63, 67)),
           "Bb": (46, 41, (58, 62, 65)), "F#o": (42, 45, (57, 60, 63)), "Ab": (44, 39, (60, 63, 68)), "Ao": (45, 39, (57, 60, 63))}


def c_time(p, beat_):
    """Where a beat falls: whoever turns the crank pushes and tires, but every phrase takes as long as the next. Phrase 8 nearly stops."""
    u = beat_ / C.steps
    w = .055 * (1 + .5 * np.sin(p * 2.1)) * np.sin(2 * np.pi * u) + .03 * np.sin(4 * np.pi * u + p) - .03 * np.sin(p)
    if p == 8:
        w = .42 * np.sin(np.pi * np.clip(u, 0, 1)) ** 2 * np.sin(2 * np.pi * (u - .02))
    return C.at(p, beat_ + (w if 0 < u < 1 else 0))


def c_wind():
    """Pressure in the bellows, in cents, the same for the three parts: it sags where the crank slows down."""
    t = np.arange(C.N) / C.bar                                                       # in phrases
    c = 7 * np.sin(2 * np.pi * 2 * t + .4) + 4 * np.sin(2 * np.pi * 5 * t + 1.9) + 6 * np.sin(2 * np.pi * t / 4 + 2) + 5 * np.sin(2 * np.pi * t / 6)
    u = (t - 7.62) / .17
    return c - 62 * np.exp(-u * u)


C_TUNE = {}


def c_pipe(T, r, m, L, vel, rank, chiff=.5):
    """Pipes are out of tune one by one, and always by the same amount."""
    if (rank, m) not in C_TUNE:
        k = rng(f"pipe {rank} {m}")
        C_TUNE[rank, m] = float(np.clip(k.normal(0, 8), -17, 17)) + (-7 if rank == "flauta" else 3)
    L = round(L * 8) / 8
    return T((rank, m, L, round(vel, 1)), lambda: opipe(r, m, L * C.step / SR, round(vel, 1), rank, C_TUNE[rank, m], chiff))


def c_groups():
    """(phrase, first beat, beats, chord, is it the first of the phrase) for every little bar."""
    for p, (g, h) in enumerate(zip(C_GROUP, C_HARM), 1):
        b = 0
        for n, ch in zip(g, h.split()):
            yield p, b, n, ch, b == 0
            b += n


def c_machine(r, N, load=1.0):
    """What the organ makes besides music: a crank that needs oil, a lung, a pulley."""
    y = np.zeros((2, N))
    for k in range(2 * C.bars):                                                      # two turns a phrase: it does not care about the waltz
        d = 5.5 * C.step / SR
        rates = [14, 34, 21, 9] if k % 2 else [11, 27, 38, 16]
        for u, v, L in ((.18, 1.0, .85), (.66, .6, .55)):
            z = creak(r, L, rates, np.array([262, 418, 655, 1010, 1490]) * (1 if u < .5 else 1.13), [.10, .085, .065, .05, .035], [.9, 1, .75, .4, .2], .16)
            addc(y, pan(z / np.abs(z).max(), -.35), (k * 5.5 + u * 5.5) * C.step, .55 * v * load)
        addc(y, pan(bellows(r, d * .96, 1.0), .25), (k * 5.5 + .8) * C.step, 1.3)
    return y


def c_drum(r, vel=1.0):
    """The box itself, struck by its own pulley."""
    N = ns(.45)
    y = hit(r, [58, 96, 141, 205, 288, 402, 590], [.24, .20, .16, .12, .09, .07, .05], [1, .95, .8, .6, .4, .28, .16], N, contact=3.6, noise=.4, noise_ms=5, jit=.02)
    return fade(sat(y * vel, 2.0, bias=.1), .5, 25)


def chaos_a(r):
    """The tune on thin pipes over an oom-pah that loses its footing. One pipe is dead: every time, only wind comes out."""
    N = C.N
    tune, oom, pah, val, thud = buses(N, 5)
    T = Takes(r, 2)
    for p, b, n, ch, first in c_groups():
        lo, other, trio = C_CHORD[ch]
        k = 0 if first or b % 2 == 0 else 1
        addc(oom, c_pipe(T, r, (lo, other)[k] + 12, .86, .9, "bourdon"), c_time(p, b))
        addc(oom, c_pipe(T, r, (lo, other)[k], .86, .8, "bourdon"), c_time(p, b) + .010 * SR)
        addc(thud, T("d", lambda: c_drum(r)), c_time(p, b), .9 if first else .5)
        for j in range(1, n):
            if (p, b + j) in ((1, 5), (2, 8), (3, 2), (4, 4), (5, 8), (6, 5), (7, 3), (9, 7), (9, 2), (10, 4), (11, 8), (12, 3)):    # a valve that sticks
                continue
            for i, m in enumerate(trio):                                             # an octave above the tune, thin and short
                addc(pah, c_pipe(T, r, m + 12, .36, .5 if j == 1 else .4, "flauta", .8), c_time(p, b + j) + i * 90)
            addc(val, pan(T("v", lambda: pallet(r, .8)), .2), c_time(p, b + j), .6)
    G, A, Bb, Cc, Cs, D_, Eb, F, Fs, G5, Ab5, A5 = 55, 57, 58, 60, 61, 62, 63, 65, 66, 67, 68, 69
    song = [(1, [(G, 0, 2), (D_, 2, 1), (Eb, 3, 3), (Cs, 6, 3), (D_, 9, 2)]), (2, [(D_, 0, 2), (Cc, 2, 1), (Bb, 3, 2), (A, 5, 1), (54, 6, 3), (A, 9, 2)]),
            (3, [(G, 0, 2), (D_, 2, 1), (F, 3, 3), (Eb, 6, 2), (D_, 8, 1), (Cc, 9, 2)]), (4, [(Eb, 0, 2), (D_, 2, 1), (D_, 3, 1), (Bb, 4, 1), (A, 5, 2), (54, 7, 1), (G, 8, 3)]),
            (5, [(G5, 0, 2), (G5, 2, 1), (G5, 3, 1), (F, 4, 1), (Eb, 5, 1), (F, 6, 2), (D_, 8, 1), (Bb, 9, 2)]), (6, [(Cc, 0, 2), (Eb, 2, 1), (A, 3, 2), (Cc, 5, 1), (Bb, 6, 3), (G, 9, 2)]),
            (7, [(Cc, 0, 3), (Eb, 3, 1), (Ab5, 4, 2), (G5, 6, 1), (F, 7, 2), (Fs, 9, 2)]), (8, [(A5, 0, 3), (Fs, 3, 2), (Eb, 5, 1), (D_, 6, 2), (Cc, 8, 1), (A, 9, 2)]),
            (9, [(G, 0, 2), (D_, 2, 1), (Eb, 3, 3), (Cs, 6, 3), (D_, 9, 2)]), (10, [(D_, 0, 1), (Eb, 1, 1), (Cc, 2, 1), (Bb, 3, 1), (G, 4, 1), (A, 5, 2), (54, 7, 1), (Bb, 8, 3)]),
            (11, [(Cc, 0, 2), (Eb, 2, 1), (Ab5, 3, 3), (G5, 6, 2), (D_, 8, 1), (Bb, 9, 2)]), (12, [(Cc, 0, 3), (A, 3, 1), (54, 4, 2), (A, 6, 1), (50, 7, 1), (G, 8, 1)])]
    for p, notes in song:
        for m, b, L in notes:
            at_ = c_time(p, b)
            addc(val, pan(T("v", None), -.1), at_ - .006 * SR, .5)
            if m == Eb:                                                              # the dead one
                addc(tune, T(("dead", L), lambda: deadpipe(r, m, (L * .92) * C.step / SR)), at_, 1.1)
                addc(tune, c_pipe(T, r, m + 12, L * .92, .4, "flauta"), at_ + .009 * SR, .55)
                continue
            addc(tune, c_pipe(T, r, m, L * .92, .8, "viola"), at_)
            addc(tune, c_pipe(T, r, m + 12, L * .92, .4, "flauta"), at_ + .009 * SR, .8)
            if L == 3 and p in (3, 6, 8, 11):                                        # a mechanical shake
                for q in range(6):
                    addc(tune, c_pipe(T, r, m + (12 if q % 2 else 13), .25, .4, "flauta"), at_ + (1 + q / 3) * C.step, .5)
    dr = drone(r, N, [(49.0, .5), (98.0, 1), (146.8, .35), (196.0, .22)])
    c = c_wind()
    org = lvl(boxed(tune, "realejo"), -21.5) + lvl(boxed(oom, "realejo"), -24.5) + lvl(boxed(pah, "realejo"), -31)
    org = bend(soft(org, 4200), c)
    y = blend([(org, -21.5, -7), (val, -32, -8), (thud, -25.5, -12), (c_machine(r, N), -27.0, -8)], "dark", -2, 200)
    y += lvl(dr, -29.5)
    y += lvl(vinyl(r, N, 5, 24, 26), -46)
    return ease(y, -18.5)


def chaos_b(r):
    """Somebody put the roll in upside down: the reeds growl the tune from the bottom, going the other way, and the little pipes keep time on top."""
    N = C.N
    tune, top, val, thud, oct_ = buses(N, 5)
    T = Takes(r, 2)
    for p, b, n, ch, first in c_groups():
        lo, other, trio = C_CHORD[ch]
        for j in range(n):
            if j == 0:
                addc(thud, T("d", lambda: c_drum(r)), c_time(p, b), .8 if first else .45)
                addc(top, c_pipe(T, r, trio[2] + 12, .35, .5, "flauta", .8), c_time(p, b))
                continue
            if (p + b + j) % 5 == 0:
                continue
            for i, m in enumerate(trio[:2]):
                addc(top, c_pipe(T, r, m + 24 if m < 60 else m + 12, .28, .4, "flauta", .9), c_time(p, b + j) + i * 90)
            addc(val, pan(T("v", lambda: pallet(r, .8)), .3), c_time(p, b + j), .7)
    song = [(1, [(55, 0, 2), (50, 2, 1), (48, 3, 3), (49, 6, 3), (50, 9, 2)]), (2, [(42, 0, 2), (45, 2, 1), (48, 3, 2), (50, 5, 1), (54, 6, 3), (55, 9, 2)]),
            (3, [(43, 0, 2), (46, 2, 1), (47, 3, 3), (48, 6, 2), (51, 8, 1), (55, 9, 2)]), (4, [(51, 0, 2), (48, 2, 1), (46, 3, 2), (45, 5, 2), (42, 7, 1), (43, 8, 3)]),
            (5, [(39, 0, 2), (43, 2, 1), (46, 3, 2), (51, 5, 1), (50, 6, 2), (46, 8, 1), (41, 9, 2)]), (6, [(42, 0, 2), (45, 2, 1), (48, 3, 2), (51, 5, 1), (50, 6, 3), (43, 9, 2)]),
            (7, [(48, 0, 3), (51, 3, 1), (56, 4, 2), (55, 6, 1), (51, 7, 2), (50, 9, 2)]), (8, [(38, 0, 3), (42, 3, 2), (45, 5, 1), (48, 6, 2), (51, 8, 1), (50, 9, 2)]),
            (9, [(55, 0, 1), (55, 1, 1), (50, 2, 1), (48, 3, 3), (49, 6, 3), (50, 9, 2)]), (10, [(54, 0, 2), (50, 2, 1), (46, 3, 2), (45, 5, 1), (48, 6, 1), (42, 7, 1), (43, 8, 3)]),
            (11, [(44, 0, 2), (48, 2, 1), (51, 3, 3), (50, 6, 2), (46, 8, 1), (43, 9, 2)]), (12, [(45, 0, 3), (48, 3, 1), (50, 4, 3), (42, 7, 1), (38, 8, 2)])]
    for p, notes in song:
        for m, b, L in notes:
            at_ = c_time(p, b)
            addc(val, pan(T("v", lambda: pallet(r, .8)), -.2), at_ - .006 * SR, .7)
            addc(tune, c_pipe(T, r, m, L * .90, .9, "palheta"), at_)
            addc(oct_, c_pipe(T, r, m, L * .88, .8, "bourdon"), at_ + .010 * SR)
    # somewhere above, one pipe answers a beat too late with the end of what was said
    for p, notes in ((2, [(74, 6.5, 1), (78, 7.5, 1), (79, 8.5, 2.2)]), (4, [(69, 8.5, 1), (66, 9.5, .7), (67, 10.2, .7)]), (6, [(82, 6.5, 1), (81, 7.5, 1), (79, 8.5, 2)]),
                     (8, [(75, 6.5, 1), (74, 7.6, 1), (72, 8.8, 2)]), (10, [(74, 8.5, .8), (70, 9.3, .7), (67, 10, .9)]), (12, [(78, 8.5, 1), (81, 9.5, 1)])):
        for m, b, L in notes:
            addc(top, c_pipe(T, r, m, L * .9, .6, "viola", .8), c_time(p, min(b, 10.9)), 1.2)
    dr = drone(r, N, [(49.0, .5), (98.0, 1), (146.8, .35), (196.0, .22)])
    c = c_wind()
    org = lvl(boxed(tune, "realejo"), -21.5) + lvl(boxed(oct_, "realejo"), -24.5) + lvl(boxed(top, "realejo"), -27)
    org = bend(soft(org, 4600), c - 4)
    y = blend([(org, -21.5, -7), (val, -31, -8), (thud, -25.5, -12), (c_machine(r, N, 1.2), -26.5, -8)], "dark", -2, 200)
    y += lvl(dr, -29.5)
    y += lvl(vinyl(r, N, 5, 24, 26), -46)
    return ease(y, -18.5)


def chaos_t(r):
    """The machine no longer needs anybody: its valves drum, the reeds stutter, and pipes stick open one after another until something hits the box."""
    N = C.N
    ost, stick, val, drm, sir, low = buses(N, 6)
    T = Takes(r, 3)
    hits = []
    for p, b, n, ch, first in c_groups():
        lo, other, trio = C_CHORD[ch]
        arc = ((p - 1) % 3) / 2
        for j in range(n):
            here = c_time(p, b + j)
            nxt = c_time(p, b + j + 1) - here
            addc(drm, T("d", lambda: c_drum(r)), here, (1.0 if j == 0 else .42) * (.8 + .2 * arc))
            if j == 0:
                hits.append((here, 1.0))
                addc(low, T(("s", lo), lambda: sub(r, lo if lo > 33 else lo + 12, .42, .008, .16, harm=1.2)), here, 1.0)
            if first and j == 0:
                addc(drm, big_drum(r, 2.0, 46, .9, .3), here, .8)
            # valves: eighths, then sixteenths
            for q in range(2 if arc < .5 else 4):
                f_ = q / (2 if arc < .5 else 4)
                addc(val, pan(T("v", lambda: pallet(r, 1)) if q else T("l", lambda: boxtap(r, 1, .8)), .4 if q % 2 else -.4), here + f_ * nxt, (1.0 if q == 0 else .6) * (.7 + .3 * arc))
            # the reeds stutter on the chord: root, root, fifth or flat neighbour
            for q in range(3):
                m = lo + 12 + (0 if q < 2 else (7 if j != n - 1 else 1))
                addc(ost, c_pipe(T, r, m, .27, .9 if q == 0 and j == 0 else .7, "palheta", .8), here + q / 3 * nxt, (1.0 if q == 0 else .7) * (.75 + .25 * arc))
    # stuck pipes pile up over three phrases, then a blow frees them
    for p0, notes in ((1, (74, 79, 81, 86)), (4, (74, 78, 82, 87)), (7, (75, 80, 82, 86)), (10, (74, 79, 85, 87))):
        end = C.at(p0 + 3, 0)
        for k, m in enumerate(notes):
            a = c_time(p0 + k // 2, 1 + 5 * (k % 2)) if k < 3 else c_time(p0 + 2, 1)
            d = (end - a) / SR
            z = opipe(r, m, d, .8, "viola" if k % 2 == 0 else "flauta", [-12, 9, 14, -16][k], .9, release=.03)
            trem = 1 - .35 * (.5 + .5 * np.sin(2 * np.pi * np.cumsum(np.interp(tt(len(z)), [0, d], [4.5, 9.5])) / SR + k))
            addc(stick, pan(z * trem * np.interp(tt(len(z)), [0, d], [.45, 1.0]), (-.6, .5, -.2, .7)[k]), a, .8)
        addc(drm, palm(r, 1.2, 1.25), end, 1.6)
        L = 3 * C.bar / SR
        n_ = r.standard_normal(ns(L))
        up = sweep_bp(n_, [0, L * .8, L], [260, 900, 1500], .5) * np.linspace(.15, 1, ns(L)) ** 2
        addc(sir, fade(up / up.std() * .2, 100, 30), C.at(p0, 0))
    c = c_wind()
    g = duck(N, hits, .32, .12)
    org = bend(soft(lvl(boxed(ost, "realejo"), -21.5) + lvl(boxed(stick, "realejo") * g, -25), 5000), c)
    y = blend([(org, -19.5, -9), (val, -26, -9), (drm, -21.5, -13), (low, -24, None), (sir, -33, -3), (c_machine(r, N, 1.6), -27.5, -8)], "dark", -2, 190)
    return master(y, -16.5, -5.5, 1.4)


# ================================================================ wager: a milonga that counts
W = Grid(7000, 16, 28)
W_HARM = "Am Am Am E7 Am Am Dm Dm E7 E7 Am Am Dm Dm Am Am F F Bb E7 Am G F E7 Dm Am E7 E7".split()
#             low A string register, other foot, guitar shape from bass to top, reed chord
W_CH = {"Am": (33, 40, (45, 52, 57, 60, 64), (52, 57, 60)), "E7": (40, 35, (40, 52, 56, 62, 64), (50, 56, 59)), "Dm": (38, 33, (50, 57, 62, 65, 69), (53, 57, 62)),
        "F": (41, 36, (41, 53, 57, 60, 65), (53, 57, 60)), "Bb": (34, 41, (46, 53, 58, 62, 65), (53, 58, 62)), "G": (43, 38, (43, 50, 55, 59, 67), (50, 55, 59))}
W_PED = {"Am": 33, "E7": 40, "Dm": 38, "F": 41, "Bb": 34, "G": 43}


def w_count(G, bus, T, r, vel=1.0):
    """Every fourth bar the music stops for a bid: one knock in the first phrase, seven in the last."""
    for k in range(1, 8):
        for i in range(k):
            addc(bus, pan(T("knock", lambda: knuckle(r, 1, 1.15)), -.12), G.at(4 * k, 2 * i) + r.normal(0, .004) * SR, (.75 + .25 * (i == k - 1)) * vel)


def w_bass(T, r, bus, walk=()):
    """Milonga on two strings: root, fifth, octave, fifth, three and three and two. It only walks in the phrases it is told to."""
    for b in range(1, W.bars + 1):
        lo, foot, _, _ = W_CH[W_HARM[b - 1]]
        nxt = W_CH[W_HARM[b % W.bars]][0]
        up = lo + 12 if lo < 40 else lo
        if b % 4 == 0:                                                               # the bid
            notes = [(0, lo, 5, 1.0)]
        elif (b - 1) // 4 not in walk or b % 4 == 1:
            notes = [(0, lo, 5.8, 1.0), (6, foot, 5.5, .72), (12, up, 3.8, .80)]
        else:
            step_ = nxt - 1 if nxt >= lo else nxt + 1
            notes = [(0, lo, 2.8, 1.0), (3, foot, .9, .5), (4, up, 1.8, .75), (6, foot, 1.7, .6), (8, lo, 2.8, .9), (11, foot, .9, .5), (12, up, 1.8, .75), (14, step_, 1.7, .65)]
        for st, m, L, v in notes:
            addc(bus, T((m, L, v > .7), lambda: pluck(r, m, W.sec(L), .95 if v > .7 else .75, "baixo", release=.09)), W.at(b, st) + r.normal(0, .004) * SR, v)


def wager_a(r):
    """A bandoneon that brags: low, slow to let go of a note, leaning on every other one. Then it waits while knuckles count."""
    N = W.N
    bas, ban, left, knk, brm = buses(N, 5)
    T = Takes(r, 3)
    w_bass(T, r, bas, (3, 4, 5))
    w_count(W, knk, T, r)
    song = [(1, "57 0 3|64 3 3|65 6 4|64 10 2|63 12 4"), (2, "64 0 9"), (3, "72 0 3|71 3 3|69 6 4|68 10 2|69 12 4"), (4, "64 0 2"),
            (5, "57 0 3|64 3 3|67 6 4|65 10 2|64 12 4"), (6, "62 0 3|60 3 3|57 6 9"), (7, "65 0 3|69 3 3|74 6 6|72 12 2|70 14 2"), (8, "69 0 2"),
            (9, "71 0 3|74 3 3|77 6 4|76 10 2|74 12 4"), (10, "68 0 3|71 3 3|76 6 9"), (11, "72 0 3|71 3 3|69 6 2|64 8 7"), (12, "57 0 2"),
            (13, "74 0 14"), (14, "72 0 3|70 3 3|69 6 4|65 10 2|62 12 4"), (15, "64 0 13"), (16, "57 0 2"),
            (17, "72 0 3|77 3 3|76 6 4|77 10 2|81 12 4"), (18, "79 0 3|77 3 3|76 6 2|72 8 7"), (19, "74 0 3|77 3 3|82 6 6|81 12 2|77 14 2"), (20, "76 0 2"),
            (21, "76 0 3|72 3 3|69 6 2|72 8 3|69 11 3|64 14 2"), (22, "74 0 3|71 3 3|67 6 2|71 8 3|67 11 3|62 14 2"), (23, "72 0 3|69 3 3|65 6 2|69 8 3|65 11 3|60 14 2"), (24, "68 0 2"),
            (25, "65 0 3|69 3 3|74 6 4|72 10 2|69 12 4"), (26, "72 0 3|71 3 3|69 6 9"), (27, "68 0 3|71 3 3|74 6 4|76 10 2|77 12 3"), (28, "76 0 2")]
    under = {17: -4, 18: -4, 19: -5, 21: -9, 22: -9, 23: -9, 25: -3, 26: -8}         # the left hand follows in thirds and sixths, inside the key
    key = {0, 2, 4, 5, 7, 9, 11}
    for b, s in song:
        for w in s.split("|"):
            m, st, L = (int(v) for v in w.split())
            long_ = L >= 6
            d = W.sec(L * (.99 if L > 2 else .92))
            v = .92 if st in (0, 6) else .74
            how = dict(swell=.60 if long_ else .30, shake=.09 if long_ else 0, attack=.050 if st in (0, 6) else .028, release=.07, click=.6)
            addc(ban, reed(r, m - 12, d, v, octave=.50, bright=.62, **how), W.at(b, st) + r.normal(0, .008) * SR, 1.0)
            if st == 0 and b % 4 in (1, 3):                                          # pulled up into place
                addc(ban, drag(r, m - 12, W.sec(1.9), .8), W.at(b, 0) - W.sec(1.9) * SR, .55)
            if b in under and L >= 2:
                k = m + under[b]
                while k % 12 not in key and not (b == 19 and k % 12 == 10):
                    k -= 1
                addc(ban, reed(r, k, d, v * .85, octave=.40, bright=.55, **how), W.at(b, st) + r.normal(0, .008) * SR, .50)
    for b in range(1, W.bars + 1):                                                   # the other hand: the chord held behind the back, let go for the count
        if b % 4 == 0 or b in (13, 15):
            continue
        for m in W_CH[W_HARM[b - 1]][3][:2]:
            addc(left, reed(r, m, W.sec(13.5), .55, attack=.30, swell=.75, release=.12, octave=.12, bright=.38, click=.3), W.at(b, 2), .8)
    for b, m1, m2 in ((13, 53, 57), (15, 52, 57)):
        for m in (m1, m2):
            addc(left, reed(r, m, W.sec(27), .6, attack=.25, swell=.6, octave=.2, shake=.08), W.at(b, 1), .7)
    for b in range(1, W.bars + 1):                                                   # a shoe on the floorboards
        if b % 4:
            addc(brm, T("palm", lambda: palm(r, .8, 1.25)), W.at(b, 0) + r.normal(0, .004) * SR, .8)
            addc(brm, T("palm", None), W.at(b, 8) + r.normal(0, .004) * SR, .4)
    dr = pedal(r, W, W_HARM, W_PED)
    reeds = soft(boxed(ban, "bandoneon"), 4300)
    y = blend([(boxed(bas, "baixo"), -22.0, -16), (reeds, -22.0, -8), (soft(boxed(left, "bandoneon"), 3000), -28.0, -7), (knk, -25.0, -9), (brm, -27.0, -12)], "dark", -2, 190)
    y += lvl(dr, -29.5)
    y += lvl(vinyl(r, N, 5, 26, 38), -46)
    return ease(y, -18.5)


def wager_b(r):
    """A guitar picks it up, three and three and two without a rest, the bass climbs up to sing, and the bandoneon only sighs."""
    N = W.N
    gui, bas, sigh, knk, brm = buses(N, 5)
    T = Takes(r, 3)
    w_count(W, knk, T, r)
    order = (0, 1, 2, 0, 2, 3, 1, 4)                                                 # eight sixteenths over the shape of the chord
    alt = (0, 2, 3, 1, 3, 4, 2, 3)
    for b in range(1, W.bars + 1):
        _, _, shape, _ = W_CH[W_HARM[b - 1]]
        for st in range(16):
            if b % 4 == 0 and st > 0:
                break
            k = (order if (b + st // 8) % 2 else alt)[st % 8]
            m = shape[k]
            a = st % 8 in (0, 3, 6)
            if not a and b in (13, 14, 15, 25) and st % 2:                           # it thins out in the middle
                continue
            v = .95 if a else .55
            L = 5 if k < 2 else 3
            addc(gui, pan(T((m, a, L), lambda: pluck(r, m, W.sec(L), .85 if a else .6, "nylon")), -.25), W.at(b, st) + r.normal(0, .003) * SR, v)
    song = [(1, "45 0 3|52 3 3|53 6 6|52 12 2|51 14 2"), (2, "52 0 6|45 8 4|33 12 3"), (3, "57 0 3|55 3 3|53 6 4|52 10 2|50 12 4"), (4, "40 0 2"),
            (5, "45 0 3|52 3 3|55 6 6|53 12 4"), (6, "52 0 6|45 8 6"), (7, "38 0 3|45 3 3|50 6 4|53 10 2|52 12 4"), (8, "50 0 2"),
            (9, "40 0 3|47 3 3|50 6 4|53 10 2|52 12 4"), (10, "50 0 3|47 3 3|44 6 2|40 8 6"), (11, "45 0 3|48 3 3|52 6 6|57 12 4"), (12, "57 0 2"),
            (13, "38 0 12|50 14 2"), (14, "53 0 6|52 6 2|50 8 6"), (15, "33 0 12|45 14 2"), (16, "45 0 2"),
            (17, "41 0 3|48 3 3|53 6 4|57 10 2|55 12 4"), (18, "53 0 3|52 3 3|48 6 2|45 8 6"), (19, "34 0 3|46 3 3|53 6 4|50 10 2|46 12 4"), (20, "40 0 2"),
            (21, "57 0 6|52 6 2|45 8 6"), (22, "55 0 6|50 6 2|43 8 6"), (23, "53 0 6|48 6 2|41 8 6"), (24, "40 0 2"),
            (25, "38 0 3|50 3 3|53 6 4|52 10 2|50 12 4"), (26, "45 0 3|52 3 3|57 6 9"), (27, "40 0 3|44 3 3|47 6 2|50 8 3|52 11 3|53 14 2"), (28, "52 0 2")]
    for b, s in song:
        for w in s.split("|"):
            m, st, L = (int(v) for v in w.split())
            v = 1.0 if st == 0 or L >= 6 else .8
            addc(bas, pluck(r, m, W.sec(L * .93), v, "baixo", slide=1.5 if L >= 6 and st else 0, release=.10, bright=1.25), W.at(b, st) + r.normal(0, .005) * SR, v)
    #        what the bandoneon says: a note that leans on its neighbour, and lets go
    for b, st, m1, m2, L in ((2, 4, 65, 64, 9), (3, 8, 72, 71, 7), (6, 4, 69, 67, 9), (7, 8, 74, 72, 7), (10, 6, 77, 76, 9), (11, 8, 72, 71, 7), (13, 4, 70, 69, 22), (15, 2, 65, 64, 26),
                             (18, 4, 77, 76, 11), (19, 8, 74, 72, 7), (21, 6, 76, 74, 9), (22, 6, 74, 72, 9), (23, 6, 72, 70, 9), (26, 4, 65, 64, 10), (27, 6, 63, 64, 9)):
        lean = W.sec(min(6, L * .4))
        addc(sigh, reed(r, m1, lean, .75, attack=.16, swell=.7, release=.07, bright=.45), W.at(b, st))
        addc(sigh, reed(r, m2, W.sec(L) - lean, .60, attack=.05, swell=-.75, release=.25, bright=.40, shake=.10, click=0), W.at(b, st) + lean * SR)
        addc(sigh, reed(r, m2 - 12, W.sec(L), .45, attack=.35, swell=.3, release=.30, bright=.30, octave=.25, click=0), W.at(b, st), .7)
    for b in range(1, W.bars + 1):
        if b % 4 and b not in (13, 14, 15):
            addc(brm, pan(T("box", lambda: wood(r, ns(.22), size=.95, vel=.8, hard=.25, ring=1.1)), -.25), W.at(b, 4) + r.normal(0, .004) * SR, .55)   # thumb on the soundboard
            addc(brm, pan(T("box", None), -.25), W.at(b, 12) + r.normal(0, .004) * SR, .8)
    dr = pedal(r, W, W_HARM, W_PED)
    y = blend([(boxed(gui, "violao"), -23.5, -10), (boxed(bas, "baixo"), -21.5, -13), (soft(boxed(sigh, "bandoneon"), 4600), -25.5, -5), (knk, -25.5, -10), (brm, -29.5, -10)], "dark", -2, 190)
    y += lvl(dr, -30)
    y += lvl(vinyl(r, N, 5, 26, 38), -46)
    return ease(y, -18.5)


def drag(r, m_to, dur, vel=1.0, kind="reed"):
    """Arrastre: the whole band leans on the note before the beat and drags it up into it."""
    N = ns(dur)
    t = tt(N)
    m = m_to - 5 + 5 * (t / dur) ** 1.6
    ph = np.cumsum(hz(m)) / SR
    e = (t / dur) ** 2.2
    dk, br = reed_tables(int(m_to), "low")
    y = (read(dk, ph) * (1 - e) + read(br, ph) * e) * e
    y += .5 * read(dk, ph * 2.004) * e
    y += bp(r.standard_normal(N), 200, 1800) * e * .10
    return fade(y * vel * .6, 4, 14)


#        what climbs over the boots, half a step at a time, until it is somebody's turn: (bar, step, midi, steps)
W_CLIMB = [(1, 0, 64, 15), (2, 0, 65, 15), (3, 0, 66, 15), (4, 0, 68, 11), (5, 0, 69, 15), (6, 0, 70, 15), (7, 0, 72, 15), (8, 0, 73, 6), (8, 6, 74, 6),
           (9, 0, 71, 15), (10, 0, 72, 15), (11, 0, 75, 15), (12, 0, 76, 11), (13, 0, 69, 15), (14, 0, 70, 15), (15, 0, 71, 15), (16, 0, 72, 11),
           (17, 0, 72, 15), (18, 0, 73, 15), (19, 0, 74, 15), (20, 0, 75, 5), (20, 5, 76, 8), (21, 0, 76, 15), (22, 0, 77, 15), (23, 0, 78, 15), (24, 0, 80, 12),
           (25, 0, 77, 15), (26, 0, 78, 15), (27, 0, 79, 15), (28, 0, 80, 14)]


def wager_t(r):
    """Yumba: the whole orchestra stamps on one and three and only grunts on two and four, dragging every stamp up from below. One reed climbs."""
    N = W.N
    chan, bas, foot, cri, knk, line, dra = buses(N, 7)
    T = Takes(r, 3)
    hits = []
    for b in range(1, W.bars + 1):
        lo, other, _, trio = W_CH[W_HARM[b - 1]]
        low = lo + 12 if lo < 40 else lo
        sec, k = divmod(b - 1, 4)
        heat = .74 + .03 * sec + .06 * k
        for st, v in ((0, 1.0),) if k == 3 else ((0, 1.0), (8, .90)):
            late = r.normal(0, .004) * SR
            for m in (low, low + 7 if (low + 7) % 12 in {x % 12 for x in trio} else trio[0]) + trio[1:]:
                addc(chan, T(("c", m), lambda: reed(r, m, W.sec(3.4), .98, attack=.014, swell=-.9, octave=.30, bright=.66, click=.6)), W.at(b, st) + late, v * heat)
            addc(bas, T(("b", lo), lambda: pluck(r, lo, W.sec(3.2), 1.0, "baixo", .06)), W.at(b, st) + late, v * heat)
            addc(foot, T("palm", lambda: palm(r, 1.15, 1.05)), W.at(b, st) + late, v * heat)
            d = W.sec(2.7 if st else 3.3)                                            # arrastre
            addc(dra, drag(r, low, d, v), W.at(b, st) + late - d * SR, heat)
            addc(dra, drag(r, low - 12, d, v * .8), W.at(b, st) + late - d * SR, heat)
            hits.append((W.at(b, st), v))
        for st in (4, 12) if k < 3 else ():                                          # the grunt
            addc(bas, T(("g", lo), lambda: pluck(r, lo, W.sec(1.1), .75, "baixo", .40)), W.at(b, st) + r.normal(0, .005) * SR, .62 * heat)
            addc(foot, T("heel", lambda: palm(r, .8, 1.35)), W.at(b, st) + r.normal(0, .005) * SR, .50 * heat)
        if 0 < k < 3:
            for st, up, v in ((5, True, .8), (6, False, 1.0), (13, True, .8), (14, False, 1.0)) if k == 2 else ((13, True, .7), (14, False, .9)):
                addc(cri, pan(T(("x", up), lambda: chicharra(r, .10, 1, up)), .45), W.at(b, st) + r.normal(0, .004) * SR, v * heat)
        if k == 3:                                                                   # the bid: only the count, and everybody's pulse
            for i in range(sec + 1):
                addc(knk, pan(T("k", lambda: knuckle(r, 1.1, 1.05)), -.12), W.at(b, 2 * i) + r.normal(0, .004) * SR, .8 + .3 * (i == sec))
            for st in (4, 8, 12):
                addc(foot, T("heel", None), W.at(b, st) + r.normal(0, .006) * SR, .45 * heat)
        if b % 8 == 1:
            addc(foot, big_drum(r, 2.2, 47, 1.0, .25), W.at(b, 0), .9)
    for b, st, m, L in W_CLIMB:
        sec, k = divmod(b - 1, 4)
        v = .52 + .05 * sec + .10 * k
        addc(line, reed(r, m, W.sec(L), min(v, 1), attack=.10 if st == 0 else .04, swell=.75, release=.10, octave=.22, bright=.60, shake=.12, click=.5), W.at(b, st), v)
        if sec >= 3:                                                                 # somebody else leans on it from below
            addc(line, pan(reed(r, m - 1, W.sec(L), min(v, 1), attack=.30, swell=.9, release=.10, octave=0, bright=.5, shake=.10, click=0), .35), W.at(b, st), v * (.30 + .10 * (sec - 3)))
        if sec in (1, 3, 5, 6):
            addc(line, pan(reed(r, m - 12, W.sec(L), min(v, 1), attack=.14, swell=.8, release=.10, octave=0, bright=.5, click=0), -.35), W.at(b, st), v * .55)
    g = duck(N, hits, .25, .16)
    y = blend([(soft(boxed(chan, "bandoneon"), 4200), -21.0, -10), (boxed(bas, "baixo"), -21.5, -15), (foot, -22.5, -12), (cri, -31, -8), (knk, -28, -9),
               (soft(boxed(line, "bandoneon"), 4200) * g, -23.5, -7), (soft(boxed(dra, "bandoneon"), 3600), -26, -9)], "dark", -2, 180)
    return ease(y, -16.5, -5.5, 1.35)


# ================================================================ house: the two of them against the table
H = Grid(11025, 12, 24)                                                              # one beat is one second; two bars are a breath: six of them
H_HARM = "Dm Gm D7 G#o Dm Bb Gm6 A7 Dm D7 G#o A7".split()                            # one chord a breath; the bass asks the question upside down: D G F# G#
H_ROOT = {"Dm": 38, "Gm": 31, "D7": 30, "G#o": 32, "Bb": 34, "Gm6": 31, "A7": 33}


def h_at(breath_, beat_):
    """Sample of a beat (1 .. 6) of a breath (1 .. 12)."""
    return int(round(((breath_ - 1) * 6 + beat_ - 1) * SR))


class Pair:
    """The two people. Each has a bottle: the left one is the lower half of every phrase, the right one the upper half."""

    def __init__(s, r, bus):
        s.r, s.bus = r, bus

    def __call__(s, who, br, bt, m, beats, vel=.8, **k):
        y = bottle(s.r, m, beats, vel, **k)
        addc(s.bus, pan(y, -.46 if who == "L" else .46), h_at(br, bt) - ns(.055) + s.r.normal(0, .010) * SR)


def lungs(r, N, parts, seed_lag=0.0):
    """Somebody breathes: in through the nose, bright and thin; out through the mouth, lower and longer. parts = [(start s, in s, out s, vel)]"""
    y = np.zeros(N)
    for t0, a, b, v in parts:
        n = ns(a + b + .3)
        t = tt(n)
        e_in = curve(n, [(0, 0), (a * .55, .8), (a * .85, 1), (a, .05), (a + .08, 0), (a + b + .3, 0)])
        e_out = curve(n, [(0, 0), (a + .06, 0), (a + .06 + b * .18, 1), (a + b * .6, .45), (a + b, 0), (a + b + .3, 0)])
        g = r.standard_normal(n)
        g = g * np.clip(1 + wander(r, n, 17, .22), .2, 2)
        nose = sweep_bp(g, [0, a * .5, a], [900, 1500, 2100], 1.1)
        mouth = sweep_bp(g, [a, a + b * .3, a + b], [980, 700, 420], 1.5)
        z = nose / (nose.std() + 1e-9) * e_in * .75 + mouth / (mouth.std() + 1e-9) * e_out
        addc(y[None], z[None] * v, int((t0 + seed_lag) * SR))
    return y


def h_pulse(r, T, bus, br, level, cups=None):
    """The table has a pulse as well, one blow a second, from below. The first of every three makes the cups shiver."""
    for k in range(6):
        v = level * (1.0 if k % 3 == 0 else .72)
        addc(bus, T("under", lambda: under(r, .8, .7, .22)), h_at(br, k + 1), v)
        if cups is not None and k % 3 == 0:
            addc(cups, T("tremor", lambda: tremor(r, .30)), h_at(br, k + 1) + ns(.012), v * (.9 if k == 0 else .5))


def house_a(r):
    """A tune that neither of them has alone: the left bottle blows one note, the right one the next. Only their breath is together."""
    N = H.N
    bot, thud, shiver_, cups, far = buses(N, 5)
    T, P = Takes(r, 5), Pair(r, bot)
    # at first a note each, and on 3 and 6 both of them have to breathe; then they pass it on twice as fast
    tune = {1: "L1 62 .9, R2 69 1.05, L4 70 .9, R5 68 1.2", 2: "L1 67 .9, R2 70 1.05, L4 69 .9, R5 67 1.2", 3: "L1 66 .9, R2 69 1.05, L4 72 .9, R5 70 1.2",
            4: "R1 65 .9, L2 59 1.05, R4 68 .9, L5 62 1.7", 5: "L1 62 .5, R1.5 69 .5, L2 65 .5, R2.5 70 .8, L4 74 .9, R5 73 1.2", 6: "R1 70 .5, L1.5 62 .5, R2 74 .5, L2.5 65 .8, R4 70 .9, L5 69 1.2",
            7: "L1 64 .5, R1.5 70 .5, L2 62 .5, R2.5 67 .8, L4 64 .5, R4.5 70 .5, L5 67 .5, R5.5 74 .6", 8: "R1 73 .5, L1.5 67 .5, R2 70 .5, L2.5 64 .8, R4 69 .5, L4.5 61 .5, R5 67 .5, L5.5 64 .9"}
    for br, line in tune.items():
        for k, w in enumerate(line.split(", ")):
            who, m, L = w.split()
            P(who[0], br, float(who[1:]), int(m), float(L), (.62, .66, .72, .78, .82, .88, .92, .90)[br - 1] * (1.05 if k % 2 == 0 else 1))
    for br, bt, (lo, hi), L, v in ((10, 1, (62, 66), 2.2, .75), (10, 4, (66, 72), 2.2, .85), (11, 1, (59, 68), 2.2, .85), (11, 4, (65, 71), 2.2, .95),
                                   (12, 1, (61, 69), 2.2, .95), (12, 4, (64, 67), 1.7, .75)):      # and then they blow at the same time
        P("L", br, bt, lo, L, v)
        P("R", br, bt, hi, L, v)
    for br, v in zip(range(1, 13), (.55, .6, .7, .8, .8, .85, .85, .75, 1.0, .85, .95, .7)):
        h_pulse(r, T, thud, br, v, shiver_)
    one = lungs(r, N, [((br - 1) * 6 + .15, 2.5, 2.7, (.5 if br != 9 else 1.0)) for br in range(1, 13)])
    two = lungs(r, N, [((br - 1) * 6 + .15 + max(0, .42 - .05 * br), 2.5, 2.6, (.5 if br != 9 else 1.0)) for br in range(1, 13)])     # late at first, and then no longer
    air = pan(one, -.5) + pan(two, .5)
    for br, bt, m, v, p in ((1, 1, 62, .6, -.7), (3, 1, 66, .5, .7), (5, 1, 65, .6, -.6), (6, 4, 58, .5, .6), (8, 4, 61, .55, -.7), (9, 1, 62, .8, 0), (9, 4, 68, .7, .3), (11, 1, 56, .6, .6)):
        addc(cups, pan(mono(cup(r, m, 4.0, v, .25, 1.2)), p * .5) + cup(r, m, 4.0, v, .25, 1.2) * .6, h_at(br, bt))
    for br, bt, m, L, v, vow, gr in ((4, 4, 32, 2.5, .8, ((0, .1), (.6, .5), (1, .1)), .4), (8, 4, 33, 2.5, .9, ((0, .1), (.5, .6), (1, .1)), .5),
                                     (9, 1, 26, 5.0, 1.0, ((0, .0), (.4, .35), (.55, .7), (1, .0)), .5), (12, 4, 33, 2.3, .7, ((0, .5), (1, .0)), .4)):
        addc(far, pan(lead_pipe(r, m, L, v, vow, gr, .6, .9), .0), h_at(br, bt))
    bed = pedal(r, H, sum(([h, h] for h in H_HARM), []), H_ROOT, ((1, 1.0), (2, .62), (3, .30), (4, .16), (5, .06)), 1.1)
    t = np.arange(N) / SR
    sw = .10 + .90 * np.sin(np.pi * (t % 3) / 3) ** 1.4 * np.where(t % 6 < 3, 1, .8)     # the floor breathes with them
    gas = np.stack([blue_gas(r, N, 1.0, .8) for _ in range(2)])
    for br, bt, v in ((4, 3.1, .7), (7, 6.0, .5), (9, 5.9, 1.0), (12, 5.6, .8)):     # black leather: it leans over the table to hear better
        k = leather(r, 1.1, (22, 46, 30), 1.35)
        addc(cups, pan(k, .25), h_at(br, bt), v * .8)
    y = blend([(bot, -22.5, -8), (thud, -24.5, -13), (shiver_, -40, -8), (cups, -32, -6), (far, -30, -5), (air, -32.5, -11)], "dark", 0, 180)
    y += lvl(bed * sw, -29) + lvl(gas * (.35 + .65 * sw), -45)
    return ease(y, -18.5, -5.5, 1.2, 1.3, 0)


def house_b(r):
    """The house speaks, low, through a lead pipe, and the two of them answer with one breath. Then it is quiet and they try to say its words."""
    N = H.N
    bot, thud, shiver_, cups, far = buses(N, 5)
    T, P = Takes(r, 5), Pair(r, bot)
    says = {1: ((1, 38, 2.3),), 2: ((1, 31, 1.8), (3, 34, 1.5)), 3: ((1, 30, 2.3),), 4: ((1, 32, 1.8), (3, 35, 1.5)), 5: ((1, 38, 1.8), (3, 41, 1.6)),
            6: ((1, 34, 1.8), (3, 38, 1.6)), 7: ((1, 31, 1.8), (3, 40, 1.6)), 8: ((1, 33, 1.3), (2.5, 37, 1.3), (4, 34, .8)), 10: ((1, 30, 1.8), (4, 33, 1.7)), 11: ((1, 32, 1.8), (4, 35, 1.7)), 12: ((1, 33, 1.7), (3, 37, 1.5))}
    for br, notes in says.items():
        for i, (bt, m, L) in enumerate(notes):
            v = min(1.0, .72 + .035 * br) * (1 if i == 0 else .9)
            vow = ((0, .05), (.35, .75), (.8, .45), (1, .1)) if i == 0 else ((0, .3), (.3, .15), (.75, .8), (1, .2))
            addc(far, lead_pipe(r, m, L, v, vow, .30 + .04 * br, .28, .35, 0 if i == 0 else notes[i - 1][1] - m), h_at(br, bt) - ns(.05))
    reply = {1: (65, 69), 2: (62, 67), 3: (66, 72), 4: (59, 65), 5: (62, 69), 6: (65, 70), 7: (64, 70), 8: (61, 67)}
    for br, (lo, hi) in reply.items():
        for who, m in (("L", lo), ("R", hi)):
            P(who, br, 5 if br % 2 else 5.5, m, 1.1 if br % 2 else .9, .72 + .03 * br)
    for who, d, v in (("R", 0, .9), ("L", 1, .85)):                                  # now the right one leads, and the left one is a beat behind
        for i, m in enumerate((62, 69, 70, 68)):
            P(who, 9, 1 + i + d, m, 1.0 if i < 3 else 1.5, v)
    for br, bt, (lo, hi), L, v in ((10, 3, (62, 66), 1.2, .7), (10, 6, (66, 72), .9, .75), (11, 3, (62, 68), 1.2, .8), (11, 6, (65, 71), .9, .85), (12, 3, (64, 69), 1.2, .85), (12, 5, (61, 67), 1.7, .75)):
        P("L", br, bt, lo, L, v)
        P("R", br, bt, hi, L, v)
    for br, v in zip(range(1, 13), (.7, .7, .75, .8, .85, .9, .9, .9, .45, .9, 1.0, .8)):
        h_pulse(r, T, thud, br, v, shiver_)
    # they hold their breath while it speaks, and let it go together
    air = sum(pan(lungs(r, N, [((br - 1) * 6 + 3.2 + d, 1.0, 1.4, .8) for br in range(1, 13)]), p) for d, p in ((0, -.5), (.03, .5)))
    for br, bt, m, v, p in ((2, 1, 55, .5, .7), (4, 1, 56, .6, -.7), (6, 1, 58, .6, .6), (8, 1, 57, .6, -.6), (9, 1, 62, .8, 0), (9, 6, 68, .6, .4), (12, 1, 61, .6, -.5)):
        addc(cups, pan(mono(cup(r, m, 4.0, v, .25, 1.2)), p * .5) + cup(r, m, 4.0, v, .25, 1.2) * .6, h_at(br, bt))
    bed = pedal(r, H, sum(([h, h] for h in H_HARM), []), H_ROOT, ((1, 1.0), (2, .50), (3, .20)), 1.1)
    gas = np.stack([blue_gas(r, N, 1.2, 1.0) for _ in range(2)])
    t = np.arange(N) / SR
    sw = .15 + .85 * np.sin(np.pi * np.minimum(t % 6 / 4.6, 1)) ** .8
    y = blend([(bot, -24.0, -7), (thud, -24.0, -13), (shiver_, -40, -8), (cups, -33, -6), (far, -22.0, -10), (air, -34, -11)], "dark", 0, 180)
    y += lvl(bed * sw, -31) + lvl(gas * (.3 + .7 * sw), -44)
    return ease(y, -18.5, -5.5, 1.2, 1.3, 0)


def house_t(r):
    """Every flame at once. The blows from below come twice as often, the bottles tremble a semitone apart, the pipe growls."""
    N = H.N
    bot, thud, shiver_, far, ring_ = buses(N, 5)
    T, P = Takes(r, 6), Pair(r, bot)
    hits = []
    for br in range(1, 13):
        arc = ((br - 1) % 4) / 3
        for k in range(12):
            on = k % 2 == 0
            v = (1.0 if k % 6 == 0 else .82) if on else (.0 if arc < .3 else .28 + .30 * arc)
            if v:
                at_ = h_at(br, 1 + k / 2)
                addc(thud, T(("u", on), lambda: under(r, .95 if on else .6, .6, .30 if on else .15, 1.0 if on else .9)), at_, v)
                hits.append((at_, v))
            if on:
                addc(shiver_, T("t", lambda: tremor(r, .42, 1.0, 7)), h_at(br, 1 + k / 2) + ns(.012), .45 + .55 * arc)
            elif arc > .6:
                addc(shiver_, T("t2", lambda: tremor(r, .16, 1.0, 4)), h_at(br, 1 + k / 2) + ns(.010), .4 * arc)
        root = H_ROOT[H_HARM[br - 1]]
        for bt, L, up, v in ((1, 2.2, 0, .75), (4, 1.8, 12 if arc > .6 else 0, .9)):
            addc(far, lead_pipe(r, root + up, L, v, ((0, .1), (.55, .35 + .6 * arc), (1, .15)), .55 + .40 * arc, .35, .35), h_at(br, bt))
    for br, bt, lo, hi, L, v, fl in ((2, 1, 69, 70, 5.5, .60, 7.0), (3, 1, 69, 70, 5.5, .72, 8.5), (4, 1, 68, 69, 5.4, .88, 10.5),
                                     (6, 1, 69, 70, 5.5, .62, 7.0), (7, 1, 69, 70, 5.5, .76, 8.5), (8, 1, 69, 70, 5.4, .92, 10.5),
                                     (10, 1, 72, 74, 5.5, .70, 8.0), (11, 1, 71, 72, 5.5, .85, 9.5), (12, 1, 69, 70, 5.2, 1.0, 12.0)):
        for who, m, f in (("L", lo, fl), ("R", hi, fl * 1.07)):                      # one swell to a breath, and then nobody has any air left
            y = bottle(r, m, L - .7, v, flutter=f, attack=9)
            k = len(y)
            addc(bot, pan(y * np.linspace(.25, 1, k) ** 1.3, -.46 if who == "L" else .46), h_at(br, bt))
    for b0 in (1, 5, 9):                                                             # the cups begin to sing, higher with each load of blows
        for br, m, v in ((b0 + 1, 74, .35), (b0 + 2, 74, .6), (b0 + 3, {1: 74, 5: 73, 9: 73}[b0], .9)):
            addc(ring_, bowed(r, m, 6.0, 2.6, .5, bright=.5, ratios=(1, 2.71, 5.15), shimmer=.6), h_at(br, 1), v)
    t = np.arange(N) / SR
    grow = .30 + .70 * ((t % 24) / 24) ** 1.4
    grow *= np.clip((24 - t % 24) / .25, 0, 1)
    gas = np.stack([blue_gas(r, N, 1.6, 1.3) for _ in range(2)]) * ndimage.uniform_filter1d(grow, ns(.12), mode="wrap")
    g = duck(N, hits, .28, .15)
    y = blend([(thud, -19.5, -14), (shiver_, -32, -8), (bot * g, -24.5, -7), (far * g, -22.5, -9), (ring_ * g, -33, -4), (gas, -32, None)], "dark", 0, 180)
    return ease(y, -16.5, -5.5, 1.35, 1.4, 0)


MODES = dict(quick=Q, bluff=B, chaos=C, wager=W, house=H)
TRACKS = dict(music_classic_a=lambda r: M.music_table(rng("music_table")), music_classic_b=classic_b, music_classic_t=lambda r: M.music_tension(rng("music_tension")),
              music_quick_a=quick_a, music_quick_b=quick_b, music_quick_t=quick_t, music_bluff_a=bluff_a, music_bluff_b=bluff_b, music_bluff_t=bluff_t,
              music_chaos_a=chaos_a, music_chaos_b=chaos_b, music_chaos_t=chaos_t, music_wager_a=wager_a, music_wager_b=wager_b, music_wager_t=wager_t,
              music_house_a=house_a, music_house_b=house_b, music_house_t=house_t)

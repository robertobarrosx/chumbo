"""CHUMBO: the letters that live in the drawer, and the saint who minds the candles. Same materials and same room as sfx.py.

Moments (seconds), set against lib/stage/scenes_letter.dart, flow_letter.dart and scenes_items.dart:
  drawer_open gives way .100, stops .520, its envelope slides from .300 to 1.100 | wax_break halves land .440 and .500
  paper_open flap stands .150 | paper_unfold folds .200 and .420 | paper_turn lands .430 | drawer_shut hits .500
  gift keeps three beats of .345 | pen_sign last stroke .430 to .740 | saint_up touches wood .150 | saint_fall hits .109, .218, .273
"""
from sfx import *
from sfx_modes import OAK
from voices import rub


# ---------------------------------------------------------------- paper
def crinkle(r, env, rate=420.0, size=1.0, bright=1.0):
    """A sheet being bent. It gives in avalanches of small buckles, a few big ones among many tiny, and no two of them sound alike:
    paper has no pitch of its own. `env` is how fast it bends."""
    N = len(env)
    e = np.clip(env, 0, None)
    crowd = np.exp(np.clip(wander(r, N, 38, 1.0), -2, 1.6)) * .7
    at = np.flatnonzero(r.random(N) < rate * e * crowd / SR)
    y = np.zeros(N + ns(.03))
    for i in at:
        v = min(r.random() ** (-1 / 1.5), 14) / 14                                   # power law
        d = .0010 + .0060 * v ** .6 * r.uniform(.6, 1.4)
        k = ns(min(5 * d, .028))
        f = 2500 * bright / size * v ** -.12 * 2 ** r.normal(0, .75, 5)
        w = np.exp(-tt(k)[None] / (d * (2500 / f[:, None]) ** .35))
        y[i:i + k] += (w * np.sin(2 * np.pi * np.minimum(f, 12000)[:, None] * tt(k)[None] + r.uniform(0, 6.28, (5, 1)))).sum(0) * v * np.sqrt(e[i]) * np.minimum(tt(k) / .00012, 1)
    y = y[:N]
    sigh = bp(r.standard_normal(N), 900, 6500, 1) * e * crowd                        # fibres rubbing under it all
    return y / (np.abs(y).max() + 1e-9) + sigh / (sigh.std() + 1e-9) * .035


def flap(r, dur=.10, size=1.0, slap=.45):
    """A sheet swinging past its fold and stopping: a push of air, then the sheet itself, slack, shivering for a moment."""
    N = ns(dur)
    t = tt(N)
    top = lambda x: x / np.abs(x).max()
    y = top(bp(r.standard_normal(N), 260 / size, 1500 / size, 1) * exp_env(N, .015, .0025))
    y += top(bp(r.standard_normal(N), 1300, 6500, 1) * exp_env(N, .0065, .0008)) * slap
    shiver = np.clip(1 + .8 * np.sin(2 * np.pi * np.cumsum(np.interp(t, [0, dur], [95, 40])) / SR), 0, 2)
    return y + .45 * top(bp(r.standard_normal(N), 420 / size, 2600 / size, 1) * exp_env(N, .026, .002) * shiver)


def slide(r, env, lo=900, hi=7500, rate=2600, weight=.5):
    """Paper over old oak: the hiss of the sheet, and the board that hears it."""
    N = len(env)
    e = env * np.clip(1 + wander(r, N, 30, .25), 0, 2)
    y = scrape(r, e, lo, hi, rate, .45)
    b = bp(r.standard_normal(N), 280, 1300) * e
    return y + b / (b.std() + 1e-9) * y.std() * weight


# ---------------------------------------------------------------- the drawer
@sfx(-16.5, ceil=-5, out=60)
def drawer_knock(r):
    """From inside. Knuckles on a thin bottom board, a drawer full of air for a belly, and the whole table top between that and us."""
    N = ns(.35)
    f = np.array([92, 137, 186, 243, 312, 398, 505, 640, 812, 1030])
    y = hit(r, f, [.12, .12, .11, .10, .095, .080, .064, .050, .038, .028], [.35, .55, .75, .9, 1.1, 1.15, 1.1, .95, .7, .45], N, contact=1.25, noise=.5, noise_ms=2.5, jit=.012)
    y += hit(r, [284, 431, 583], [.12, .10, .08], [1, .9, .7], N, contact=2.2) * .9                    # the air in there
    y /= np.abs(y).max()
    for at, v in ((.0125, .22), (.0240, .15), (.0410, .08)):                         # the drawer shakes on its runners
        z = hit(r, [420, 690, 1080, 1560], [.022, .018, .013, .009], [1, .8, .5, .3], ns(.10), contact=.9, noise=.5, jit=.05)
        add(y, z / np.abs(z).max(), at, v)
    y = lp(y, 1900, 2)
    return small_room(sat(y * 1.2, 1.7, bias=.08), -13, .4)[:N]


def brass_ring(r, y, falls):
    """The ring of the handle swinging back against its plate."""
    for at, L in falls:
        add(y, at_level(brass(r, ns(.16), size=r.uniform(.85, 1.0), vel=.4, ring=.55), L), at)


@sfx(-16.5, ceil=-6, out=60)
def drawer_open(r):
    """Swollen wood: it holds, gives way, runs, stops against its peg. The envelope is still coming: fast, slower, there."""
    N = ns(1.28)
    y = np.zeros(N)
    k = ns(.115)
    f = OAK[2:12]
    c = creak(r, .115, (38, 90, 210), f, decay_law(f, .05, 300, .5), np.linspace(1, .3, 10), .25, curve(k, [(0, .25), (.09, 1), (.115, .6)]))
    add(y, at_level(c, -23))
    brass_ring(r, y, ((0, -28),))                                                    # fingers find the handle
    add(y, at_level(wood(r, ns(.25), size=1.05, vel=1, hard=.5, ring=.9), -17), .100)
    k = ns(.42)
    e = curve(k, [(0, .5), (.07, 1), (.22, .75), (.36, .45), (.42, 0)])
    rub_ = e * np.clip(1 + wander(r, k, 22, .45), .1, 2)
    add(y, at_level(scrape(r, rub_, 240, 2100, 800, .55), -17.5), .100)
    add(y, at_level(bp(r.standard_normal(k), 90, 380) * e * np.clip(1 + wander(r, k, 26, .7), 0, 2.8), -19), .100)
    add(y, at_level(creak(r, .42, (240, 330, 290, 170), [610, 905, 1240, 1830], .028, [1, .7, .5, .3], .06, e), -26), .100)    # dry runners
    add(y, at_level(wood(r, ns(.30), size=.98, vel=1, hard=.55, ring=1.0), -17), .520)
    add(y, at_level(wood(r, ns(.12), size=.72, vel=.4, hard=.6), -28), .549)
    brass_ring(r, y, ((.106, -28), (.193, -33), (.529, -26), (.571, -29), (.603, -33)))
    k = ns(.80)
    u = tt(k) / .80
    v = np.clip(u / .05, 0, 1) * (1 - u) ** 1.7
    add(y, at_level(slide(r, v), -23), .300)
    add(y, at_level(crinkle(r, v * .8, 120, 1.2), -30), .300)
    add(y, at_level(flap(r, .08, 1.0, .4), -29), 1.100)
    return small_room(y, -15, .35)[:N]


@sfx(-15.5, ceil=-5, out=90)
def drawer_shut(r):
    """Slow, faster, shut. What is inside slides to the back a moment later."""
    N = ns(.86)
    y = np.zeros(N)
    T = .500
    k = ns(T)
    u = tt(k) / T
    e = .14 + .86 * u ** 2
    e[-ns(.012):] *= np.linspace(1, .2, ns(.012))
    add(y, at_level(scrape(r, e * np.clip(1 + wander(r, k, 22, .45), .1, 2), 260, 2300, 900, .55), -26))
    add(y, at_level(bp(r.standard_normal(k), 90, 380) * e * np.clip(1 + wander(r, k, 26, .7), 0, 2.8), -26))
    add(y, at_level(creak(r, T, (90, 180, 300, 380), [590, 880, 1210, 1790], .026, [1, .7, .5, .3], .06, e), -31))
    add(y, at_level(slide(r, e), -30))
    add(y, at_level(wood(r, ns(.30), size=.86, vel=1.2, hard=.80, ring=1.0), -14.5), T)
    add(y, at_level(wood(r, ns(.34), size=1.15, vel=1.2, hard=.55, ring=1.1), -17), T + .0004)
    z = hit(r, [84, 127, 171, 229, 318, 452, 640], [.15, .15, .14, .12, .10, .08, .06], [.5, .7, .8, 1, 1, .9, .7], ns(.34), contact=1.3, noise=.5, noise_ms=3)
    add(y, at_level(z, -17), T + .0006)                                              # the box behind it
    add(y, at_level(wood(r, ns(.16), size=.80, vel=.5, hard=.5), -25), T + .041)
    add(y, at_level(slide(r, curve(ns(.07), [(0, .4), (.02, 1), (.07, 0)])), -29), T + .030)            # the letters inside
    add(y, at_level(flap(r, .08, .9, .5), -28), T + .092)
    brass_ring(r, y, ((T + .012, -24), (T + .066, -27), (T + .107, -31), (T + .139, -35)))
    return small_room(sat(y, 1.3), -14, .45)[:N]


# ---------------------------------------------------------------- the seal
def fracture(r, N, cracks, tone=1.0):
    """Something hard and brittle letting go: a few cracks one on top of the other. cracks = [(second, how big), ...]"""
    y = np.zeros(N)
    for at, v in cracks:
        f = np.array([1420, 2130, 3080, 4350, 6100, 8200]) * tone * r.uniform(.93, 1.07)
        z = hit(r, f, [.0085, .0070, .0056, .0042, .0030, .0022], [.8, 1, .95, .7, .45, .25], ns(.05), contact=.06, noise=.9, noise_ms=.45)
        add(y, z / np.abs(z).max(), at, v)
    return y


@sfx(-20.0, ceil=-6, out=25)
def wax_tick(r):
    """Old hard wax gives by a hair: three or four fractures in a hundredth of a second, and the wood under the paper."""
    N = ns(.125)
    y = fracture(r, N, ((0, 1.0), (.0041, .42), (.0102, .60), (.0213, .24), (.0330, .10)))
    b = hit(r, [285, 430, 655, 940], [.026, .022, .016, .011], [.8, 1, .7, .4], N, contact=.8, noise=.3)
    y += b / np.abs(b).max() * .50
    return small_room(y, -19, .12)[:N]


@sfx(-14.5, ceil=-4, out=70)
def wax_break(r):
    """Two thumbs win: one dry crack, crumbs, and two halves that hop and rock flat on the table."""
    N = ns(.82)
    y = np.zeros(N)
    add(y, at_level(fracture(r, ns(.12), ((0, 1.0), (.0016, .8), (.0050, .55), (.0094, .70), (.0170, .35), (.0290, .22)), .82), -13.5))
    add(y, at_level(wood(r, ns(.28), size=.92, vel=1.2, hard=.70, ring=.9), -15), .0006)                 # everything they were leaning on
    z = hit(r, [118, 176, 251, 367], [.09, .08, .065, .05], [1, 1, .8, .5], ns(.24), contact=2.2)
    add(y, at_level(z, -20), .001)
    k = ns(.30)                                                                      # crumbs
    g = grains(r, k, 210 * np.exp(-tt(k) / .10), heavy=.7)
    add(y, at_level(modal(g, [1900, 2900, 4300, 6300], [.007, .006, .004, .003], [.7, 1, .8, .5], k), -27), .030)
    for at, v, s in ((.440, .90, 1.0), (.500, 1.0, .9), (.561, .36, 1.0), (.588, .40, .9), (.632, .15, 1.0), (.641, .18, .9)):
        f = np.array([430, 660, 1010, 1540, 2300, 3300]) / s
        z = hit(r, f, [.011, .010, .008, .006, .004, .003], [.8, 1, .9, .55, .3, .15], ns(.09), contact=.50, noise=.7, noise_ms=1.1, jit=.05)
        add(y, at_level(z, -25 + float(todb(v))), at)
        add(y, at_level(wood(r, ns(.12), size=.66, vel=.34, hard=.50, ring=.8), -26 + float(todb(v))), at + .0003)
    return small_room(sat(y, 1.25), -15, .35)[:N]


# ---------------------------------------------------------------- envelope and sheets
@sfx(-20.0, ceil=-8, out=40)
def paper_open(r):
    """The flap comes up, stiff with old glue; the sheets slide out along the inside of it."""
    N = ns(.47)
    y = np.zeros(N)
    k = ns(.155)
    e = curve(k, [(0, .55), (.05, .7), (.145, 1), (.155, .2)])
    add(y, at_level(crinkle(r, e, 260, 1.05), -26))
    add(y, at_level(scrape(r, e, 700, 4200, 1500, .7), -33))
    add(y, at_level(flap(r, .12, 1.0), -19.5), .150)
    k = ns(.25)
    e = curve(k, [(0, 0), (.03, .5), (.17, 1), (.235, .8), (.25, 0)])
    up = sweep_bp(r.standard_normal(k), [0, .12, .25], [1500, 2600, 4200], 1.9, 512, 128) * e * np.clip(1 + wander(r, k, 34, .3), 0, 2)
    add(y, at_level(up, -23), .175)
    add(y, at_level(slide(r, e, 900, 6000, 1900, .8), -25), .175)
    add(y, at_level(crinkle(r, e, 130, .9), -29), .175)
    add(y, at_level(flap(r, .05, .75, .6), -28), .418)
    return small_room(y, -20, .2)[:N]


@sfx(-19.5, ceil=-7, out=60)
def paper_unfold(r):
    """Folded in three for a very long time. Two folds go, the second one smaller, and a hand flattens the sheet."""
    N = ns(.72)
    y = np.zeros(N)
    e = curve(N, [(0, .45), (.10, .55), (.19, 1), (.225, .35), (.31, .40), (.41, .9), (.445, .30), (.56, .22), (.72, 0)])
    add(y, at_level(crinkle(r, e, 380, 1.15), -22.5))
    air = sweep_bp(r.standard_normal(N), [0, .2, .3, .42, .72], [500, 1500, 700, 1800, 600], 1.8) * e
    add(y, at_level(air, -25))
    add(y, at_level(flap(r, .15, 1.15), -18.5), .200)
    add(y, at_level(flap(r, .14, .92), -20), .420)
    k = ns(.20)
    add(y, at_level(slide(r, curve(k, [(0, 0), (.06, 1), (.20, 0)]), 700, 5200, 1800, .9), -27), .480)
    return small_room(y, -19, .25)[:N]


@sfx(-19.5, ceil=-7, out=60)
def paper_turn(r):
    """A single sheet: a thumb under the corner, the air it carries over, flat again."""
    N = ns(.56)
    y = np.zeros(N)
    k = ns(.10)
    add(y, at_level(crinkle(r, curve(k, [(0, .9), (.03, 1), (.10, .2)]), 320, .95), -25))
    k = ns(.44)
    e = curve(k, [(0, .10), (.12, .45), (.29, 1), (.40, .6), (.44, 0)])
    air = sweep_bp(r.standard_normal(k), [0, .15, .30, .44], [420, 900, 1700, 800], 1.7) * e * np.clip(1 + wander(r, k, 24, .30), 0, 2)
    add(y, at_level(air, -21), .010)
    add(y, at_level(crinkle(r, e, 210, 1.2), -25), .010)                             # it is never flat while it flies
    add(y, at_level(flap(r, .13, 1.1), -20), .430)
    k = ns(.10)
    add(y, at_level(slide(r, curve(k, [(0, .6), (.02, 1), (.10, 0)]), 800, 5200, 1800, .8), -28), .438)
    return small_room(y, -19, .22)[:N]


# ---------------------------------------------------------------- the pen
# how far the pen slows down at each turn, tooth of the paper, voice of the nib, and how loud each part of the sound is
NIB = dict(floor=.26, rate=6000, heavy=.42, centre=1.16, ring=1.67, glide=.46, tooth=-20.5, hiss=-22.5, growl=-32, sheet=-28.5, taps=-23, top=11000)


def nib(r, N, strokes, touches):
    """A steel nib on laid paper, circular over N. strokes = [(second, seconds, pressure, height)]: going down it presses, spreads and growls,
    going up it only whispers. touches = [(second, how hard)]: where it lands on the sheet."""
    q = NIB
    tooth, hiss, growl, sheet, taps = (np.zeros(N) for _ in range(5))
    for at, d, v, up in strokes:
        k = ns(d)
        u = tt(k) / d
        speed = (q["floor"] + (1 - q["floor"]) * np.sin(np.pi * u) ** .9) * np.clip(np.minimum(u, 1 - u) / .10, 0, 1) * (1 + .25 * np.sin(2 * np.pi * u + r.uniform(0, 6.28)))
        e = fit(v * speed, k + ns(.012))
        up_ = up * q["centre"]
        g = (grains(r, len(e), q["rate"] * np.clip(e / v, 0, None), heavy=q["heavy"]) + .5 * r.standard_normal(len(e))) * e
        f = np.array([1720, 2560, 3700, 5250, 7400]) * up_ * r.uniform(.96, 1.04)
        addc(tooth, modal(g, f, np.array([.0052, .0046, .0038, .0028, .0020]) * q["ring"], [.6, .95, 1, .7, .4], len(e)), at * SR)
        sw = sweep_bp(r.standard_normal(len(e)), [0, d * .5, d], 2700 * up_ * np.array([.78, 1.44, 1.0]) ** q["glide"], 1.5, 256, 64)
        addc(hiss, sw * e, at * SR)
        addc(sheet, modal(g, [250, 390, 590, 860], [.013, .012, .010, .008], [.5, .8, .8, .6], len(e)), at * SR)
        if up < 1:
            p = pulses(r, len(e), r.uniform(190, 300) * (.6 + .7 * e / v), .14, .5) * e
            addc(growl, modal(p, np.array([640, 1160, 2020, 3050]) * r.uniform(.95, 1.05), [.008, .007, .005, .004], [.6, 1, .8, .5], len(e)), at * SR)
    for at, v in touches:
        z = hit(r, [380, 640, 1150, 2300, 3600], [.020, .017, .010, .006, .004], [.8, 1, .7, .6, .4], ns(.06), contact=.25, noise=.5, noise_ms=.6, jit=.04)
        addc(taps, z / np.abs(z).max() * v, at * SR)
    y = sum(at_level(x, q[k]) for x, k in ((tooth, "tooth"), (hiss, "hiss"), (growl, "growl"), (sheet, "sheet"), (taps, "taps")))
    return filt_circ(y, lambda f: 1 / np.sqrt(1 + (f / q["top"]) ** 4))


def words(r, at, until, beat_=.074):
    """Joined-up writing from one second to another: letters of two or three strokes, words, small jumps between them."""
    S, P = [], []
    while at < until - .12:
        P.append((at, r.uniform(.5, 1.0)))
        for _ in range(int(r.integers(2, 7))):
            press = r.lognormal(-.1, .22)
            for q in range(int(r.choice([2, 2, 3]))):
                d = beat_ * r.uniform(.62, 1.35) * (1.0 if q % 2 == 0 else .78) * (1.9 if r.random() < .10 else 1)        # now and then a long tail
                S.append((at, d * 1.10, press * (1.0 if q % 2 == 0 else .50), r.uniform(.84, .94) if q % 2 == 0 else r.uniform(1.12, 1.28)))
                at += d
            if at > until:
                break
        if r.random() < .30:                                                         # crosses a t
            at += .035
            S.append((at, .085, .75, 1.15))
            at += .085
        at += r.uniform(.055, .115)
    return S, P


@sfx(-21.0, ceil=-8, loop=True)
def pen_write(r):
    """Exactly 12.000 s, closed on itself. Quick, sure of the words and then not: it stops five times, and once it goes back to the ink."""
    N = ns(12.0)
    S, P = [], []
    for a, b in ((.004, 1.72), (2.10, 3.66), (4.02, 5.06), (6.12, 7.88), (8.24, 9.30), (9.94, 11.42)):
        s, p = words(r, a, b)
        e = s[-1][0] + s[-1][1]
        s.append((e + .020, .190, .80, .92))                                         # the last letter runs out into a tail
        S, P = S + s, P + p
        if b in (3.66, 7.88, 11.42):
            P.append((e + .20, 1.2))                                                 # and a full stop
    y = nib(r, N, S, P)
    ink = np.zeros(ns(.60))
    add(ink, glass(r, ns(.22), f0=2450, vel=.5, ring=.16, hard=.35), 0)              # into the well, and wiped on its rim
    add(ink, glass(r, ns(.18), f0=2450, vel=.3, ring=.12, hard=.30), .215)
    add(ink, wood(r, ns(.10), size=.45, vel=.25, hard=.4, ring=.5), .002)
    addc(y, at_level(ink, -29), 5.42 * SR)
    return y + mono(conv_circ(y, room_ir("room"), -21))


@sfx(-18.5, ceil=-7, out=40)
def pen_sign(r):
    """A name written a thousand times, and the line under it."""
    N = ns(.82)
    S, at = [], .003
    for q, (d, v) in enumerate(((.098, 1.0), (.050, .45), (.066, .95), (.038, .45), (.082, .9), (.046, .4))):
        S.append((at, d * 1.08, v, .88 if q % 2 == 0 else 1.18))
        at += d
    y = nib(r, N, S + [(.430, .310, 1.25, .97)], [(.003, 1.0), (.430, .9), (.742, .8)])
    k = ns(.310)                                                                     # the long stroke sings while it is fast
    u = tt(k) / .310
    sing = sweep_bp(r.standard_normal(k), [0, .14, .31], [2100, 3900, 2600], .8, 512, 128) * np.sin(np.pi * u ** .8) ** 1.2
    add(y, at_level(sing, -22), .430)
    return small_room(y, -20, .2)[:N]


# ---------------------------------------------------------------- the gift
def chime(r, midi, dur, vel=1.0):
    """A bell small enough for one hand: one clear note, slightly split, and little else."""
    q = np.array([.5, 1.0, 2.0, 2.67, 3.01, 4.16, 5.43])
    f = float(hz(midi)) * np.concatenate([q, q * 1.0019])
    y = hit(r, f, np.tile([1.5, 1.35, .80, .55, .48, .30, .18], 2) * dur, np.tile([.16, 1, .42, .16, .20, .10, .05], 2), ns(dur * 1.5), contact=.55, noise=.12, noise_ms=.8)
    return y / np.abs(y).max() * vel


@sfx(-16.0, ceil=-6, out=450)
def gift(r):
    """The house gives something away: one bar of its own waltz. A small bell and the old piano together, warm; the hand that keeps time;
    and on three, from the next room, a bell on the note of the question. Nobody answers it."""
    N = ns(1.95)
    y, far = np.zeros((2, N)), np.zeros((2, N))
    for m, at, v, L in ((38, 0, .48, -24), (50, .016, .52, -21.5), (57, .050, .48, -22), (62, .086, .46, -23.5), (66, .124, .42, -23.5),
                        (57, .345, .34, -28), (62, .352, .34, -28), (69, .690, .32, -30)):
        add(y, at_level(piano(r, m, 1.75 - at, v, rot=6.5, release=.40, bright=.80), L), at)
    add(y, stereo(at_level(chime(r, 81, 1.1), -23)), .002)
    add(y, stereo(at_level(chime(r, 93, .9), -21.5)), .003)
    add(far, stereo(at_level(chime(r, 92, 1.25), -20.5)), .690)                        # G sharp over D: neither sad nor finished
    add(far, stereo(at_level(chime(r, 80, 1.25), -29)), .690)
    g = rub(r, 74, 1.05, .8, attack=.50, release=.55, turn=1.9, wet=.4)              # a glass that hums along
    add(y, at_level(g, -28), .25)
    add(y, stereo(at_level(wood(r, ns(.16), size=.70, vel=.5, hard=.4, ring=.7), -27)), 0)
    wet = verb(y, "plate", 0, dry_db=-90, tail=1.0)[:, :N] * db(-12) + verb(far, "hall", 0, dry_db=-7, tail=1.2)[:, :N]
    return fit(mono(y + wet), N)


# ---------------------------------------------------------------- the saint
@sfx(-19.0, ceil=-6, out=130)
def saint_up(r):
    """A little printed saint leaned up on the wood. Something very thin rings, once."""
    N = ns(.62)
    y = np.zeros(N)
    k = ns(.15)
    air = sweep_bp(r.standard_normal(k), [0, .09, .15], [900, 2200, 1500], 1.6, 512, 128) * curve(k, [(0, .35), (.09, 1), (.15, .2)])
    add(y, at_level(air, -29))
    add(y, at_level(crinkle(r, curve(k, [(0, .8), (.03, .5), (.15, .3)]), 500, .7), -31))
    T = .150
    add(y, fade(at_level(flap(r, .06, .62, .2), -23), 1.5), T)                                  # stiff card on its edge
    add(y, at_level(hp(wood(r, ns(.12), size=.46, vel=.6, hard=.55, ring=.8), 240, 2), -20.5), T + .0003)
    add(y, at_level(hp(wood(r, ns(.10), size=.42, vel=.3, hard=.5, ring=.6), 240, 2), -28), T + .026)
    k = ns(.07)
    add(y, at_level(scrape(r, curve(k, [(0, .4), (.02, 1), (.07, 0)]), 700, 4200, 1300, .6), -31), T + .026)                 # and it leans
    b = chime(r, 93, .38)                                                            # a thread of bell
    add(y, fade(at_level(b, -28), 9), T + .020)
    return small_room(y, -16, .45)[:N]


@sfx(-17.5, ceil=-6, out=160)
def saint_burn(r):
    """Dry card catches at the foot, the flame runs up it, and what is left cannot hold itself."""
    N = ns(1.42)
    t = tt(N)
    e = curve(N, [(0, .10), (.05, .45), (.12, .85), (.42, 1), (.72, .55), (.98, .12), (1.15, 0), (1.42, 0)])
    lick = np.clip(1 + wander(r, N, 13, .42) + wander(r, N, 5, .2), .1, 2.4)
    y = np.zeros(N)
    fl = sweep_bp(r.standard_normal(N), [0, .10, .45, .95, 1.42], [700, 1500, 1900, 900, 500], 2.2) * e * lick
    y += at_level(fl, -20)
    low = bp(r.standard_normal(N), 90, 420) * e * lick * (1 + 1.6 * np.exp(-((t - .10) / .06) ** 2))    # the air it pulls in
    y += at_level(low, -22)
    g = grains(r, N, 150 * e ** 1.3 * lick, heavy=1.0) * np.sqrt(e)
    y += at_level(modal(g, [620, 1050, 1750, 2900, 4600, 7000], [.010, .009, .007, .005, .0035, .0025], [.6, .9, 1, .85, .6, .35], N), -20)
    y += at_level(crinkle(r, e * np.clip(1.2 - t, 0, 1), 420, .85), -26)             # it curls as it goes
    k = ns(.30)                                                                      # ash: no weight, no pitch
    ash = curve(k, [(0, 0), (.05, 1), (.14, .5), (.30, 0)])
    add(y, at_level(modal(grains(r, k, 260 * ash, heavy=.6), [1700, 2700, 4200, 6400], [.004, .0035, .003, .002], [.6, 1, .9, .6], k), -32), 1.02)
    add(y, at_level(bp(r.standard_normal(k), 400, 2600) * ash, -34), 1.02)
    add(y, at_level(flap(r, .08, .9, .3), -32), 1.085)
    return small_room(y, -16, .4)[:N]


@sfx(-19.0, ceil=-6, out=60)
def saint_fall(r):
    """Tips over, slaps flat, bounces twice as a card does, and slides a little."""
    N = ns(.44)
    y = np.zeros(N)
    k = ns(.110)
    add(y, at_level(scrape(r, curve(k, [(0, .5), (.03, .3), (.11, 1)]), 700, 4200, 1400, .6), -29))      # its foot turns on the wood
    for at, L, s in ((.109, -19, 1.0), (.218, -24, .9), (.273, -28, .85)):
        z = fade(flap(r, .09, .62 * s, .12), 2.5)
        z = z + .35 * np.abs(z).max() * fit(plastic(r, ns(.05), size=1.5 * s, vel=1.0, hard=.35), len(z))                    # stiff little sheet, flat on oak
        add(y, at_level(hp(z, 420, 2), L), at)
        add(y, at_level(hp(wood(r, ns(.09), size=.42, vel=.5, hard=.45, ring=.6), 300, 2), L - 4), at + .0006)
    k = ns(.20)
    add(y, at_level(slide(r, curve(k, [(0, .2), (.05, 1), (.20, 0)]), 800, 5600, 1700, .8), -27), .125)
    return small_room(y, -18, .25)[:N]

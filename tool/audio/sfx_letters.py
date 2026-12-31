"""CHUMBO: the letters that live in the drawer, and the gunman's vest. Same materials and same room as sfx.py.

Moments (seconds), set against lib/stage/scenes_letter.dart, flow_letter.dart and scenes_items.dart:
  drawer_open gives way .100, stops .520, its envelope slides from .300 to 1.100 | wax_break halves land .440 and .500
  paper_open flap stands .150 | paper_unfold folds .200 and .420 | paper_turn lands .430 | drawer_shut hits .500
  gift keeps three beats of .345 | pen_sign last stroke .430 to .740 | vest_up touches wood .150, knuckles .300 and .420
  vest_hit strikes iron .045 (starts with the shot), and off it whistles | vest_drop lands .335 | vest_fall hits .109 and .218, turns from .285, flat .950
  pencil_1 to pencil_3 one letter each, and the third one is lifted and comes down again .046 | letter_fold lies down .170 and .390, a nail runs along it .500 to .800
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


@sfx(-16.5, ceil=-4, out=60)
def tack(r):
    """A brass tack goes into walnut with one blow, and whatever is loose on the gun answers."""
    N = ns(.34)
    y = np.zeros(N)
    add(y, at_level(steel(r, ns(.05), size=.50, vel=1, ring=.22), -17))              # the face of a small hammer
    add(y, at_level(brass(r, ns(.16), size=1.55, vel=1, ring=.34), -21), .0004)      # on a hollow dome
    add(y, at_level(wood(r, ns(.16), size=.40, vel=1, hard=.85, ring=.5), -15))      # a thick piece of wood, short and dry
    add(y, at_level(wood(r, ns(.20), size=.95, vel=1, hard=.35, ring=.6), -19), .0008)                      # and the table under it
    add(y, at_level(steel(r, ns(.09), size=.95, vel=1, ring=.5), -27), .021)
    add(y, at_level(steel(r, ns(.07), size=.80, vel=1, ring=.4), -32), .047)
    return small_room(sat(y, 1.3), -16, .35)[:N]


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


# ---------------------------------------------------------------- the letter the two of them write
def graphite(r, N, strokes):
    """The pencil that lay in the drawer, made for marking wood: a flat lead as wide as a match, that goes soft over the tooth of a thick sheet, and the cedar
    around it, that tells the fingers. strokes = [(second, seconds, how hard, how high its voice)]"""
    wax, stick, board, lands = (np.zeros(N) for _ in range(4))
    for at, d, v, up in strokes:
        k = ns(d + .010)
        u = np.clip(tt(k) / d, 0, 1)
        speed = np.clip(u / .16, 0, 1) ** .8 * np.clip((1 - u) / .22, 0, 1) ** .7 * (.75 + .45 * np.sin(np.pi * u))
        e = v * speed * np.clip(1 + wander(r, k, 60, .25), .2, 2)
        g = grains(r, k, 5200 * np.clip(speed, .05, 2), heavy=.45) * e + .6 * r.standard_normal(k) * e
        add(wax, sweep_bp(g, [0, d * .5, d], np.array([1750, 2700, 2050]) * up, 1.5, 256, 64), at)
        add(stick, modal(g, np.array([560, 890, 1390, 2210]) * r.uniform(.97, 1.03), [.009, .008, .006, .004], [.7, 1, .8, .5], k), at)
        add(board, bp(r.standard_normal(k), 170, 560) * e, at)
        z = hit(r, [310, 520, 860, 1420, 2350], [.016, .014, .011, .008, .005], [.7, 1, .9, .5, .25], ns(.045), contact=.9, noise=.35, noise_ms=1.2, jit=.04)
        add(lands, z / np.abs(z).max() * v, max(0, at - .0004))
    y = sum(at_level(x, L) for x, L in ((wax, -20), (stick, -25), (board, -29), (lands, -26.5)))
    return lp(y, 6800, 2)


# One for each letter somebody types, so they stay behind the fingers; and three letters, not one letter three times
@sfx(-32.5, ceil=-17, out=16, lo=120)
def pencil_1(r):
    """Down, and that is all of it: an i, an l."""
    return graphite(r, ns(.066), [(.0005, .050, 1.0, .85)])


@sfx(-32.5, ceil=-17, out=16, lo=120)
def pencil_2(r):
    """Round: it goes over the top slowly and comes back fast."""
    return graphite(r, ns(.080), [(.0005, .030, .75, 1.14), (.0285, .038, 1.0, 1.03)])


@sfx(-32.5, ceil=-17, out=16, lo=120)
def pencil_3(r):
    """Down, up from the paper, and across."""
    return graphite(r, ns(.090), [(.0005, .033, 1.0, .88), (.046, .031, .80, 1.30)])


CREASE = .500, .800                                                                  # from here to there the nail is on its way


@sfx(-19.5, ceil=-7, out=60)
def letter_fold(r):
    """In three, as every letter in that drawer. One third comes over and lies down, the other one comes over it, thicker already, and then a thumbnail goes
    along the fold, slow at first and then all the way: after that it will stay shut by itself."""
    N = ns(.92)
    y = np.zeros(N)
    for a, b, size, L in ((0, .170, 1.10, 0), (.245, .390, .85, -1.5)):              # bends, comes over, lies down
        k = ns(b - a + .03)
        T = b - a
        e = curve(k, [(0, .25), (T * .35, .55), (T * .90, 1), (T, .35), (T + .03, 0)])
        add(y, at_level(crinkle(r, e, 250, 1.15 * size, .9), -26 + L), a)
        air = sweep_bp(r.standard_normal(k), [0, T * .8, T + .03], [480 / size, 1500 / size, 700 / size], 1.8) * e * np.clip(1 + wander(r, k, 26, .3), 0, 2)
        add(y, at_level(air, -25.5 + L), a)
        add(y, at_level(flap(r, .13, size, .32), -19.5 + L), b)
        add(y, at_level(hit(r, [175, 262, 390, 585], [.030, .026, .020, .014], [.8, 1, .7, .4], ns(.10), contact=2.4, noise=.2, noise_ms=3), -29 + L), b + .004)     # and the board under it
    a, b = CREASE
    k = ns(b - a)
    u = tt(k) / (b - a)
    add(y, at_level(hit(r, [150, 230, 345, 520], [.034, .028, .022, .015], [.9, 1, .7, .4], ns(.10), contact=3.2, noise=.25, noise_ms=4), -28), a - .012)         # the thumb comes down on it
    speed = np.clip(u / .10, 0, 1) * (.38 + .62 * np.clip(u / .75, 0, 1) ** 1.6) * np.clip((1 - u) / .035, 0, 1) ** .6
    e = speed * np.clip(1 + wander(r, k, 42, .22), .3, 1.8)
    g = grains(r, k, 7200 * np.clip(speed, .05, 1), heavy=.35) * e + .45 * r.standard_normal(k) * e       # fibre after fibre of it
    nail = sweep_bp(g, [0, .10, .24, b - a], [1700, 2300, 3700, 4100], 1.5, 256, 64)
    horn = modal(g, np.array([1180, 2140, 3390, 4870]), [.0045, .0038, .0030, .0022], [.6, 1, .9, .5], k)
    sheet = modal(g, [240, 370, 590, 920], [.012, .011, .009, .007], [.6, .9, .8, .5], k)
    for x, L in ((nail, -21.5), (horn, -25), (sheet, -28)):
        add(y, at_level(x, L), a)
    add(y, at_level(flap(r, .04, .6, .6), -31), b)                                   # off the end of it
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


# ---------------------------------------------------------------- the vest
# A gunman's vest: thick hide, two straps with brass buckles, and over the heart the lid of a wood stove: grey iron, 20 cm across and 5 mm thick, a good
# kilo of it. Its notes are all those a free disc of that size has up to 14 kHz, and each comes in two, a little apart, because the slot for the lifter
# spoils the round. The graphite in the iron eats the high ones first: it says tonk where a pot would ring. One iron for all of these sounds, so that the
# ear knows it again when it takes the shot.
IRON = 89.3 * np.array([5.25, 9.08, 12.23, 20.5, 21.6, 33.1, 35.3, 38.6, 46.2, 52.9, 59.9, 61.0, 73.1, 78.1, 83.9, 87.8, 95.8, 97.0, 111.3, 117.9, 119.0, 121.0, 142.8, 148.6, 154.0, 157.0])
IRON_A = 1 / (1 + (IRON / 2500) ** 1.2)
IRON_N = np.array([2, 0, 3, 1, 4, 5, 2, 0, 6, 3, 1, 7, 4, 8, 2, 0, 5, 9, 3, 10, 1, 6, 4, 7, 2, 0])           # how many times each one waves around the rim


def iron(r, N, ring=1.0, contact=.35, off=.015, noise=.4, slope=.9, tilt=0.0, spot=.30, chat=2, low=1.0):
    """Something hits the stove lid. ring 1 hangs free: hide behind it leaves a tenth of that. off is how far apart its pairs are, noise how rough
    the blow is (rust, lead), tilt how much of it goes to the high notes, low how much more its two lowest ones give."""
    n = len(IRON)
    f = np.concatenate([IRON * (1 - off * r.uniform(.4, 1, n)), IRON * (1 + off * r.uniform(.4, 1, n))])
    a = np.tile(IRON_A, 2) * r.uniform(1 - spot, 1 + spot, 2 * n) * (f / 1000) ** tilt * np.where(f < 900, low, 1)
    e = signal.fftconvolve(chatter(r, N, chat, 1.6), hertz(contact))[:N]
    k = min(N, ns(.020))
    e[:k] += r.standard_normal(k) * exp_env(k, .0016) * .08 * noise
    y = modal(e, f, decay_law(f, 1.15 * ring, 500, slope), a, N)
    return y / np.abs(y).max()


def buckle(r, z=1.0, ring=1.0, v=1.0):
    """The prong falls back on its brass frame, more than once."""
    N = ns(.20)
    y = np.zeros(N)
    f = np.array([1870, 2790, 4410, 6020, 8630, 11200]) * z * (1 + .012 * r.standard_normal(6))
    at, g = 0.0, 1.0
    for _ in range(4):
        add(y, hit(r, f, decay_law(f, .085 * ring, 3000, .6), np.array([.6, 1, .85, .7, .4, .25]) * r.uniform(.5, 1.3, 6), ns(.14), contact=.07, noise=.35, noise_ms=.3), at, g)
        at += r.uniform(.007, .019)
        g *= r.uniform(.35, .65)
    return y / np.abs(y).max() * v


def hide(r, N, tau=.016, lo=140, hi=1500):
    """Thick leather coming down flat: weight, a slap without an edge."""
    a = bp(r.standard_normal(N), lo, hi, 1) * exp_env(N, tau, .0015)
    b = bp(r.standard_normal(N), 900, 5200, 1) * exp_env(N, tau * .45, .0008)
    return a / np.abs(a).max() + b / np.abs(b).max() * .30


KNOCK = dict(ring=.32, contact=.60, off=.030, noise=.15, slope=.60, tilt=.25, chest=-9.0, L=(-19.0, -17.8))


@sfx(-18.0, ceil=-5, out=50)
def vest_up(r):
    """Hide that creaks as it is pulled straight, down it sits with its iron, a buckle chinks, and two knuckles ask the lid whether it will hold."""
    N = ns(.62)
    y = np.zeros(N)
    k = ns(.150)
    e = curve(k, [(0, .35), (.034, 1), (.066, .45), (.116, 1), (.138, .7), (.150, .1)])
    add(y, at_level(leather(r, .150, (24, 58, 112, 70), 1.25, e), -20.5))
    add(y, at_level(scrape(r, e, 420, 3600, 1300, .6), -28))
    T = .150
    add(y, at_level(wood(r, ns(.22), size=1.0, vel=1, hard=.40, ring=.7), -23), T)
    add(y, at_level(hide(r, ns(.12)), -21.5), T)
    add(y, at_level(iron(r, ns(.16), .09, 1.1), -25), T + .0008)                     # the lid shifts inside its straps
    for d, L, z in ((.016, -25, 1.0), (.058, -30, 1.03), (.096, -35, .99)):
        add(y, at_level(buckle(r, z), L), T + d)
    s = KNOCK
    for at, L, c in zip((.300, .420), s["L"], (1.06, .94)):
        add(y, at_level(iron(r, ns(.19), s["ring"], s["contact"] * c, s["off"], s["noise"], s["slope"], s["tilt"]), L), at)
        add(y, at_level(hit(r, [148, 213, 305, 452], [.060, .052, .040, .028], [.8, 1, .9, .6], ns(.12), contact=1.6, noise=.4, noise_ms=2), L + s["chest"]), at)     # and the hide behind it
    return small_room(y, -17, .3)[:N]


CLANG = dict(ring=3.8, contact=.117, slope=1.05, tilt=.72, low=1.8, noise=2.0, off=.0141, free=.22, hold=.10, L=-12.0, thump=-15.9)
# what is left of the ball, and a splinter of it: how high each one sings when it leaves, how soon the air has halved its speed, how loud it is, how
# fast it is far away, and turns a second, at first and at last
LEAD = dict(ball=(3550, .165, 0.0, .80, 66, 33), splinter=(6700, .115, -1.5, .95, 97, 58))
RICO = dict(mach=.85, parts=((1, 1.0), (1.36, .24), (2.07, .20), (2.95, .10)), air=.30, soft=16, uneven=.11, sway=.040, wob=.86, wind=-10.0, wide=.62, up=.010, near=.36,
            slap=(.093, -13.0), late=.105, L=-10.6, wet=-16.0)


def whine(r, N):
    """The ball goes off flattened, end over end, and sings as any edge does in a wind: as high as it is fast. The air stops it all the more the faster
    it goes, so the note falls at once and then slower and slower, and lower still because it is leaving. Every edge of it has a note of its own, none of
    them in tune with another, and each half turn cuts them all short. Whatever broke off goes its own way, and is gone sooner."""
    s = RICO
    t = tt(N)
    out = np.zeros(N)
    for high, drag, loud, away, fast, slow in LEAD.values():
        v = 1 / (1 + t / drag)
        f = high * v * (1 + s["mach"]) / (1 + s["mach"] * v) * 2 ** (wander(r, N, 8, .030) + wander(r, N, 55, .020))
        roll = 2 * np.pi * np.cumsum(np.geomspace(fast, slow, N) * (1 + wander(r, N, 9, s["uneven"]))) / SR
        y = np.zeros(N)
        for q, g in s["parts"]:
            b = lp(r.standard_normal((2, N)), s["soft"] * q, 2)
            b = (b[0] + 1j * b[1]) / b.std() / np.sqrt(2)
            own = f * q * (1 + s["sway"] * np.sin(roll + 2 * q)) * 2 ** wander(r, N, 5, .010 * (q > 1))
            y += g * np.real((1 - s["air"] + s["air"] * b) * np.exp(2j * np.pi * np.cumsum(own) / SR)) * (own < 15000)
        cut = (1 - s["wob"] * (.5 + .5 * np.cos(roll)) ** 1.4) * np.clip(1 + wander(r, N, 14, .16), .3, 2)
        w = stft_mask(r.standard_normal(N), lambda q, u: np.exp(-.5 * (np.log2(np.maximum(q, 30) / np.interp(u[0], t, f)[None]) / s["wide"]) ** 2), 512, 128)
        out += (y / y.std() * cut + w / w.std() * db(s["wind"]) * (1.5 - cut)) * (1 + t / s["near"]) ** -away * db(loud)
    out *= 1 - np.exp(-t / s["up"])
    out = stft_mask(out, lambda q, u: 1 / np.sqrt(1 + (q / np.interp(u[0], [0, .25, N / SR], [13000, 7500, 2400])[None]) ** 4), 512, 128)       # far away already
    return add(out, lp(out, 2600, 1), s["slap"][0], db(s["slap"][1])) * np.sin(np.pi / 2 * np.clip((N / SR - t) / .55, 0, 1)) ** 1.5      # and the wall that heard it go


@sfx(-10.0, ceil=-5.6, out=160)
def vest_hit(r):
    """Goes under the shot, and is what is left when it clears: lead on thick iron, and the ball that whistles off into the dark. Any child who saw a
    western knows what that means: nobody was hit."""
    N = ns(1.20)
    y = np.zeros(N)
    s = CLANG
    add(y, at_level(scrape(r, curve(ns(.044), [(0, .6), (.006, 1), (.044, .1)]), 300, 2600, 900, .5), -36))                              # into the hide
    T = .045
    k = N - ns(T)
    a = iron(r, k, s["ring"], s["contact"], s["off"], s["noise"], s["slope"], s["tilt"], chat=5, low=s["low"])
    add(y, at_level(a * np.exp(-np.clip(tt(k) - s["free"], 0, None) / s["hold"]), s["L"]), T)       # it jumps and rings, and falls back on the hide, which shuts it up
    add(y, at_level(hit(r, [96, 151, 224, 331], [.13, .11, .08, .06], [.9, 1, .8, .5], ns(.3), contact=2.2, noise=.5, noise_ms=4), s["thump"]), T + .0008)     # and the chest behind it
    q = RICO
    k = N - ns(T + q["late"])
    w = at_level(whine(r, k), q["L"])
    add(y, w, T + q["late"])
    add(y, mono(verb(w, "room", wet_db=q["wet"], dry_db=None, tail=.6))[:k], T + q["late"])
    return small_room(y, -18, .4)[:N]


DROP = dict(rub=-25.0, low=290, high=4200, creak=-26.0, rate=125, rim=-29.0, dull=.035, chink=-30.0, edge=-27.5, boom=-22.0, size=2.1, flop=-21.0, slack=.013, clank=-17.0, ring=.15, cut=1600, wet=-7.0, far=-21.5)


@sfx(-19.5, ceil=-6, out=80)
def vest_drop(r):
    """It slides over the edge of the table, hide and iron, and lands a long way down."""
    N = ns(.50)
    s = DROP
    y = np.zeros(N)
    k = ns(.27)
    e = curve(k, [(0, .2), (.050, .8), (.150, 1), (.225, .7), (.270, 0)])
    add(y, at_level(scrape(r, e, s["low"], s["high"], (s["low"] * s["high"]) ** .5, .6), s["rub"]))                                      # hide on wood
    add(y, at_level(leather(r, .27, (s["rate"] * .65, s["rate"] * 1.4, s["rate"]), 1.4, e), s["creak"]))
    add(y, at_level(modal(scrape(r, e, 200, 3000, 500, .8), IRON[:9], decay_law(IRON[:9], s["dull"], 500, .9), IRON_A[:9], k), s["rim"]))      # and the lid scrapes on it
    add(y, at_level(buckle(r, 1.02), s["chink"]), .038)
    add(y, at_level(iron(r, ns(.12), s["dull"], .6), s["edge"]), .205)               # its rim goes over the edge
    add(y, at_level(wood(r, ns(.10), size=1.0, vel=1, hard=.5, ring=.6), s["edge"] - 2), .205)
    add(y, at_level(buckle(r, .97), s["chink"] - 2), .232)
    a = np.zeros(ns(.30))
    add(a, at_level(wood(r, ns(.25), size=s["size"], vel=1, hard=.30, ring=1.0), s["boom"]))
    add(a, at_level(hide(r, ns(.15), s["slack"], 110, 1000), s["flop"]))
    add(a, at_level(iron(r, ns(.25), s["ring"], 1.0), s["clank"]), .003)
    add(a, at_level(iron(r, ns(.15), s["ring"] * .7, .8), s["clank"] - 6), .062)
    a = lp(a, s["cut"], 1)
    far = mono(verb(a, "room", wet_db=s["wet"], dry_db=0, tail=.5))
    add(y, at_level(far, s["far"])[: N - ns(.335)], .335)
    return small_room(y, -17, .3)[:N]


SPIN = dict(start=8.6, bend=.50, top=42, t60=.24, slope=.20, click=.17, roll=.72, deep=.80, wood=-22.9, lo=3200, hi=600, wide=1.74, floor=.10, wave=.79, free=.70, oak=-12.0, wow=.39,
            soft=-10.0, L=-18.0)


@sfx(-17.5, ceil=-5, out=35)
def vest_fall(r):
    """Nothing hit it. The fright was enough: a buckle gives, the iron drops out, and there it stays, turning on its rim, faster and faster, lower and
    lower, as stove lids do."""
    N = ns(1.00)
    t = tt(N)
    y = np.zeros(N)
    s = SPIN
    add(y, at_level(buckle(r, 1.0, .8), -21))
    add(y, at_level(leather(r, .085, (60, 150, 240), .9, exp_env(ns(.085), .030)), -27), .002)                                           # the strap runs out of it
    for at, L, q in ((.109, -16.5, 1.0), (.218, -19.5, .85)):
        add(y, at_level(iron(r, ns(.40), s["free"] * q, .50, noise=.6), L), at)
        add(y, at_level(wood(r, ns(.22), size=1.0, vel=1, hard=.55, ring=.8), L + s["oak"]), at)
    # then it rolls on its rim. The point where it touches runs around it, closer and closer to a hum, and every note is louder or softer as that
    # point passes one of its waves: that, and the side that is still in the air, is what makes a lid say wom, wom
    t0, T = .285, .950
    left = np.clip(T - t, .0008, None)
    rate = np.where(t < t0, 0, np.minimum(s["start"] * ((T - t0) / left) ** s["bend"], s["top"])) * (t < T)
    ph = np.cumsum(rate) / SR
    on = (t >= t0) * (t < T) * np.clip((t - t0) / .02, 0, 1)
    x = np.zeros(N)
    k = np.concatenate([[ns(t0)], np.flatnonzero(np.diff(np.floor(ph)) > 0)])
    x[k] = 1 + .12 * r.standard_normal(len(k))                                       # where the casting has a lump it knocks, once a turn
    x = signal.fftconvolve(x, hertz(1.1))[:N]
    x = x / x.std()
    wob = (.5 + .5 * np.cos(2 * np.pi * ph)) ** 1.5
    n = bp(r.standard_normal(N), 180, 4500, 1) * ((1 - s["deep"]) + s["deep"] * wob) * on
    ex = x * s["click"] + n / n.std() * s["roll"]
    turn = 2 * np.pi * ph
    m = np.zeros(N)
    for f, a, w in zip(IRON, IRON_A, IRON_N):
        for q in (.987, 1.012):
            m += modal(ex * (1 - s["wave"] + s["wave"] * np.cos(w * turn + r.uniform(0, 6.28))), [f * q], decay_law(f, s["t60"], 500, s["slope"]), a, N)
    mouth = np.interp(t, [t0, .6, .85, T], [s["lo"], (s["lo"] * s["hi"]) ** .5 * 1.15, s["hi"] * 1.15, s["hi"]]) * 2 ** (s["wow"] * np.cos(turn))          # it opens to one side, and closes
    m = stft_mask(m, lambda q, u: s["floor"] + np.exp(-.5 * (np.log2(np.maximum(q, 30) / np.interp(u[0], t, mouth)[None]) / s["wide"]) ** 2), 512, 128)
    calm = db(np.interp(t, [t0, T], [0, s["soft"]]))                                 # it has less and less to fall
    add(y, at_level(m * calm, s["L"]))
    add(y, at_level(modal((x * .7 + n / n.std() * .3) * on * calm, OAK[1:9], .060, [.8, 1, 1, 1, .9, .7, .5, .3], N), s["wood"]))
    add(y, at_level(iron(r, ns(.05), .06, .9), -23), T - .003)                       # flat at last
    add(y, at_level(wood(r, ns(.05), size=.9, vel=1, hard=.45, ring=.5), -22), T - .003)
    return small_room(y, -17, .25)[:N]

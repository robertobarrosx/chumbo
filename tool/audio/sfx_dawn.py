"""CHUMBO: the night ends. What only those hear who beat the house at the bottom of its cellar. Same materials and same room as sfx.py.

One file for each thing that happens in lib/stage/scenes_dawn.dart, recorded over its times: the last flame goes out at 0, and there is a dawn_hush.
Moments (seconds from the start of each file; when the scene starts it in brackets):
  dawn_hush (0.00) everything has been drawn in by .360, and from .50 on there is nothing at all
  dawn_climb (1.60) a step at 0, .700, 1.320, 1.860, 2.320, 2.720, 3.060 and 3.340; the fires leave their wicks at 3.560 and meet at 3.800
  dawn_burst (5.40) the leather shuts at .460, the cord of the lamp snaps at .600, the slats give at .850 and turn from 1.190 to 2.040, and the
    three strokes of a wing are at 2.207, 2.500 and 2.793
  dawn_bed (6.00, a loop) nobody but the street and the walls for four seconds, while there is something to be said at the table
And when somebody asks for another match (lib/stage/choreography.dart, resetTable):
  dawn_shut the slats turn as fast as the picture has it, ever faster, and are shut at .500
"""
from sfx import *
from sfx_cellar import shaft
from sfx_house import lick, pop, top
from voices import bottle, cup, rub

# ---------------------------------------------------------------- nothing
GONE = .360


@sfx(-17.5, ceil=-5, out=40)
def dawn_hush(r):
    """The middle of the table breathes in, and takes the room with it: the flames, the light, the voice of the house. It goes faster and faster, from
    the walls to one point, and is cut off as if a door had shut on it. The nothing after it is the engine's: see `play` in lib/audio/audio.dart."""
    N = ns(.56)
    t = tt(N)
    u = np.clip(t / GONE, 0, 1)
    gate = np.clip((GONE - t) / .009, 0, 1)
    pull = np.expm1(3.0 * u) / np.expm1(3.0) * gate
    near = u ** 1.6                                                                  # 0 all around, 1 in the middle
    y = np.zeros((2, N))
    for f, octv, L in (((330, 620, 1500), 1.5, -20.0), ((1900, 3000, 5600), 1.2, -29.0)):
        air = lambda: sweep_bp(r.standard_normal(N), [0, .20, GONE], f, octv, 512, 128)
        one, two = air(), (air(), air())
        y += at_level(np.stack([one * np.sqrt(near) + side * np.sqrt(1 - near) for side in two]) * pull, L)
    # the house: two metres of pipe with nobody left to blow it. It runs down as it goes, an octave in a third of a second
    f = 73.4 * 2 ** (-u ** 2.2)
    ph = 2 * np.pi * np.cumsum(f) / SR
    odd = np.arange(1, 26, 2)
    rough = 1 + .5 * wander(r, N, 60)
    h = sum(k ** -.35 * np.exp(-k / 13) * np.sin(k * ph + k * k * .4) for k in odd) * rough
    y += at_level(stereo(h * curve(N, [(0, 0), (.05, .6), (.24, 1), (GONE - .01, .5), (GONE, 0), (.56, 0)])), -25)
    # what still rang in the cups comes back into them
    ring = np.zeros((2, ns(1.0)))
    for m, p in ((62, -.8), (65, .8), (68, -.5), (71, .5), (74, 0)):
        add(ring, pan(mono(cup(r, m, 1.0, .8, .4, .6)), p), 0)
    ring = reverse_swell(ring[:, : ns(GONE)], 9)
    y[:, : ring.shape[-1]] += at_level(ring, -25)
    # the flames, all of them, the farthest ones last
    for i, (at, p) in enumerate(((.150, .5), (.200, -.5), (.238, .75), (.266, -.7), (.288, .35), (.306, -.3), (.318, .1))):
        add(y, pan(at_level(pop(r, ns(.12), .9, .30, .5, .012), -33 + i) * np.clip((GONE - at - tt(ns(.12))) / .012, 0, 1), p), at)
    add(y, stereo(at_level(thump(r, ns(.09), 150, 62, .010, .016), -25)), GONE - .004)
    return fit(verb(y, "room", -24, tail=.10), N) * np.clip((.48 - t) / .05, 0, 1)


# ---------------------------------------------------------------- eight steps
STEPS = (0, .700, 1.320, 1.860, 2.320, 2.720, 3.060, 3.340)
LEAP, MEET = 3.560, 3.800
# The tune of the menu, that all night long went up to the A, leaned on the B flat, sank to the G sharp and fell back. The G sharp is taken an octave
# up this time, and from there it does not fall: it gets to the A, and goes on, one third after the other, to a chord that has only one way out.
CLIMB = (62, 69, 70, 80, 81, 85, 88, 91)


def gold(r, N, e, rough=1.0):
    """A flame that burns yellow: wider than the gas of the house and never even, with wax spitting in it."""
    am = np.clip(1 + rough * (wander(r, N, 9, .28) + wander(r, N, 3, .22)), .1, 2.6)
    y = top(bp(r.standard_normal(N), 130, 720, 1) * am) + .16 * top(bp(r.standard_normal(N), 1500, 5200, 1) * am ** 2)
    spit = modal(grains(r, N, 26 * np.clip(e, 0, 1) + .1, heavy=.7), [1700, 2900, 4700, 7200], [.006, .005, .004, .003], [.6, 1, .8, .4], N)
    return (y + .30 * top(spit)) * e


@sfx(-13.0, ceil=-3, out=500, q=6)
def dawn_climb(r):
    """A small flame at the bottom of a well comes up eight steps, and the well lets go of it. It is the piano of the bar that goes up with it, heard
    from down there at first, dull and out of tune; the two bottles that lost their breath all night against the table ask along with it what they
    always asked. On the fifth step the G sharp gets to its A, the ground moves from the D of every night to the A that leads out of it, and the walls
    are gone."""
    N = ns(4.90)
    t = tt(N)
    deep, near = np.zeros((2, N)), np.zeros((2, N))                                  # what the shaft answers, and what is already in the room

    def put(x, L, k, at, p=0.0):
        """On step k: the lower it is, the more of it is well and the less is air."""
        up = k / 7
        x = lp(pan(at_level(x, L), p), 1250 * 2 ** (4 * up), 1)
        add(deep, x, at, 3 - 2.9 * up)
        add(near, x, at)

    until = lambda x, at, end, s=.09: x * np.clip((end + s - at - tt(x.shape[-1])) / s, 0, 1)
    for k, (at, m) in enumerate(zip(STEPS, CLIMB)):
        up, side = k / 7, (-1 if k % 2 else 1) * (.08 + .32 * k / 7)
        L = -22.5 + 6.5 * up + (2.4, 2.4, 2.2, 0, 0, 0, 0, 0)[k]                     # the first ones have the leather over them
        leans = STEPS[4] if k in (2, 3) else MEET                                    # the two that lean on the A do not stay once it is there
        if k:                                                                        # it lets go, and is there with the note
            d = (at - STEPS[k - 1]) * .55
            f = 420 * 2 ** (1.7 * up)
            put(swish(r, d + .03, (f, f * 1.4, f * 2.4), 1.3, .88, 2.2), L - 9, k, at - d, side * .5)
        put(until(piano(r, m, MEET - at, .50 + .38 * up, rot=8 - 6 * up, release=.12, bright=.85 + .35 * up), at, leans), L, k, at, side * .4)
        if k > 2:
            put(until(piano(r, m - 12, MEET - at, .46 + .34 * up, rot=8 - 6 * up, release=.12, bright=.85), at, leans), L - 4, k, at, -side * .4)
        put(until(cup(r, m, 2.6, .85, .30 + .60 * up, .75), at, leans), L - 3.5 + 2.5 * up, k, at, side)
        put(until(cup(r, m + 12, 1.8, .85, .45 + .50 * up, .6), at, leans), L - 9 + 7.5 * up + (0 if k else 5.5), k, at, -side)
        put(pop(r, ns(.40), 1.0 + .9 * up, .8, .55), L - 3, k, at)
        put(lick(r, .9 + .5 * up), L - 8, k, at)
        n = ns(LEAP - at + .02)                                                      # and it stays there, burning
        put(gold(r, n, np.clip(tt(n) / .05, 0, 1) * (.45 + .55 * np.exp(-tt(n) / .30))), L - 11 + 3 * up, k, at, side)
    # the two of them. One keeps the D, and lets it down to the C sharp when it is time; the other one goes the way of the tune
    for who, m, a, b, v, k in ((-.45, 62, 0, STEPS[5] - .05, .72, 0), (-.45, 61, STEPS[5], MEET, .92, 5),
                               (.45, 69, STEPS[1], STEPS[2] - .04, .76, 1), (.45, 70, STEPS[2], STEPS[3] - .04, .82, 2), (.45, 68, STEPS[3], STEPS[4] - .04, .88, 3), (.45, 69, STEPS[4], MEET, .95, 4)):
        put(bottle(r, m, b - a + .05, v, attack=.7), -24.5 + .7 * k, k, max(0, a - .05), who)
    # the piano has two hands, once there is a room around it
    for k, notes in ((4, (57, 45, 33)), (5, (64, 57)), (6, (69, 61)), (7, (73, 64, 55, 45, 33))):
        for i, m in enumerate(notes):
            put(piano(r, m, MEET - STEPS[k] - .01, .56 + .05 * k - .04 * i, rot=4, release=.12, bright=.95), -25.5 + 1.0 * (k - 4), 6, STEPS[k] + .004 * i)
    for m, a, b, L in ((38, 0, 2.30, -31), (50, 0, 2.30, -31), (56, 1.80, 2.30, -31), (45, 2.24, MEET, -27.5), (52, 2.24, MEET, -28.5), (57, 2.24, MEET, -28.5), (61, 2.66, MEET, -27.5), (64, 2.98, MEET, -26.5), (67, 3.26, MEET, -26)):
        x = bowed(r, m, b - a, min(.9, (b - a) * .7), .10, bright=.6, ratios=(1, 2, 3.0, 4.1, 5.4), shimmer=.45, width=.7)
        put(x * np.linspace(.35, 1, x.shape[-1]) ** 1.6, L, 2 if b < 3 else 6, a)
    # all of them go round once, and in
    k = ns(MEET - LEAP + .02)
    u = tt(k) / (MEET - LEAP)
    fly = sweep_bp(r.standard_normal(k), [0, MEET - LEAP], [700, 4600], 1.8, 512, 128) * np.clip(u, 0, 1) ** 1.5
    spin = np.sin(2 * np.pi * (1.0 * u + 1.6 * u ** 2))
    add(near, at_level(np.stack([fly * (1 + .7 * spin), fly * (1 - .7 * spin)]), -18), LEAP)
    sun = np.zeros((2, ns(1.4)))
    for m, v in ((57, .6), (62, .6), (66, .6), (69, .6), (74, .6), (78, .6), (86, .5)):
        add(sun, piano(r, m, 1.2, v, rot=3), 0)
        add(sun, cup(r, m + 12, 1.2, v, .5, .7), 0, .6)
    sun = reverse_swell(verb(sun, "hall", 0, -8, tail=1.0)[:, : ns(.62)], 6)
    add(near, at_level(sun, -19), MEET - sun.shape[-1] / SR)                         # the chord is on its way before it is there
    stop = np.clip((MEET + .004 - t) / .022, 0, 1)
    deep, near = deep * stop, near * stop
    y = near + stereo(at_level(lp(signal.fftconvolve(mono(deep), shaft(1.6))[:N], 2400, 1), lfast(deep) - 6))
    y += fit(verb(near, "dark", -13, None, tail=1.6), N) + fit(verb(near, "room", -17, None, tail=.4), N)
    return y * curve(N, [(0, 1), (MEET, 1), (MEET + .30, .45), (4.9, 0)])


# ---------------------------------------------------------------- and it is over
SHUT, SNAP, GIVE, TURN, STILL, PASSES, SAYS = .460, .600, .850, 1.190, 2.040, 2.060, 3.110


def cord(r):
    """The pull cord of an old lamp: beads run through their hole, the switch snaps over with the whole tin shade behind it, and the end of it
    swings against the glass."""
    y = np.zeros(ns(.85))
    T = .060
    for i in range(7):
        add(y, brass(r, ns(.03), size=.60, vel=.10 + .03 * i, ring=.25), .004 + .0075 * i)
    add(y, at_level(steel(r, ns(.05), size=.50, vel=1, ring=.25), -24), T - .014)    # the spring is wound
    add(y, at_level(steel(r, ns(.12), size=.62, vel=1, ring=.45, tilt=.15), -16), T)  # and goes over
    add(y, at_level(plastic(r, ns(.05), size=.95, vel=1, hard=.85), -20), T)
    f = np.array([412, 668, 1034, 1391, 1822, 2517, 3390])
    add(y, at_level(hit(r, np.concatenate([f, f * 1.007]), np.tile([.26, .24, .20, .17, .13, .10, .07], 2), np.tile([.7, 1, .9, .8, .6, .4, .25], 2), ns(.5), contact=.25, noise=.4), -22), T + .0004)
    at, gap, v = T + .070, .085, 1.0
    while at < .74:
        add(y, brass(r, ns(.05), size=r.uniform(.55, .68), vel=.20 * v, ring=.35), at)
        if v > .3:
            add(y, glass(r, ns(.12), f0=2150 * r.uniform(.99, 1.01), vel=.10 * v, ring=.16, hard=.5), at + .003)
        at, gap, v = at + gap * r.uniform(.8, 1.2), gap * .93, v * .80
    return y


SLAT = np.array([612, 905, 1290, 1480, 2080, 2750, 3640, 5200])                      # all of them alike, and each of them struck somewhere else


def slat(r, v=1.0):
    """A strip of thin wood, as long as an arm, on the next one: one contact, a handful of notes, and gone."""
    y = hit(r, SLAT * (1 + .012 * r.standard_normal(8)), .036 * (SLAT / 900) ** -.7, r.uniform(.25, 1, 8) * np.array([.8, 1, 1, .9, .7, .5, .35, .2]), ns(.07), contact=.16, noise=.30, noise_ms=.5)
    return v * y / np.sqrt((y[: ns(.03)] ** 2).mean())


def slats(r, N, moves):
    """A wooden blind: two dozen slats on their tapes. moves = [(start, seconds, how far, shape)]: they tick over one after the other, as fast as the
    hand on the cord goes, and the tapes creak."""
    y = np.zeros(N)
    for a, d, far, ease_ in moves:
        n = int(26 * far)
        u = np.linspace(0, 1, 400)
        for i, at in enumerate(np.interp((np.arange(n) + .5) / n, ease_(u), u)):
            v = r.uniform(.45, 1) * (.6 + .4 * np.sin(np.pi * at))
            add(y, slat(r, v), a + d * at + r.normal(0, .003))
            if r.random() < .45:                                                     # and against the frame
                add(y, wood(r, ns(.09), size=.52, vel=.5 * v, hard=.55, ring=.6), a + d * at + r.uniform(.004, .012))
        k = ns(d)
        x = np.arange(k) / k
        v = np.clip(np.gradient(ease_(x)) * k, 0, None) / 3
        add(y, scrape(r, v * np.clip(1 + wander(r, k, 18, .4), .1, 2), 900, 5200, 1500, .6) * .10, a)
        add(y, creak(r, d, (60, 130, 85), [720, 1180, 1690, 2600], .016, [1, .8, .5, .3], .12, v) * .10, a)
    return y


def wings(r, beats):
    """A pigeon that slept on the sill goes by the window. beats = [(second, how loud, from which side), ...], each one in the middle of a stroke:
    a big soft push of air with a slap in it, and between two of them the feathers whistle."""
    y = np.zeros((2, ns(beats[-1][0] + .30)))
    for i, (at, v, p) in enumerate(beats):
        k = ns(.17)
        e = curve(k, [(0, 0), (.040, .55), (.056, 1), (.085, .40), (.170, 0)])
        z = top(sweep_bp(r.standard_normal(k), [0, .056, .17], [420, 1050, 480], 2.0, 512, 128) * e)
        z += .65 * top(bp(r.standard_normal(k), 130, 430, 1) * e ** 1.5)
        z += .30 * top(sweep_bp(r.standard_normal(k), [0, .056, .17], [2600, 4200, 2400], 1.4, 512, 128) * e ** 2.5)
        add(y, pan(z, p), max(0, at - .056), v)
        s = ns(.085)
        w = sweep_bp(r.standard_normal(s), [0, .085], [2100, 2900], .55, 512, 128) * np.sin(np.pi * np.arange(s) / s) ** 2
        add(y, pan(top(w), p), at + .095, .13 * v)
    return y


def call(r, words, parts, z=1.0, rasp=.3, buzz=0.0, edge=.10, rolls=130):
    """A bird. words = [(second, how long, ((part of it, Hz), ...), loudness), ...]: each one is a line drawn on the air, and `parts` is how much there
    is of every harmonic of it. A syrinx is never steady: `rasp` is how far it shakes, `buzz` how rough its loud parts are, so many times a second."""
    y = np.zeros(ns(max(w[0] + w[1] for w in words) + .02))
    for at, d, pts, v in words:
        N = ns(d)
        u = tt(N) / d
        f = np.exp(np.interp(u, [p[0] for p in pts], np.log([p[1] * z for p in pts])))
        f = ndimage.uniform_filter1d(f, max(3, ns(min(.016, d * .12))), mode="nearest") * (1 + .004 * rasp * wander(r, N, 70))
        ph = 2 * np.pi * np.cumsum(f) / SR + r.random() * 6
        x = sum(a * np.sin(h * ph + h) for h, a in enumerate(parts, 1)) * np.clip(1 + rasp * .25 * wander(r, N, 24), .2, 2)
        if buzz:
            x *= 1 - buzz * (.5 + .5 * np.sin(2 * np.pi * np.cumsum(rolls * (1 + wander(r, N, 9, .10))) / SR))
        a = np.clip(np.minimum(u, 1 - u) / edge, 0, 1)
        add(y, x * np.sin(np.pi / 2 * a) ** 1.5 * (.75 + .25 * np.sin(np.pi * u)), at, v)
    return y


BEM_TE_VI = ((0, .105, ((0, 1540), (.45, 1900), (1, 1620)), .75), (.245, .072, ((0, 1880), (.25, 1840), (1, 1320)), .70),
             (.352, .270, ((0, 1360), (.25, 1700), (.45, 1770), (.72, 1700), (1, 1430)), 1.0))


def bemtevi(r, z=1.0):
    """Pitangus sulphuratus, who says his own name: bem, te, VI. He shouts it, and what carries is an octave over the note."""
    return call(r, BEM_TE_VI, (.22, 1, .24, .07, .02), z, .5, .22, .16)


def outside(y, fc=5200.0, wet=-9.0):
    """What comes from the street: walls answer it out there, and it gets in between the slats."""
    y = stereo(y)
    ir = diffuse_ir(1.1, (.5, .6, .8, .9, .8, .55, .3, .15), 4500, .012, 21)
    return lp(y + signal.fftconvolve(y, ir, axes=-1)[:, : y.shape[-1]] * db(wet), fc, 1)


@sfx(-10.0, ceil=-1.8, out=900, q=6)
def dawn_burst(r):
    """The whole night was in D minor. Here is the major third: all the fire of the stairs bursts over the table, and under it, over it and in it a
    chord opens that has been owed since the title screen. The leather shuts, somebody pulls the cord of the lamp, and the light goes on without it:
    the slats turn, a pigeon that slept on the sill goes, and somebody out there says his name."""
    N = ns(5.6)
    t = tt(N)
    y, hall = np.zeros((2, N)), np.zeros((2, N))
    # fire
    k = ns(1.6)
    tk = tt(k)
    boom = np.sin(2 * np.pi * np.cumsum(41 + 58 * np.exp(-tk / .045)) / SR) * np.exp(-tk / .19) * (1 - np.exp(-tk / .003))
    add(y, stereo(at_level(sat(boom * 1.5, 2.6, bias=.15), -17)), 0)
    for c in range(2):
        body = sweep_bp(r.standard_normal(k), [0, .06, .30, 1.6], [900, 1500, 620, 260], 3.0, 512, 128) * (.75 * np.exp(-tk / .085) + .25 * np.exp(-tk / .34)) * (1 - np.exp(-tk / .004))
        edge = bp(r.standard_normal(k), 2600, 11000, 1) * (np.exp(-tk / .030) + .30 * np.exp(-tk / .20)) * (1 - np.exp(-tk / .0015))
        y[c, :k] += at_level(body, -14.5) + at_level(edge, -19.5)
    # it flies apart, to all sides, and whatever has a wick catches
    k = ns(.34)
    u = tt(k) / .34
    for p in (-1, 1):
        add(y, pan(at_level(sweep_bp(r.standard_normal(k), [0, .24, .34], [1600, 3800, 5200], 1.5, 512, 128) * np.sin(np.pi * u ** .6) ** 1.4, -22), p * .85), .015)
    for at, p in ((.040, -.5), (.066, .55), (.098, -.7), (.131, .7), (.170, -.3), (.214, .35)):
        add(y, pan(at_level(pop(r, ns(.30), 1.5, .5, .4), -24), p), at)
    spit = np.zeros((2, N))
    for at in np.concatenate([r.exponential(.16, 120), .25 + r.exponential(.45, 50)]):
        if at < 2.2:
            add(spit, pan(modal(hertz(.06), r.uniform(1500, 8000) * np.array([1, 1.7]), .004, [1, .6], ns(.03)), r.uniform(-.95, .95)), at, r.uniform(.1, 1) ** 2 * np.exp(-at / .9))
    y += at_level(spit, -24)
    # and the chord
    ch = np.zeros((2, N))
    for i, (m, v) in enumerate(((26, .92), (38, .95), (45, .80), (50, .80), (57, .74), (62, .80), (66, .86), (69, .80), (74, .86), (78, .92), (81, .80), (86, .90))):
        add(ch, piano(r, m, 3.6, v, rot=2.6, release=1.2, bright=1.15), .0025 * i, .8 if m < 40 else 1)
    hall += at_level(ch, -13.5)
    cups = np.zeros((2, N))
    for m, v, p, at in ((74, .8, -.3, 0), (78, .9, .3, .004), (81, .8, -.55, .016), (86, 1.0, 0, .010), (90, 1.0, .5, .030), (93, .7, -.7, .055), (98, .6, .7, .085)):
        add(cups, pan(mono(cup(r, m, 4.2, v, .92, .9)), p), at)
    hall += at_level(cups, -17.5)
    pair = np.zeros((2, N))
    for m, p in ((66, -.45), (74, .45), (69, -.2), (78, .25)):                       # the two of them, one breath
        add(pair, pan(bottle(r, m, 1.5, 1.0, release=.9, attack=.45), p), 0)
    hall += at_level(pair * curve(N, [(0, 1), (.35, 1), (.95, .30), (2.4, 0), (5.6, 0)]), -19)
    horns = np.zeros((2, N))
    for m, g in ((38, 1), (45, .9), (50, .9), (54, .75), (57, .8), (62, .8), (66, .6)):
        add(horns, low_brass(r, m, 1.15, .10, 1.5, bright=.80, growl=0), 0, g)
    hall += at_level(horns * curve(N, [(0, .5), (.24, 1), (.40, .80), (.85, .26), (1.9, .12), (2.6, 0), (5.6, 0)]), -14.5)
    # the light that comes in between the slats: the same chord, much higher, made of nothing
    air = np.zeros((2, N))
    for m, a, g in ((81, .75, 1), (86, .95, .8), (90, 1.25, .7), (93, 1.55, .5), (74, .85, .7)):
        add(air, rub(r, m, 1.9, .7, attack=.9, release=1.6, turn=.9, wet=.5), a, g)
    for m, g in ((50, 1), (57, .8), (62, .8), (66, .8), (69, .6)):
        add(air, bowed(r, m, 1.8, 1.1, 1.7, bright=.5, ratios=(1, 2, 3.0, 4.1), shimmer=.5, width=.9), .70, .8 * g)
    hall += at_level(air, -25)
    # the leather comes round under it and falls into its seat
    add(y, stereo(at_level(wood(r, ns(.40), size=1.7, vel=1.1, hard=.30, ring=.75), -18)), SHUT)
    add(y, stereo(at_level(thump(r, ns(.4), 108, 48, .020, .055), -21)), SHUT)
    add(y, stereo(at_level(leather(r, .26, (80, 40, 18), 1.5), -29)), SHUT + .04)
    # the lamp
    add(y, pan(at_level(cord(r), -16.5), .12), SNAP - .060)
    # the day
    add(y, pan(at_level(slats(r, ns(1.45), ((0, .14, .22, lambda v: 1 - (1 - v) ** 3), (TURN - GIVE, STILL - TURN, .78, lambda v: np.where(v < .5, 4 * v ** 3, 1 - (2 - 2 * v) ** 3 / 2)))), -23.5), -.35), GIVE)
    add(y, pan(at_level(wood(r, ns(.12), size=.40, vel=1, hard=.7, ring=.7), -24), -.35), STILL)
    w = np.zeros((2, N))
    add(w, wings(r, [(.147, .8, -.5), (.440, 1.0, 0), (.733, .7, .5)]), PASSES)      # at its widest, as its shadow is on the table
    y += at_level(outside(w, 4600, -10), -22)
    b = np.zeros((2, N))
    add(b, pan(bemtevi(r), .45), SAYS)
    y += at_level(outside(b, 5600, -6), -21)                                         # between two candles
    y += hall + fit(verb(hall, "hall", -11, None, tail=2.6), N) + fit(verb(y, "room", -14, None, tail=.5), N)
    return y * curve(N, [(0, 1), (3.6, 1), (5.6, 0)])


SHUTS = .500


@sfx(-19.0, ceil=-5, out=220)
def dawn_shut(r):
    """Whoever wants another one lets the blind down, for that is a thing for the night: the slats go over one after the other, faster and faster, and
    all of them fall shut on the day. The rail knocks twice more, and the cord goes on swinging against the wall in the dark."""
    y = np.zeros(ns(1.12))
    add(y, at_level(plastic(r, ns(.05), size=.95, vel=1, hard=.6), -29), 0)          # the knob, as a hand takes it
    add(y, at_level(slats(r, ns(.62), ((0, SHUTS, 1, lambda v: v * v),)), -21))
    for at, v in ((SHUTS, 1), (.587, .30), (.649, .15)):
        for i in range(9 if v == 1 else 3):                                          # each of them on the next one
            add(y, at_level(slat(r), -22) * v * r.uniform(.5, 1.1), at + (r.uniform(.001, .010) if i else 0))
        add(y, at_level(wood(r, ns(.22), size=.48, vel=1, hard=.85, ring=.6), -19) * v, at)
        add(y, at_level(thump(r, ns(.16), 150, 84, .012, .030), -27) * v, at)
    for at, v in ((.742, 1), (.866, .60), (.978, .34)):
        add(y, at_level(plastic(r, ns(.05), size=.95, vel=1, hard=.7), -31) * v, at)
    y = pan(y, -.35)                                                                 # where the sun came from
    return fit(verb(y, "room", -15, tail=.4), ns(1.12))


# ---------------------------------------------------------------- and it is day
# Turdus rufiventris, who sings before anybody is up: round whistled notes, two and a half in a second, each of them said once or twice and then never
# again. They stand on the notes of the chord that let him in: A, B, D, E, F sharp.
A6, B6, D7, E7, FIS7 = 1760, 1976, 2349, 2637, 2960
FIRST = ((0, .22, ((0, 2420), (.2, D7), (.8, D7), (1, 2230)), .70), (.41, .20, ((0, 2080), (.4, 2790), (1, D7)), 1.0), (.80, .26, ((0, 2740), (.3, E7), (.42, B6), (1, B6)), .90),
         (1.23, .24, ((0, 1700), (.2, A6), (1, A6)), .55), (1.62, .24, ((0, 3060), (.25, D7), (.5, B6), (1, 1960)), 1.0), (2.03, .18, ((0, 2100), (.45, 2820), (1, 2380)), .80),
         (2.41, .26, ((0, 2740), (.3, E7), (.42, B6), (1, B6)), .90), (2.84, .24, ((0, 1700), (.2, A6), (1, A6)), .60), (3.26, .15, ((0, B6), (.5, 2050), (1, D7)), .75),
         (3.60, .022, ((0, 3150), (1, 2700)), .35), (3.665, .022, ((0, 3150), (1, 2700)), .40), (3.90, .28, ((0, 2280), (.15, D7), (.85, D7), (1, 2300)), 1.0),
         (4.34, .22, ((0, 3020), (.3, 2420), (.6, B6), (1, B6)), .75), (4.80, .30, ((0, 1810), (.2, A6), (1, 1700)), .45))
AGAIN = ((0, .28, ((0, 1700), (.15, A6), (1, A6)), .60), (.43, .17, ((0, B6), (.5, 2500), (1, E7)), .90), (.80, .17, ((0, B6), (.5, 2500), (1, E7)), .95),
         (1.20, .27, ((0, FIS7), (.35, FIS7), (.5, D7), (1, D7)), 1.0), (1.66, .20, ((0, 2160), (.4, 2700), (1, 2010)), .75), (2.03, .24, ((0, 1900), (.2, B6), (1, B6)), .65),
         (2.46, .20, ((0, 2160), (.4, 2700), (1, 2010)), .85), (2.86, .022, ((0, 2900), (1, 3300)), .35), (2.92, .022, ((0, 2900), (1, 3300)), .35),
         (3.17, .30, ((0, E7), (.3, E7), (.45, B6), (.8, B6), (1, A6)), .95), (3.66, .23, ((0, D7), (1, D7)), .60), (4.05, .23, ((0, 2900), (.3, 2300), (1, B6)), .50))


def sabia(r, verse, z=1.0):
    return call(r, verse, (1, .055, .018), z, .30, 0, .14)


def pardal(r):
    """Passer domesticus, on the wire over the door, and he is not singing: he is talking. No two of them alike."""
    a, b, c = 3500 * r.uniform(.93, 1.08), 4700 * r.uniform(.92, 1.08), 2900 * r.uniform(.92, 1.10)
    return call(r, ((0, r.uniform(.055, .095), ((0, a), (.22, b), (.5, b * .93), (1, c)), 1),), (1, .30, .12), 1, .8, .35, .18)


def fogo_apagou(r, z=1.0):
    """Columbina squammata, a dove as small as a fist. People hear words in it, and they are true this morning: fo-go, a-pagou, the fire went out."""
    return call(r, ((0, .24, ((0, 880), (.25, 1010), (1, 770)), 1), (.475, .055, ((0, 960), (1, 920)), .7), (.62, .18, ((0, 1010), (.3, 980), (1, 730)), .95)), (1, .10, .03), z, .3, .55, .14, 27)


def broom(r, v=1.0):
    """Piassava on the cement of a sidewalk: a long stroke that opens as the bristles spread, and the short way back."""
    y = np.zeros(ns(1.0))
    for at, d, f, g in ((0, .43, (1500, 2300, 3400), 1.0), (.56, .20, (2600, 3300, 2500), .26)):
        k = ns(d * r.uniform(.94, 1.08))
        u = np.arange(k) / k
        e = np.clip(u / .22, 0, 1) ** 1.5 * np.clip((1 - u) / .16, 0, 1) ** .8 * (.75 + .5 * u) * np.clip(1 + wander(r, k, 22, .25), .2, 2)
        n = r.standard_normal(k) * .5 + grains(r, k, 5200, heavy=.7) * 1.6
        add(y, top(sweep_bp(n, np.linspace(0, d, 3), f, 2.4, 512, 128) * e), at + r.uniform(0, .02), g * v)
    return y


def whistled(r, notes, beat):
    """Whoever sweeps out there has a tune in his head. notes = [(beat, midi, how many beats, loudness), ...]: lips slide into each note and shake a
    little once they are there."""
    N = ns((notes[-1][0] + notes[-1][2]) * beat + .25)
    t = tt(N)
    m, e, long_ = np.full(N, float(notes[0][1]) - 1.2), np.zeros(N), np.zeros(N)
    last = m[0]
    for b, mid, d, v in notes:
        a, z = b * beat, (b + d) * beat
        u = np.clip((t - a + .02) / .065, 0, 1)
        m += (mid - last) * u * u * (3 - 2 * u)
        last = mid
        e = np.maximum(e, v * np.clip((t - a + .012) / .045, 0, 1) * np.clip((z - t) / .060, 0, 1) ** .7 * (1 - .22 * np.clip((t - a) / (z - a), 0, 1)))
        long_ = np.maximum(long_, np.clip((t - a - .18) / .25, 0, 1) * (t < z))
    e = np.clip(ndimage.uniform_filter1d(e, ns(.018)), 0, None)
    f = hz(m + .24 * long_ * np.sin(2 * np.pi * 5.4 * t + 1) + wander(r, N, 4, .07))
    ph = 2 * np.pi * np.cumsum(f) / SR
    air = r.standard_normal(N)
    y = (np.sin(ph) * (1 + .10 * long_ * np.sin(2 * np.pi * 5.4 * t)) + .022 * np.sin(2 * ph)) * e
    y += .055 * top(sweep_bp(air, t[::2048], f[::2048], .30)) * e ** .7 + .012 * top(bp(air, 1800, 7000, 1)) * e ** .7
    return y


# What the piano of the title screen asked all night, in three: D, A, B flat, G sharp, A, F, E, D. Two of its notes have moved by a semitone.
SUNNY = ((0, 86, 2, .85), (2, 93, 1, .75), (3, 95, 2, 1.0), (5, 92, .95, .75), (6, 93, 2.7, .95), (10, 90, 1, .70), (11, 88, 1, .75), (12, 86, 2.5, .85))


@sfx(-18.5, ceil=-7, loop=True, q=2.5, seam=4000)
def dawn_bed(r):
    """Morning in a street of small houses, from inside a bar that has not opened yet. It never says anything while somebody may be reading: far away the
    traffic starts, somebody sweeps the sidewalk and whistles, and the birds have the rest of it."""
    T = 36.0
    N = ns(T)
    far, near = np.zeros((2, N)), np.zeros((2, N))
    put = lambda buf, x, L, at, p: addc(buf, pan(at_level(x, L), p), at * SR)
    # those who are up
    for at, p, L in ((3.60, .62, -31), (3.86, .62, -29), (4.42, .55, -30), (4.95, .62, -28), (5.12, .60, -31), (6.05, -.75, -33), (6.42, .62, -30),
                     (13.7, .70, -32), (13.97, .70, -30), (15.6, -.72, -33), (23.3, .60, -31), (24.0, .62, -30), (24.22, .60, -29), (25.1, -.72, -32), (25.32, -.72, -33),
                     (33.1, .55, -32), (33.7, .60, -31), (33.88, .60, -30), (35.2, -.70, -33)):
        put(far, pardal(r), L, at, p)
    put(far, sabia(r, FIRST), -24, 7.9, -.42)
    put(far, sabia(r, AGAIN, 1.002), -25.5, 27.6, -.46)
    for at, L in ((14.6, -28.5), (16.77, -28)):
        put(far, fogo_apagou(r), L, at, -.80)
    put(far, bemtevi(r, .99), -27, 25.75, .78)
    put(far, bemtevi(r, 1.03), -32, 26.7, -.15)                                      # another one, two roofs away
    # somebody with a broom, who needs a while to find the tune, and keeps time with it from there on
    beat = .405
    swept = [11.2, 12.35, 13.42] + [17.9 + 3 * beat * i for i in range(7)] + [29.2, 30.4, 31.5, 32.9]
    for i, at in enumerate(swept):
        put(far, broom(r), -32.5 + r.uniform(-1.5, 1), at + r.normal(0, .02), .30 + .02 * (i % 5))
    put(far, whistled(r, SUNNY, beat), -27, 17.9 + 3 * beat + .03, .34)
    # the street: nobody would notice it if it did not stop at night
    low = np.stack([colored(r, N, -5.5, 110, 1500) for _ in range(2)])
    low = low * .55 + low.mean(0) * .8
    low *= np.clip(1 + wander(r, N, .16, .16, periodic=True), .5, 2)
    y = at_level(low, -34)
    for at, d, f, L, p in ((10.0, 1.5, 560, -32, (-.7, .6)), (32.4, 1.9, 430, -31, (.7, -.6))):
        k = ns(6 * d)
        u = (tt(k) - 3 * d) / d
        x = sweep_bp(r.standard_normal(k), [0, 3 * d, 6 * d], [f * 1.15, f, f * .72], 2.2) * np.exp(-.5 * u * u) * np.clip(1 + wander(r, k, 6, .15), 0, 2)
        side = np.interp(u, [-2, 2], p)
        addc(y, at_level(np.stack([x * np.cos((side + 1) * np.pi / 4), x * np.sin((side + 1) * np.pi / 4)]), L), (at - 3 * d) * SR)
    # walls and slats
    far = far + conv_circ(far, diffuse_ir(1.4, (.6, .7, .9, 1.0, .9, .6, .35, .2), 4200, .015, 22), -8)
    far = filt_circ(far, lambda f: 1 / np.sqrt(1 + (f / 5600) ** 2) / np.sqrt(1 + (180 / f) ** 4))
    # the room: wood that feels the sun
    for at, s, L, p in ((2.3, .55, -36, -.5), (17.2, .42, -35, .4), (21.9, .60, -37, -.2), (31.2, .48, -36, .6)):
        put(near, wood(r, ns(.16), size=s, vel=1, hard=.75, ring=.9), L, at, p)
    y = y + far + near + conv_circ(far, room_ir("room"), -17) + conv_circ(near, room_ir("room"), -9)
    return y + at_level(stereo(colored(r, N, -4.5, 90, 2600)), -45)

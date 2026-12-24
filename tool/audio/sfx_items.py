"""CHUMBO: the three items two people play: matches (odd or even), rope (tug of war), blindfold. Beats from docs/ITENS_DUO.md.

Moments (seconds from the start of the file):
  use_sticks drawer stops .430, matches land .560 .605 .650 .695 | sticks_show knocks 0 .600 1.200, fingers are counted on the third
  sticks_win head catches .150, full flame .250 | use_rope knot bites .850 | rope_go 0 | rope_snap lets go .050, gun locks .250
  rope_break lets go .050, gun drops flat .250 | use_blindfold cloth lands and knot closes .860 | blind_open bell 0 and .230, cloth .750 to 1.180
Loops, exactly 2.000 s: sticks_wait, rope_creak, blind_hush.
"""
from sfx import *
from sfx_takes import take


def unit(x):
    return x / np.abs(x).max()


def lap(fn, x):
    """Run a causal filter over a loop so that its tail lands on its own beginning."""
    return fn(np.concatenate([x, x], -1))[..., x.shape[-1]:]


def waver(r, N, hz_, depth, loop=False):
    """Gain that never sits still."""
    return np.clip(1 + wander(r, N, hz_, depth, periodic=loop), 0, 2.5)


def band(centre, octaves):
    return lambda f: np.exp(-.5 * (np.log2(np.maximum(f, 1) / centre) / octaves) ** 2)


# ---------------------------------------------------------------- matches
def stick(r, N, vel=1.0, size=1.0):
    """A match hitting something: dry softwood, a tenth of a gram."""
    f = np.array([1280, 1890, 2640, 3520, 4700, 6300]) / size * (1 + .07 * r.standard_normal(6))
    return hit(r, f, decay_law(f, .013, 2000, .45), np.array([.8, 1, .9, .7, .45, .25]) * r.uniform(.6, 1.3, 6), N, contact=.15, noise=.7, noise_ms=.5) * vel


def carton(r, vel=1.0, size=1.0):
    """The box itself: thin board and air."""
    f = np.array([360, 520, 760, 1090, 1560, 2200]) / size * (1 + .05 * r.standard_normal(6))
    y = hit(r, f, [.022, .020, .016, .012, .009, .006], [.8, 1, 1, .8, .5, .3], ns(.08), contact=.8, noise=1.0, noise_ms=2)
    return hp(y, 220) * vel


@sfx(-17.5, ceil=-4, out=60)
def use_sticks(r):
    """Shaken three times, slid open, and two matches thrown to each side of the table."""
    y = np.zeros(ns(.86))
    for at, d, v in ((0, .050, .85), (.104, .050, 1.0), (.206, .046, .9)):           # the bundle slides, then piles up against the wall
        for i in range(34):
            wall = r.random() < .42
            add(y, stick(r, ns(.05), r.uniform(.15, .75) * v * (1 if wall else .55), r.uniform(.6, 1.0)),
                at if i == 0 else at + (d + abs(r.normal(0, .004)) if wall else d * r.beta(2.2, 1.2)))
        add(y, carton(r, .16 * v, r.uniform(.8, .95)), at + d)
        k = ns(d + .045)
        n = bp(r.standard_normal(k), 1500, 7000) * curve(k, [(0, .10), (d * .8, .7), (d, 1), (d + .045, 0)]) * waver(r, k, 150, .6)
        add(y, unit(n), at, .24 * v)
    k = ns(.120)
    e = curve(k, [(0, .30), (.03, .70), (.10, 1), (.120, .4)])
    add(y, scrape(r, e * waver(r, k, 45, .4), 500, 3800, 1800, .7) * .42, .310)       # board against board
    add(y, carton(r, .75, 1.15), .430)
    for at, v, z in ((.560, .80, .95), (.605, .62, 1.08), (.650, .85, .90), (.695, .60, 1.02)):
        for dt, g in ((0, 1), (.017 + .006 * r.random(), .26), (.029 + .004 * r.random(), .10)):               # lands, tips over, lies down
            add(y, stick(r, ns(.06), v * g, z), at + dt)
            add(y, hp(wood(r, ns(.06), size=.36, vel=.46 * v * g, hard=.8, ring=.5), 320), at + dt)
    return small_room(y, -17, .25)[: ns(.80)]


@sfx(-24.0, ceil=-10, loop=True)
def sticks_wait(r):
    """Three matches rolled under a palm, over and back, once per lap, still at the turn. Under them a held breath, a tritone wide."""
    N = ns(2.0)
    t = tt(N)
    y = np.zeros((2, N))
    sp = np.abs(np.sin(np.pi * t))
    for j, (turns, p, z, lag) in enumerate(((9, -.25, 1.1, 0), (7, .10, 1.23, .031), (10, .35, .99, .057))):
        ph = np.cumsum(sp) / sp.sum() * turns * 2                                    # square matches fall from face to face
        for i in np.flatnonzero(np.diff(np.floor(ph + .37 * j)) > 0):
            v = (.25 + .75 * sp[i]) * r.uniform(.75, 1.12)
            addc(y, pan(stick(r, ns(.05), .24 * v, z * r.uniform(.97, 1.04)), p), i + lag * SR)
            addc(y, pan(hp(wood(r, ns(.06), size=.40, vel=.50 * v, hard=.55, ring=.5), 420), p), i + lag * SR)
    n = lap(lambda v: bp(v, 700, 4200, 1), r.standard_normal(N)) * sp * waver(r, N, 60, .5, True)
    y += n / n.std() * .009                                                          # skin on wood
    for f, a in ((73.5, 1.0), (104.0, .55), (147.0, .50), (208.0, .32), (311.5, .16)):
        for c in range(2):
            z = filt_circ(colored(r, N, 0), lambda q, f=f: np.exp(-.5 * ((q - f) / (.9 + f * .006)) ** 2))
            y[c] += z / z.std() * a * .030
    return y + conv_circ(y, room_ir("room"), -17)


def fist(r, v):
    """Side of a closed hand on the table: flesh, then oak, then everything lying on it. Little below 150 Hz, or it turns into a kick drum
    and leaves the phone's speaker with nothing. Shaped at full strength and then scaled, so a light one keeps its knock."""
    N = ns(.45)
    y = wood(r, N, size=1.0, vel=1.1, hard=.52, ring=.52) + thump(r, N, 150, 64, .016, .056) * .10
    y += hit(r, [188, 278, 403, 570, 794, 1091, 1455], [.086, .077, .063, .050, .038, .029, .019], [.8, 1.1, 1.1, 1, .8, .55, .3], N, contact=1.32, noise=.5, noise_ms=3) * 1.1
    k = ns(.06)
    add(y, bp(r.standard_normal(k), 330, 1900) * exp_env(k, .0070, .0015), 0, .85)
    for _ in range(int(3 + 4 * v)):
        at = .010 + r.exponential(.022)
        add(y, steel(r, ns(.08), size=r.uniform(.5, .9), vel=.12 * r.uniform(.3, 1), ring=.5), at)
        add(y, stick(r, ns(.04), .12 * r.uniform(.3, 1)), at)
    return sat(y, 1.7) * v


@sfx(-13.2, ceil=-2, out=90)
def sticks_show(r):
    """One, two, and on three the fingers count: that one leaves no doubt, and matches slide out from under the hands."""
    y = np.zeros(ns(1.80))
    for at, v in ((0, .46), (.600, .54), (1.200, 1.0)):
        add(y, fist(r, v), at)
    for at, g in ((.400, .040), (1.000, .065)):                                      # the arm goes up
        k = ns(.200)
        s = sweep_bp(r.standard_normal(k), [0, .12, .2], [380, 820, 520], 1.6) * curve(k, [(0, 0), (.13, 1), (.2, 0)])
        add(y, unit(s), at, g)
    for at, d, v, z in ((1.330, .095, .9, 1.0), (1.392, .110, 1.0, 1.12), (1.478, .090, .7, .92)):
        k = ns(d)
        e = curve(k, [(0, .2), (d * .3, 1), (d, .1)])
        add(y, scrape(r, e * waver(r, k, 70, .5), 900, 4200, 1300, .75) * .028 * v, at)
        add(y, stick(r, ns(.05), .06 * v, z), at + d)
    return small_room(y, -15, .4)[: ns(1.75)]


@sfx(-17.5, ceil=-4, out=160)
def sticks_win(r):
    """One stroke and it lights. The strip is rough, the head catches with a gasp and no thump, and it stays lit."""
    N = ns(.80)
    t = tt(N)
    es = curve(N, [(0, .45), (.012, .8), (.140, 1), (.165, .35), (.185, 0), (.80, 0)])
    y = scrape(r, es * np.clip(1 + wander(r, N, 48, .60), .05, 2.4), 830, 12000, 1700, .75) * .30
    g = curve(N, [(0, 0), (.150, 0), (.250, 1), (.80, 1)])
    d = np.clip(t - .250, 0, None)
    flick = np.clip(1 + wander(r, N, 24, .28), .1, 2.2)
    fl = sweep_bp(r.standard_normal(N), [.150, .250, .410, .80], [8800, 5900, 3250, 2100], 3.3)
    y += fl / fl.std() * g * (np.exp(-d / .28) + .36 * np.exp(-d / .60)) * flick * .22
    w = bp(r.standard_normal(N), 160, 700, 1) * g * np.exp(-d / .10) * flick
    y += w / w.std() * .017
    y += modal(grains(r, N, 45 * g * np.exp(-d / .5), heavy=.8), [1300, 2400, 4100], [.006, .005, .004], [.7, 1, .7], N) * .14
    return small_room(y, -17, .35)[:N]


# ---------------------------------------------------------------- rope
FIBRE = np.array([310, 470, 690, 960, 1330, 1850, 2600])
STRAIN = np.array([172, 248, 331, 447, 612, 806, 1090, 1480, 2010, 2730])            # rope and the wood it pulls on
STRAIN_A = np.array([.35, .6, .85, 1, 1, .95, .8, .6, .4, .25])


def coil(r, v, z=1.0):
    """A turn of thick rope landing: fibre and weight, nothing rings."""
    k = ns(.20)
    t = tt(k)
    a = bp(r.standard_normal(k), 168 / z, 1290 / z, 1) * np.exp(-t / .008) * (1 - np.exp(-t / .0022))
    b = bp(r.standard_normal(k), 900, 4800) * np.exp(-t / .016) * (1 - np.exp(-t / .0008)) * waver(r, k, 180, .8)
    return (unit(a) + unit(b) * .28 + wood(r, k, size=1.2 * z, vel=.24, hard=.28, ring=.6)) * v


def twist(r, N, rate, e, lo=420, hi=3400, grit=.6):
    """Laid rope sliding over an edge: every strand is a bump."""
    rate = np.broadcast_to(rate, (N,))
    ph = np.cumsum(rate * (1 + .10 * wander(r, N, 14))) / SR
    return scrape(r, e * (.28 + .72 * np.abs(np.sin(np.pi * ph)) ** 1.6), lo, hi, 1500, grit)


@sfx(-17.0, ceil=-4, out=90)
def use_rope(r):
    """Drops on the table, goes round the stock, and the knot bites."""
    y = np.zeros(ns(1.26))
    for at, v, z in ((0, 1.0, 1.0), (.046, .55, .85), (.095, .62, 1.1), (.152, .34, .9), (.192, .16, .8)):
        add(y, coil(r, v, z), at)
    for at, d, v in ((.310, .125, .70), (.455, .130, .85)):                          # round once, round twice
        k = ns(d)
        e = curve(k, [(0, 0), (d * .25, 1), (d * .7, .6), (d, 0)])
        add(y, unit(twist(r, k, np.linspace(70, 120, k), e, 430, 3000, .75)), at, .50 * v)
        add(y, wood(r, ns(.08), size=.8, vel=.10 * v, hard=.4, ring=.6), at + d * .3)
    f = STRAIN * 1.8
    k = ns(.250)
    e = curve(k, [(0, 0), (.08, .5), (.235, 1), (.250, .3)])
    add(y, unit(creak(r, .250, [19, 35, 74, 111], f, decay_law(STRAIN, .083, 250, .5), STRAIN_A, .14, e)), .602, .80)
    add(y, unit(twist(r, k, np.linspace(60, 150, k), e, 430, 3000, .75)), .602, .24)
    add(y, coil(r, .87, .70), .850)                                                  # tight
    add(y, plastic(r, ns(.05), size=1.5, vel=1.2, hard=.5), .8505)
    add(y, unit(creak(r, .15, [84, 44, 22], f * 1.08, decay_law(STRAIN, .083, 250, .5), STRAIN_A, .25)), .900, .17)                               # and settles
    return small_room(sat(y, 1.25), -15, .3)[: ns(1.20)]


@sfx(-21.0, ceil=-8, loop=True, seam=90)
def rope_creak(r):
    """Rope under load, slipping strand by strand. Even on purpose, with no event to recognise: the game bends its pitch and level with the force."""
    N = ns(2.0)
    y = np.zeros((2, N))
    for K, z, p, g in ((56, 1.40, -.35, 1.0), (80, 1.83, .30, .8)):
        rate = np.clip(1 + wander(r, N, 3.3, .42, periodic=True) + wander(r, N, 30, .06, periodic=True), .2, 2.6)
        ph = np.cumsum(rate)
        ph = ph / ph[-1] * K                                                         # a whole number of slips per lap
        k = np.flatnonzero(np.diff(np.floor(ph)) > 0)
        x = np.zeros(N)
        x[k] = np.clip(1 + .25 * r.standard_normal(len(k)), .15, 2)
        x *= np.clip(1 + wander(r, N, 2.2, .60, periodic=True), .05, 2.2)
        f = STRAIN * z * (1 + .02 * r.standard_normal(10))
        a = STRAIN_A * (f / 800) ** -.2 * r.uniform(.8, 1.2, 10)
        c = lap(lambda v: modal(signal.fftconvolve(v, hertz(.32))[: len(v)], f, decay_law(f, .070, 250, .55), a), x)
        y += pan(c / c.std(), p) * g
    n = lap(lambda v: bp(v, 350, 4000, 1), r.standard_normal(N))
    y += stereo(n / n.std() * waver(r, N, 9, .5, True)) * .030                       # fibres brushing
    lo = filt_circ(colored(r, N, -3), band(150, .5))
    y += stereo(lo / lo.std() * waver(r, N, 3, .4, True)) * .40                      # the table being pulled
    env = np.sqrt(ndimage.uniform_filter1d((y ** 2).mean(0), ns(.080), mode="wrap"))
    m = np.median(env)
    y = y * np.clip(env / m, .4, 1.8) * m / env
    y = y + conv_circ(y, room_ir("room"), -18)
    e = ndimage.uniform_filter1d((filt_circ(y, lambda f: f > 400) ** 2).sum(0), ns(.006), mode="wrap")
    return np.roll(y, ns(.001) - int(np.argmin(e)), -1)                              # it opens between two slips


def tug(r, z, rate):
    """A hand takes up two inches of slack: a swell of slips, not a hit. At thirteen a second anything harder would be a drum roll."""
    k = ns(.095)
    e = curve(k, [(0, .06), (.019, 1), (.049, .78), (.095, 0)])
    rate = np.linspace(rate, rate * 1.25, k)
    y = np.zeros(ns(.14))
    f = STRAIN * .95 * z * (1 + .03 * r.standard_normal(10))
    p = np.zeros(k)                                                                  # slips never evenly spaced, or it would sing
    at = 0.0
    while at < .090:
        p[ns(at)] = r.uniform(.45, 1.0) * r.choice([-1, 1])
        at += r.uniform(.6, 1.4) / rate[ns(at)]
    y += unit(modal(signal.fftconvolve(p * e, hertz(.65)), f, decay_law(f, .046, 250, .5), STRAIN_A, len(y)))
    add(y, unit(twist(r, k, rate, e, 450, 2700, .6)), 0, .10)
    k = ns(.10)
    add(y, unit(bp(r.standard_normal(k), 170, 900, 1) * curve(k, [(0, 0), (.024, 1), (.10, 0)]) ** 1.5), 0, .04)                                  # the palm
    return small_room(y, -20, .10)[: ns(.12)]


@sfx(-25.0, ceil=-12, out=25, inn=1)
def rope_tug_1(r):
    return tug(r, 1.0, 130)


@sfx(-25.0, ceil=-12, out=25, inn=1)
def rope_tug_2(r):
    return tug(r, 1.17, 168)


@sfx(-25.0, ceil=-12, out=25, inn=1)
def rope_tug_3(r):
    return tug(r, .85, 102)


SLIP = dict(bark=.71, high=1.40, bt=.050, wood=.22, size=.42, ring=.65, low=1.07, lt=.73, knock=.23, fibre=.06, rub=.18, lo=490, hi=2600, r0=147, r1=30, groan=.09, two=.46)


def slips(r, z, bite, drag, again):
    """Nobody pulled: the knot loses its grip on the wood by itself. The fibre barks, the knot hops and lands (at `bite`), drags a hand's breadth
    over the grain, and catches again (`again` later)."""
    y = np.zeros(ns(.40))
    k = ns(bite + .012)
    p = np.zeros(k)                                                                  # few slips, each one closer and harder than the last
    for at, v in ((0, .7), (.42, .55), (.70, .75), (.88, 1.0)):
        p[ns(at * bite)] = v
    s = SLIP
    f = STRAIN * s["high"] * z * (1 + .03 * r.standard_normal(10))
    add(y, unit(modal(signal.fftconvolve(p, hertz(.42))[:k], f, decay_law(f, s["bt"], 250, .5), STRAIN_A, ns(.10))), 0, s["bark"])
    for at, v, q in ((bite, 1.0, 1.0), (bite + again, s["two"], 1.13)):              # a fist of hemp on oak: wood first, and soft around it
        add(y, wood(r, ns(.18), size=s["size"] * z * q, vel=s["wood"] * v, hard=.52, ring=s["ring"]), at)
        add(y, hit(r, np.array([188, 279, 397, 566, 812, 1160]) * s["low"] / (z * q), np.array([.055, .050, .042, .033, .024, .017]) * s["lt"], [.8, 1.1, 1.15, .95, .6, .35], ns(.18),
                   contact=.95, noise=.5), at, s["knock"] * v)
        add(y, coil(r, s["fibre"] * v, .70 * z), at)
    k = ns(drag)
    e = curve(k, [(0, .4), (drag * .12, 1), (drag * .55, .55), (drag, 0)])
    add(y, unit(twist(r, k, np.linspace(s["r0"], s["r1"], k), e, s["lo"], s["hi"], .82)), bite + .004, s["rub"])
    add(y, unit(creak(r, drag, [150, 88, 41], STRAIN * .80 * z, decay_law(STRAIN, .060, 250, .5), STRAIN_A, .22, e)), bite + .006, s["groan"])
    return small_room(sat(y, 1.35), -19, .12)[: ns(.33)]


@sfx(-18.0, ceil=-5, out=60)
def rope_slip(r):
    return slips(r, 1.0, .026, .150, .118)


@take("rope_slip")
def rope_slip_2(r):
    return slips(r, .88, .021, .125, .096)


@take("rope_slip")
def rope_slip_3(r):
    return slips(r, 1.14, .031, .170, .137)


@sfx(-12.0, ceil=-2, out=50)
def rope_go(r):
    """GO: an open hand on bare wood and the rope jerked taut in the same instant. The driest sound of all: nothing before it, no room after it."""
    N = ns(.24)
    t = tt(N)
    u = t / .00061
    y = (1 - u) * np.exp(-u) * 1.16 + hp(r.standard_normal(N), 1650) * np.exp(-t / .0018) * .36                 # skin
    y += unit(bp(r.standard_normal(N), 490, 2300) * np.exp(-t / .0056)) * 1.63                                  # the palm's cup of air
    y += hit(r, [200, 299, 423, 593, 815, 1117, 1528], [.045, .040, .034, .028, .022, .017, .012], [.7, 1.1, 1.2, 1.1, .9, .6, .35], N, contact=.7, noise=.7, noise_ms=2) * .48
    y += wood(r, N, size=1.15, vel=.36, hard=.6, ring=.45) + thump(r, N, 210, 98, .010, .014) * .24
    k = ns(.045)
    e = curve(k, [(0, 1), (.012, .9), (.045, 0)])
    y[:k] += unit(modal(pulses(r, k, np.linspace(153, 367, k), .15, .4) * e, FIBRE * .97, .010, [.8, 1, 1, .9, .7, .5, .3], k)) * 1.16            # fibres locking
    return small_room(sat(y, 1.53), -26, .06)[: ns(.24)]


def let_go(r):
    """Fibres go one by one, then all at once at .050, and both ends lash the table."""
    y = np.zeros(ns(.76))
    T = .050
    for at in np.concatenate([[0], np.sort(.049 * r.beta(2.2, 1.0, 7))]):
        f = np.array([700, 1200, 1900, 3100, 4600]) * r.uniform(.75, 1.25)
        add(y, hit(r, f, [.010, .008, .006, .005, .003], [.7, 1, .9, .7, .4], ns(.03), contact=.15, noise=.9, noise_ms=.8), at, r.uniform(.35, .9) * .34 * (.6 + .4 * at / T))
    k = ns(.32)
    t = tt(k)
    u = t / .0004
    z = ((1 - u) * np.exp(-u) * 2.2 + hp(r.standard_normal(k), 1800) * np.exp(-t / .006) * 1.2) * 1.25
    z += unit(bp(r.standard_normal(k), 430, 4800) * np.exp(-t / .012)) * 1.1
    z += hit(r, [205, 318, 470, 690, 1010, 1480], [.034, .031, .025, .019, .014, .010], [.9, 1.1, 1.1, .9, .6, .4], k, contact=.5, noise=1.0) * .62
    z += thump(r, k, 230, 96, .010, .030) * .45
    add(y, z, T)
    k = ns(.12)
    s = sweep_bp(r.standard_normal(k), [0, .05, .12], [3000, 1500, 600], 1.5, 512, 128) * curve(k, [(0, 0), (.030, 1), (.12, 0)])
    add(y, unit(s), T + .006, .50)
    for at, v, q in ((.132, .24, .80), (.176, .14, 1.05)):
        k = ns(.15)
        t = tt(k)
        add(y, unit(bp(r.standard_normal(k), 260 / q, 1900 / q) * np.exp(-t / .012) * (1 - np.exp(-t / .0006))), at, v)
    return y


@sfx(-12.8, ceil=-4, out=90)
def rope_snap(r):
    """The rope lets go and the gun, let loose, whips round and locks on somebody 200 ms later."""
    y = let_go(r)
    k = ns(.150)
    s = sweep_bp(r.standard_normal(k), [0, .11, .15], [520, 1600, 1100], 1.4, 512, 128) * curve(k, [(0, 0), (.125, 1), (.15, .2)])
    add(y, unit(s), .100, .22)
    add(y, steel(r, ns(.30), size=.72, vel=.36, ring=.75), .250)                     # a small hard latch, hardly any wood: it is a gun, not a door
    add(y, steel(r, ns(.20), size=.55, vel=.22, ring=.6), .2592)
    add(y, wood(r, ns(.20), size=.85, vel=.10, hard=.7, ring=.7), .2505)
    add(y, hit(r, [168, 244, 352, 498], [.04, .036, .03, .024], [1, 1, .8, .6], ns(.2), contact=.8, noise=.6), .250, .38)
    return small_room(sat(y, 1.5), -17, .4)[: ns(.70)]


@sfx(-12.8, ceil=-4, out=90)
def rope_break(r):
    """A draw: the very same snap, but the gun just falls over. Dead wood and steel flat on leather, and nobody chosen."""
    y = let_go(rng("rope_snap"))
    G = .250
    add(y, wood(r, ns(.34), size=1.15, vel=.72, hard=.42, ring=.65), G)
    add(y, thump(r, ns(.3), 145, 70, .016, .045), G, .30)
    k = ns(.09)
    add(y, unit(bp(r.standard_normal(k), 330, 1700) * exp_env(k, .010, .0015)), G, .46)                       # leather takes it
    add(y, lp(steel(r, ns(.10), size=1.45, vel=.62, ring=.25), 2600), G + .001)
    add(y, wood(r, ns(.22), size=1.05, vel=.26, hard=.38, ring=.6), G + .043)                                 # the barrel end comes down after the stock
    add(y, lp(steel(r, ns(.08), size=1.2, vel=.26, ring=.25), 1900), G + .044)
    return small_room(sat(y, 1.5), -15, .4)[: ns(.70)]


# ---------------------------------------------------------------- blindfold
def folds(r, e, lo, hi, thread=150):
    """Thick cloth rubbing on itself: short brushes, soft at both ends."""
    N = len(e)
    return unit(bp(r.standard_normal(N), lo, hi, 1) * e * waver(r, N, 36, .33) * waver(r, N, thread, .35))


@sfx(-18.5, ceil=-6, out=110)
def use_blindfold(r):
    """Heavy cloth pulled the length of the table; it lands as the knot closes."""
    y = np.zeros(ns(1.16))
    N = ns(.40)
    e = curve(N, [(0, .30), (.05, 1), (.115, .35), (.165, .85), (.215, .30), (.27, .5), (.40, 0)])
    fl = sweep_bp(r.standard_normal(N), [0, .05, .12, .17, .40], [430, 760, 460, 640, 380], 2.0) * e * waver(r, N, 21, .4)
    add(y, unit(fl), 0, .30)
    add(y, folds(r, e, 560, 3300), 0, .28)
    for at, d, v in ((.345, .150, .8), (.500, .150, 1.0)):                           # it keeps coming, twice
        k = ns(d)
        ee = curve(k, [(0, 0), (d * .45, 1), (d, 0)])
        add(y, unit(sweep_bp(r.standard_normal(k), [0, d * .5, d], [600, 1150, 680], 1.8) * ee), at, .17 * v)
        add(y, folds(r, ee, 480, 2900), at, .23 * v)
    for at, d, v in ((.640, .060, .55), (.784, .064, 1.0)):                          # cloth squeezes over cloth, stops, and lands
        k = ns(d + .03)
        ee = curve(k, [(0, .05), (d * .7, 1), (d, .35), (d + .010, .05), (d + .03, 0)])
        add(y, folds(r, ee, 430, 2600), at, .30 * v)
        add(y, unit(twist(r, k, np.linspace(120, 260, k), ee, 700, 3600, .6)), at, .05 * v)
        k = ns(.16)
        t = tt(k)
        add(y, unit(bp(r.standard_normal(k), 130, 760, 1) * np.exp(-t / (.016 + .013 * v)) * (1 - np.exp(-t / .0022))), at + d + .012, .40 * v)
    N = ns(.18)
    add(y, folds(r, curve(N, [(0, 0), (.05, 1), (.18, 0)]), 420, 2300), .905, .08)
    return small_room(y, -17, .3)[: ns(1.10)]


@sfx(-31.0, ceil=-16, loop=True)
def blind_hush(r):
    """Almost nothing: the room breathes once per lap, and cloth brushes an ear. No event, no tick, no rumble."""
    N = ns(2.0)
    t = tt(N)
    y = np.zeros((2, N))
    br = .5 - .5 * np.cos(2 * np.pi * t / 2.0)
    for c in range(2):
        for g, f, w, slope, late in ((.13, 200, .6, -2, .25), (.53, 700, .8, 0, 0), (.28, 3000, .6, 0, -.10)):
            a = filt_circ(colored(r, N, slope), band(f, w))
            y[c] += a / a.std() * g * (.60 + .40 * np.roll(br, int(late * SR))) * np.clip(1 + wander(r, N, 2.5, .12, periodic=True), .3, 2)
        a = filt_circ(r.standard_normal(N), band(3000, .55))
        y[c] += a / a.std() * .52 * np.clip(wander(r, N, 2.4, 1.0, periodic=True), 0, 1.8) * waver(r, N, 45, .5, True)
    return y + conv_circ(y, room_ir("room"), -14)


@sfx(-16.5, ceil=-7, out=260)
def blind_open(r):
    """A small counter bell under a soft hand, twice, the second one softer, as the phone buzzes; then the cloth is drawn away. It has to be
    found with eyes shut and must never startle: a round contact, no steel edge, and the hum note under it."""
    N = ns(1.25)
    y = np.zeros((2, N))
    q = np.array([.5, 1, 1.183, 1.506, 2.0, 2.514, 2.662, 3.011, 4.166])
    t60 = [1.4, 1.6, 1.1, 1.0, 1.0, .7, .7, .6, .4]
    a = np.array([.25, 1, .35, .3, .5, .2, .2, .2, .12]) * .5
    for at, v in ((0, 1.0), (.230, .60)):
        k = N - ns(at)
        for c in range(2):
            f = 1568.0 * q * (1 + .0008 * (c - .5))
            z = hit(r, np.concatenate([f, f * 1.0012]), np.tile(t60, 2), np.tile(a, 2), k, contact=.12)
            add(y[c], z * (1 - np.exp(-tt(k) / .0018)), at, v)
    y /= np.abs(y).max()
    e = curve(N, [(0, 0), (.745, 0), (.800, .35), (.880, .55), (.960, 1), (1.040, .60), (1.090, .70), (1.190, 0), (1.25, 0)])
    y += stereo(folds(r, e, 420, 3000)) * .17 + stereo(unit(sweep_bp(r.standard_normal(N), [.75, .96, 1.19], [420, 980, 420], 1.8) * e)) * .22
    return fit(verb(y, "room", -16, tail=.4), N)

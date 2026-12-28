"""CHUMBO: other takes of the sounds that repeat most, and the knuckle on the table.

A take is another recording of the same object, never the same one retuned: another grip, another contact, other parts loose.
Same length, same peak, same loudness and same moments as the first take in sfx.py, so the game may pick any of them:
  click_empty hammer .0075 | rack_back stop .100 | rack_fwd lock .090 | shell_insert latch .118, seats .158 | heartbeat second beat .292
"""
from sfx import *
from sfx import _gunshot


# what the first takes measure once decoded: peak dBFS, loudest 125 ms
FIRST = dict(shot=(-1.4, -6.3), shot_sawed=(-1.2, -5.5), click_empty=(-4.7, -14.6), rack_back=(-6.9, -14.0), rack_fwd=(-5.8, -13.3),
             shell_insert=(-10.5, -18.6), heartbeat=(-4.0, -15.6), candle_out=(-9.2, -17.8), rope_slip=(-5.2, -18.3))


def take(of, **how):
    """Register fn as another take of `of`: mastered the same way, then brought to the same decoded peak and loudness by build.py."""
    def deco(fn):
        SFX[fn.__name__] = (fn, SFX[of][1] | dict(like=of, first=FIRST[of]) | how)
        return fn
    return deco


# ---------------------------------------------------------------- the blasts
def slap(at, level, cut):
    """The blast coming back once off a near wall."""
    def fn(r, y, src, N, t):
        for c in range(2):
            d = ns(at + .0017 * c)
            y[c] += at_level(lp(np.concatenate([np.zeros(d), src])[:N], cut, 1), level)
        return y
    return fn


def torn(depth, rate, tau):
    """Gas tearing through a rough crown: the body flutters instead of booming."""
    def fn(r, y, src, N, t):
        return y * np.clip(1 + wander(r, N, rate, depth) * np.exp(-t / tau), .08, 2.6)
    return fn


def lamp_chain(r, N):
    """No bottles this time: the lamp jumps on its chain."""
    y = np.zeros((2, N))
    for _ in range(16):
        at = .09 + r.exponential(.28)
        add(y, pan(steel(r, ns(.14), size=r.uniform(.5, .9), vel=np.exp(-at / .4) * r.uniform(.2, 1), ring=.9), r.uniform(-.5, .5)), at)
    return at_level(fit(verb(y, "room", -8), N), -36)


def crumbs(r, N):
    """Plaster comes down on the table."""
    y = np.zeros((2, N))
    for _ in range(26):
        at = .22 + r.gamma(2.0, .17)
        v = r.uniform(.2, 1) * np.exp(-at / .9)
        add(y, pan(wood(r, ns(.06), size=r.uniform(.22, .42), vel=v, hard=.85, ring=.4), r.uniform(-.8, .8)), at)
        add(y, pan(plastic(r, ns(.03), size=r.uniform(.6, .9), vel=v, hard=.8), r.uniform(-.8, .8)), at)
    return at_level(fit(verb(y, "room", -9), N), -35)


@take("shot", target=-3.8)
def shot_2(r):
    """Darker and wider: muzzle towards the back wall, which answers 38 ms later. The lamp chain rattles."""
    return _gunshot(r, GUN | dict(fizz=(.0030, .016), bark=(170, 2000), bite=(260, 700, .085), boom=(47, 140, .18), sub=(33, .26), body=(.115, 4.6),
                                  hall=(2.9, 11, 300), hall_db=-5.4, scatter=13, ring=.90, glass=6, extra=slap(.038, -8.0, 2100), after=lamp_chain))


@take("shot")
def shot_3(r):
    """Closer and torn: more jet, less boom, a drier room, plaster falling."""
    return _gunshot(r, GUN | dict(t0=.0006, fizz=(.0070, .050), bark=(560, 6500), bite=(1050, 2900, .040), boom=(68, 200, .085), sub=(43, .16), body=(.074, 3.8),
                                  hall=(1.95, 17, 900), hall_db=-5.6, scatter=29, ring=1.13, glass=14, extra=torn(.55, 78, .12), after=crumbs))


@take("shot_sawed", target=-3.2)
def shot_sawed_2(r):
    """The two barrels go off further apart and the fireball lasts longer."""
    return _gunshot(r, SAWED | dict(twin=.0205, fizz=(.0040, .026), bark=(200, 2500), bite=(270, 760, .088), boom=(45, 158, .20), sub=(29, .38), body=(.140, 4.7),
                                    hall=(3.2, 23, 340), hall_db=-5.6, scatter=31, ring=.76, glass=14, extra=slap(.052, -9.5, 2200), after=lamp_chain))


# ---------------------------------------------------------------- the empty click
@take("click_empty")
def click_empty_2(r):
    """The tube answers: closed at the breech, open at the muzzle, so only odd harmonics. The spring hardly speaks."""
    y = np.zeros(ns(.66))
    T = .0075
    add(y, steel(r, ns(.05), size=.75, vel=.13, ring=.30), 0)
    add(y, steel(r, ns(.25), size=1.30, vel=1.1, ring=.65, tilt=.05), T)
    add(y, wood(r, ns(.22), size=.90, vel=.80, hard=.68, ring=.8), T)
    add(y, hit(r, 172 * np.array([1, 3.02, 5.05, 7.12, 9.2, 11.3]), [.065, .060, .050, .040, .030, .022], [.6, .9, .95, .8, .6, .4], ns(.4), contact=.35, noise=.5), T, 1.3)
    add(y, steel(r, ns(.10), size=.85, vel=.34, ring=.45), .0175)
    for at, v in ((.071, .040), (.112, .024)):                                       # something is loose in there
        add(y, steel(r, ns(.09), size=r.uniform(.7, 1.0), vel=v, ring=.5), at)
    return small_room(sat(y * .8, 1.5), -14, .5)[: ns(.62)]


@take("click_empty")
def click_empty_3(r):
    """Clean and cruel: hard hammer, the pin bounces, and a wave runs up and down the coil of the spring."""
    N = ns(.66)
    y = np.zeros(N)
    T = .0075
    add(y, steel(r, ns(.03), size=.45, vel=.16, ring=.25), 0)
    add(y, steel(r, ns(.03), size=.50, vel=.10, ring=.25), .0032)
    add(y, steel(r, ns(.25), size=.84, vel=1.05, ring=.75, tilt=.22), T)
    add(y, wood(r, ns(.18), size=.54, vel=.90, hard=.88, ring=.6), T)
    add(y, hit(r, [228, 341, 487, 702], [.05, .045, .04, .03], [1, 1, .8, .6], ns(.12), contact=.5, noise=.6), T, .8)
    for at, v in ((.0155, .44), (.0282, .26), (.0530, .15)):
        add(y, steel(r, ns(.09), size=.58, vel=v, ring=.40), at)
    n = np.arange(4, 24)                                                             # coil surge: evenly spaced, slightly stretched
    f = 283 * n * (1 + .0004 * n * n)
    co = hit(r, f, decay_law(f, .26, 1400, .55), r.uniform(.3, 1, len(n)) * (n / 10.0) ** -.3, N, contact=.12, noise=.2, noise_ms=.5)
    add(y, co * (1 + .30 * wander(r, N, 31)), T + .002, .050)
    return small_room(sat(y * .8, 1.7), -14, .5)[: ns(.62)]


# ---------------------------------------------------------------- the pump
def rail(r, dur, env, f, lo, hi, grit=0.0, hand=.28):
    """Fore-end travelling: dry steel hiss, the tube's resonance moving with it, and grit under the rails if any."""
    N = ns(dur)
    e = curve(N, [(dur * a, v) for a, v in env])
    y = scrape(r, e, lo, hi, 2600, .55) * .16
    y += sweep_bp(r.standard_normal(N), np.linspace(0, dur, len(f)), f, .6) * e * .55
    y += bp(r.standard_normal(N), 120, 440) * e * hand
    if grit:
        fr = np.array([870, 1340, 2060, 3150, 4700, 6400]) * (1 + .03 * r.standard_normal(6))
        z = modal(pulses(r, N, np.interp(tt(N), [0, dur], [190, 330]), .30, .7), fr, [.007, .006, .006, .005, .004, .003], [.6, 1, 1, .8, .6, .35], N)
        y += z / np.abs(z).max() * e * grit
    return y


def clack(r, parts, stock, low, heavy=1.0):
    """Steel arriving in pieces. parts: (delay, strength, size)."""
    N = ns(.42)
    y = np.zeros(N)
    for at, v, z in parts:
        add(y, steel(r, ns(.34), size=z, vel=v * heavy, ring=.80), at)
    add(y, wood(r, ns(.25), size=stock, vel=1.25 * heavy, hard=.6, ring=.9), parts[0][0] + .001)
    add(y, hit(r, low, decay_law(np.array(low), .085, 180, .7), [1, 1, .9, .7, .5][: len(low)], N, contact=1.2, noise=.7, noise_ms=2), parts[0][0], 1.4 * heavy)
    return y


@take("rack_back")
def rack_back_2(r):
    """A heavier hand: starts slow, slams, and the fore-end bounces once off the stop."""
    y = np.zeros(ns(.60))
    add(y, wood(r, ns(.12), size=.80, vel=.70, hard=.5, ring=.7), 0)
    add(y, steel(r, ns(.08), size=1.2, vel=.42, ring=.5), .001)
    add(y, rail(r, .098, ((0, .10), (.45, .30), (.92, 1), (1, .5)), (480, 760, 1250), 800, 5200, hand=.42), .003)
    add(y, clack(r, ((0, 1.15, 1.32), (.0062, .7, 1.05), (.0118, .5, .85)), .95, [121, 176, 259, 381, 552], 1.0), .100)
    add(y, steel(r, ns(.16), size=1.15, vel=.34, ring=.6), .134)                     # bounce
    add(y, wood(r, ns(.12), size=.8, vel=.45, hard=.55, ring=.7), .134)
    add(y, plastic(r, ns(.05), size=1.05, vel=.9, hard=.7), .151)                    # the hull flicks out
    add(y, brass(r, ns(.10), size=1.1, vel=.10, ring=.5), .152)
    return small_room(sat(y * .9, 1.6), -15, .4)[: ns(.56)]


@take("rack_back")
def rack_back_3(r):
    """Dirty rails: it grinds all the way back and leaves three loose parts chattering."""
    y = np.zeros(ns(.60))
    add(y, steel(r, ns(.06), size=.62, vel=.70, ring=.35), 0)
    add(y, plastic(r, ns(.05), size=.9, vel=1.0, hard=.8), .0015)
    add(y, rail(r, .096, ((0, .55), (.25, 1), (.75, .8), (1, .35)), (900, 1700, 2300), 1500, 8800, grit=.62, hand=.14), .004)
    add(y, clack(r, ((0, .9, .82), (.0030, .75, .70), (.0170, .85, .95)), .62, [168, 246, 357, 520], .95), .100)
    for at, v in ((.166, .20), (.203, .15), (.231, .11), (.288, .06)):
        add(y, steel(r, ns(.08), size=r.uniform(.45, .7), vel=v, ring=.5), at)
    return small_room(sat(y * .9, 1.7), -15, .4)[: ns(.56)]


@take("rack_fwd")
def rack_fwd_2(r):
    """Pushed with the whole arm: the shell drags in, wood meets steel, everything sits."""
    y = np.zeros(ns(.60))
    add(y, wood(r, ns(.08), size=.7, vel=.35, hard=.5, ring=.6), 0)
    add(y, rail(r, .088, ((0, .2), (.35, .5), (.9, 1), (1, .5)), (1100, 760, 500), 760, 4600, hand=.45), 0, 1.1)
    add(y, plastic(r, ns(.09), size=1.35, vel=1.5, hard=.45), .034)
    add(y, creak(r, .045, [240, 420], [540, 880, 1420, 2200], .018, [.8, 1, .6, .3], .2), .036, .20)                 # hull squeezed into the chamber
    add(y, clack(r, ((0, 1.1, 1.22), (.0048, .9, 1.02), (.0098, .5, .8)), 1.02, [128, 187, 274, 402, 590], 1.25), .090)
    add(y, wood(r, ns(.25), size=1.05, vel=.95, hard=.55), .0915)
    add(y, steel(r, ns(.08), size=.9, vel=.12, ring=.5), .158)
    return small_room(sat(y * .9, 1.7), -15, .4)[: ns(.56)]


@take("rack_fwd")
def rack_fwd_3(r):
    """Snapped shut: quick, bright, two locks one after the other."""
    y = np.zeros(ns(.60))
    add(y, steel(r, ns(.06), size=.55, vel=.36, ring=.35), 0)
    add(y, rail(r, .084, ((0, .7), (.3, 1), (.8, .7), (1, .3)), (2300, 1500, 820), 1700, 9000, grit=.34, hand=.12), 0, 1.1)
    add(y, brass(r, ns(.10), size=1.0, vel=.40, ring=.5), .050)                      # rim on the extractor
    add(y, plastic(r, ns(.05), size=.85, vel=.9, hard=.8), .0505)
    add(y, clack(r, ((0, 1.0, .88), (.0026, .7, .72), (.0162, 1.05, .82)), .60, [176, 262, 379, 548], 1.15), .090)
    add(y, wood(r, ns(.15), size=.6, vel=.7, hard=.8), .1063)
    for at, v in ((.149, .15), (.186, .09)):
        add(y, steel(r, ns(.08), size=.55, vel=v, ring=.5), at)
    return small_room(sat(y * .9, 1.7), -15, .4)[: ns(.56)]


# ---------------------------------------------------------------- one more shell
@take("shell_insert")
def shell_insert_2(r):
    """Thumbed in slowly: paper hull, tired spring, and it sits with a dull click."""
    y = np.zeros(ns(.48))
    N = ns(.125)
    e = curve(N, [(0, .9), (.02, .45), (.075, .8), (.112, 1), (.125, 0)])
    add(y, plastic(r, ns(.07), size=1.25, vel=1.2, hard=.5), 0)
    add(y, scrape(r, e, 420, 3200, 780, .75) * .20, .002)
    add(y, creak(r, .112, [90, 210, 130], [520, 850, 1330, 2140], .024, [.9, 1, .7, .4], .22), .006, .20)
    add(y, steel(r, ns(.15), size=1.0, vel=.60, ring=.5), .118)
    add(y, plastic(r, ns(.08), size=1.35, vel=1.8, hard=.65), .119)
    add(y, wood(r, ns(.18), size=.80, vel=.75, hard=.55, ring=.75), .158)
    add(y, plastic(r, ns(.08), size=1.5, vel=1.4, hard=.5), .158)
    add(y, steel(r, ns(.12), size=1.2, vel=.30, ring=.5), .1595)
    return small_room(sat(y, 1.3), -16, .3)[: ns(.44)]


@take("shell_insert")
def shell_insert_3(r):
    """The brass rim leads: it rings on the port, the latch snaps twice, the magazine spring answers."""
    y = np.zeros(ns(.48))
    N = ns(.125)
    e = curve(N, [(0, .3), (.045, 1), (.08, .5), (.118, .9), (.125, 0)])
    add(y, brass(r, ns(.12), size=1.05, vel=.62, ring=.45), 0)
    add(y, plastic(r, ns(.05), size=.95, vel=.7, hard=.8), .0012)
    add(y, scrape(r, e, 700, 4600, 1500, .7) * .10, .004)
    add(y, steel(r, ns(.12), size=.68, vel=.60, ring=.5), .118)
    add(y, steel(r, ns(.10), size=.58, vel=.36, ring=.45), .1255)
    add(y, plastic(r, ns(.06), size=1.0, vel=1.5, hard=.75), .1185)
    add(y, wood(r, ns(.16), size=.60, vel=.80, hard=.75, ring=.7), .158)
    add(y, steel(r, ns(.15), size=.9, vel=.45, ring=.6), .158)
    n = np.arange(3, 15)                                                             # follower and spring settling behind it
    f = 247 * n * (1 + .0006 * n * n)
    add(y, hit(r, f, decay_law(f, .11, 1000, .4), r.uniform(.3, 1, 12), ns(.22), contact=.25), .160, .045)
    return small_room(sat(y, 1.3), -16, .3)[: ns(.44)]


# ---------------------------------------------------------------- the heart
@take("heartbeat")
def heartbeat_2(r):
    """A tighter chest: the two halves of the first sound come apart by 22 ms, the second one is lower, and the blood is heard between them."""
    y = np.zeros(ns(.86))
    for at, v, p, d in ((0, .80, .84, .34), (.022, .55, 1.04, .30), (.292, .72, 1.02, .30)):
        add(y, beat(r, v, p, d), at)
    N = ns(.30)
    fl = bp(r.standard_normal(N), 70, 260) * curve(N, [(0, 0), (.06, 1), (.17, .35), (.30, 0)]) * np.clip(1 + wander(r, N, 14, .4), 0, 2)
    fl = lp(fl, 420, 4)
    add(y, fl / np.abs(fl).max(), .050, .10)
    return chest(fit(small_room(y, -22, .3), ns(.82)))


# ---------------------------------------------------------------- one more candle
def wisp(r, N, t, notes, sink, pts):
    """What leaves the room with the flame: breathy, sinking, never quite a note."""
    y = np.zeros(N)
    for m, a in notes:
        f = hz(m - sink * (t / 1.35) ** 1.4 + wander(r, N, 4, .08))
        ph = 2 * np.pi * np.cumsum(f) / SR
        y += np.sin(ph) * a + .35 * np.sin(2 * ph) * a
    return y * curve(N, pts) * np.clip(1 + wander(r, N, 7, .3), 0, 2)


@take("candle_out")
def candle_out_2(r):
    """Two wet fingers: no breath at all, the wick hisses into steam and then only smoke."""
    N = ns(1.35)
    t = tt(N)
    y = np.zeros(N)
    k = ns(.05)
    p = bp(r.standard_normal(k), 420, 2200) * exp_env(k, .008, .0015)                # fingertips close
    add(y, p / np.abs(p).max(), 0, .16)
    g = bp(r.standard_normal(N), 130, 480, 1) * curve(N, [(0, 1), (.05, .6), (.16, 0), (1.35, 0)])
    y += g / np.abs(g).max() * .10                                                   # the flame folding in on itself
    e = np.clip(t / .013, 0, 1) * (np.exp(-t / .092) + np.exp(-np.clip(t - .16, 0, None) / .385) * np.clip(t / .16, 0, 1))
    hs = sweep_bp(r.standard_normal(N), [0, .08, .30, 1.35], [7000, 5600, 4600, 3800], 2.8)
    hs = (hs / hs.std() + .33 * hp(r.standard_normal(N), 3800)) * e * np.clip(1 + wander(r, N, 90, .15), 0, 3)
    y += hs / np.abs(hs).max() * .44                                                 # water boils off, evenly
    sp = modal(grains(r, N, 240 * np.exp(-t / .16), heavy=.8), [900, 1700, 2900, 4700, 7100], [.006, .004, .0035, .003, .002], [.4, .7, 1, 1, .7], N)
    y += sp / np.abs(sp).max() * .045
    for at, f in ((.021, 980), (.064, 760), (.139, 1240)):
        add(y, bubble(r, f, .5, .004, .12), at, .12)
    y += wisp(r, N, t, ((58, 1), (65, .6), (64.4, .35)), 2.6, [(0, 0), (.36, 1), (.75, .5), (1.35, 0)]) * .007
    return fit(verb(y, "room", -14, tail=.6), N)


@take("candle_out")
def candle_out_3(r):
    """A draught along the floor: the flame flaps twice, holds, and loses."""
    N = ns(1.35)
    t = tt(N)
    y = np.zeros(N)
    e = curve(N, [(0, .50), (.035, 1), (.088, .28), (.140, .92), (.195, .28), (.245, .65), (.310, .12), (.52, 0), (1.35, 0)])
    g = bp(r.standard_normal(N), 110, 515, 1) * e
    y += g / np.abs(g).max() * .14                                                   # flame flapping
    a = sweep_bp(r.standard_normal(N), [0, .10, .30, .55], [900, 600, 420, 300], 1.25) * e
    y += a / np.abs(a).max() * .32                                                   # the draught itself
    h = np.clip((t - .16) / .06, 0, 1) * np.exp(-np.clip(t - .22, 0, None) / .17)
    hs = hp(r.standard_normal(N), 2300) * h * np.clip(1 + wander(r, N, 24, .5), 0, 3)
    y += hs / np.abs(hs).max() * .44
    y += scrape(r, h, 1800, 7200, 420, .95) * .030                                   # ember on the wick
    y += wisp(r, N, t, ((65, 1), (69, .5)), 5.0, [(0, 0), (.30, 1), (.65, .45), (1.35, 0)]) * .012
    return fit(verb(y, "room", -13, tail=.6), N)


# ---------------------------------------------------------------- somebody is impatient
def knuckle(r, plate, contact, flesh, extra=None):
    """One knuckle on two inches of oak under leather: short, low, dry. The leather takes the click away, so it is no button;
    the weight sits between 250 and 900 Hz, where a phone can still play it."""
    y = np.zeros(ns(.40))
    N = ns(.32)
    f = np.array([150, 214, 291, 386, 508, 668, 872, 1130, 1480]) * plate * (1 + .03 * r.standard_normal(9))
    y[:N] += hit(r, f, [.074, .070, .062, .052, .043, .034, .026, .019, .014], [.35, .65, 1.0, 1.25, 1.35, 1.2, .95, .62, .35], N, contact=contact, noise=.5, noise_ms=2.5) * 1.6
    add(y, wood(r, ns(.22), size=.90 / plate, vel=.60, hard=.45, ring=.70), 0)
    k = ns(.05)
    add(y, bp(r.standard_normal(k), 420, 2100) * exp_env(k, .0050, .0010), 0, flesh)                     # skin and hide
    add(y, thump(r, ns(.2), 190, 118, .010, .026), 0, .16)
    if extra:
        extra(y)
    return shelf(small_room(sat(y, 1.5), -17, .25)[: ns(.35)], 230, -5)                  # a shot may follow: it leaves out what only a meter hears


@sfx(-19.0, ceil=-4, out=50)
def knock_1(r):
    return knuckle(r, 1.0, 1.0, .65)


@sfx(-19.0, ceil=-4, out=50)
def knock_2(r):
    """Nearer the edge, two knuckles that do not land together."""
    return knuckle(r, 1.17, .9, .55, lambda y: add(y, wood(r, ns(.15), size=.9, vel=.55, hard=.45, ring=.6), .0085))


@sfx(-19.0, ceil=-4, out=50)
def knock_3(r):
    """The middle of the board, slower hand: lower and softer, and a glass somewhere notices."""
    return knuckle(r, .88, 1.15, .80, lambda y: add(y, glass(r, ns(.12), f0=2450, vel=.016, ring=.10, hard=.3), .012))

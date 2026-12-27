"""CHUMBO sound effects: the duel. Build with build.py, see sfx_modes.py for the five modes and the interface.

Moments (seconds from the start of the file), set against the animations in lib/stage:
  rack_back stop .100 | rack_fwd lock .090 | aim_swing seats .300 | spin_ring stops .480 | gun_down barrel .078
  use_pliers gives way .320 | use_saw cuts through .943, barrel lands 1.200 (played at 1.15x) | use_cuffs iron lands .180, bows lock .345
  use_coin lands .860 | use_aspirin shaken .240 .350, a tablet out .460, into the wax .740 | candle_lit flares .200
"""
from instruments import *

SFX = {}


def sfx(target, ceil=-1.6, out=12.0, inn=0.0, q=5, loud=False, loop=False, lo=22.0, seam=1500):
    """Register an effect and how it is mastered.

    target: loudest 125 ms, K-weighted (LUFS scale); ceil: peak ceiling of its tier, dBFS;
    loud: clip into the ceiling (guns only); loop: seamless file, mastered as a circle; lo: low cut, Hz;
    seam: samples from the start in which build.py may look for the quietest place to open a loop."""
    def deco(fn):
        SFX[fn.__name__] = (fn, dict(target=target, ceil=ceil, out=out, inn=inn, q=q, loud=loud, loop=loop, lo=lo, seam=seam))
        return fn
    return deco


def master(name, x):
    o = SFX[name][1]
    if o["loop"]:
        x = x - x.mean(-1, keepdims=True)
        lap = np.concatenate([x] * 3, -1)
        return limit(x * db(o["target"] - lfast(lap)), o["ceil"], circ=True)
    if o["loud"]:
        return slam(x, o["target"], o["ceil"], o["out"])
    y = finish(x, o["target"], o["ceil"], o["lo"], o["out"], o["inn"])
    return y


def match(x, peak, loud):
    """Another take has to measure like the first one: as loud, and as tall, held down to that peak or given more bite,
    under a millisecond wide, on its tallest sample."""
    for _ in range(4):
        x = limit(x * db(loud - lfast(x)), peak, .6, 25)
    a = np.abs(np.atleast_2d(x)).max(0)
    i = int(np.argmax(a))
    w = ns(.0004)
    k = np.arange(max(0, i - w), min(len(a), i + w + 1))
    g = np.zeros(len(a))
    g[k] = .5 + .5 * np.cos(np.pi * (k - i) / (w + 1))
    return x * (1 + g * (db(peak) / a[i] - 1))


# ---------------------------------------------------------------- shared gestures
def scrape(r, env, lo, hi, rate=2600.0, grit=0.5, order=2):
    """Dry friction: band noise broken up by micro stick-slip grains."""
    N = len(env)
    a = bp(r.standard_normal(N), lo, hi, order)
    b = bp(grains(r, N, rate, heavy=.9), lo, hi, order)
    y = a / a.std() * (1 - grit) + b / (b.std() + 1e-9) * grit
    return y * env


def creak(r, dur, rates, freqs, t60, amps, jitter=.10, env=None):
    """Loaded joint slipping: pulse train with changing rate through body resonances."""
    N = ns(dur)
    t = tt(N)
    rate = np.exp(np.interp(t, np.linspace(0, dur, len(rates)), np.log(rates)))
    p = pulses(r, N, rate, jitter, .45)
    e = curve(N, [(0, 0), (dur * .2, .8), (dur * .7, 1), (dur, 0)]) if env is None else env
    return modal(p * e, freqs, t60, amps, N)


def swish(r, dur, f_pts, octv=1.3, peak=.5, power=1.6):
    """Air moved by an object: moving band of noise with a rounded envelope."""
    N = ns(dur)
    u = tt(N) / dur
    e = np.where(u < peak, np.sin(np.pi / 2 * u / peak), np.cos(np.pi / 2 * (u - peak) / (1 - peak)))
    e = np.clip(e, 0, 1) ** power
    n = r.standard_normal(N)
    y = sweep_bp(n, np.linspace(0, dur, len(f_pts)), f_pts, octv)
    return y / y.std() * e * np.clip(1 + wander(r, N, 14, .15), 0, 2)


def small_room(x, wet=-15.0, tail=.45):
    """A little of the back room, kept mono so the game can pan the source."""
    return mono(verb(x, "room", wet_db=wet, tail=tail))


def thump(r, N, f_hi, f_lo, tau_f, tau_a, drive=2.4, bias=.12):
    t = tt(N)
    f = f_lo + (f_hi - f_lo) * np.exp(-t / tau_f)
    return sat(np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / tau_a), drive, bias)


def beat(r, vel=1.0, pitch=1.0, dur=.34):
    """One heart valve closing, heard through the ribs. Soft contact, weight at 60-200 Hz,
    and enough saturation that the knock survives on a phone speaker."""
    N = ns(dur)
    f = np.array([47, 66, 91, 119, 152, 193, 246, 318, 415]) * pitch
    y = hit(r, f, [.21, .21, .19, .17, .15, .125, .10, .075, .055],
            [.75, 1.0, 1.15, 1.15, 1.05, .85, .60, .36, .18], N, contact=5.2, noise=.30, noise_ms=8, jit=.02)
    y = sat(y * .55, 3.2, bias=.35)
    knock = bp(sat(y * 1.4, 5.0, bias=.5), 270, 760)                                 # same beat, folded up for small speakers
    return (eq(y, 230, 2.5, .8) + knock * 1.15) * vel * exp_env(N, .30)


# ---------------------------------------------------------------- the gun
def at_level(x, L):
    """Set a layer to a loudness, so the balance does not depend on lucky amplitudes."""
    return x * db(L - lfast(x))


# What one blast is made of. sfx_takes.py bends it for other recordings of the same two guns.
GUN = dict(dur=3.0, t0=.0009, fizz=(.0045, .030), bark=(260, 3400), bite=(420, 1100, .060), boom=(55, 160, .13), sub=(36, .24), mix=(-7.5, -5, -11, -17), twin=None,
           body=(.10, 4.0), hall=(2.5, 5, 480), hall_db=-4.2, scatter=3, ring=1.0, glass=28, extra=None, after=None)
SAWED = GUN | dict(dur=3.6, t0=.0013, boom=(50, 175, .17), sub=(31, .34), twin=.0125, body=(.15, 4.5), hall=(3.0, 5, 480), hall_db=-3.2,
                   ring=.84, glass=40)


def _gunshot(r, k):
    dur = k["dur"]
    N = ns(dur)
    t = tt(N)
    u = t / k["t0"]

    def layers():
        """One barrel, three registers kept apart so each can be clipped on its own terms."""
        crack = (1 - u) * np.exp(-u) * 2.2
        crack += hp(r.standard_normal(N), 1500) * (np.exp(-t / k["fizz"][0]) + .30 * np.exp(-t / k["fizz"][1])) * .9
        bark = bp(r.standard_normal(N), *k["bark"], 1) * (np.exp(-t / .020) + .50 * np.exp(-t / .075) + .10 * np.exp(-t / .21))
        bark += bp(r.standard_normal(N), *k["bite"][:2]) * np.exp(-t / k["bite"][2]) * .9
        f = k["boom"][0] + k["boom"][1] * np.exp(-t / .024)
        boom = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / k["boom"][2])
        return crack, bark, boom

    cr, ba, bo = layers()
    if k["twin"]:                                                                    # second barrel, a hair later
        for a, b in zip((cr, ba, bo), layers()):
            a += np.concatenate([np.zeros(ns(k["twin"])), b])[:N] * .9
    f = k["sub"][0] + 34 * np.exp(-t / .09)
    su = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / k["sub"][1]) * (1 - np.exp(-t / .004))
    ba = sat(ba / ba.std() * .35, 4.0, bias=.10)
    bo = sat(bo * 1.6, 3.2, bias=.22)                                                # harmonics carry it on small speakers
    src = sum(at_level(x, L) for x, L in zip((cr, ba, bo, su), k["mix"]))
    if k["twin"]:
        w = bp(r.standard_normal(N), 90, 800) * (1 - np.exp(-t / .010)) * np.exp(-t / .12) * np.clip(1 + wander(r, N, 24, .35), 0, 2)
        src += at_level(sat(w / w.std() * .3, 3), -10)                               # muzzle fireball
    # the room lights up: 100 ms of dense scatter glued to the blast by the clipper
    er = signal.fftconvolve(stereo(src), diffuse_ir(.18, (.11, .11, .11, .10, .09, .07, .05, .04), 9000, .0015, k["scatter"]), axes=-1)[:, :N]
    y = stereo(src) + at_level(er, -11)
    if k["extra"]:
        y = k["extra"](r, y, src, N, t)
    y = sat(hp(y, 32) / np.abs(y).max() * 1.5, k["body"][1], bias=.05)
    # then a long dark decay, blooming as the ear recovers
    T, seed, colour = k["hall"]
    tail = signal.fftconvolve(stereo(src * np.exp(-t / .2)),
                              diffuse_ir(3.6, tuple(T * v for v in (1.3, 1.3, 1.2, 1.0, .82, .6, .4, .24)), 4000, .010, seed), axes=-1)[:, :N]
    tail = eq(hp(tail, 42), colour, 1.5, .8)
    tail = sat(tail / np.abs(tail).max() * 1.4, 2.0)
    tail *= (1 - .68 * np.exp(-t / .060)) * np.clip(1 + wander(r, N, 5, .12), .5, 1.6)
    y = at_level(y * np.exp(-t / k["body"][0]), 0) + at_level(tail, k["hall_db"])
    # barrel and receiver ringing on
    f = np.array([286, 512, 1190, 1423, 2310, 2790, 4120]) * k["ring"]
    ring = modal(hertz(.2), f, [.7, .6, .5, .42, .33, .26, .18], [.7, 1, .8, .7, .5, .4, .25], N)
    y += stereo(at_level(ring * (1 - np.exp(-t / .004)), -30))
    # the bar's bottles answer, buried in the tail
    rat = np.zeros((2, N))
    for _ in range(k["glass"]):
        at = .05 + r.exponential(.15)
        add(rat, pan(glass(r, ns(.3), f0=r.uniform(1500, 3600), vel=np.exp(-at / .22) * r.uniform(.2, 1), ring=.16), r.uniform(-.9, .9)), at)
    y += at_level(fit(verb(rat, "room", -6), N), -37)
    if k["after"]:
        y += k["after"](r, N)
    return y * curve(N, [(0, 1), (dur - 1.0, 1), (dur, 0)])


@sfx(-4.8, ceil=-1.4, out=250, loud=True)
def shot(r):
    return _gunshot(r, GUN)


@sfx(-4.0, ceil=-1.4, out=300, loud=True)
def shot_sawed(r):
    return _gunshot(r, SAWED)


@sfx(-14.5, ceil=-3, out=40)
def click_empty(r):
    N = ns(.60)
    y = np.zeros(N)
    add(y, steel(r, ns(.05), size=.55, vel=.14, ring=.30), 0)                        # sear lets go
    add(y, steel(r, ns(.30), size=1.05, vel=1.0, ring=.95, tilt=.12), .0075)         # hammer lands
    add(y, wood(r, ns(.20), size=.72, vel=.95, hard=.75, ring=.7), .0075)            # stock takes the blow
    add(y, hit(r, [171, 248, 352, 531], [.06, .055, .045, .035], [1, 1, .8, .6], ns(.15), contact=.8, noise=.6), .0075, 1.0)
    add(y, steel(r, ns(.10), size=.62, vel=.34, ring=.40), .0145)                    # pin on dead primer
    add(y, steel(r, ns(.10), size=.75, vel=.16, ring=.45), .036)
    f = np.array([1137, 1723, 2391, 2466, 3407, 4705, 5980]) * (1 + .02 * r.standard_normal(7))
    sp = modal(hertz(.3) , f, [.30, .26, .30, .24, .2, .15, .1], r.uniform(.4, 1, 7), N)
    add(y, sp * (1 + .35 * wander(r, N, 60)), .009, .075)                            # mainspring shivers, then nothing
    return small_room(sat(y * .8, 1.6), -14, .5)[: ns(.62)]


def _slide(r, dur, up):
    N = ns(dur)
    e = curve(N, [(0, .25), (dur * .3, .8), (dur * .85, 1), (dur, .3)])
    y = scrape(r, e, 1100, 7200, 3200, .6) * .16
    f = [620, 1500] if up else [1450, 640]
    y += sweep_bp(r.standard_normal(N), [0, dur], f, .5) * e * .55                   # tube resonance moves with the fore-end
    y += bp(r.standard_normal(N), 130, 420) * e * .28                                # wood in the hand
    return y


def _lock(r, heavy, bright):
    """Bolt and fore-end arriving together: several big parts within 25 ms, then the stock."""
    N = ns(.42)
    y = np.zeros(N)
    for at, v, z in ((0, .8, 1.15), (.0036, .6, .85), (.0132, 1.0 * heavy, 1.0), (.0245, .26, .7)):
        add(y, steel(r, ns(.34), size=z / bright, vel=v, ring=.80), at)
    add(y, wood(r, ns(.25), size=.78, vel=1.25 * heavy, hard=.6, ring=.9), .001)
    add(y, hit(r, [142, 205, 301, 442, 640], [.09, .08, .065, .05, .04], [1, 1, .9, .7, .5], N, contact=1.2, noise=.7, noise_ms=2), .0125, 1.5 * heavy)
    return y


@sfx(-13.8, ceil=-3, out=40)
def rack_back(r):
    y = np.zeros(ns(.58))
    add(y, steel(r, ns(.08), size=.9, vel=.60, ring=.45), 0)                         # action unlocks
    add(y, wood(r, ns(.10), size=.55, vel=.55, hard=.7, ring=.6), 0)
    add(y, _slide(r, .096, True), .006)
    add(y, _lock(r, 1.0, .92), .100 - .0132)
    for at, v in ((.158, .14), (.197, .09), (.252, .06)):
        add(y, steel(r, ns(.08), size=r.uniform(.6, .9), vel=v, ring=.45), at)       # loose action
    return small_room(sat(y * .9, 1.6), -15, .4)[: ns(.56)]


@sfx(-13.2, ceil=-3, out=40)
def rack_fwd(r):
    y = np.zeros(ns(.58))
    add(y, steel(r, ns(.08), size=.7, vel=.28, ring=.4), 0)
    add(y, _slide(r, .086, False), 0, 1.1)
    add(y, plastic(r, ns(.08), size=1.0, vel=1.3), .044)                             # shell goes home
    add(y, _lock(r, 1.35, 1.08), .090 - .0132)
    add(y, wood(r, ns(.2), size=.85, vel=.8, hard=.7), .091)
    return small_room(sat(y * .9, 1.7), -15, .4)[: ns(.56)]


# ---------------------------------------------------------------- shells
@sfx(-18.5, ceil=-4, out=30)
def shell_insert(r):
    y = np.zeros(ns(.46))
    N = ns(.125)
    e = curve(N, [(0, .7), (.03, .5), (.10, 1), (.125, 0)])
    add(y, plastic(r, ns(.06), size=1.1, vel=1.3), 0)                                # rim finds the port
    add(y, scrape(r, e, 380, 2600, 900, .65) * .13, .002)                            # hull pushed against the spring
    add(y, creak(r, .11, [150, 330], [610, 990, 1570, 2480], .035, [.8, 1, .6, .3], .12), .012, .10)
    add(y, steel(r, ns(.15), size=.85, vel=.62, ring=.55), .118)                     # past the latch: click
    add(y, plastic(r, ns(.08), size=1.2, vel=2.0), .119)
    add(y, wood(r, ns(.18), size=.72, vel=.85, hard=.6, ring=.8), .158)              # and seats: thunk
    add(y, steel(r, ns(.15), size=1.1, vel=.40, ring=.6), .158)
    return small_room(sat(y, 1.3), -16, .3)[: ns(.44)]


def _hull(r, v, kind, dur=.4):
    """Spent hull meeting the table: hollow plastic tube with a brass foot."""
    N = ns(dur)
    y = wood(r, N, size=.62, vel=.55 * v ** 1.1, hard=.6 + .3 * v, ring=.7)
    f = np.array([735, 1190, 1960, 2840]) * r.uniform(.95, 1.05)                     # air column and wall of the tube
    y += hit(r, f, [.055, .045, .035, .025], [1, .8, .5, .3], N, contact=.5, noise=.3) * v * 1.1
    if kind == "brass":
        y += brass(r, N, size=1.05, vel=.75 * v, ring=.95)
    y += plastic(r, N, size=.9 + .15 * r.random(), vel=(1.7 if kind != "brass" else .7) * v, hard=.5 + .4 * v)
    return y


@sfx(-17.5, ceil=-4, out=50)
def shell_drop(r):
    y = np.zeros(ns(1.25))
    seq = ((0, 1, "brass"), (.232, .60, "plastic"), (.398, .44, "brass"), (.512, .28, "plastic"),
           (.588, .17, "brass"), (.634, .10, "plastic"), (.664, .07, "plastic"))
    for at, v, k in seq:
        add(y, _hull(r, v, k), at)
        add(y, _hull(r, v * .32, "plastic", .2), at + .010 + .012 * r.random())      # the other end slaps down
    N = ns(.52)
    ph = np.cumsum(np.interp(tt(N), [0, .52], [13, 5])) / SR
    e = curve(N, [(0, 0), (.06, 1), (.52, 0)]) * (.45 + .55 * np.abs(np.sin(np.pi * ph)))
    add(y, scrape(r, e, 380, 2300, 700, .7) * .020, .66)                             # rolls to a stop
    return small_room(y, -17, .4)[: ns(1.22)]


@sfx(-18.0, ceil=-4, out=30)
def shells_reveal(r):
    y = np.zeros(ns(.40))
    N = ns(.30)
    add(y, wood(r, N, size=.66, vel=1.0, hard=.72, ring=.85), 0)
    add(y, brass(r, N, size=1.0, vel=.42, ring=.40), 0)
    add(y, hit(r, [702, 1130, 1880], [.05, .04, .03], [1, .7, .4], N, contact=.5, noise=.3), .0005, 1.1)
    add(y, wood(r, ns(.12), size=.52, vel=.26, hard=.8), .047)                       # rocks once, settles
    add(y, brass(r, ns(.12), size=.95, vel=.13, ring=.3), .047)
    return small_room(y, -16, .3)[: ns(.38)]


# ---------------------------------------------------------------- handling the gun
@sfx(-19.5, out=40)
def gun_lift(r):
    y = np.zeros(ns(.72))
    N = ns(.09)
    add(y, bp(r.standard_normal(N), 140, 900) * exp_env(N, .016, .002), 0, .9)       # hand closes on the stock
    add(y, wood(r, ns(.15), size=1.15, vel=.45, hard=.3), .002)
    N = ns(.24)
    add(y, scrape(r, curve(N, [(0, .3), (.13, 1), (.24, 0)]), 260, 2400, 1100, .5) * .20, .015)  # drags off the leather
    add(y, creak(r, .16, [62, 128, 88], [410, 690, 1150, 1720], .05, [1, .8, .5, .3], .12), .05, .16)
    for at, v, s in ((.088, .34, .58), (.131, .16, .5), (.243, .26, .66), (.322, .12, .55)):
        add(y, steel(r, ns(.25), size=s, vel=v, ring=.9), at)                        # sling swivel
    add(y, swish(r, .40, [210, 520, 760], 1.5, .55), .16, .10)
    return small_room(y, -17, .4)[: ns(.70)]


@sfx(-14.8, out=50)
def gun_down(r):
    y = np.zeros(ns(.95))
    add(y, wood(r, ns(.5), size=1.35, vel=1.3, hard=.35, ring=1.35), 0)
    add(y, thump(r, ns(.8), 150, 58, .022, .085), 0, .75)
    add(y, steel(r, ns(.25), size=1.2, vel=.28, ring=.8), .003)
    add(y, hit(r, [402, 655, 1010, 1540, 2230, 3310, 4700], [.24, .2, .17, .13, .1, .07, .05],
               [1, .9, .9, .7, .55, .35, .2], ns(.45), contact=.5, noise=.5), .078, .95)  # barrel meets the ring
    add(y, wood(r, ns(.4), size=1.1, vel=1.0, hard=.55, ring=1.2), .079)
    add(y, thump(r, ns(.6), 170, 72, .018, .06), .078, .45)
    for at, v in ((.128, .22), (.171, .13), (.226, .08), (.262, .05)):
        add(y, steel(r, ns(.2), size=r.uniform(.6, 1), vel=v, ring=.8), at)
    return small_room(sat(y, 1.5), -15, .5)[: ns(.92)]


@sfx(-16.5, ceil=-4, out=70)
def aim_swing(r):
    y = np.zeros(ns(.66))
    add(y, wood(r, ns(.12), size=.7, vel=.30, hard=.5), 0)                           # grip tightens, off it goes
    add(y, steel(r, ns(.08), size=.6, vel=.10, ring=.5), .002)
    add(y, swish(r, .40, [260, 760, 1150, 520, 240], 1.7, .34, 1.5), 0, .42)
    add(y, swish(r, .30, [1100, 2900, 1500], 1.1, .42, 2.0), .01, .10)
    fr = np.array([385, 612, 940, 1430, 2080, 3010])
    add(y, creak(r, .27, [58, 118, 170, 96], fr, [.07, .065, .055, .045, .035, .025], [.7, 1, .9, .7, .4, .25], .14), .015, .34)
    add(y, wood(r, ns(.2), size=.75, vel=.80, hard=.6), .300)                        # stock seats in the shoulder
    add(y, steel(r, ns(.18), size=.95, vel=.42, ring=.7), .301)
    add(y, steel(r, ns(.10), size=.6, vel=.12, ring=.6), .352)
    return small_room(y, -16, .4)[: ns(.64)]


# ---------------------------------------------------------------- body and nerves
def chest(y):
    """Less of what only moves air and more of what a phone can say: heard as well as before, it can beat much further below the shot."""
    return eq(shelf(y, 110, -7), 330, 5, .7)


@sfx(-15.5, ceil=-4, out=60)
def heartbeat(r):
    y = np.zeros(ns(.86))
    add(y, beat(r, 1.0, 1.0), 0)
    add(y, beat(r, .72, 1.20, .30), .292)
    return chest(fit(small_room(y, -22, .3), ns(.82)))


HEARTS = (.12, .46, .80)                                                             # where the game beats a heart into the aim, of its whole


@sfx(-18.0, out=28)
def tension_riser(r):
    """Strings that shake on the same few notes until the bow bites, a trigger spring taking the load. The hearts are the game's:
    here the blood only takes the rest away for a moment each time. The usual aim plays it 1.556 times faster, up into D minor."""
    dur = 1.42
    N = ns(dur)
    t = tt(N)
    u = t / dur
    y = np.zeros((2, N))
    for m, p, g in ((62, -.5, 1), (63, .5, .9), (68, -.15, .8), (69, .3, .8), (74, .65, .5), (75, -.7, .5), (81, .1, .3), (80, -.3, .3)):
        f = hz(m - 7.65 + wander(r, N, 6, .07))
        ph = 2 * np.pi * np.cumsum(f) / SR
        fc = 500 + 3400 * u ** 1.6
        v = np.zeros(N)
        for h in range(1, min(40, int(11000 / hz(m)))):                              # closer and closer to the bridge
            v += np.sin(h * ph + r.uniform(0, 6.28)) * h ** -(.95 - .35 * u) / np.sqrt(1 + (h * f / fc) ** 4) * np.abs(np.sin(np.pi * h * .09)) ** .5
        s = 2 * np.pi * np.cumsum(12 + wander(r, N, 5, .6)) / SR + r.uniform(0, 6.28)
        turn = .5 + .5 * np.abs(np.sin(s / 2)) ** .55                                # every change of bow is a small gap
        hair = bp(r.standard_normal(N), 1800, 7500) * (1 - turn) * .5 * (.3 + u)
        y += pan((v * turn / 3 + hair * .10) * g, p)
    y = at_level(y * db(-28 * (1 - u ** 1.4)), -10)
    y += stereo(at_level(creak(r, dur, [16, 26, 48, 95], np.array([430, 760, 1210, 1890, 2900]) * .8, [.06, .05, .04, .035, .025],
                               [.8, 1, .85, .6, .3], .14, env=.30 + .70 * u ** 1.3), -18))
    sear = np.zeros(N)
    for at in (.30, .62, .86, 1.04, 1.18, 1.29, 1.37):
        add(sear, steel(r, ns(.05), size=.66, vel=.5, ring=.25), at, .4 + .6 * at / dur)
    y += stereo(at_level(sear, -20))
    add(y, at_level(wood(r, ns(.12), size=.8, vel=.5, hard=.5, ring=.5), -27))          # the hand closes on the stock
    y = sat(y / np.abs(y).max() * .9, 1.6)
    y = eq(shelf(y, 170, -9), 270, -7, .6)                                           # the register of the heart is left to the heart
    for v in HEARTS:
        s = np.clip(t - (v * 1.4 - .012), 0, None)
        y = y * (1 - .70 * np.minimum(s / .012, 1) * np.exp(-np.clip(s - .12, 0, None) / .11))
    return y + verb(y, "room", -14, None, tail=.3)[:, :N]


@sfx(-22.0, ceil=-3, out=400, inn=14)
def ear_ring(r):
    N = ns(3.05)
    t = tt(N)
    y = np.zeros((2, N))
    for f, a, tau in ((3130, .62, 1.05), (3168, .40, .9), (4215, 1.0, 1.25), (4229, .55, 1.1), (6270, .30, .7),
                      (7905, .18, .5), (2090, .16, .5)):
        for c in range(2):
            fm = f * 2 ** (wander(r, N, 1.3, 2.4) / 1200) * (1 + .0007 * (c - .5))
            tone = np.sin(2 * np.pi * np.cumsum(fm) / SR + r.random() * 6)
            nz = modal(r.standard_normal(N), [f], [1.1], [1], N)
            nz /= nz.std() * 1.41
            y[c] += (.55 * tone + .6 * nz) * a * np.exp(-t / tau) * np.clip(1 + wander(r, N, 2.5, .22), .1, 2)
    # the world heard through cotton
    lowr = lp(colored(r, N, -5), 230, 2) * np.exp(-t / .75)
    y += stereo(lowr / np.abs(lowr).max()) * .75
    for at, v in ((.42, .55), (.71, .35), (1.38, .35), (1.67, .22)):
        add(y, lp(beat(r, v, .95), 240), at, .8)
    return y


@sfx(-19.0, ceil=-8, loop=True)
def ritual_hold(r):
    """2.0 s seamless loop. Quiet at the seam, swells to a peak near 1.6 s, breathes back in."""
    N = ns(2.0)
    t = tt(N)
    u = t / 2.0
    y = np.zeros((2, N))
    # integer cycles per loop keep every partial seamless
    for f, a in ((36.5, .5), (73.5, 1.0), (74.0, .7), (110.0, .85), (110.5, .5), (147.0, .75), (155.5, .28), (220.5, .42),
                 (294.0, .24), (311.0, .10), (441.0, .10)):
        for c in range(2):
            am = np.clip(1 + wander(r, N, 1.6, .30, periodic=True), .1, 2)
            y[c] += np.sin(2 * np.pi * f * t + r.random() * 6.28) * a * am
    y = np.tanh(y * .75 + .15)
    y -= y.mean(-1, keepdims=True)
    air = np.stack([filt_circ(colored(r, N, -4), lambda f: np.exp(-.5 * (np.log2(f / 330) / .8) ** 2)) for _ in range(2)])
    y += air / air.std() * .16
    cr = np.zeros((2, N))
    for at, d, g in ((.62, .34, .8), (1.22, .42, 1.0)):
        k = creak(r, d, [34, 72, 118, 60], [272, 431, 688, 1080, 1610, 2300], [.09, .08, .06, .045, .035, .025],
                  [.8, 1, .9, .6, .35, .2], .16)
        addc(cr, pan(k, r.uniform(-.4, .4)), at * SR, g * .5)
    cr = conv_circ(cr, room_ir("room"), -9) + cr
    swell = db(-26 + 26 * np.where(u < .80, np.sin(np.pi / 2 * u / .80) ** 1.5,
                                   .5 + .5 * np.cos(np.pi * np.clip((u - .80) / .20, 0, 1))))
    return y * swell * .5 + cr * swell * .5


# ---------------------------------------------------------------- candles
@sfx(-17.5, ceil=-4, out=150)
def candle_out(r):
    N = ns(1.35)
    t = tt(N)
    y = np.zeros(N)
    # breath: lips, then air rolling over the wick
    puff = breath(r, .42, [(0, .25), (.045, 1), (.16, .60), (.42, 0)], [(1100, 2300, 4200), (760, 1600, 3300), (430, 1050, 2500)], tilt=-1.0, air=.40)
    add(y, puff, 0, .20)
    gust = bp(r.standard_normal(N), 140, 520, 1) * curve(N, [(0, .2), (.05, 1), (.30, 0), (1.35, 0)]) * np.clip(1 + wander(r, N, 9, .25), .2, 2)
    y += gust / np.abs(gust).max() * .26
    # wet wick: hiss with a grain, dying slowly
    e = np.clip((t - .13) / .07, 0, 1) * np.exp(-np.clip(t - .20, 0, None) / .30)
    hs = hp(r.standard_normal(N), 2600) * e * np.clip(1 + wander(r, N, 38, .35), 0, 3)
    y += hs / hs.std() * .055
    y += scrape(r, e, 2400, 9500, 900, .9) * .035
    # something leaves the room: a sinking, breathy fifth
    gl = np.zeros(N)
    for m, a in ((62, 1), (69, .6), (68.4, .35)):
        f = hz(m - 3.5 * (t / 1.35) ** 1.4 + wander(r, N, 4, .08))
        gl += np.sin(2 * np.pi * np.cumsum(f) / SR) * a + .35 * np.sin(4 * np.pi * np.cumsum(f) / SR) * a
    gl *= curve(N, [(0, 0), (.22, 1), (.6, .5), (1.35, 0)]) * np.clip(1 + wander(r, N, 7, .3), 0, 2)
    y += gl * .016
    return fit(verb(y, "room", -14, tail=.6), N)


@sfx(-18.0, ceil=-4, out=200)
def candle_lit(r):
    N = ns(1.25)
    t = tt(N)
    y = np.zeros(N)
    es = curve(N, [(0, .55), (.02, .8), (.15, 1), (.20, .4), (.27, 0), (1.25, 0)])
    y += scrape(r, es * np.clip(1 + wander(r, N, 55, .35), .1, 2), 1900, 10000, 6500, .55) * .15   # match head dragged along the strip
    y += scrape(r, es, 600, 1900, 2400, .5) * .06
    g = curve(N, [(0, 0), (.060, 0), (.235, 1), (1.25, 1)])                          # catches, does not explode
    ef = g * (np.exp(-np.clip(t - .235, 0, None) / .21) + .17 * np.exp(-np.clip(t - .235, 0, None) / .58))
    fl = sweep_bp(r.standard_normal(N), [.06, .20, .45, 1.25], [5200, 3400, 1900, 1100], 2.4)
    flick = np.clip(1 + wander(r, N, 11, .28), .1, 2.2)
    y += fl / fl.std() * ef * flick * .085                                           # phosphorus flares
    w = bp(r.standard_normal(N), 180, 700, 1) * g * np.exp(-np.clip(t - .24, 0, None) / .23) * flick
    y += w / w.std() * .006                                                          # just a hint of flame body: more would be a gunshot
    y += scrape(r, .5 * ef + .06 * g * np.exp(-t / .8), 1200, 7000, 900, .9) * .030  # settles, whispering
    return fit(verb(y, "room", -15, tail=.5), N)


# ---------------------------------------------------------------- items
def leather(r, dur, rate=(34, 78, 52), size=1.0, env=None):
    """Old leather under load: dry stick-slip through a soft, damped hide."""
    f = np.array([310, 455, 640, 880, 1240, 1730, 2350]) / size
    c = creak(r, dur, rate, f, [.026, .024, .022, .019, .016, .013, .010], [.7, 1, 1, .85, .6, .4, .25], .30, env)
    N = len(c)
    t = tt(N)
    rub = scrape(r, np.clip(np.sin(np.pi * t / dur), 0, 1), 380, 2600, 900, .6)
    return c / np.abs(c).max() + rub * .10


@sfx(-21.0, ceil=-6, out=30)
def item_pick(r):
    y = np.zeros(ns(.34))
    add(y, wood(r, ns(.06), size=.42, vel=.22, hard=.55, ring=.5), 0)                # fingertips land
    N = ns(.17)
    e = curve(N, [(0, .35), (.055, 1), (.17, 0)])
    add(y, scrape(r, e * np.clip(1 + wander(r, N, 28, .45), .1, 2), 300, 2400, 1500, .55) * .30, .004)         # drags off the table
    add(y, bp(r.standard_normal(N), 900, 5200) * e * np.clip(1 + wander(r, N, 40, .5), 0, 3), .012, .10)       # sleeve
    return small_room(y, -16, .25)[: ns(.32)]


@sfx(-18.5, ceil=-5, out=30)
def item_deal(r):
    y = np.zeros(ns(.42))
    add(y, wood(r, ns(.25), size=.56, vel=1.0, hard=.72, ring=.9), 0)
    N = ns(.08)
    add(y, bp(r.standard_normal(N), 420, 3200) * exp_env(N, .011, .001), 0, .60)     # felt under it
    add(y, thump(r, ns(.16), 190, 96, .012, .035), 0, .16)
    add(y, wood(r, ns(.12), size=.44, vel=.42, hard=.8, ring=.7), .048)              # second edge comes down
    add(y, steel(r, ns(.08), size=.5, vel=.07, ring=.5), .050)
    N = ns(.09)
    add(y, scrape(r, curve(N, [(0, 1), (.09, 0)]), 500, 2600, 700, .5) * .05, .055)
    return small_room(y, -15, .3)[: ns(.40)]


@sfx(-17.5, out=150)
def use_magnifier(r):
    N = ns(1.45)
    y = np.zeros((2, N))
    add(y, steel(r, ns(.2), size=.6, vel=.30, ring=.8), 0)                           # brass rim
    add(y, pan(glass(r, N, f0=1174.7, vel=.95, ring=1.25), -.15), .004)              # lens, tuned to D
    add(y, pan(glass(r, N, f0=1760.0, vel=.40, ring=1.1), .3), .085)
    # light sliding over glass: a cloud of tiny tuned grains sweeping upward
    for _ in range(64):
        at = .10 + .85 * r.beta(1.5, 2.0)
        m = r.choice([86, 89, 93, 98, 101, 105]) + r.normal(0, .06)
        g = modal(hertz(.12), [hz(m), hz(m) * 2.76], [.24, .10], [1, .3], ns(.30))
        add(y, pan(g, r.uniform(-.9, .9)), at, .055 * np.sin(np.pi * min(1, (at - .05) / .95)) * r.uniform(.4, 1))
    t = tt(N)
    sw = sweep_bp(r.standard_normal((2, N)), [0, .75, 1.45], [1500, 5600, 3800], .7)
    y += sw * curve(N, [(0, 0), (.62, 1), (1.45, 0)]) * .10
    lowt = np.sin(2 * np.pi * np.cumsum(hz(62 + wander(r, N, 4, .05))) / SR) + .5 * np.sin(2 * np.pi * hz(68) * t)
    y += stereo(lowt * curve(N, [(0, 0), (.5, 1), (1.3, 0), (1.45, 0)])) * .035
    return fit(verb(y, "plate", -13, tail=1.0), N)


def breath(r, dur, env_pts, formants, tilt=-3.0, air=.10):
    """Turbulent air through a mouth: formant-shaped noise with a little flutter."""
    N = ns(dur)
    n = colored(r, N, tilt, lo=120)
    F = np.array(formants, float)
    tv = np.linspace(0, dur, len(F))

    def m(f, t):
        g = air
        for k, (bw, a) in enumerate(((.34, 1.0), (.26, .8), (.22, .55))):
            fc = np.interp(t[0], tv, F[:, k])[None]
            g = g + a * np.exp(-.5 * (np.log2(np.maximum(f, 40) / fc) / bw) ** 2)
        return g

    y = stft_mask(n, m)
    return y / y.std() * curve(N, env_pts) * np.clip(1 + wander(r, N, 22, .16), .2, 2)


def bubble(r, f0, rise, tau, vel=1.0):
    """Minnaert bubble: damped tone whose pitch climbs a little as it reaches the surface."""
    N = ns(tau * 7)
    t = tt(N)
    f = f0 * (1 + rise * (1 - np.exp(-t / (tau * 1.4))))
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / tau) * (1 - np.exp(-t / .0012)) * vel


# A chemist's bottle, small, of brown glass, with some twenty tablets in it that nearly fill it. The wall would sing, but there is a hand round it;
# the tablets are pressed powder, 11 mm across: they have no note at all, only a very short tick. n is how many times they touch in one stroke.
FLASK = np.array([3420, 3466, 4310, 4374, 6150, 6242, 9700, 9850])
PILLS = dict(z=1.33, ring=.014, hard=1.35, air=.053, chalk=.76, tab=1.35, n=36, pre=.13, rush=.036, dull=.35, first=.44, spread=.005, post=1.26, back=.0066, fall=.059, big=.74, slide=.80, hand=.126, home=.75, lead=.90)
LOOSE = dict(z=.86, ring=.030, hard=1.3, air=.30, chalk=.43, tab=1.0)                # and with no hand round it


def flask(r, N, vel=1.0, ring=1.0, hard=1.0, air=1.0, z=1.0, s=PILLS):
    """A tablet against the glass, from the inside: chalk, so never quite a clink."""
    f = FLASK * z * s["z"] * (1 + .006 * r.standard_normal(8))
    y = hit(r, f, decay_law(f, s["ring"] * ring, 3500, .5), np.array([1, .85, .75, .6, .55, .45, .3, .25]) * r.uniform(.5, 1.3, 8), N, contact=.25 - .17 * s["hard"] * hard, noise=.5, noise_ms=.35)
    y += hit(r, np.array([1850, 2700, 3900, 5500]) * s["tab"] * r.uniform(.9, 1.1, 4), np.array([.007, .006, .005, .004]) / s["tab"], [.8, 1, .8, .5], N, contact=.16, noise=.8, noise_ms=.5) * s["chalk"]
    return vel * (y + hit(r, np.array([560, 1390, 2120]) * z * s["z"], [.024, .014, .010], [1, .6, .5], N, contact=.45) * s["air"] * air)


def shake(r, y, at, v):
    """The whole load slides up the glass, stops together against the shoulder, and lies down."""
    s = PILLS
    n = int(s["n"])
    k = ns(s["rush"] + .012)
    add(y, bp(r.standard_normal(k), 1900, 7500, 1) * curve(k, [(0, 0), (s["rush"], 1), (s["rush"] + .012, .1)]), at - s["rush"], s["slide"] * v)
    for d in -s["rush"] * r.random(int(n * s["pre"])) ** 1.5:                        # tablet on tablet, on the way
        add(y, flask(r, ns(.05), s["dull"] * .5 * v * r.uniform(.2, 1) ** s["big"] * (1 + d / s["rush"] * .8), .4, .8, .5, r.uniform(.98, 1.02)), at + d)
    late = np.concatenate([[0], np.abs(r.normal(0, s["spread"], n)), .006 + r.gamma(1.6, s["back"], int(n * s["post"]))])
    for i, d in enumerate(late):
        g = s["first"] if i == 0 else r.uniform(.12, 1) ** s["big"] * np.exp(-d / s["fall"])
        add(y, flask(r, ns(.10), .50 * g * v, r.uniform(.8, 1.1), r.uniform(.7, 1.1), 1, r.uniform(.985, 1.015)), at + d)
    k = ns(.05)
    add(y, bp(r.standard_normal(k), 170, 640, 1) * exp_env(k, .008, .001), at, s["hand"] * v)                                             # and the hand that stops it


WAX = dict(tic=-23.0, wet=.25, fizz=-22.5, rise=.07, low=1.0, rate=950, hiss=.3, pop=.0011)
CAP = dict(turn=.046, slow=95, quick=230, grate=-27.0, pop=-22.0, hollow=2.0, lip=.80)


def cap(r, y, at):
    """A ribbed screw cap: it grates over its thread, a few teeth, and lets go at `at`."""
    s = CAP
    k = ns(s["turn"])
    p = pulses(r, k, np.geomspace(s["slow"], s["quick"], k), .15, .5) * curve(k, [(0, .35), (s["turn"] * .8, 1), (s["turn"], .3)])
    a = np.zeros(ns(.10))
    add(a, modal(p, [1180, 1760, 2540, 3650, 5200, 7400], [.006, .005, .0045, .004, .003, .002], [.6, 1, 1, .8, .6, .4], k) + modal(p, FLASK[:4] * PILLS["z"], .010, [.3, .3, .2, .2], k))
    add(y, at_level(a, s["grate"]), at - s["turn"] - .004)
    b = hit(r, [940, 1720, 2870, 4300, 6500], [.014, .011, .008, .005, .003], [.8 * s["hollow"], 1, .9, .6, .4], ns(.10), contact=.12, noise=.6, noise_ms=.5)
    b = b / np.abs(b).max()
    add(b, flask(r, ns(.08), s["lip"], .8, 1, .3, 1.1), .0012)                       # and a tablet comes out past the lip
    add(y, at_level(b, s["pop"]), at)


def fizz_out(r, dur, rate, dark=1.0, pop=.0011):
    """A tablet giving up its gas: bubbles smaller than a pinhead, each one a click with a pitch. `rate` is an envelope, bursts a second."""
    N = ns(dur)
    y = np.zeros(N + ns(.02))
    crowd = np.exp(np.clip(wander(r, N, 30, .5), -1.5, 1.2))
    for i in np.flatnonzero(r.random(N) < rate * crowd / SR):
        f = 2300 * dark * 4.2 ** r.beta(1.3, 1.5)
        d = pop * (4000 / f) ** .5 * r.uniform(.7, 1.6)
        k = ns(7 * d)
        q = tt(k)
        y[i:i + k] += np.sin(2 * np.pi * f * (q + .10 * q * q / d)) * np.exp(-q / d) * np.minimum(q / .00008, 1) * min(r.random() ** -.55, 5) * .2
    return y[:N]


@sfx(-17.0, ceil=-4, out=40)
def use_aspirin(r):
    """A bottle of tablets: off the tray, shaken twice, the cap comes off and one tablet with it, and the candle's wax takes it. The match is struck
    on top of the end."""
    N = ns(1.30)
    w = WAX
    y = np.zeros(N)
    a = wood(r, ns(.24), size=.50, vel=.20, hard=.6, ring=.6)                        # a heavy little foot leaves the tray
    add(a, flask(r, ns(.12), .20, 1.1, .8), .001)
    for d in np.sort(r.uniform(.020, .150, 11)):                                     # and what is in it slides over
        add(a, flask(r, ns(.10), .13 * r.uniform(.3, 1), .8, .6, .8), d)
    add(y, at_level(a, -27))
    a = np.zeros(ns(.50))
    h, q = PILLS["home"], PILLS["lead"]
    for at, v in ((.076, q * .55), (.128, q * .75), (.183, q), (.240, .92), (.295, .92 * h), (.350, 1.0), (.402, h)):       # carried, then up against the shoulder and back, twice
        shake(r, a, at, v)
    add(y, at_level(a, -15))
    cap(r, y, .460)
    T = .460
    for d, g in ((.055, .10), (.081, .07), (.120, .045)):                            # the others fall back
        add(y, flask(r, ns(.10), g, .8, .6), T + d)
    T = .740                                                                         # soft wax, and it starts to give up its gas
    a = hit(r, [1040, 1710, 2580, 4100], [.013, .010, .007, .005], [1, .9, .7, .5], ns(.10), contact=.30, noise=.7, noise_ms=.8)
    a = a / np.abs(a).max() * (1 - w["wet"])
    add(a, bubble(r, 760, .9, .0065, w["wet"]), .002)
    add(y, at_level(a, w["tic"]), T)
    k = N - ns(T)
    e = curve(k, [(0, 0), (.3 * w["rise"], .2), (w["rise"], 1), (.24, .85), (.38, .40), (.505, .04), (.56, 0)])
    a = fizz_out(r, k / SR, w["rate"] * e, w["low"], w["pop"]) * (.35 + .65 * e)
    h = bp(r.standard_normal(k), 4200, 11000, 1) * e * np.clip(1 + wander(r, k, 45, .4), 0, 2.2)
    add(y, at_level(a + h / h.std() * a.std() * w["hiss"], w["fizz"]), T)
    return small_room(y, -18, .3)[:N]


FOOT = dict(ring=1.65, wood=.60, hop=.75, n=32, first=.042, shrink=.69, calm=.815, soft=.40, z=1.0, late=.048)


@sfx(-21.0, ceil=-8, out=60)
def pill_rattle(r):
    """The same bottle when somebody hits the table: its foot chatters on the wood, faster and faster, and the tablets hop. No hand is on it now:
    it rings longer."""
    N = ns(.28)
    s = FOOT
    y = np.zeros(N)
    at = 0.0
    for i in range(8):
        v = s["calm"] ** i
        f = FLASK[:6] * LOOSE["z"] * s["z"] * (1 + .008 * r.standard_normal(6))      # it stands on another point of its foot each time
        add(y, hit(r, f, decay_law(f, LOOSE["ring"] * s["ring"], 3500, .5), np.array([1, .8, .7, .6, .4, .3]) * r.uniform(.4, 1.3, 6), ns(.10), contact=s["soft"], noise=.6, noise_ms=.5), at, .42 * v)
        add(y, hp(wood(r, ns(.04), size=.36, vel=v, hard=.85, ring=.4), 420, 2), at, s["wood"])
        at += s["first"] * s["shrink"] ** i * r.uniform(.85, 1.15)
    for d in np.sort(r.gamma(1.7, s["late"], int(s["n"]))):
        if d < .20:
            add(y, flask(r, ns(.09), s["hop"] * r.uniform(.15, 1) ** 1.3 * np.exp(-d / .080), s["ring"], r.uniform(.6, 1), .12, r.uniform(.98, 1.02), LOOSE), .003 + d)
    return small_room(y, -18, .2)[:N]


@sfx(-16.5, ceil=-4, out=60)
def use_pliers(r):
    y = np.zeros(ns(.84))
    add(y, steel(r, ns(.20), size=.85, vel=.85, ring=.6), 0)                         # jaws bite
    add(y, steel(r, ns(.15), size=1.1, vel=.45, ring=.5), .026)
    add(y, wood(r, ns(.12), size=.6, vel=.7, hard=.7), 0)
    d = .255                                                                         # metal under stress: crunch, not buzz
    N = ns(d)
    t = tt(N)
    e = curve(N, [(0, 0), (.04, .45), (.215, 1), (d, .2)])
    fr = 430 * (9000 / 430) ** np.sort(r.random(26))
    g = grains(r, N, 1500 * (.3 + 1.4 * t / d), heavy=1.0) * e + pulses(r, N, 30 + 55 * t / d, .45, .8) * e * 2.0
    z = modal(g, fr, .030 * (fr / 1500) ** -.3 * r.lognormal(0, .4, 26), r.rayleigh(.8, 26), N)
    add(y, z / np.abs(z).max(), .060, 2.7)
    gl = 1500 * 2 ** (.55 * t / d + .10 * wander(r, N, 9))
    sq = np.sin(2 * np.pi * np.cumsum(gl) / SR + 2.2 * np.sin(np.pi * np.cumsum(gl) / SR)) * e * np.clip(wander(r, N, 13), 0, 3)
    add(y, sq, .060, .05)
    add(y, steel(r, ns(.35), size=1.05, vel=1.35, ring=.95, tilt=.1), .320)          # gives way
    add(y, wood(r, ns(.25), size=.85, vel=1.3, hard=.65), .320)
    for at, v in ((.368, .32), (.427, .20), (.468, .11)):
        add(y, steel(r, ns(.2), size=r.uniform(.6, .8), vel=v, ring=.8), at)
    return small_room(sat(y, 1.4), -16, .45)[: ns(.79)]


@sfx(-16.5, ceil=-4, out=60)
def use_saw(r):
    y = np.zeros(ns(1.82))
    f = np.array([540, 905, 1465, 2130, 2980, 4150, 5600, 7300])                     # barrel singing under the blade
    for at, d, v, s0 in ((0, .185, 1.0, 1.0), (.189, .165, .42, .84), (.377, .185, 1.05, 1.04), (.566, .165, .45, .86),
                         (.754, .189, 1.15, 1.10)):                                  # push bites, pull skates back
        N = ns(d)
        spd = curve(N, [(0, .3), (d * .30, 1), (d * .75, .92), (d, .25)])
        e = curve(N, [(0, 0), (.018, .8), (d * .7, 1), (d, 0)])
        teeth = pulses(r, N, 310 * s0 * spd + 60, .16, .7)                           # each tooth bites and skips
        x = teeth * 1.0 + grains(r, N, 5200 * spd, heavy=.8) * .30 + r.standard_normal(N) * .10
        g = modal(x * e, f * (1 + .01 * r.standard_normal(8)), [.022, .022, .02, .018, .016, .014, .012, .01],
                  [.35, .55, .85, 1, 1, .9, .7, .45], N + ns(.04))
        add(y, g, at, .30 * v)
        add(y, scrape(r, e * spd, 1900, 9000, 4200, .55), at, .24 * v)               # filings
        add(y, bp(r.standard_normal(N), 170, 620) * e, at, .20 * v)                  # arm and table shaking
    add(y, steel(r, ns(.2), size=.9, vel=.95, ring=.6), .943)                        # last bridge of steel snaps
    tube = np.array([905, 911, 2380, 2410, 4460, 6900, 9400])
    for at, v in ((1.200, 1.0), (1.338, .55), (1.421, .32), (1.472, .18), (1.503, .1)):  # cut barrel hits the table
        add(y, hit(r, tube * (1 + .004 * r.standard_normal(7)), [.42, .40, .30, .28, .2, .13, .08],
                   [1, .8, .9, .6, .55, .35, .2], ns(.42), contact=.18, noise=.3), at, .62 * v)
        add(y, wood(r, ns(.25), size=.85, vel=.9 * v, hard=.7), at)
    return small_room(sat(y, 1.4), -16, .5)[: ns(1.78)]


@sfx(-16.8, ceil=-4, out=60)
def use_cuffs(r):
    """Irons thrown on the tray: the bows spring open, iron lands at .180, the teeth zip past, both bows lock at .345."""
    y = np.zeros(ns(1.00))

    def pawl(at, v):
        """Tooth of the ratchet: spring steel snapping into the next notch."""
        add(y, steel(r, ns(.05), size=.64 * r.uniform(.97, 1.03), vel=v, ring=.20, tilt=.2), at)
        add(y, steel(r, ns(.03), size=.46, vel=v * .45, ring=.14, tilt=.25), at + .0035)
        add(y, plastic(r, ns(.03), size=1.2, vel=v * 1.3), at)

    def link(at, v):
        """Two links of the chain knocking."""
        add(y, steel(r, ns(.10), size=r.uniform(.42, .62), vel=v, ring=.45), at)
        add(y, steel(r, ns(.06), size=r.uniform(.42, .62), vel=v * .5, ring=.3), at + r.uniform(.006, .014))

    add(y, steel(r, ns(.16), size=.88, vel=.5, ring=.5), 0)
    pawl(0, .25)
    pawl(.031, .18)
    for at in (.062, .097, .139):
        link(at + r.uniform(-.01, .01), r.uniform(.05, .10))
    add(y, wood(r, ns(.3), size=.95, vel=.60, hard=.5), .180)
    add(y, thump(r, ns(.25), 190, 100, .014, .035), .180, .17)
    add(y, steel(r, ns(.25), size=1.26, vel=.44, ring=.7), .180)
    add(y, steel(r, ns(.15), size=.99, vel=.20, ring=.6), .197)
    at = .214
    for k in range(8):
        pawl(at, .75 + .5 * k / 8)
        at += .0165 * .97 ** k
    for at, v in ((.345, 1.6), (.374, 1.36)):                                        # one bow, then the other
        add(y, steel(r, ns(.28), size=1.1 if v > 1.5 else 1.01, vel=v, ring=.45), at)
        add(y, steel(r, ns(.12), size=.84 if v > 1.5 else .77, vel=.55 * v, ring=.34), at + .0082)
        add(y, wood(r, ns(.2), size=.75, vel=.85 * v, hard=.65), at + .001)
        add(y, thump(r, ns(.25), 210, 110, .012, .035), at, .3 * v)
    for _ in range(6):                                                               # the chain settles
        at = .42 + r.exponential(.08)
        if at < .80:
            link(at, r.uniform(.04, .10))
    return small_room(sat(y, 1.4), -16, .4)[: ns(.92)]


COIN = np.array([4210, 4226, 7280, 9790, 9815, 12100, 14300])                        # free disc, doublets split by wear


def _coin(r, N, vel=1.0, ring=1.0):
    y = hit(r, COIN * (1 + .002 * r.standard_normal(7)), np.array([.42, .40, .34, .27, .25, .18, .12]) * ring,
            np.array([.75, .65, .95, .85, .65, .5, .4]) * r.uniform(.6, 1.3, 7), N, contact=.05, noise=.20, noise_ms=.4)
    return (y + steel(r, N, size=.36, vel=.55, ring=.22, tilt=.35)) * vel


@sfx(-17.5, ceil=-4, out=60)
def use_coin(r):
    y = np.zeros(ns(1.66))
    N = ns(.88)
    t = tt(N)
    add(y, plastic(r, ns(.05), size=.6, vel=1.6, hard=.9), 0)                        # thumbnail
    fl = _coin(r, N, 1.0, 3.2)                                                       # nothing damps it in the air
    ph = np.pi * np.cumsum(33 - 17 * (t / .86) + wander(r, N, 6, .8)) / SR           # faces per second, slowing at the top
    fl *= (.15 + .85 * np.abs(np.sin(ph)) ** 1.5) * (1 + 2.4 * np.sin(np.pi * np.clip(t / .86, 0, 1)))   # it flies up at the eye and falls away
    add(y, fade(fl, 0, 15), .001, .44)
    air = bp(r.standard_normal(N), 900, 5200) * np.abs(np.sin(ph)) ** 4 * np.sin(np.pi * np.clip(t / .84, 0, 1)) ** 1.5
    add(y, air / np.abs(air).max(), .01, .09)                                        # edge chopping the air
    for at, v in ((.860, 1.0), (.978, .50), (1.050, .32)):
        add(y, _coin(r, ns(.4), .66 * v, .42), at)
        add(y, wood(r, ns(.2), size=.56, vel=1.05 * v, hard=.85, ring=.8), at)
    at = 1.100                                                                       # Euler disk: faster, flatter, silent
    while at < 1.42:
        u = (at - 1.100) / .32
        v = .32 * (1 - .70 * u) * r.uniform(.75, 1.25)
        add(y, _coin(r, ns(.10), .34 * v, .14), at)
        add(y, wood(r, ns(.05), size=.46, vel=.75 * v, hard=.9, ring=.4), at)
        at += 1 / (22 + 58 * u ** 1.6) * r.uniform(.94, 1.06)
    add(y, wood(r, ns(.12), size=.55, vel=.42, hard=.8), 1.435)
    add(y, _coin(r, ns(.10), .16, .10), 1.435)
    return small_room(y, -16, .4)[: ns(1.58)]


# ---------------------------------------------------------------- feedback stingers
@sfx(-16.0, out=250)
def good(r):
    N = ns(1.85)
    y = np.zeros((2, N))
    for m, at, a, g in ((50, 0, .10, .9), (57, .0, .16, .7), (62, .07, .16, .8), (66, .16, .18, .55), (69, .25, .20, .6),
                        (74, .34, .22, .42)):
        add(y, bowed(r, m, .75 - at * .5, a, .95, bright=.35, ratios=(1, 2.0, 3.01, 4.02), shimmer=.45), at, g)
    for m, at in ((74, .10), (81, .22), (86, .34), (90, .46)):
        add(y, pan(glass(r, ns(1.2), f0=float(hz(m)), vel=.20, ring=.9, hard=.4), r.uniform(-.6, .6)), at)
    w = sweep_bp(r.standard_normal((2, N)), [0, .5, 1.8], [320, 1700, 700], 1.4) * curve(N, [(0, 0), (.42, 1), (1.7, 0), (1.85, 0)])
    y += w * .10
    add(y, beat(r, .8, 1.0), 0, .30)
    return fit(verb(y, "plate", -10, tail=1.2), N)


@sfx(-14.0, out=250)
def bad(r):
    N = ns(1.75)
    t = tt(N)
    y = np.zeros((2, N))
    add(y, big_drum(r, 1.3, 58, .9), 0, .75)
    for m, g in ((38, 1.0), (44, .75), (51, .55), (50, .5)):                         # D, G#, Eb: the question, slammed
        add(y, low_brass(r, m, .34, .018, .62, bright=.75, growl=.5), 0, g * .52)
    add(y, pan(piano(r, 32, .9, .95), -.2), 0, .55)
    add(y, pan(piano(r, 38, .9, .85), .1), 0, .4)
    f = hz(56 - 5.0 * np.clip(t / 1.1, 0, 1) ** .8 + wander(r, N, 6, .12))
    gl = np.zeros(N)
    for h in range(1, 14):
        gl += np.sin(h * 2 * np.pi * np.cumsum(f) / SR + h) / h ** .8 / np.sqrt(1 + (h * f / 900) ** 2)
    y += stereo(gl * curve(N, [(0, 0), (.03, 1), (.4, .5), (1.2, 0), (1.75, 0)])) * .10   # sinks away
    add(y, pan(pipe(r, 207, 1.3, .7, ring=.7), .3), .004, .42)
    y = sat(y, 1.3)
    return fit(verb(y, "dark", -13, tail=1.4), N)


@sfx(-19.5, ceil=-6, out=200)
def turn_change(r):
    N = ns(1.10)
    y = np.zeros((2, N))
    add(y, pan(leather(r, .27, (38, 96, 60), 1.0), -.15), 0, .30)                    # the seat creaks: someone leans in
    add(y, palm(r, .5, .80), .004, .32)
    add(y, piano(r, 38, .70, .50, bright=1.2), .002, .60)
    add(y, piano(r, 50, .70, .46, bright=1.2), .004, .62)
    add(y, piano(r, 57, .66, .40, bright=1.2), .178, .66)                            # D, A: the question begins
    return fit(verb(y, "room", -11, tail=.6), N)


@sfx(-12.0, out=400)
def round_start(r):
    N = ns(3.3)
    y = np.zeros((2, N))
    add(y, big_drum(r, 2.6, 44, 1.1, .7), 0, 1.0)
    add(y, thump(r, ns(2.6), 95, 36.7, .06, .32, 3.0), 0, .55)
    add(y, pan(pipe(r, 146.8, 3.0, 1.0, ring=1.9, hard=.75), -.25), 0, .50)          # iron door
    add(y, pan(pipe(r, 233.1, 2.4, .7, ring=1.4), .35), .011, .36)
    for k in range(5):
        add(y, pan(steel(r, ns(.6), size=r.uniform(1.0, 1.9), vel=r.uniform(.5, 1), ring=1.7), r.uniform(-.6, .6)), .001 + .009 * k * r.random(), .5)
    add(y, piano(r, 26, 2.4, 1.0), 0, .8)
    add(y, piano(r, 38, 2.4, .9), .001, .5)
    k = ns(.9)
    sc = creak(r, .9, [38, 66, 105, 58], [430, 760, 1310, 2150, 3280, 4700], [.25, .22, .18, .13, .09, .06], [1, 1, .9, .6, .4, .2], .16)
    add(y, pan(sc, .15), .16, .16)                                                   # it drags shut
    for m, g in ((50, .8), (56, .45), (57, .5)):
        add(y, bowed(r, m, 1.5, .5, 1.2, bright=.6), .10, g * .5)
    y = sat(y * .9, 1.7)
    return fit(verb(y, "hall", -10, tail=2.6), N)


@sfx(-14.5, out=400)
def round_win(r):
    N = ns(3.0)
    y = np.zeros((2, N))
    st = .165
    for k, m in enumerate((62, 69, 70, 72)):                                         # D A Bb, and now it climbs
        add(y, piano(r, m, .5, .62 + .06 * k), k * st, .75)
        add(y, piano(r, m - 12, .5, .55 + .06 * k), k * st + .004, .45)
    T = 4 * st
    for m, v in ((38, .95), (50, .85), (57, .75), (62, .8), (74, .9)):
        add(y, piano(r, m, 1.9, v), T + r.uniform(0, .006), .70)
    add(y, big_drum(r, 1.8, 55, .8), T, .60)
    add(y, bell(r, 62, 2.2, .7), T, .30)
    for m, g in ((38, .9), (45, .7), (50, .7), (57, .45)):
        add(y, low_brass(r, m, 1.05, .10, .9, bright=.45), T, g * .34)
    add(y, reverse_swell(bell(r, 74, .7, .6)[:, : ns(.62)]), .02, .10)
    return fit(verb(sat(y, 1.15), "hall", -11, tail=2.0), N)


@sfx(-12.8, out=700)
def match_win(r):
    N = ns(6.2)
    y = np.zeros((2, N))
    b = 60 / 84 / 2                                                                  # eighth note at the table tempo
    T1, T2 = 4 * b, 6 * b
    for k, (m, at) in enumerate(((62, 0), (69, b), (70, 2 * b), (72, T1), (74, T2))):
        add(y, piano(r, m, 1.0 if k < 4 else 3.4, .8 + .04 * k), at, .75)
        add(y, piano(r, m - 12, 1.0 if k < 4 else 3.4, .78), at + .003, .60)
        add(y, bowed(r, m + 12, (b * .9 if k < 3 else 2 * b * .9) if k < 4 else 2.4, .10, .7, bright=.6), at, .26)
    chords = ((0, T1 * .97, (34, 46, 53, 58, 62)), (T1, (T2 - T1) * .97, (36, 48, 55, 60, 64)), (T2, 2.7, (26, 38, 50, 57, 62, 66)))
    for at, d, notes in chords:
        for i, m in enumerate(notes):
            add(y, low_brass(r, m, d, .05 if at else .03, .28 if at < T2 else 1.5, bright=.62 if at < T2 else .8, growl=.18), at,
                .30 * (1 if i < 3 else .8))
        add(y, piano(r, notes[0], d + .3, .95), at, .7)
    for at, v, f0 in ((0, .8, 52), (2 * b, .55, 58), (T1, .85, 50), (T2, 1.15, 44)):
        add(y, big_drum(r, 2.2, f0, v), at, .62)
    for k in range(9):                                                               # roll into the last hit
        add(y, big_drum(r, .5, 62, .25 + .06 * k, .4), T2 - .46 + k * .051, .24)
    add(y, bell(r, 50, 3.9, .9), T2, .36)
    add(y, bell(r, 62, 3.4, .7), T2 + .01, .24)
    add(y, bell(r, 57, 3.0, .6), T2 + 4 * b, .20)
    sh = steel(r, ns(2.0), size=.8, vel=1, ring=6)
    add(y, pan(sh, -.4), T2, .10)
    cr = hp(r.standard_normal((2, ns(2.2))), 2800) * exp_env(ns(2.2), .42, .004)
    add(y, cr, T2, .045)
    return fit(verb(sat(y * .9, 1.35), "hall", -11, tail=3.0), N)


# ---------------------------------------------------------------- duel and roulette
@sfx(-10.0, ceil=-1.5, out=250)
def draw_signal(r):
    """NOW: contactor slams, lamp buzzes on, ring bell struck by a steel clapper."""
    N = ns(1.55)
    t = tt(N)
    y = np.zeros((2, N))
    add(y, steel(r, ns(.3), size=.92, vel=1.2, ring=.8, tilt=.2), 0)
    add(y, hit(r, [126, 196, 298, 455, 680], [.10, .09, .07, .05, .04], [1, 1, 1, .8, .6], ns(.3), contact=.6, noise=.9, noise_ms=2), 0, 2.2)
    add(y, bp(r.standard_normal(ns(.03)), 1200, 9000) * exp_env(ns(.03), .003), 0, 1.0)
    f0 = 932.0
    q = np.array([.5, 1, 1.18, 1.51, 2.0, 2.44, 2.98, 3.72, 4.6, 5.9, 7.4, 9.1])
    t60 = np.array([1.3, 1.5, 1.3, 1.0, 1.1, .8, .7, .5, .4, .3, .2, .14])
    a = np.array([.35, 1, .8, .7, 1.1, .8, .8, .6, .5, .4, .28, .16])
    for at, v in ((.0012, 1.0), (.098, .62), (.187, .40)):                           # clapper rebounds
        for c in range(2):
            f = f0 * q * (1 + .0011 * (c - .5) + .001 * r.standard_normal(12))
            z = hit(r, np.concatenate([f, f * 1.0028]), np.tile(t60, 2), np.tile(a, 2) * .5, N, contact=.07, noise=.25, noise_ms=.6)
            add(y[c], z, at, .62 * v)
    bz = np.zeros(N)                                                                 # 120 Hz lamp transformer
    for h in range(1, 30):
        bz += np.sin(2 * np.pi * 120 * h * t + h * h * .9) / h ** .55 * (1.4 if h % 2 else .7)
    bz = sat(bz * .3, 2) * np.exp(-t / .16) * (1 - np.exp(-t / .002)) * (1 + .3 * np.sin(2 * np.pi * 60 * t))
    y += stereo(bp(bz, 200, 5200)) * .34
    y = sat(y, 1.9)
    return fit(verb(y, "room", -13, tail=.6), N)


SPIN_STOP = .480


@sfx(-15.0, out=70)
def spin_ring(r):
    """Brass ring carrying the gun half a turn. Stop clunk lands at SPIN_STOP seconds."""
    N = ns(.88)
    t = tt(N)
    y = np.zeros(N)
    d = SPIN_STOP
    u = np.clip(t / d, 0, 1)
    speed = np.where(t < d, (1 - u) ** 1.4 * .88 + .12, 0) * np.clip(t / .025, 0, 1)
    ph = np.cumsum(speed) / SR
    m = ns(d)
    # heavy brass rolling on bearings: noise and ball pulses exciting ring modes
    ringm = np.array([196, 311, 502, 748, 1090, 1530, 2180, 3050, 4300.0])
    balls = pulses(r, N, 150 * speed + 6, .15, .5) * (speed > 0)
    x = balls * .8 + r.standard_normal(N) * .10 * speed
    rl = modal(x * speed ** .7, ringm, [.16, .16, .15, .14, .12, .1, .08, .06, .04], [.9, 1, .9, .7, .55, .45, .35, .22, .12], N)
    y += rl * .30
    y += lp(r.standard_normal(N), 260) * speed * .55
    y += fit(swish(r, .42, [240, 700, 420, 260], 1.5, .18, 1.3), N) * .10            # gun cutting the air
    # detents spaced evenly in angle, so ticks slow down with the ring
    total, k = ph[m - 1], 16
    for i in range(k):
        j = int(np.searchsorted(ph, total * i / k))
        v = .55 + .45 * i / k
        add(y, brass(r, ns(.10), size=1.45, vel=.32 * v, ring=.34), j / SR)
        add(y, steel(r, ns(.09), size=.95, vel=.42 * v, ring=.35), j / SR)
        add(y, hit(r, [265, 420, 640], .035, [1, .8, .5], ns(.06), contact=.8), j / SR, .7 * v)
    # stop: pawl, ring mass, table
    add(y, steel(r, ns(.4), size=1.2, vel=1.25, ring=1.0), d)
    add(y, hit(r, ringm[1:], [.34, .30, .26, .22, .18, .14, .1, .06], [1, 1, .9, .7, .6, .4, .3, .2], ns(.36), contact=.5, noise=.4), d, 1.0)
    add(y, wood(r, ns(.35), size=1.3, vel=1.5, hard=.45, ring=1.2), d + .0015)
    add(y, thump(r, ns(.4), 160, 64, .02, .07), d, .75)
    add(y, steel(r, ns(.15), size=.8, vel=.25, ring=.7), d + .046)
    return small_room(sat(y, 1.6), -15, .4)[: ns(.86)]


# ---------------------------------------------------------------- interface
@sfx(-26.0, ceil=-9, out=12, lo=140)
def ui_tap(r):
    """Kept bright on purpose, like every interface sound: small speakers and the music eat anything under 600 Hz."""
    y = np.zeros(ns(.12))
    add(y, wood(r, ns(.10), size=.27, vel=.8, hard=.85, ring=.65), 0)
    add(y, brass(r, ns(.08), size=1.15, vel=.30, ring=.18), 0)
    k = ns(.03)
    add(y, bp(r.standard_normal(k), 1500, 5200) * exp_env(k, .0028, .0002), 0, .30)
    return small_room(y, -19, .12)[: ns(.11)]


@sfx(-26.0, ceil=-10, out=15, lo=130)
def ui_back(r):
    y = np.zeros(ns(.18))
    k = ns(.03)
    for at, z, v in ((0, .24, .60), (.048, .30, .95)):
        add(y, wood(r, ns(.10), size=z, vel=v, hard=.86, ring=.6), at)
        add(y, brass(r, ns(.07), size=1.35, vel=.24 * v, ring=.18), at)
        add(y, bp(r.standard_normal(k), 1300, 4600) * exp_env(k, .003, .0002), at, .30 * v)
    return small_room(y, -19, .15)[: ns(.17)]


@sfx(-20.5, ceil=-7, out=90)
def peek_open(r):
    """Hand cupped over the slot. Barely any breath: more of it and the phone sighs at people."""
    N = ns(.60)
    y = np.zeros((2, N))
    add(y, wood(r, ns(.10), size=.45, vel=.60, hard=.7, ring=.6), 0)
    add(y, steel(r, ns(.05), size=1.3, vel=.21, hard=.6, ring=.25), .001)
    add(y, leather(r, .27, (52, 120, 84), .95), .006, .55)
    b = breath(r, .46, [(0, 0), (.24, 1), (.34, .6), (.46, 0)], [(430, 1350, 2700), (520, 1700, 3000), (460, 1500, 2800)], tilt=-1.5)
    add(y, np.stack([b, np.roll(b, ns(.0006))]), .05, .012)
    add(y, swish(r, .34, [700, 1700, 900], 1.6, .45, 1.8), .03, .03)
    return fit(verb(y, "room", -14, tail=.4), N)

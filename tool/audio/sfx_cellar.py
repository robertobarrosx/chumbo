"""CHUMBO: the cellar of the house, and the word that must not be said. Same materials and same room as sfx.py.

Moments (seconds):
  shh is all there by .055, and the lips close at .74 | house_hears one stroke of chalk from 0 to .30, then breath from .40, and a flame takes at .66
  well_open gives way as the file begins, turns, and stops at 1.300: from there on there is a hole in the table
  well_step the heel lands as the file begins, the sole at .075 | well_close turns, and falls into its seat at .800
  ghost_tap lands as the file begins
"""
from dsp import _bands
from sfx import *
from sfx_house import flame, pop, rim, top


# ---------------------------------------------------------------- silence
@sfx(-20.0, ceil=-8, out=60)
def shh(r):
    """The table asks for silence: air between the teeth and the lips, close to the ear. It has to be a mouth before it is anything else, so
    the house only shows underneath, in the hum of a chest that is too large. A little more of that and it is a snake."""
    N = ns(.95)
    e = curve(N, [(0, .03), (.012, .12), (.055, 1), (.28, .82), (.45, .92), (.56, .66), (.70, .12), (.78, 0), (.95, 0)])
    e *= np.clip(1 + wander(r, N, 7, .10) + wander(r, N, 26, .07), .4, 1.6)
    at = [0, .10, .50, .74]                                                          # the lips come forward, and the hiss goes down with them
    lips = hp(sweep_bp(r.standard_normal(N), at, [2990, 2450, 2330, 1760], 1.1, 512, 128), 1350, 3)
    teeth = sweep_bp(r.standard_normal(N), at, [5300, 4600, 4370, 3450], 1.1, 512, 128)
    y = (top(lips) + .20 * top(teeth)) * e
    y += .05 * top(breath(r, .95, [(0, 0), (.09, .8), (.45, 1), (.70, .30), (.85, 0), (.95, 0)], [(420, 1000, 1700), (380, 900, 1600), (300, 700, 1400)], tilt=-3.0, air=.05)[:N])
    odd = np.arange(1, 20, 2)
    y += .03 * top(modal(r.standard_normal(N) * e, 73.4 * odd, .5 / (2 + odd * .5), odd ** -.1 * np.exp(-odd / 11), N))
    return small_room(y, -15, .35)[:N]


CHALK = dict(tap=-20.0, drag=-19.0, board=-25.0, squeak=-31.0)


def chalk(r, dur):
    """One stroke on a slate: the stick lands, and what is heard after that is powder being torn off it, in lumps, with the board behind."""
    s = CHALK
    N = ns(dur + .10)
    y = np.zeros(N)
    add(y, at_level(hit(r, [290, 470, 810, 1390, 2250, 3600], [.034, .030, .022, .012, .008, .005], [.8, 1, .9, .9, .9, .5], ns(.12), contact=.40, noise=1.0, noise_ms=.8), s["tap"]))
    k = ns(dur)
    u = tt(k) / dur
    v = np.clip(u / .06, 0, 1) * (1 - np.clip((u - .72) / .28, 0, 1) ** 1.6) * (.62 + .38 * np.sin(np.pi * u))                         # how fast the hand goes
    lumps = lp(np.abs(grains(r, k, 1100 * v + 1, heavy=1.25)), 170, 1)
    lumps = np.clip(lumps / (lumps.mean() + 1e-9), 0, 3.2) ** .75
    d = bp(r.standard_normal(k), 1250, 5200, 1) * lumps * v + .35 * bp(grains(r, k, 3600 * v + 1, heavy=1.0) * v, 1800, 7800, 1)
    add(y, at_level(d, s["drag"]), .004)
    add(y, at_level(modal(r.standard_normal(k) * lumps * v, [262, 415, 640, 905], [.030, .026, .020, .015], [1, .9, .7, .5], k), s["board"]), .004)
    q = curve(k, [(0, 0), (dur * .30, 0), (dur * .42, 1), (dur * .62, .5), (dur * .75, 0), (dur, 0)])                                  # and for a moment it squeaks
    f = np.interp(u, [0, 1], [3050, 2620]) * (1 + .010 * wander(r, k, 30))
    add(y, at_level(np.sin(2 * np.pi * np.cumsum(f) / SR) * q * lumps, s["squeak"]), .004)
    return y


@sfx(-18.5, ceil=-6, out=160)
def house_hears(r):
    """It heard. One stroke on the slate, dry, and then it has the breath for one more flame."""
    N = ns(1.30)
    t = tt(N)
    y = np.zeros(N)
    add(y, chalk(r, .295))
    T = .66
    b = breath(r, .62, [(0, 0), (.10, .35), (.26, 1), (.40, .35), (.62, 0)], [(420, 1020, 1900), (520, 1300, 2300), (360, 860, 1700)], tilt=-2.0, air=.12)
    add(y, at_level(b, -24), .40)
    add(y, at_level(pop(r, ns(.60), 1.0, 1.2, .9), -20), T)
    e = np.clip((t - T) / .05, 0, 1) * (np.exp(-np.clip(t - T - .05, 0, None) / .20) + .15 * np.clip((1.30 - t) / .3, 0, 1))
    y += at_level(flame(r, N, e, 1.4), -24)
    add(y, at_level(rim(r, 74, .62, 1, .6), -28), T)
    return small_room(y, -15, .4)[:N]


# ---------------------------------------------------------------- the well
DISC = 52 * np.array([1, 1.54, 2.21, 2.83, 3.6, 4.7, 6.1, 7.9, 10.4, 13.6, 17.9])     # three inches of oak, as wide as the table
STONE = np.array([330, 520, 770, 1090, 1520, 2100])                                   # and the ring of stone it lies on


def well(r, y, wet, tail, dark=2600):
    """How deep it is: a round shaft of stone answers late, from below, and keeps the low part to itself."""
    w = signal.fftconvolve(y, shaft(tail))[: len(y)]
    return y + at_level(lp(w, dark, 1), lfast(y) + wet)


@functools.lru_cache(maxsize=4)
def shaft(tail):
    r = np.random.default_rng(11)
    N = ns(tail)
    t = tt(N)
    y = np.zeros(N)
    for i, at in enumerate(np.cumsum([.0083, .0091, .0087, .0098, .0090, .0104, .0095, .0110, .0101, .0117])):                 # from wall to wall
        k = ns(.002 + .0011 * i)
        z = r.standard_normal(k) * np.exp(-3 * np.arange(k) / k)
        add(y, z / np.sqrt((z ** 2).sum()), at, .80 ** i)
    X = sfft.rfft(r.standard_normal(N))
    late = sum(sfft.irfft(X * b, N) * np.exp(-6.908 * t / T) for b, T in zip(_bands(N), np.array([1.5, 1.6, 1.5, 1.2, .8, .5, .3, .2]) * tail / 1.6))
    late *= np.clip((t - .035) / .06, 0, 1) ** 1.5
    y += late / np.sqrt((late ** 2).sum()) * 1.5
    return fade(y / np.sqrt((y ** 2).sum()), 0, tail * 250)


def grind(r, v, size=1.0):
    """Oak turning on stone with the weight of a table on it. The grain of the stone goes by under the disc and makes the whole ring speak, never
    evenly, and under that the disc sticks and lets go, ten or thirty times a second. `v` is how fast it goes."""
    N = len(v)
    go = lambda lo, hi, rate, grit, *uneven: scrape(r, v * np.clip(1 + wander(r, N, *uneven), .05, 2.6), lo, hi, rate, grit)
    y = top(modal(go(200, 5000, 5000, .8, 11, .7), STONE, [.030, .024, .019, .016, .012, .009], [1, 1, .9, .7, .5, .3], N)) + .50 * top(go(300, 1800, 1400, .7, 9, .7))
    p = signal.fftconvolve(pulses(r, N, 7 + 30 * v, .30, .55) * v ** .7, hertz(2.6))[:N]
    f = DISC / size
    z = top(modal(p, f, .20 * (f / f[0]) ** -.55, np.exp(-.5 * (np.log2(f / 260) / 1.5) ** 2), N))
    z += .42 * top(modal(p + .02 * grains(r, N, 700 * v + 1) * v, [890, 1370, 2050, 3100, 4600], [.012, .010, .008, .006, .004], [1, 1, .8, .5, .3], N))
    z += .30 * top(bp(grains(r, N, 3000 * v + 1, heavy=1.1) * v, 900, 6500, 1))      # and there is sand under it
    z += .50 * top(bp(r.standard_normal(N), 70, 420, 1) * v * np.clip(1 + wander(r, N, 19, .6), 0, 2.6))
    return y + .80 * top(z)


def cold(r, N, e):
    """The air that lives down there: it comes up slowly, and the mouth of the well hums with it."""
    a = sweep_bp(r.standard_normal(N), np.linspace(0, N / SR, 4), [300, 520, 760, 430], 1.7) * np.clip(1 + wander(r, N, 5, .30), .2, 2)
    f = float(hz(33.0))
    odd = np.array([1, 3, 5, 7, 9, 11, 13, 15])
    h = modal(r.standard_normal(N) * e, f * odd * (1 + .0008 * odd), 1.0 / (1.2 + .5 * odd), odd ** -.25 * np.exp(-odd / 12), N)
    return at_level(a * e, -25.0) + at_level(h, -29.0)


@sfx(-16.0, ceil=-5, out=320)
def well_open(r):
    """The middle of the table lets go, turns on its bed of stone, and stops. Under the leather there was air, and it had been cold for a long time."""
    N, T = ns(2.30), 1.300
    y = np.zeros(N)
    add(y, at_level(wood(r, ns(.20), size=1.3, vel=.9, hard=.34, ring=.5), -23.5))   # the bolt of it
    k = ns(T)
    y[:k] += at_level(grind(r, curve(k, [(0, .05), (.10, .22), (.24, .18), (.50, .75), (.85, 1), (1.10, .8), (1.25, .30), (T, .05)])), -18)
    add(y, at_level(leather(r, .60, (30, 60, 80, 40), 1.55), -31), .02)              # the hide goes with it, unwillingly
    add(y, at_level(wood(r, ns(.40), size=1.7, vel=1.0, hard=.28, ring=.8), -20), T)
    add(y, at_level(thump(r, ns(.4), 105, 50, .018, .05), -24), T)
    y = well(r, y, -16, 1.6)
    e = curve(N, [(0, 0), (.35, .12), (1.10, .75), (1.55, 1), (2.30, .25)])
    return small_room(y + cold(r, N, e) * db(-5), -20, .3)[:N]


SLAB = np.array([112, 171, 243, 338, 470, 655, 905, 1260])


@sfx(-15.5, ceil=-4, out=200)
def well_close(r):
    """It comes round again, and drops into its seat. What was down there stays there."""
    N, T = ns(1.35), .800
    y = np.zeros(N)
    k = ns(T)
    z = np.zeros(N)
    z[:k] = at_level(grind(r, curve(k, [(0, .30), (.14, .75), (.46, 1), (.70, .80), (T, .55)]), .95), -18.5)
    e = curve(N, [(0, .9), (.40, .7), (T, .10), (T + .02, 0), (1.35, 0)])
    y += well(r, z, -13, 1.0) * curve(N, [(0, 1), (T, 1), (T + .05, .15), (1.35, 0)]) + cold(r, N, e) * db(-3)                          # and nothing is left of the echo
    for at, g, u in ((0, 0, 1.0), (.031, -6, 1.12), (.074, -12, 1.25)):              # it does not land flat: it rocks into its bed
        add(y, at_level(wood(r, ns(.40), size=1.75 / u, vel=1.1, hard=.26, ring=.75), -15.5 + g), T + at)
        add(y, at_level(hit(r, SLAB * u, .085 * (SLAB / SLAB[0]) ** -.5, [.6, .9, 1, 1, .85, .7, .5, .3], ns(.25), contact=2.4, noise=.45, noise_ms=3), -17.5 + g), T + at)
    add(y, at_level(thump(r, ns(.4), 108, 48, .020, .055), -19), T)
    k = ns(.22)
    add(y, at_level(bp(r.standard_normal(k), 170, 880, 1) * curve(k, [(0, 0), (.014, 1), (.06, .45), (.22, 0)]), -24), T + .004)                # air has to leave
    add(y, at_level(leather(r, .30, (80, 40, 18), 1.6), -27), T + .06)
    return small_room(sat(y, 1.2), -18, .35)[:N]


@sfx(-17.0, ceil=-5, out=260)
def well_step(r):
    """One foot, one step further down. Boot leather on a slab with nothing under it, and the whole shaft hears it."""
    N = ns(1.15)
    y = np.zeros(N)
    for at, z, L in ((0, 1.0, -17.0), (.075, 1.3, -21.0)):
        k = ns(.13)
        add(y, at_level(bp(r.standard_normal(k), 66 * z, 250 * z, 1) * exp_env(k, .019, .0025), L), at)
        f = np.array([205, 322, 498, 742, 1130, 1690]) * z * r.uniform(.96, 1.04, 6)
        add(y, at_level(hit(r, f, [.026, .024, .020, .015, .011, .008], [.5, .8, 1, 1, .8, .5], ns(.10), contact=.85, noise=1.1, noise_ms=2.4), L - .5), at)
        k = ns(.085)
        add(y, at_level(scrape(r, curve(k, [(0, .5), (.010, 1), (.03, .45), (.085, 0)]), 900, 5200, 1500, .7), L - 9), at + .003)
    add(y, at_level(leather(r, .16, (60, 120, 50), 1.0), -33), .03)
    return small_room(well(r, y, -7.5, 1.0, 2400), -20, .3)[:N]


# ---------------------------------------------------------------- a thumb that is only a drawing
@sfx(-33.0, ceil=-18, out=25, lo=120.0)
def ghost_tap(r):
    """Skin on leather, from nobody."""
    N = ns(.15)
    y = np.zeros(N)
    add(y, hit(r, [148, 231, 344, 520, 790], [.034, .028, .020, .014, .009], [.8, 1, .9, .6, .35], ns(.12), contact=3.2, noise=.4, noise_ms=2.5), 0)
    y = top(y)
    k = ns(.05)
    add(y, top(bp(r.standard_normal(k), 700, 3200, 1) * exp_env(k, .006, .0012)), 0, .30)
    return small_room(y, -20, .12)[:N]

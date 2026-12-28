"""CHUMBO: the house that plays against both of them, and the watch without hands. Same materials and same room as sfx.py.

Moments (seconds):
  house_breath is cut off dry at 2.850, the first blow comes at 3.000 | house_beat_1, _2, _3 hit as the file begins, each one nearer
  house_open both shells slap down at .100, together | blue_out goes at .030 | blue_lit catches at .100
  blue_row lights one flame every .120, the first as the file begins | cup_break hits as the file begins, the cup lies still at .75
  use_watch lid .250, lands .660 (lib/stage/scenes_clock.dart) | watch_go, watch_tick, watch_stop as the file begins
  watch_run spins up in .25 and is cut wherever the scene ends
"""
from sfx import *
from sfx import _hull
from sfx_letters import fracture
from sfx_takes import FIRST, take
from voices import blue_gas, bottle, cup, lead_pipe, tremor, under


def top(x):
    return x / (np.abs(x).max() + 1e-12)


# ---------------------------------------------------------------- the question
@sfx(-18.0, ceil=-6, out=20)
def house_breath(r):
    """The table fills its lungs: a throat too big for a person, two metres of pipe, leather that stretches, flames that lean. Then it shuts."""
    N, T = ns(3.0), 2.850
    t = tt(N)
    u = np.clip(t / T, 0, 1)
    gate = np.clip((T - t) / .012, 0, 1)
    e = (.10 + .30 * np.clip(t / .5, 0, 1) + .60 * u ** 2.2) * gate * np.clip(1 + wander(r, N, 6, .10), .5, 1.5)
    throat = [(420, 1020, 1750), (470, 1130, 1900), (560, 1330, 2200), (720, 1650, 2700)]
    y = top(breath(r, 3.0, [(0, 1), (3.0, 1)], throat, tilt=-2.0, air=.12)[:N] * e)
    odd = np.arange(1, 24, 2)
    pipe_ = modal(r.standard_normal(N) * e, 73.4 * odd * (1 + .0006 * odd), 1.0 / (2 + odd * .5), odd ** -.10 * np.exp(-odd / 15), N) * gate             # only odd harmonics
    y += .42 * top(pipe_)
    y += .12 * top(bp(r.standard_normal(N), 2600, 7000, 1) * e ** 1.8 * np.clip(1 + wander(r, N, 17, .45), 0, 2.5))
    k = ns(T)
    c = creak(r, T, (6, 9, 13, 22, 34), np.array([310, 455, 640, 880, 1240, 1730, 2350]) / 1.6, [.030, .028, .025, .022, .018, .015, .012], [.7, 1, 1, .85, .6, .4, .25], .40, u[:k] ** 1.6)
    add(y, top(c), 0, .20)
    for at in np.arange(1.75, 2.75, .125):                                           # the cups feel it coming
        add(y, lp(mono(tremor(r, .15, 1.0, 2)), 5000, 1), at, db(-36 + 8 * (at - 1.75)))
    y *= np.clip((T + .010 - t) / .010, 0, 1)
    add(y, under(r, .5, .14, .1), T, .10)
    return small_room(sat(top(y) * 1.1, 1.3), -19, .15)[:N]


BLOW = dict(low=.72, hump=385, width=1.15, t0=.10, slope=.80, contact=1.15, belly=.17, shake=.75, sub=.38, tau=.038, fist=.55, plank=.18, drive=2.2)


def blow(r, N, near):
    """From below, with everything it has: a fist, a thick board, the air under it, and then the legs of the table coming down again.
    `near` 0 .. 1: under the floor, or under your own hands."""
    s = BLOW
    t = tt(N)
    f = 66 * s["low"] * np.array([1, 1.42, 1.91, 2.55, 3.31, 4.25, 5.4, 6.9, 8.8, 11.2, 14.3, 18.2]) * r.uniform(.98, 1.02, 12)
    a = .25 + np.exp(-.5 * (np.log2(f / (s["hump"] * (.8 + .4 * near))) / s["width"]) ** 2)
    y = top(hit(r, f, s["t0"] * (f[0] / f) ** s["slope"], a, N, contact=s["contact"] * (1.25 - .6 * near), noise=.5, noise_ms=2.5, jit=.012))
    y += top(hit(r, np.array([228, 347, 474]) * s["low"], [.11, .09, .07], [1, .9, .7], N, contact=2.4)) * s["belly"]
    for at, v in ((.0135, 1.0), (.0265, .65), (.0450, .38)):
        z = hit(r, np.array([370, 610, 960, 1420]) * r.uniform(.94, 1.06), [.024, .019, .014, .010], [1, .8, .5, .3], ns(.10), contact=.9, noise=.5, jit=.05)
        add(y, top(z), at, v * s["shake"])
    y += top(wood(r, N, size=1.2 - .3 * near, vel=1.0, hard=.35 + .4 * near, ring=.8)) * s["plank"]
    y += top(bp(r.standard_normal(N), 260, 1100 + 3200 * near, 1) * exp_env(N, .008, .0005)) * s["fist"] * (.5 + near)
    y += np.sin(2 * np.pi * np.cumsum(52 + 40 * np.exp(-t / .020)) / SR) * np.exp(-t / s["tau"]) * (1 - np.exp(-t / .002)) * s["sub"]
    y = lp(y, 1100 + 5200 * near ** 1.5, 1)
    return sat(top(y) * 1.2, s["drive"], bias=.08)


# What is under 200 Hz fills the meter and no phone plays it. The third blow comes two seconds before a shot, and has to leave room above it
# without any of the three being lost on a small speaker: the weight pays for it.
LIGHT = -5.0


@sfx(-19.2, ceil=-5, out=120)
def house_beat_1(r):
    """One. Somewhere under the house."""
    N = ns(.90)
    y = blow(r, N, .10)
    add(y, at_level(lp(mono(tremor(r, .22, 1.0, 4)), 4200, 2), lfast(y) - 23), .014)
    return shelf(mono(verb(stereo(y), "dark", -10, tail=.8))[:N], 200, LIGHT)


@sfx(-18.2, ceil=-4, out=120)
def house_beat_2(r):
    """Two. Right below the table, and the cups jump."""
    N = ns(.90)
    y = blow(r, N, .50)
    add(y, at_level(lp(mono(tremor(r, .30, 1.0, 6)), 5200, 2), lfast(y) - 18), .011)
    return shelf(mono(verb(stereo(y), "dark", -14, tail=.7))[:N], 200, LIGHT)


@sfx(-17.1, ceil=-3, out=35)
def house_beat_3(r):
    """Three: now. Under your own hands, hard, and nothing after it: whoever is in is in."""
    N = ns(.32)
    y = blow(r, N, 1.0)
    add(y, at_level(lp(mono(tremor(r, .05, 1.0, 7)), 6500, 2), lfast(y) - 16), .008)
    add(y, at_level(steel(r, ns(.10), size=1.25, vel=.6, ring=.25), lfast(y) - 15), .004)                  # the gun hops as well
    y *= curve(N, [(0, 1), (.09, 1), (.20, .12), (.32, 0)])                          # leather swallows the rest
    return shelf(small_room(y, -24, .10)[:N], 220, LIGHT - 1)


@sfx(-18.0, ceil=-5, out=50)
def house_open(r):
    """Two shells that stood on their brass tip over at the same moment and rock. They sound the same whatever they are."""
    N = ns(.52)
    y = np.zeros(N)
    k = ns(.100)
    for q in (0, .006):                                                              # the rims turn on the leather
        add(y, at_level(scrape(r, curve(k - ns(q), [(0, .3), (.05, .6), (.094, 1)]), 900, 4800, 1100, .7), -34), q)
    for i, at in enumerate((.100, .1045)):
        add(y, at_level(_hull(r, .95, "plastic", .25), -20), at)
        add(y, at_level(wood(r, ns(.20), size=.70 + .06 * i, vel=.9, hard=.60, ring=.8), -20), at)
        add(y, at_level(brass(r, ns(.22), size=1.0 + .05 * i, vel=.5, ring=.55), -26), at + .004)
        for d, v in ((.071 + .011 * i, .34), (.118 + .015 * i, .15), (.150 + .018 * i, .07)):
            add(y, at_level(_hull(r, v, "brass" if d < .1 else "plastic", .15), -22 + float(todb(v))), at + d)
    k = ns(.26)
    e = curve(k, [(0, .2), (.05, 1), (.26, 0)]) * (.4 + .6 * np.abs(np.sin(np.pi * np.cumsum(np.interp(tt(k), [0, .26], [15, 6])) / SR)))
    add(y, at_level(scrape(r, e, 420, 2600, 800, .7), -32), .235)
    return small_room(y, -16, .3)[:N]


# ---------------------------------------------------------------- blue flames in brass cups
GAS = dict(low=95, high=1150, tau=.10, weight=.86, f0=46, fall=6, bite=.28, blo=2900, bhi=4600, btau=.0055, body=1.9, rough=1.3)


def pop(r, N, wide=1.0, slow=1.0, weight=1.0, soft=.004):
    """Gas that catches or lets go: a push of air with nothing hard in it, and a lick of flame on its edge."""
    s = GAS
    t = tt(N)
    tau = s["tau"] * slow
    y = top(bp(r.standard_normal(N), s["low"] * wide ** .5, s["high"] * wide, 1) * np.exp(-t / tau) * (1 - np.exp(-t / soft)))
    y += s["bite"] * top(bp(r.standard_normal(N), s["blo"], s["bhi"], 1) * np.exp(-t / (s["btau"] * slow)) * (1 - np.exp(-t / (soft * .4))))
    return y + weight * s["weight"] * np.sin(2 * np.pi * np.cumsum(s["f0"] + s["fall"] * np.exp(-t / .024)) / SR) * np.exp(-t / (tau * 1.4)) * (1 - np.exp(-t / .004))


def flame(r, N, e, rough=1.0):
    """A blue flame, burning as hard as `e` says."""
    return blue_gas(r, N, rough * GAS["rough"], GAS["body"]) * e


def lick(r, z=1.0):
    """One tongue of it, jumping up."""
    N = ns(.24)
    e = curve(N, [(0, .12), (.022, 1), (.060, .5), (.24, 0)])
    n = r.standard_normal(N)
    return top(sweep_bp(n, [0, .05, .24], [380 * z, 1500 * z, 700 * z], 1.5, 512, 128) * e) + .35 * top(sweep_bp(n, [0, .04, .24], [2200, 5200, 3000], 1.0, 512, 128) * e ** 1.5)


def rim(r, midi, dur, vel=1.0, ring=.8):
    """What the cup says when its flame comes or goes."""
    return mono(cup(r, midi, dur, vel, .55, ring))


def sigh(r, m0, m1, dur, vel):
    """A breath with a note in it that goes from one pitch to another."""
    N = ns(dur)
    t = tt(N)
    e = curve(N, [(0, 0), (dur * .22, 1), (dur * .55, .55), (dur, 0)])
    m = m0 + (m1 - m0) * (t / dur) ** 1.2 + wander(r, N, 4, .10)
    ph = 2 * np.pi * np.cumsum(hz(m)) / SR
    n = bp(r.standard_normal(N), 250, 1900, 1)
    y = (np.sin(ph) + .16 * np.sin(2 * ph + .5)) * np.clip(1 + wander(r, N, 7, .3), 0, 2) + n / n.std() * .30
    return y * e * vel


@sfx(-18.0, ceil=-5, out=180)
def blue_out(r):
    """The flame lets go of its cup. The brass stays, warm, and what was left inside smokes."""
    N = ns(.90)
    t = tt(N)
    y = np.zeros(N)
    lean = curve(N, [(0, .55), (.030, 1), (.075, .10), (.12, 0), (.90, 0)])
    y += at_level(flame(r, N, lean, 2.0), -23)
    add(y, at_level(pop(r, ns(.45), .9, .55, .8), -18.5), .030)
    s = np.clip((t - .05) / .05, 0, 1) * np.exp(-np.clip(t - .10, 0, None) / .20)    # smoke
    h = bp(r.standard_normal(N), 2700, 7800, 1) * s * np.clip(1 + wander(r, N, 34, .4), 0, 3)
    y += at_level(h, -28)
    y += at_level(scrape(r, s, 2200, 8000, 420, .95), -31)
    add(y, at_level(rim(r, 81, .85, 1, .55), -27), .030)
    add(y, at_level(sigh(r, 69, 63, .80, 1), -27), .060)
    return small_room(y, -14, .5)[:N]


@sfx(-17.0, ceil=-5, out=160)
def blue_lit(r):
    """A little gas, and it catches again by itself. The house has breath left."""
    N = ns(.80)
    t = tt(N)
    y = np.zeros(N)
    gas = curve(N, [(0, .25), (.095, 1), (.11, .3), (.22, 0), (.80, 0)])
    y += at_level(bp(r.standard_normal(N), 1900, 7200, 1) * gas, -28)
    add(y, at_level(pop(r, ns(.65), 1.1, 1.1, 1.0), -17), .100)
    b = np.clip((t - .100) / .03, 0, 1) * (np.exp(-np.clip(t - .13, 0, None) / .16) + .22 * np.clip((.8 - t) / .25, 0, 1))
    y += at_level(flame(r, N, b, 1.4), -21)
    add(y, at_level(rim(r, 74, .7, 1, .6), -26), .100)
    add(y, at_level(sigh(r, 62, 68, .60, 1), -28), .110)
    return small_room(y, -14, .5)[:N]


@sfx(-15.0, ceil=-4, out=260)
def blue_row(r):
    """Eight cups, one after the other, one side and then the other side of the ring; the last one brings the whole row with it."""
    N = ns(1.58)
    y = np.zeros((2, N))
    for k, m in enumerate((62, 65, 68, 71, 74, 77, 80, 83)):                         # nothing but minor thirds: it could go on for ever
        at, p, v = k * .120, (-.62 if k % 2 == 0 else .62), .70 + .30 * k / 7
        one = at_level(lick(r, 1.0 + .12 * k), -25) * v
        L = N - ns(at)
        b = np.exp(-tt(L) / .06) + .90 * np.clip((1.40 - at - tt(L)) / .5, 0, 1)      # and each one goes on burning
        f = at_level(flame(r, L, b * (1 - np.exp(-tt(L) / .014)), 1.4), -21) * v
        add(y, pan(one, p), at)
        add(y, pan(f, p), at)
        add(y, pan(at_level(rim(r, m, .9, 1, .5), -24), p), at)
    T = 7 * .120
    add(y, stereo(at_level(under(r, 1.0, .65, .2), -19)), T)
    L = N - ns(T)
    e = (1 - np.exp(-tt(L) / .02)) * np.exp(-tt(L) / .24)
    add(y, np.stack([at_level(flame(r, L, e, 1.8), -19) for _ in range(2)]), T)
    return fit(verb(y, "dark", -13, tail=.6), N)


TORN = dict(size=1.45, ring=1.45, tilt=.0, b2=.85, wood=.18, rip=.45, r0=1000, r1=300, wob=.42, wsize=1.0, wring=1.0, wwood=.05, wax=.16, dent=.85)


@sfx(-13.5, ceil=-3, out=110)
def cup_break(r):
    """Lead goes through brass: it tears, it folds, it does not shatter. Black wax falls out, and the cup turns on its bent lip until it lies."""
    s = TORN
    N = ns(1.10)
    y = np.zeros(N)
    add(y, top(steel(r, ns(.45), size=s["size"], vel=1, ring=s["ring"], hard=1.0, tilt=s["tilt"])))
    add(y, top(brass(r, ns(.60), size=1.4 * s["size"], vel=1, ring=s["ring"] * .8)), .0004, s["b2"])
    add(y, top(hit(r, np.array([310, 470, 735, 1120]), [.05, .045, .03, .02], [1, .9, .6, .3], ns(.2), contact=.6, noise=.5)), .001, s["dent"])           # it folds
    k = ns(.085)                                                                     # and it tears
    e = curve(k, [(0, 1), (.03, .8), (.085, 0)])
    rip = modal(pulses(r, k, np.interp(tt(k), [0, .085], [s["r0"], s["r1"]]), .35, .6) * e, [1650, 2480, 3390, 4700, 6400], [.007, .006, .005, .004, .003], [1, 1, .8, .6, .4], k)
    add(y, top(rip), .002, s["rip"])
    add(y, top(wood(r, ns(.25), size=1.0, vel=1, hard=.6, ring=.8)), .0008, s["wood"])
    add(y, top(pop(r, ns(.2))), .004, .30)
    for at, v in ((.052, .9), (.083, .6), (.121, .8), (.176, .5), (.214, .55), (.301, .35), (.388, .22)):   # wax, in lumps: soft and dark
        z = hit(r, np.array([380, 590, 930, 1450, 2200]) * r.uniform(.85, 1.2), [.012, .010, .007, .005, .003], [1, .9, .6, .3, .15], ns(.07), contact=1.1, noise=.8, noise_ms=2)
        add(y, top(z), at, v * s["wax"])
    add(y, top(fracture(r, ns(.10), ((0, .6), (.011, 1), (.034, .5), (.052, .3)), .62)), .046, .6 * s["wax"])
    at, gap, v, side = .205, .150, 1.0, 0                                            # it goes round on its lip, lower and faster
    while at < .74:
        z = top(brass(r, ns(.30), size=s["wsize"] * (1.0 if side else .93), vel=1, ring=s["wring"] * (.6 + .4 * v))) + .5 * top(steel(r, ns(.30), size=1.1 * s["wsize"], vel=1, ring=.3 * s["wring"]))
        add(y, z, at, s["wob"] * v)
        add(y, top(wood(r, ns(.10), size=.70, vel=1, hard=.5, ring=.6)), at, s["wwood"] * v)
        at, gap, v, side = at + gap, max(gap * .80, .024), v * .84, 1 - side
    return small_room(sat(top(y) * 1.2, 1.3), -15, .4)[:N]


# ---------------------------------------------------------------- how it ends
@sfx(-14.5, out=600)
def pair_win(r):
    """The house runs out of breath. What the two of them had been blowing in turns, they blow at the same time, and it is a chord."""
    N = ns(3.6)
    y = np.zeros((2, N))
    k = ns(1.7)
    gone = lead_pipe(r, 38, 1.3, .9, ((0, .8), (.5, .4), (1, 0)), .5, .02, .4, 0)
    p = np.cumsum(2 ** (-(np.linspace(0, 1, len(gone)) ** 1.5) * 9 / 12))            # it sinks as it empties
    gone = np.interp(p, np.arange(len(gone)), gone)
    add(y, stereo(at_level(gone, -21)), 0)
    add(y, stereo(at_level(bp(r.standard_normal(k), 250, 1700, 1) * curve(k, [(0, .3), (.15, 1), (1.7, 0)]), -28)), 0)
    T1, T2 = .78, 1.38
    for m, at, L, v, who in ((62, T1, .52, .85, -.5), (69, T1 + .02, .50, .85, .5), (66, T2, 1.75, 1.0, -.5), (74, T2 + .012, 1.70, 1.0, .5)):
        add(y, pan(at_level(bottle(r, m, L, v), -20.5), who), at - .045)
    for m, v in ((38, .80), (50, .62), (57, .52), (62, .55), (66, .50), (69, .45)):
        add(y, at_level(piano(r, m, 1.9, v, rot=6.5, bright=.85), -24), T2 + r.uniform(0, .008))
    for m, v, p_ in ((62, .8, -.4), (69, .7, .4), (78, .5, 0)):
        add(y, pan(mono(at_level(cup(r, m, 2.2, v, .4, 1.0), -27)), p_), T2)
    for m, g in ((38, 1), (45, .8), (50, .8), (54, .6)):
        add(y, at_level(low_brass(r, m, 1.1, .16, .9, bright=.35, growl=.10), -27) * g, T2)
    add(y, stereo(at_level(big_drum(r, 1.6, 52, .7), -24)), T2)
    return fit(verb(sat(y, 1.15), "hall", -12, tail=2.0), N)


@sfx(-14.0, out=500)
def house_win(r):
    """One blow, and both candles go. It lets out all the breath it had been holding, down through the lead, and leans back in its leather."""
    N = ns(3.4)
    y = np.zeros((2, N))
    add(y, stereo(at_level(blow(r, ns(.7), .8), -16)), 0)
    add(y, at_level(tremor(r, .5, 1.0, 8), -28), .012)
    for at, p in ((.10, -.6), (.27, .6)):                                            # one candle, and the other
        add(y, pan(at_level(breath(r, .40, [(0, .25), (.045, 1), (.16, .60), (.40, 0)], [(1100, 2300, 4200), (760, 1600, 3300), (430, 1050, 2500)], tilt=-1.0, air=.40), -23), p), at)
        k = ns(.8)
        add(y, pan(at_level(hp(r.standard_normal(k), 2600) * np.exp(-tt(k) / .24) * np.clip(1 + wander(r, k, 38, .35), 0, 3), -32), p), at + .10)
    T = .55
    out = breath(r, 2.5, [(0, .1), (.18, 1), (.9, .7), (1.8, .30), (2.5, 0)], [(620, 1450, 2400), (520, 1200, 2050), (380, 900, 1700), (300, 720, 1500)], tilt=-3.0, air=.10)
    k = tt(len(out))
    out *= 1 + .55 * np.exp(-k / 1.1) * np.sin(2 * np.pi * np.cumsum(27 * (1 + wander(r, len(out), 6, .16))) / SR)                    # it is not air alone that comes out
    add(y, stereo(at_level(out, -17.5)), T)
    add(y, stereo(at_level(lead_pipe(r, 32, 2.15, 1.0, ((0, .05), (.25, .95), (.6, .55), (1, 0)), 1.0, .22, .60, 1.0), -19.5)), T)
    add(y, stereo(at_level(lead_pipe(r, 26, 2.0, 1.0, ((0, .0), (.4, .5), (1, 0)), 1.0, .5, .60), -21)), T + .25)
    for m, v in ((26, .85), (32, .75), (44, .6), (47, .5), (53, .45)):               # the note that is not in the key, low on the piano
        add(y, at_level(piano(r, m, 2.2, v, rot=8, bright=.7), -24), T + r.uniform(0, .01))
    add(y, stereo(at_level(under(r, 1.0, .8, .2), -20)), T)
    add(y, stereo(at_level(leather(r, .85, (18, 38, 22), 1.5), -26)), 2.25)
    return fit(verb(sat(y, 1.2), "dark", -11, tail=1.4), N)


# ---------------------------------------------------------------- the watch
def chain(r, y, falls):
    """A few links of a watch chain."""
    for at, L in falls:
        add(y, at_level(brass(r, ns(.07), size=r.uniform(.50, .68), vel=.5, ring=.4), L), at)
        add(y, at_level(steel(r, ns(.04), size=r.uniform(.36, .46), vel=.4, ring=.3), L - 5), at + r.uniform(.004, .012))


@sfx(-17.5, ceil=-5, out=120)
def use_watch(r):
    """Drawn out by its chain, the lid springs open, and it comes down on the leather, heavy. Not one tick yet."""
    N = ns(1.0)
    y = np.zeros(N)
    add(y, at_level(swish(r, .28, [420, 1100, 700], 1.2, .55), -32))
    chain(r, y, [(at, -31 + 5 * np.sin(np.pi * i / 7)) for i, at in enumerate((0, .034, .061, .093, .118, .151, .189, .221))])
    T = .250                                                                         # the catch, then the lid against its hinge
    add(y, at_level(steel(r, ns(.10), size=.52, vel=.9, ring=.4), -22), T)
    add(y, at_level(plastic(r, ns(.05), size=1.0, vel=.8), -28), T)
    add(y, at_level(brass(r, ns(.35), size=.92, vel=.7, ring=1.1), -25), T + .021)
    k = ns(.10)
    add(y, at_level(modal(pulses(r, k, np.interp(tt(k), [0, .1], [310, 180]), .05, .3) * np.exp(-tt(k) / .035), [3100, 4700, 6900], [.02, .016, .011], [1, .7, .4], k), -33), T + .004)      # its little spring
    k = ns(.12)                                                                      # the hinge goes round
    add(y, at_level(creak(r, .12, (120, 260, 160), [1240, 2110, 3300], [.012, .010, .008], [1, .8, .5], .08), -33), .300)
    k = ns(.24)                                                                      # and it drops, a little air under it
    add(y, at_level(sweep_bp(r.standard_normal(k), [0, .24], [340, 900], 1.4, 512, 128) * (tt(k) / .24) ** 2.2, -31), .420)
    D = .660
    add(y, at_level(wood(r, ns(.30), size=.95, vel=1.1, hard=.50, ring=.9), -17.5), D)
    add(y, at_level(thump(r, ns(.25), 170, 88, .016, .045), -24), D)
    add(y, at_level(brass(r, ns(.34), size=1.45, vel=1.0, ring=.60), -21.5), D + .0008)
    add(y, at_level(hit(r, [2350, 3900, 5600], [.10, .07, .05], [1, .6, .4], ns(.2), contact=.2), -31), D + .003)         # the glass in it
    chain(r, y, ((D + .028, -27), (D + .061, -30), (D + .088, -31), (D + .131, -35), (D + .171, -38)))
    add(y, at_level(wood(r, ns(.10), size=.72, vel=.3, hard=.5), -30), D + .074)
    return small_room(sat(y, 1.2), -19, .3)[:N]


GO = dict(size=.70, ring=.215, brass=.30, second=.38, gap=.0114, wood=.30, wsize=.50, dark=.27, d0=20, d1=44, dtau=.060, late=.030, dlen=.120, air=.9)


@sfx(-13.0, ceil=-3, out=80)
def watch_go(r):
    """The crown goes in: one snap, on the first sample. Then the dark comes down, and there is nothing else to count from."""
    s = GO
    N = ns(.50)
    t = tt(N)
    k = ns(.20)
    snap = lambda z: top(steel(r, k, size=s["size"] * z, vel=1.2, ring=s["ring"])) + s["brass"] * top(brass(r, k, size=1.35 * s["size"] * z, vel=1.1, ring=s["ring"])) + .9 * top(plastic(r, k, size=1.0 * z, vel=1.4, hard=.9))
    y = np.zeros(N)
    add(y, top(snap(1.0)))
    add(y, top(snap(1.12)), s["gap"], s["second"])                                   # the bolt behind it drops in
    add(y, top(wood(r, ns(.16), size=s["wsize"], vel=1.2, hard=.9, ring=.5)), 0, s["wood"])
    rise = (1 - np.exp(-t / s["late"])) ** 2 * np.exp(-t / s["dlen"])
    dark = np.sin(2 * np.pi * np.cumsum(s["d1"] + s["d0"] * np.exp(-t / s["dtau"])) / SR) * rise
    air = top(bp(r.standard_normal(N), 60, 260, 3) * rise) * s["air"]                # a room is as wide as this without its lamp
    y += lp(sat((dark + air) * 1.2, 2.4, .12), 700, 2) * s["dark"] * np.clip((.44 - t) / .16, 0, 1)
    return small_room(y, -24, .10)[:N]


TICK = dict(f0=3500, ring=.0145, spread=.22, case=.12, cf=1560, cring=.013, two=.85, g2=.0032, three=.38, g3=.0110, contact=.09, grit=1.05)


def loose(r, size, vel=1.0):
    """One tick that belongs to no clock: a pallet falls on a tooth and slides off it, a hair from the ear, and it is over."""
    s = TICK
    N = ns(.12)
    y = np.zeros(N)
    q = np.array([1, 1.42, 1.93, 2.61, 3.3]) * (1 + s["spread"] * r.uniform(-.12, .12, 5))
    for at, v in ((0, 1.0), (s["g2"] * size, s["two"]), (s["g3"] * size, s["three"])):
        k = ns(.06)
        z = hit(r, s["f0"] / size * q, s["ring"] * q ** -.5, [.8, 1, .9, .65, .4], k, contact=s["contact"], noise=s["grit"], noise_ms=.35)
        c = hit(r, s["cf"] / size * np.array([.62, 1, 1.56, 2.2]), s["cring"] * np.array([1.3, 1, .8, .6]), [.6, 1, .8, .5], k, contact=.25, noise=.3)
        add(y, top(z) + s["case"] * top(c), at, v * vel)
    return small_room(y, -24, .06)[:N]


@sfx(-23.0, ceil=-6, out=25, lo=160.0)
def watch_tick(r):
    return loose(r, 1.0)


FIRST["watch_tick"] = (-6.9, -23.2)                                                  # what it measures once decoded


@take("watch_tick")
def watch_tick_2(r):
    return loose(r, 1.09)


@take("watch_tick")
def watch_tick_3(r):
    return loose(r, .93)


@sfx(-19.0, ceil=-6, out=8, lo=220.0)
def watch_run(r):
    """Both hands let loose: two ratchets, not quite alike, that spin up at once and then have a little less and less to give."""
    T = 3.0
    N = ns(T)
    t = tt(N)
    y = np.zeros(N)
    speed = (.35 + .65 * np.clip(t / .25, 0, 1) ** 1.4) * np.interp(t, [0, 1.1, T], [1, 1, .50])         # 1 is a whirr
    for per, size, L in ((66, 1.0, 0.0), (49, 1.20, -2.0)):                          # teeth a second, one ratchet for each hand
        bank = [fit(loose(r, size * r.uniform(.98, 1.02)), ns(.05)) for _ in range(6)]
        ph = np.cumsum(per * speed * (1 + wander(r, N, 3, .03))) / SR
        for i, at in enumerate(np.flatnonzero(np.diff(np.floor(ph)))):
            add(y, bank[int(r.integers(6))], at / SR, db(L) * (.60 + .40 * (i % 7 == 0)) * r.uniform(.82, 1.1))
        add(y, bank[0], 0, db(L))                                                    # off they go
    whirr = modal(r.standard_normal(N) * speed ** 1.5, [740, 1230, 1970, 3000], [.02, .02, .015, .01], [.6, 1, .8, .5], N) * np.clip(1 + wander(r, N, 24, .3), 0, 2)
    return top(y) + top(whirr) * .15


@sfx(-15.5, ceil=-4, out=90)
def watch_stop(r):
    """A hand arrives and cannot go on: the pin, a bell no bigger than a fingernail, and the spring behind them complains."""
    N = ns(.36)
    y = np.zeros(N)
    add(y, at_level(steel(r, ns(.12), size=.60, vel=1.2, ring=.30), -18))
    add(y, at_level(wood(r, ns(.10), size=.60, vel=1.0, hard=.9, ring=.35), -26), .0002)
    f = np.array([2093, 2099, 5510, 5531, 5720, 9950, 13100])                        # a little gong: two notes that nearly agree, and iron above them
    add(y, at_level(hit(r, f, [.50, .48, .26, .25, .20, .12, .07], [1, .9, .75, .6, .3, .35, .2], N, contact=.07, noise=.25, noise_ms=.4), -17), .0002)
    k = ns(.20)
    b = np.sin(2 * np.pi * np.cumsum(np.interp(tt(k), [0, .2], [23, 19])) / SR)
    s = modal(pulses(r, k, 182 + 11 * b, .02, .1) * np.exp(-tt(k) / .050), [960, 1820, 2690, 4300], [.04, .03, .025, .02], [1, .8, .5, .3], k)
    add(y, at_level(s, -29), .003)
    return small_room(sat(y, 1.15), -22, .12)[:N]

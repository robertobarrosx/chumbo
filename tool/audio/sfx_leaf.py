"""CHUMBO: the calendar on the wall of the bar, a leaf for each day, and what is written on the first bill. Same materials and same room as sfx.py.

Moments (seconds), set against lib/ui/screens/seats_screen.dart, lib/stage/director.dart and lib/ui/hud/first_bill.dart:
  leaf_lift the corner is up .105 | leaf_tear goes at once, its last corner lets go .335 and it swings free .356
  stamp_house strikes 0 | pencil_ten comes down at 0, .140, .280, .430, .860, 1.010, 1.150 and 1.290, and is done at 1.600
"""
from sfx import *
from sfx_letters import crinkle, flap, slide
from voices import tremor

unit = lambda x: x / (np.abs(x).max() + 1e-9)


# ---------------------------------------------------------------- one leaf a day
def tooth(r, size, v):
    """One bridge of paper between two holes gives way: a snap of a thousandth of a second, and the loose part of the sheet behind it, that is larger
    each time and has a lower voice."""
    N = ns(.030)
    t = tt(N)
    d = r.uniform(.0006, .0013)
    f = 3300 * 2 ** r.normal(0, .45, 5)
    y = (np.sin(2 * np.pi * np.minimum(f, 11000)[:, None] * t + r.uniform(0, 6.28, (5, 1))) * np.exp(-t / (d * (3300 / f[:, None]) ** .4))).sum(0) * np.minimum(t / .0001, 1)
    y = unit(y) + .55 * unit(bp(r.standard_normal(N), 2200, 10000, 1) * np.exp(-t / .0011))
    sheet = hit(r, np.array([540, 830, 1270, 1930, 2900]) / (.7 + .7 * size), [.016, .014, .012, .009, .006], [.7, 1, .9, .6, .35], N, contact=.35, noise=.8, noise_ms=.8, jit=.06)
    return (y + (.35 + .75 * size) * unit(sheet)) * v


@sfx(-26.0, ceil=-12, out=30, lo=120)
def leaf_lift(r):
    """A thumb under the corner of today: thick paper comes up, bends, and would rather lie down again."""
    N = ns(.24)
    y = np.zeros(N)
    k = ns(.15)
    e = curve(k, [(0, .35), (.030, .8), (.095, 1), (.150, .1)])
    add(y, at_level(flap(r, .05, .75, .3), -31))                                     # it is touched
    add(y, at_level(crinkle(r, e, 210, 1.35, .9), -27))
    add(y, at_level(slide(r, e, 700, 5200, 1500, .8), -31))
    add(y, at_level(flap(r, .10, 1.25, .35), -25), .105)
    add(y, at_level(tooth(r, .3, 1), -31), .118)                                     # the first of them already felt it
    return small_room(y, -21, .15)[:N]


@sfx(-17.0, ceil=-4, out=50)
def leaf_tear(r):
    """Along the perforation, from one end to the other. The hand starts from nothing and ends up running, so the teeth go one by one and then all in a
    roll; the corner holds for a moment longer than one expects, and that is the good part."""
    N = ns(.60)
    y = np.zeros(N)
    T, n = .335, 44
    u = np.arange(n) / (n - 1)
    at = .92 * T * u ** .74 * (1 + .010 * r.standard_normal(n))
    at[0] = 0
    v = r.lognormal(0, .28, n) * (.80 + .32 * u ** 1.5)
    v[0] = 1.1
    roll = np.zeros(N)
    pulls = np.zeros(N)
    for a, s, g in zip(np.sort(at), u, v):
        add(roll, tooth(r, s, g), a)
        pulls[ns(a)] += g
    add(y, at_level(roll, -18.5))
    fibre = signal.fftconvolve(pulls, np.exp(-tt(ns(.03)) / .0034))[:N]              # thick paper has fur inside: it goes on tearing between two teeth
    add(y, at_level(sweep_bp(r.standard_normal(N), [0, T, .6], [2300, 4300, 3000], 2.2, 256, 64) * fibre, -21.5))
    add(y, at_level(crinkle(r, curve(N, [(0, .3), (.10, .5), (T - .02, 1), (T + .10, .2), (.6, 0)]), 260, 1.4), -27))
    for a, g in ((T, 1.0), (T + .0052, .75), (T + .0131, .40)):                      # and the corner
        add(y, at_level(tooth(r, 1.1, 1), -15.5 + float(todb(g))), a)
    add(y, at_level(flap(r, .15, 1.45, .55), -19.5), T + .021)
    k = ns(.20)
    e = np.sin(np.pi * np.clip(tt(k) / .20, 0, 1) ** .7) ** 1.5
    add(y, at_level(sweep_bp(r.standard_normal(k), [0, .08, .20], [700, 1300, 520], 1.6, 512, 128) * e, -26), T + .015)
    add(y, at_level(wood(r, ns(.12), size=.72, vel=1, hard=.45, ring=.6), -26), T + .010)      # the block falls back against its board
    return small_room(y, -19, .22)[:N]


# ---------------------------------------------------------------- what the house writes on a bill
@sfx(-13.5, ceil=-4.5, out=110)
def stamp_house(r):
    """The stamp of the house comes down over theirs: twice as large, iron where the other one is wood. The table takes it, and the cups hear of it."""
    N = ns(.66)
    y = np.zeros(N)
    add(y, at_level(wood(r, ns(.32), size=1.22, vel=1, hard=.56, ring=.80), -14.5))
    add(y, at_level(wood(r, ns(.18), size=.78, vel=1, hard=.72, ring=.55), -18), .0006)
    add(y, at_level(thump(r, ns(.28), 134, 61, .016, .050), -18))
    add(y, at_level(steel(r, ns(.20), size=1.45, vel=1, ring=.70, tilt=-.15), -22.5), .0004)
    k = ns(.08)
    add(y, at_level(bp(r.standard_normal(k), 380, 3000) * exp_env(k, .013), -18.5))  # a lot of rubber, and two layers of ink
    add(y, at_level(mono(tremor(r, .26, 1.0, 4)), -32), .012)
    k = ns(.07)
    add(y, at_level(bp(r.standard_normal(k), 700, 3600) * curve(k, [(0, 0), (.045, 1), (.052, .3), (.07, 0)]), -34), .168)     # it does not want to let go
    add(y, at_level(steel(r, ns(.09), size=1.1, vel=1, ring=.4), -37), .232)
    add(y, at_level(wood(r, ns(.10), size=.62, vel=1, hard=.7), -36), .233)
    return small_room(sat(y, 1.5), -14, .45)[:N]


# (second, how long, what it draws, how hard): the plus, the one, the nought, the rings and the bar of the per cent, and a line under it all
TEN = ((0, .100, "line", .85), (.140, .095, "line", 1.0), (.280, .120, "one", 1.0), (.430, .310, "ring", .85), (.860, .120, "ring", .75), (1.010, .110, "line", 1.0),
       (1.150, .120, "ring", .80), (1.290, .310, "line", 1.15))


@sfx(-19.5, ceil=-6, out=60)
def pencil_ten(r):
    """Red pencil, thick and soft, on a bill that lies on a table: + 10%. It lands with each stroke, and drags wax over the tooth of the paper; there is no
    steel in it, but a stick of wood that somebody holds, and hears it all."""
    N = ns(1.74)
    y, wax, stick, board, taps = (np.zeros(N) for _ in range(5))
    for at, d, what, v in TEN:
        k = ns(d + .012)
        u = np.clip(tt(k) / d, 0, 1)
        speed = np.clip(u / .10, 0, 1) ** .7 * np.clip((1 - u) / .14, 0, 1) ** .6 * (.80 + .40 * np.sin(np.pi * u))
        press = np.ones(k)
        if what == "ring":                                                           # down one side it leans on it, up the other one it does not
            press = 1 - .34 * np.cos(2 * np.pi * (1.12 * u + .55))
        elif what == "one":                                                          # up, a corner, and down
            speed = speed * (1 - .75 * np.exp(-.5 * ((u - .33) / .05) ** 2))
            press = np.where(u < .33, .55, 1.15)
        e = v * speed * press * np.clip(1 + wander(r, k, 55, .22), .2, 2)
        g = grains(r, k, 4200 * np.clip(speed, .05, 2), heavy=.55) * e + .45 * r.standard_normal(k) * e
        f = 1.10 if what == "line" else .97
        add(wax, sweep_bp(g, [0, d * .5, d], np.array([1500, 2500, 1900]) * f, 1.9, 256, 64), at)
        add(stick, modal(g, np.array([610, 940, 1480, 2350]) * f * r.uniform(.97, 1.03), [.010, .008, .007, .005], [.8, 1, .8, .5], k), at)
        add(board, bp(r.standard_normal(k), 190, 620) * e, at)
        z = hit(r, [240, 385, 610, 980, 1650, 2700], [.030, .026, .020, .014, .009, .005], [.6, .9, 1, .8, .5, .3], ns(.07), contact=.45, noise=.5, noise_ms=.8, jit=.04)
        add(taps, unit(z), at, v * (1.0 if at in (0, .280, .860, 1.290) else .62))
    for x, L in ((wax, -20.5), (stick, -23.5), (board, -28), (taps, -23)):
        y += at_level(x, L)
    return small_room(y, -20, .2)[:N]

"""CHUMBO: sounds of the five modes and of the interface. Same materials and same room as sfx.py.

Moments (seconds), set against the animations in lib/ui and lib/stage:
  whip cracks .100 | bottle_spin last tick 1.900, file exactly 2.000 | word_slam knocks .250 | law_card lands .530, bell .550
  wax_seal presses .205, lets go .420 | table_creak settles 1.180 | cloth lands .270 | capsule stops .620 | ui_shutter stops .080
Neutral by design (one file for CHEIO and VAZIO): shell_swap, word_slam, stamp.
"""
from sfx import *

# a heavy oak top on four legs, loaded and slipping (Hz)
OAK = np.array([118, 163, 214, 291, 372, 468, 604, 791, 1015, 1290, 1680, 2190, 2850, 3700.0])


# ---------------------------------------------------------------- fuse
def fizz(r, N, pops=26.0, body=.5, hiss=.24):
    """Black powder burning in cotton. Everything here is periodic over N, so it can loop."""
    def lap(fn, x):
        return fn(np.concatenate([x, x]))[N:]

    am = np.clip(1 + wander(r, N, 26, .34, periodic=True) + wander(r, N, 6, .18, periodic=True), .2, 2.4)
    h = filt_circ(colored(r, N, -1.0), lambda f: 1 / np.sqrt(1 + (3000 / f) ** 6) / np.sqrt(1 + (f / 11500) ** 6))
    y = h / h.std() * am * hiss
    g = grains(r, N, 800, heavy=.85) * am                                            # grains of powder catching
    y += lap(lambda v: modal(v, [2350, 3700, 5600, 8300], [.0035, .003, .0025, .002], [.8, 1, .9, .6]), g) * .40
    big = np.zeros(N)                                                                # irregular spits, none of them memorable
    k = max(1, int(pops * N / SR))
    at = (np.arange(k) + r.uniform(-.48, .48, k)) / k * N
    big[at.astype(int) % N] = np.clip(r.lognormal(-.55, .45, k), .15, 1.1) * r.choice([-1, 1], k)
    y += lap(lambda v: modal(v, [780, 1450, 2600, 4700], [.010, .008, .006, .004], [.5, 1, .9, .6]), big) * 1.35
    low = filt_circ(colored(r, N, -2.0), lambda f: np.exp(-.5 * (np.log2(f / 620) / .7) ** 2))
    y += low / low.std() * .10 * body * np.clip(1 + wander(r, N, 19, .5, periodic=True), 0, 3)
    return y


@sfx(-19.0, ceil=-8, out=70)
def fuse_lit(r):
    """Kept free of low-mid body on purpose: with it, a match reads as a distant gunshot."""
    N = ns(.55)
    t = tt(N)
    es = curve(N, [(0, .5), (.02, .8), (.093, 1), (.127, .35), (.15, 0), (.55, 0)])
    y = scrape(r, es * np.clip(1 + wander(r, N, 55, .30), .1, 2), 1900, 10000, 9000, .35) * .40          # head dragged over the strip
    y += scrape(r, es, 600, 1900, 2400, .5) * .16
    e = curve(N, [(0, 0), (.045, 0), (.15, 1), (.55, 1)]) * np.exp(-np.clip(t - .15, 0, None) / .13)
    fl = sweep_bp(r.standard_normal(N), [.045, .15, .32, .55], [5200, 3400, 2300, 1700], 2.4)
    y += fl / fl.std() * e * np.clip(1 + wander(r, N, 13, .28), .1, 2.2) * .34       # catches
    y += fizz(r, N, 14) * curve(N, [(0, 0), (.14, 0), (.26, 1), (.55, .8)]) * .34    # and becomes the loop
    return small_room(y, -18, .2)[:N]


@sfx(-25.0, ceil=-10, loop=True)
def fuse_loop(r):
    """2.000 s, mono so the game can pan it with the spark. Circular by construction, and evened out:
    one loud spit in two seconds would turn into a metronome."""
    N = ns(2.0)
    y = fizz(r, N, 30, hiss=.10)
    e = np.sqrt(ndimage.uniform_filter1d(y ** 2, ns(.030), mode="wrap"))
    m = np.median(e)
    y = y * np.clip(e / m, .35, 2.0) * m / e
    return y + mono(conv_circ(y, room_ir("room"), -20))


@sfx(-16.5, ceil=-6, out=60)
def fuse_snap(r):
    N = ns(.32)
    y = np.zeros(N)
    add(y, fizz(r, ns(.03), 30), 0, .8)                                              # last grain
    k = ns(.29)
    tk = tt(k)
    u = tk / .00035
    z = (1 - u) * np.exp(-u) * 1.6 + hp(r.standard_normal(k), 2200) * np.exp(-tk / .0035) * .9
    z += bp(r.standard_normal(k), 700, 3000) * np.exp(-tk / .011) * .8
    z += thump(r, k, 300, 150, .010, .020) * .30
    add(y, z, .022)
    add(y, z[: ns(.06)] * exp_env(ns(.06), .012), .071, .34)                         # and one crumb after it
    add(y, fizz(r, k, 40) * np.exp(-tk / .055), .026, .45)
    s = bp(r.standard_normal(k), 300, 1500) * np.exp(-tk / .06) * np.clip(tk / .02, 0, 1)                # wisp of smoke
    add(y, s / np.abs(s).max(), .03, .16)
    return small_room(y, -14, .3)[:N]


# ---------------------------------------------------------------- the gun on its own
@sfx(-12.8, ceil=-5, out=60)
def whip(r):
    y = np.zeros(ns(.40))
    N = ns(.14)
    t = tt(N)
    T = .100
    e = (t / T) ** 2.0 * (t < T) + np.exp(-np.clip(t - T, 0, None) / .008) * (t >= T)
    n = r.standard_normal(N)
    a = sweep_bp(n, [0, .06, T, .14], [500, 1200, 3600, 2200], 1.3, 512, 128)
    b = sweep_bp(n, [0, .065, T, .14], [200, 360, 800, 500], 1.2, 512, 128)
    add(y, a / a.std() * e, 0, .34)                                                  # barrel tearing the air
    add(y, b / b.std() * e, 0, .22)
    add(y, steel(r, ns(.05), size=.6, vel=.30, ring=.4), 0)
    k = ns(.28)
    tk = tt(k)
    u = tk / .00028
    c = (1 - u) * np.exp(-u) * 2.2 + hp(r.standard_normal(k), 2500) * np.exp(-tk / .0028) * 1.3
    add(y, c, T)                                                                     # the crack
    add(y, steel(r, k, size=.95, vel=1.25, ring=1.5, tilt=.25), T + .0005)           # and the steel that made it
    add(y, wood(r, ns(.2), size=.85, vel=1.0, hard=.75), T + .001)
    for at, v in ((.146, .30), (.191, .18), (.237, .09)):
        add(y, steel(r, ns(.12), size=r.uniform(.5, .7), vel=v, ring=.9), at)
    return small_room(sat(y, 1.5), -14, .4)[: ns(.38)]


@sfx(-17.5, ceil=-6, out=8)
def bottle_spin(r):
    """Exactly 2.000 s. Constant friction: tick k of 16 falls at 1.9 (1 - sqrt(1 - k/16)), gaps grow from 60 to 475 ms.
    Little noise between the ticks, or the fast start reads as a machine gun."""
    N = ns(2.0)
    t = tt(N)
    T, n = 1.900, 16
    speed = np.clip(1 - t / T, 0, 1)
    y = np.zeros(N)
    on = np.clip(t / .03, 0, 1)
    balls = pulses(r, N, 170 * speed + 3, .25, .6) * (speed > .02)
    y += modal(balls * speed ** .7 * on, [240, 410, 730, 1180, 1900, 2900], [.034, .032, .026, .020, .014, .009], [1, .9, .8, .6, .4, .25], N) * .06
    roll = sweep_bp(r.standard_normal(N), np.linspace(0, T, 6), 260 + 1700 * np.linspace(1, 0, 6) ** 1.2, 2.2)
    y += roll / roll.std() * speed ** 1.1 * on * np.clip(1 + wander(r, N, 30, .30), 0, 2) * .045         # brass on brass, darker as it slows
    y += bp(r.standard_normal(N), 90, 380) * speed ** 1.2 * on * .05
    pin, g = np.array([2300, 3150, 4400, 6100, 8000.0]), np.linspace(1, .35, 5)      # sprung pawl slipping over a pin
    ring = np.array([1593, 1612, 2427, 3455, 3491, 4745])                            # and the ring it is cut into
    for k in range(n + 1):
        at = T * (1 - np.sqrt(1 - k / n))
        v = .60 + .40 * (k / n) ** 1.2
        f = pin * (1 + .012 * r.standard_normal(5))
        add(y, hit(r, f, g * .022, g, ns(.12), contact=.08, noise=.35, noise_ms=.5), at, .50 * v)
        add(y, hit(r, f * 1.13, g * .015, g, ns(.10), contact=.08, noise=.35, noise_ms=.5), at + .006, .25 * v)
        add(y, hit(r, ring, np.array([1, 1, .8, .6, .6, .4]) * .12, [1, .8, .8, .5, .5, .3], ns(.20), contact=.14), at, .60 * v)
        add(y, hit(r, [265, 420, 640], .035, [1, .8, .5], ns(.09), contact=.6), at, .20 * v)
    add(y, wood(r, ns(.09), size=.9, vel=.5, hard=.5, ring=.8), T)                   # weight settles on the last one
    return fit(small_room(sat(y, 1.3), -16, .3), N)


# ---------------------------------------------------------------- bluff
@sfx(-25.0, ceil=-13, out=25)
def shell_swap(r):
    """Closed hand. Skin and plastic only: nothing that could tell a full shell from an empty one."""
    y = np.zeros(ns(.20))
    N = ns(.13)
    add(y, plastic(r, ns(.05), size=1.35, vel=1.0, hard=.35), 0)
    add(y, scrape(r, curve(N, [(0, .4), (.055, 1), (.13, 0)]), 320, 2400, 650, .55) * .07, .004)
    add(y, plastic(r, ns(.05), size=1.2, vel=1.25, hard=.45), .092)
    add(y, bp(r.standard_normal(ns(.03)), 220, 1100) * exp_env(ns(.03), .006, .001), .092, .10)          # palm
    return small_room(y, -20, .15)[: ns(.19)]


@sfx(-14.5, ceil=-6, out=60)
def word_slam(r):
    y = np.zeros(ns(.64))
    T = .250
    N = ns(T)
    e = curve(N, [(0, .35), (.05, .6), (.18, 1), (T, .75)])
    add(y, scrape(r, e, 260, 2400, 1300, .55), 0, .12)                               # oak over oak
    add(y, creak(r, T, (70, 150, 210), OAK[3:13], np.full(10, .03), np.linspace(1, .25, 10), .35, e), 0, .10)
    add(y, bp(r.standard_normal(N), 110, 380) * e, 0, .16)
    add(y, wood(r, ns(.05), size=.7, vel=.25, hard=.6), 0)
    add(y, wood(r, ns(.35), size=.92, vel=1.6, hard=.72, ring=1.1), T)               # drops flat
    add(y, hit(r, [168, 247, 361, 520, 770], [.09, .08, .06, .045, .03], [1, 1, .9, .6, .4], ns(.2), contact=1.0, noise=.6), T + .0003, 1.4)
    add(y, wood(r, ns(.2), size=.74, vel=.42, hard=.75), T + .057)
    add(y, wood(r, ns(.15), size=.70, vel=.16, hard=.75), T + .094)
    return small_room(sat(y, 1.4), -14, .4)[: ns(.60)]


@sfx(-15.0, ceil=-6, out=50)
def stamp(r):
    y = np.zeros(ns(.36))
    add(y, wood(r, ns(.20), size=.80, vel=1.15, hard=.66, ring=.62), 0)              # block, felt through rubber
    add(y, wood(r, ns(.12), size=1.15, vel=.55, hard=.35, ring=.5), .0008)           # the table under it
    k = ns(.06)
    add(y, bp(r.standard_normal(k), 450, 3600) * exp_env(k, .010), 0, 1.15)          # rubber and paper giving
    add(y, steel(r, ns(.08), size=.75, vel=.42, ring=.35), .003)                     # handle and spring
    k = ns(.05)
    add(y, bp(r.standard_normal(k), 900, 4200) * curve(k, [(0, 0), (.02, 1), (.05, 0)]), .128, .12)      # peels off
    add(y, steel(r, ns(.06), size=.65, vel=.18, ring=.3), .165)
    add(y, wood(r, ns(.08), size=.5, vel=.22, hard=.8), .165)
    return small_room(sat(y, 1.4), -15, .3)[: ns(.34)]


@sfx(-19.5, ceil=-9, out=130)
def fear_blow(r):
    """Close, human, unvoiced: pursed lips, one push of air, the flame gives in."""
    N = ns(.72)
    t = tt(N)
    y = np.zeros((2, N))
    pts = [(0, .12), (.13, .75), (.22, 1), (.31, .8), (.44, .2), (.53, 0)]
    e = curve(N, pts + [(.72, 0)])
    for c in range(2):
        jet = sweep_bp(r.standard_normal(N), [0, .14, .33, .55], [800, 1450, 1200, 650], 1.6)            # jet through a small hole
        y[c] += jet / jet.std() * e * .16
        b = breath(r, .53, pts, [(520, 1500, 3000), (470, 1300, 2800), (400, 1050, 2500)], tilt=-1.5, air=.34)
        y[c, : len(b)] += b * .07
    g = bp(r.standard_normal(N), 130, 480, 1) * e * np.clip(1 + wander(r, N, 6, .25), .2, 2)
    y += stereo(g / np.abs(g).max() * .18)                                           # air on the flame
    h = hp(r.standard_normal((2, N)), 3000) * np.clip((t - .38) / .08, 0, 1) * np.exp(-np.clip(t - .46, 0, None) / .12)
    y += h / h.std() * .010                                                          # wick
    return fit(verb(y, "room", -16, tail=.4), N)


# ---------------------------------------------------------------- law
@sfx(-17.5, ceil=-7, out=240)
def law_card(r):
    N = ns(1.04)
    y = np.zeros((2, N))
    T = .530
    k = ns(.10)
    add(y, bp(r.standard_normal(k), 600, 4800) * curve(k, [(0, .5), (.03, 1), (.10, 0)]), 0, .20)        # nail under the edge
    add(y, plastic(r, ns(.06), size=1.3, vel=.9, hard=.6), 0)
    k = ns(.46)
    e = curve(k, [(0, .1), (.16, .55), (.36, 1), (.46, .15)])
    for c in range(2):
        fl = sweep_bp(r.standard_normal(k), [0, .22, .36, .46], [300, 620, 1050, 600], 1.7)
        add(y[c], fl / fl.std() * e * np.clip(1 + wander(r, k, 17, .30), .1, 2), .065, .075)             # thick stock turning over in the air
    for at, v in ((.168, .22), (.301, .30)):
        add(y, plastic(r, ns(.05), size=1.6, vel=v, hard=.5), at)                    # it flexes
    k = ns(.10)                                                                      # lands flat: slap, squeezed air, a little table
    add(y, bp(r.standard_normal(k), 700, 6500) * exp_env(k, .0045), T, 1.7)
    add(y, bp(r.standard_normal(k), 330, 1900) * exp_env(k, .016, .001), T, .75)
    add(y, wood(r, ns(.10), size=.42, vel=.55, hard=.85, ring=.45), T)
    add(y, plastic(r, ns(.05), size=1.2, vel=1.0, hard=.7), T + .032, .5)            # the far edge
    # one small bell, two rooms away
    q = np.array([1, 2.005, 2.44, 3.01, 4.19, 5.43])
    b = hit(r, np.concatenate([1396.9 * q, 1396.9 * q * 1.0024]), np.tile([1.2, .9, .7, .5, .3, .2], 2),
            np.tile([1, .6, .35, .3, .15, .08], 2) * .5, ns(.49), contact=.35)
    b = lp(fit(verb(b, "hall", 0, dry_db=-7, tail=.9), N), 4200, 1)
    add(y, b / np.abs(b).max(), T + .020, .070)
    return fit(verb(y, "room", -15, tail=.4), N)


@sfx(-20.5, ceil=-9, out=50)
def wax_seal(r):
    y = np.zeros(ns(.58))
    T = .205
    k = ns(.19)                                                                      # hot wax falls on the card
    add(y, bubble(r, 610, .4, .006, .20), 0)
    add(y, wood(r, ns(.04), size=.35, vel=.22, hard=.5, ring=.4), 0)
    add(y, bubble(r, 720, .4, .005, .10), .074)
    add(y, bp(r.standard_normal(k), 2200, 8000) * curve(k, [(0, .2), (.03, 1), (.19, 0)]) * np.clip(1 + wander(r, k, 45, .5), 0, 3), 0, .05)
    add(y, wood(r, ns(.12), size=.55, vel=.75, hard=.55, ring=.5), T)                # brass seal sinks into it
    N = ns(.18)
    e = curve(N, [(0, .5), (.03, 1), (.18, 0)])
    sq = sweep_bp(r.standard_normal(N), [0, .06, .18], [900, 1500, 700], 1.3, 512, 128) * e * np.clip(1 + wander(r, N, 60, .5), 0, 3)
    add(y, sq / np.abs(sq).max(), T + .001, .60)
    add(y, modal(grains(r, N, 620, heavy=.8) * e, [560, 930, 1500, 2400], [.009, .007, .005, .004], [.6, 1, .9, .6], N), T + .002, .45)
    k = ns(.075)
    rate = np.interp(tt(k), [0, .075], [120, 520])                                   # sticks, stretches, lets go
    tk = modal(pulses(r, k, rate, .3, .6), [820, 1350, 2200, 3400], [.007, .006, .004, .003], [.8, 1, .8, .5], k) * curve(k, [(0, .2), (.062, 1), (.075, .3)])
    add(y, tk, T + .145, .36)
    add(y, bp(r.standard_normal(k), 900, 4800) * curve(k, [(0, .1), (.066, 1), (.075, 0)]), T + .145, .20)
    add(y, brass(r, ns(.12), size=1.35, vel=.16, ring=.4), T + .219)
    return small_room(y, -17, .25)[: ns(.53)]


@sfx(-15.5, ceil=-6, out=140)
def table_creak(r):
    N = ns(1.42)
    y = np.zeros((2, N))
    fr = OAK[1:14]
    a = np.array([.3, .5, .75, .95, 1, 1, 1, .95, .8, .65, .5, .36, .25])
    t60 = decay_law(fr, .085, 200, .45)
    for at, d, rates, g, p in ((0, .52, (17, 34, 52, 23), 1.0, -.35), (.40, .62, (13, 27, 44, 70, 38), 1.15, .35), (.88, .34, (58, 31, 12), .75, 0)):
        c = creak(r, d, rates, fr * r.uniform(.94, 1.06), t60, a, .30)
        add(y, pan(c / np.abs(c).max(), p), at, g * .62)
    e = curve(N, [(0, .3), (.12, 1), (.45, .55), (.62, 1), (1.02, .5), (1.18, 0), (1.42, 0)])
    for c in range(2):
        rr = bp(r.standard_normal(N), 75, 300) * e * np.clip(1 + wander(r, N, 13, .5), 0, 3)              # legs dragging on the floor
        y[c] += rr / np.abs(rr).max() * .22 + scrape(r, e * np.clip(1 + wander(r, N, 17, .6), 0, 3), 380, 2100, 800, .6) * .030
    add(y, wood(r, ns(.30), size=1.25, vel=1.1, hard=.35, ring=1.1), 1.180, .55)     # stops, and waits
    add(y, wood(r, ns(.2), size=.95, vel=.35, hard=.5), 1.232, .5)
    return fit(verb(sat(y, 1.3), "room", -13, tail=.5), N)


@sfx(-26.0, ceil=-15, out=160)
def lure(r):
    """Someone else's glass and a tired lamp: far, soft, off to one side. No relay, no bell, no slam."""
    N = ns(.64)
    t = tt(N)
    y = np.zeros((2, N))
    g = np.zeros(ns(.40))
    add(g, glass(r, ns(.35), f0=3020, vel=.7, ring=.13, hard=.45), 0)
    add(g, glass(r, ns(.35), f0=3790, vel=.55, ring=.11, hard=.45), .004)
    add(g, glass(r, ns(.25), f0=3020, vel=.22, ring=.09, hard=.4), .083)
    far = lp(fit(verb(g, "dark", 0, dry_db=-8, tail=.7), N), 5600, 1)
    add(y, pan(far / np.abs(far).max(), .5), 0, .50)
    bz = sum(np.sin(2 * np.pi * 120 * h * t + h * h * .9) / h ** .4 * (1.3 if h % 2 else .7) for h in range(2, 34))
    # the lamp of lure(): dark, bright, dark again, back
    e = curve(N, [(0, 0), (.010, .5), (.070, .3), (.076, 1), (.130, .9), (.137, .25), (.166, .3), (.172, .8), (.260, .4), (.330, 0), (.640, 0)])
    z = bp(bz * e * np.clip(1 + wander(r, N, 40, .3), 0, 2), 500, 3000)
    add(y, pan(z / np.abs(z).max(), -.25), 0, .075)
    return fit(verb(y, "room", -14, tail=.4), N)


# ---------------------------------------------------------------- wager
def bone(r, N, size=1.0, vel=1.0):
    """Bone chip: hard, dry, no ring."""
    f = np.array([1480, 2050, 2760, 3420, 4350, 5600, 7100, 9000]) / size * (1 + .06 * r.standard_normal(8))
    y = hit(r, f, decay_law(f, .017, 1800, .5), np.array([.8, 1, 1, .9, .7, .5, .35, .25]) * r.uniform(.6, 1.3, 8), N, contact=.10, noise=.8, noise_ms=.5)
    return (y + wood(r, N, size=.24 * size, vel=.30, hard=.95, ring=.35)) * vel


@sfx(-19.0, ceil=-7, out=25)
def chips(r):
    """Four bone chips dropped on a stack: the gaps shrink like a falling stack, never like a motor."""
    y = np.zeros(ns(.30))
    for at, v, z in ((0, .75, 1.10), (.052, .55, .96), (.093, 1.0, 1.04), (.119, .50, .92), (.171, .30, 1.0)):
        add(y, bone(r, ns(.07), z, v), at)
        add(y, bone(r, ns(.05), z * .97, v * .35), at + r.uniform(.006, .011))       # each one rocks flat
    add(y, wood(r, ns(.08), size=.45, vel=.30, hard=.8, ring=.6), .001)
    add(y, wood(r, ns(.08), size=.45, vel=.26, hard=.8, ring=.6), .094)
    add(y, scrape(r, curve(ns(.08), [(0, 0), (.03, 1), (.08, 0)]), 1600, 6500, 900, .6) * .05, .125)
    return small_room(y, -17, .2)[: ns(.27)]


@sfx(-22.0, ceil=-9, out=20)
def counter(r):
    y = np.zeros(ns(.17))
    N = ns(.020)
    add(y, scrape(r, curve(N, [(0, .5), (.015, 1), (.020, .3)]), 1300, 5600, 1500, .5) * .07, 0)         # along the wire
    f = np.array([1720, 2480, 3390, 4700, 6400])
    add(y, hit(r, f, [.022, .018, .014, .010, .007], [1, 1, .8, .5, .3], ns(.08), contact=.11, noise=.7, noise_ms=.5), .0165, .9)
    add(y, hit(r, [540, 860, 1240], [.030, .026, .020], [.5, .6, .5], ns(.08), contact=.35), .0165, .55)  # the frame answers
    add(y, hit(r, f * 1.02, .010, [1, .9, .6, .4, .2], ns(.04), contact=.11, noise=.5, noise_ms=.4), .047, .22)
    return small_room(y, -18, .15)[: ns(.155)]


# ---------------------------------------------------------------- table
@sfx(-19.0, ceil=-9, out=110)
def cloth(r):
    N = ns(.64)
    y = np.zeros((2, N))
    for c in range(2):
        fl = sweep_bp(r.standard_normal(N), [0, .10, .24, .40, .64], [700, 420, 300, 520, 700], 2.0)
        e = curve(N, [(0, .30), (.06, 1), (.14, .45), (.20, .9), (.27, 1), (.40, .25), (.64, 0)])
        y[c] += fl / fl.std() * e * np.clip(1 + wander(r, N, 21, .38), .1, 2.4) * .16                    # heavy weave opening in the air
        y[c] += scrape(r, curve(N, [(0, .3), (.08, 1), (.18, .5), (.30, 1), (.46, .3), (.64, 0)]) * np.clip(1 + wander(r, N, 33, .6), 0, 3),
                       1500, 7000, 2600, .5) * .030                                  # rustle
    k = ns(.40)
    tk = tt(k)
    lnd = lp(r.standard_normal(k), 520) * np.exp(-tk / .055) * (1 - np.exp(-tk / .006))
    add(y, lnd / np.abs(lnd).max(), .270, .62)                                       # lands: a held breath of air
    add(y, thump(r, k, 120, 70, .03, .06) * (1 - np.exp(-tk / .005)), .270, .24)
    return fit(verb(y, "room", -16, tail=.3), N)


@sfx(-19.5, ceil=-9, out=70)
def capsule(r):
    y = np.zeros(ns(.90))
    add(y, wood(r, ns(.2), size=.60, vel=.55, hard=.7, ring=.8), 0)
    add(y, brass(r, ns(.5), size=1.0, vel=.62, ring=1.35), 0)                        # the trophy rings a little longer than the others
    N = ns(.56)
    t = tt(N)
    rate = np.interp(t, [0, .56], [15, 5])
    ph = np.cumsum(rate) / SR
    e = curve(N, [(0, .7), (.08, 1), (.42, .7), (.56, 0)])
    add(y, scrape(r, e * (.35 + .65 * np.abs(np.sin(np.pi * ph))), 420, 3200, 1100, .65) * .115, .045)   # rolling on its rim
    add(y, bp(r.standard_normal(N), 260, 1100) * e * (.4 + .6 * np.abs(np.cos(np.pi * ph))), .045, .13)  # the table hums under it
    k = np.flatnonzero(np.diff(np.floor(ph)) > 0)
    for j, i in enumerate(k):                                                        # the crimp ticks over once per turn
        v = .30 * (1 - .10 * j)
        add(y, brass(r, ns(.16), size=.98, vel=.28 * v, ring=.7), .045 + i / SR)
        add(y, wood(r, ns(.05), size=.45, vel=.8 * v, hard=.85, ring=.5), .045 + i / SR)
    add(y, wood(r, ns(.1), size=.52, vel=.30, hard=.7), .620)                        # settles
    add(y, brass(r, ns(.22), size=1.0, vel=.12, ring=.8), .620)
    add(y, wood(r, ns(.08), size=.50, vel=.12, hard=.7), .671)
    return small_room(y, -16, .35)[: ns(.80)]


# ---------------------------------------------------------------- interface: heard hundreds of times, so barely there
@sfx(-29.0, ceil=-14, out=12, lo=200)
def ui_press(r):
    """Fingertip landing on brass or lead."""
    y = np.zeros(ns(.075))
    add(y, wood(r, ns(.05), size=.26, vel=.60, hard=.78, ring=.5), 0)
    k = ns(.03)
    add(y, bp(r.standard_normal(k), 1400, 4800) * exp_env(k, .0040, .0004), 0, .55)  # skin
    add(y, brass(r, ns(.05), size=1.5, vel=.20, hard=.7, ring=.20), .0004)
    return small_room(y, -22, .08)[: ns(.07)]


@sfx(-32.0, ceil=-18, out=8, lo=220)
def ui_tick(r):
    """Slider notch, page mark."""
    y = np.zeros(ns(.040))
    add(y, wood(r, ns(.035), size=.25, vel=.7, hard=.92, ring=.45), 0)
    add(y, steel(r, ns(.025), size=.5, vel=.16, ring=.16), 0)
    return small_room(y, -24, .05)[: ns(.036)]


@sfx(-27.5, ceil=-15, out=20, lo=130)
def ui_bolt(r):
    """Small bolt shot home."""
    y = np.zeros(ns(.17))
    N = ns(.055)
    add(y, scrape(r, curve(N, [(0, .5), (.04, 1), (.055, .6)]), 1100, 6200, 2400, .65) * .09, 0)
    add(y, steel(r, ns(.02), size=.7, vel=.12, ring=.2), 0)
    add(y, steel(r, ns(.09), size=.82, vel=.62, ring=.38), .055)
    add(y, wood(r, ns(.08), size=.46, vel=.8, hard=.75, ring=.6), .055)
    return small_room(y, -20, .12)[: ns(.15)]


@sfx(-29.5, ceil=-16, out=25, lo=150)
def ui_card(r):
    """Card sliding in and landing."""
    y = np.zeros(ns(.20))
    N = ns(.105)
    n = bp(r.standard_normal(N), 1100, 7200) * curve(N, [(0, .25), (.05, 1), (.105, .2)])
    add(y, n * np.clip(1 + wander(r, N, 60, .25), 0, 2), 0, .30)
    add(y, plastic(r, ns(.05), size=1.05, vel=1.3, hard=.7), .100)
    add(y, wood(r, ns(.06), size=.45, vel=.28, hard=.5, ring=.5), .1005)
    return small_room(y, -21, .12)[: ns(.175)]


@sfx(-34.0, ceil=-20, out=22, lo=300)
def ui_burn(r):
    """One letter scorched into the strip. It fires every 34 ms, so: no pitch, no edge, only sizzle."""
    N = ns(.088)
    t = tt(N)
    e = np.exp(-t / .034) * (1 - np.exp(-t / .006))
    y = bp(r.standard_normal(N), 2400, 9500) * e * .8
    y += modal(grains(r, N, 1100, heavy=.7) * e, [1900, 3400, 5600], [.004, .003, .002], [.7, 1, .8], N) * .75
    y += bp(r.standard_normal(N), 420, 1500) * e * .30
    return y


@sfx(-26.5, ceil=-13, out=50, lo=140)
def ui_chain(r):
    """The pause sign drops on its chains."""
    y = np.zeros(ns(.46))
    for k in range(24):
        a = .150 * (k / 13) ** .8 + r.uniform(-.005, .005) if 0 < k < 13 else 0 if k == 0 else .158 + r.exponential(.050)
        if a < .40:
            f = r.uniform(2100, 5200)
            v = r.uniform(.25, .7) if k < 13 else r.uniform(.2, .8) * np.exp(-(a - .158) / .11)
            add(y, hit(r, [f, f * 1.31, f * 1.77, f * 2.4], np.array([.050, .040, .030, .020]) * r.uniform(.6, 1.2), r.uniform(.4, 1, 4), ns(.12),
                       contact=.09, noise=.6, noise_ms=.6), max(a, 0), v)
    add(y, steel(r, ns(.12), size=.75, vel=.80, ring=.75), .155)                     # chains go tight
    add(y, wood(r, ns(.12), size=.52, vel=.62, hard=.75, ring=.6), .157)             # board swings against them
    return small_room(y, -18, .25)[: ns(.42)]


@sfx(-28.0, ceil=-15, out=25, lo=130)
def ui_blocked(r):
    """A latch that will not give."""
    y = np.zeros(ns(.18))
    add(y, wood(r, ns(.08), size=.46, vel=.70, hard=.66, ring=.5), 0)
    add(y, steel(r, ns(.05), size=1.35, vel=.36, hard=.6, ring=.25), .001)
    add(y, wood(r, ns(.09), size=.54, vel=.95, hard=.62, ring=.5), .068)
    add(y, steel(r, ns(.05), size=1.45, vel=.30, hard=.6, ring=.25), .069)
    return small_room(y, -20, .12)[: ns(.16)]


@sfx(-27.5, ceil=-14, out=25, lo=160)
def ui_shutter(r):
    """Lead shutter of the peephole: soft metal, dull stop."""
    y = np.zeros(ns(.19))
    N = ns(.082)
    e = curve(N, [(0, .5), (.03, 1), (.07, .9), (.082, .5)])
    add(y, scrape(r, e, 800, 5200, 1900, .55) * .26, 0)
    add(y, steel(r, ns(.03), size=1.3, vel=.20, hard=.6, ring=.2), 0)
    add(y, steel(r, ns(.08), size=1.30, vel=.62, hard=.7, ring=.32), .080)
    add(y, wood(r, ns(.09), size=.38, vel=.75, hard=.7, ring=.55), .080)
    return small_room(y, -19, .14)[: ns(.17)]
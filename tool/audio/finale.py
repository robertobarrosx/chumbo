"""CHUMBO: the last candle. A mouth organ that is heard nowhere else in the game, the shot or the breath that ends it, and the answer.

Moments (seconds):
  shot_last hits as the file begins, hangs at half speed, the room answers at .63 and there is one flame from 2.3 on (fireLast in lib/stage/scenes_finale.dart)
  breath_last flame down .58, up 1.16, down 1.73, nearly up 2.31, gone 2.60 (lastBreath)
  match_last the last note gets to A at 3.2, home at 4.1 | music_last draws breath as the file begins, first note at .90
"""
from sfx import *
from music_modes import ease
from sfx import _gunshot
from voices import tremor

# ---------------------------------------------------------------- the mouth organ
# A reed that air opens and its own spring shuts lets go and catches like a string under a bow, and is computed like one:
# two waves run between a stop and a bridge, and meet at the point where something sticks and slips.
OS = 2
# With `beta` under .10 or so some notes jump an octave, and the tune is lost.
HARP = dict(force=.622, beta=.162, speed=.133, grit=.147, hiss=.017, size=1.33, hill=1974, body=1.51, dry=.553, ring=1.60, air=.036, flat=21.7, hands=.73, open=1989, vib=.7, leak=.17, sag=26)
PLATES = ((268, .085, .55), (392, .06, .7), (468, .065, 1.0), (552, .05, .9), (716, .04, .6), (905, .035, .65), (1180, .03, .6), (1530, .025, .5))


def slip(r, f, v, force, beta, loss=.985, damp=.16, grit=.05):
    """The wave at the bridge. f in Hz and v (how hard it is blown) by sample, force 0..1."""
    N = len(f) * OS
    sh = SR * OS
    f, v = (np.interp(np.arange(N) / OS, np.arange(len(c)), c) for c in (f, v))
    D = sh / f - .5
    near, far, P = D * beta, D * (1 - beta), 2048
    br, nk, out = np.zeros(N + P), np.zeros(N + P), np.zeros(N)
    n1, n2 = lp(r.standard_normal(N), 9000 / OS, 1), lp(r.standard_normal(N), 2500 / OS, 1)
    vb = v * (1 + grit * .5 * n1 / n1.std())
    sl = (5.0 - 4.0 * force) * (1 + grit * n2 / n2.std())
    B = max(4, int(near.min()) - 4)                                    # nothing comes back sooner: whole blocks at a time

    def taps(d, g):                                                    # a delay between samples (Lagrange) times the damping of one trip
        i = np.floor(d).astype(np.int64)
        u = d - i
        h = (-u * (u - 1) * (u - 2) / 6, (u + 1) * (u - 1) * (u - 2) / 2, -(u + 1) * u * (u - 2) / 2, (u + 1) * u * (u - 1) / 6)
        k = np.zeros((6, N))
        for j in range(4):
            for m, w in enumerate((damp, 1 - 2 * damp, damp)):
                k[j + m] += h[j] * w * g
        return P + np.arange(N) - i, k

    (ib, kb), (jn, kn), off = taps(near, -loss), taps(far, -.995), np.arange(2, -4, -1)[:, None]
    for s in range(0, N, B):
        q = slice(s, min(N, s + B))
        rb, rn = (br[ib[q] + off] * kb[:, q]).sum(0), (nk[jn[q] + off] * kn[:, q]).sum(0)
        dv = vb[q] - rb - rn
        x = dv * np.minimum(1.0, (np.abs(dv) * sl[q] + .75) ** -4.0)
        br[P + s:P + q.stop], nk[P + s:P + q.stop], out[q] = rn + x, rb + x, rb
    return signal.resample_poly(out, 1, OS)


def even(ir, f, how=.6):
    """Some of what the wood does to the loudness of this note, taken back."""
    H = np.sqrt((np.abs(sfft.rfft(ir, 1 << 15)) ** 2).mean(0))
    q = sfft.rfftfreq(1 << 15, 1 / SR)
    w = lambda v: np.sqrt(sum((np.interp(v * k, q, H) / k) ** 2 for k in range(1, 12)))
    return (np.median([w(v) for v in hz(np.arange(57, 83))]) / w(float(f))) ** how


@functools.lru_cache(8)
def comb(size, hill, gain, dry, ring):
    """Pear wood, tin covers and two hands around them."""
    r = rng("body rabeca")
    N = ns(.12)
    t = tt(N)
    fc = np.sort(np.exp(r.uniform(np.log(1000), np.log(7000), 46)))
    g = np.exp(-.5 * (np.log2(fc / hill) / .55) ** 2) * gain + .10 * (fc / 2000) ** -.8
    low = np.array(PLATES).T
    fs = np.concatenate([low[0] * size, fc])
    ts = np.concatenate([low[1] * ring, .022 * (fc / 1000) ** -.6])
    am = np.concatenate([low[2], .33 * g * r.rayleigh(.8, 46) * r.choice([-1, 1], 46)])
    ir = np.zeros((2, N))
    for fk, tk, ak in zip(fs, ts, am):
        z = np.exp(-6.908 * t / tk) * 13.816 / (tk * SR) * ak
        ph = r.uniform(-.5, .5)
        for c in range(2):
            ir[c] += z * np.sin(2 * np.pi * fk * t + ph + (c - .5) * r.uniform(.1, .5)) * r.uniform(.85, 1.15)
    ir[:, 0] += dry
    return ir


def harp(r, notes, tail=1.2, p=HARP):
    """One breath of the mouth organ. notes = (start, end, midi, loudness, seconds to speak, seconds to leave[, bend]), where bend is
    a list of (seconds from the start, cents). It takes .5 s of lead before the first note, for the air comes before the reed."""
    lead = .5
    N = ns(lead + max(n[1] for n in notes) + tail)
    t = tt(N) - lead
    y, air = np.zeros(N), np.zeros(N)
    ir = comb(p["size"], p["hill"], p["body"], p["dry"], p["ring"])
    late, rate = np.zeros(N), np.full(N, 4.9)
    for a, b, m, v, up, down, *bend in notes:
        i, j = ns(a + lead - .20), min(N, ns(b + lead + .25))          # it is under way before anybody hears it, or a short one never finds its pitch
        u = t[i:j] - a
        e = np.clip(u / up, 0, 1)
        w = np.clip((b - t[i:j]) / down, 0, 1)
        e = v * (e * e * (3 - 2 * e)) * (w * w * (3 - 2 * w))
        c = wander(r, j - i, 1.7, 4) + wander(r, j - i, 6.5, 1.4) - p["flat"] * np.exp(-np.clip(u, 0, None) / .07)
        if b - a > 2.4:                                                # a long one swells, and then the air runs out: slower hands, and the reed goes flat
            w = np.clip(u / (b - a), 0, 1)
            e = e * (.74 + .26 * np.sin(np.pi * np.minimum(w * 1.5, 1)))
            c = c - p["sag"] * np.clip((w - .45) / .55, 0, 1) ** 1.5
            rate[i:j] = 5.2 - 1.9 * w ** 1.4
        hold = np.clip((u - .55) / .9, 0, 1) * (u < b - a)
        c = c + p["vib"] * hold * np.sin(2 * np.pi * np.cumsum(4.7 * (1 + wander(r, j - i, .7, .05))) / SR)
        if bend:
            c = c + np.interp(u, [q[0] for q in bend[0]], [q[1] for q in bend[0]])
        f = hz(m + c / 100)
        blow = np.maximum(e, .22 * v)
        x = slip(r, f, p["speed"] * np.sqrt(blow), p["force"], p["beta"], grit=p["grit"]) * e / np.sqrt(blow)
        h = bp(r.standard_normal(j - i), 1500, 8500, 1) * (np.exp(-(np.cumsum(f) / SR % 1.0) / .16) * .9 + .35)
        g = even(ir, hz(m))
        y[i:j] += x * .55 * g + h * p["hiss"] * e ** 1.2
        if p["leak"]:                                                  # the hole beside it takes some of the air
            y[i:j] += slip(r, hz(m + (3 if m < 72 else -4) + c / 160), p["speed"] * np.sqrt(blow), p["force"], p["beta"], grit=p["grit"]) * e ** 2 / np.sqrt(blow) * p["leak"] * g
        late[i:j] = np.maximum(late[i:j], hold)
        air += v * np.exp(-.5 * ((t - a + .03) / np.where(t < a - .03, .11, .06)) ** 2)
    y += eq(bp(r.standard_normal(N), 500, 6500, 1), 1900, 6, .9) * air * p["air"]
    z = np.stack([signal.fftconvolve(y, h)[:N] for h in ir])
    if p["hands"]:                                                     # they open and close over a long note
        w = p["hands"] * late * (.5 + .5 * np.sin(2 * np.pi * np.cumsum(rate * (1 + wander(r, N, .8, .06))) / SR))
        z = z * (1 - w) + eq(z, p["open"], 7, .8) * w * .8
    return z


# ---------------------------------------------------------------- the last shot
# written an octave high, for it is heard at half speed
LAST = GUN | dict(dur=3.0, t0=.0013, bark=(280, 4200), bite=(420, 1300, .060), boom=(80, 190, .24), sub=(58, .40), mix=(-7.5, -5.0, -8.0, -13), body=(.26, 4.6),
                  hall=(1.5, 11, 520), hall_db=-7, scatter=5, ring=1.0, glass=0)


def hang(y, N, slow=.46, start=.035, fall=.17):
    """Time stops: the crack goes by at full speed, and what comes after it runs down like a tape and stays there."""
    t = tt(N)
    at = np.cumsum(slow + (1 - slow) * np.exp(-np.clip(t - start, 0, None) / fall)) - 1
    z = signal.resample_poly(y, 4, 1, axis=-1)
    x = np.arange(z.shape[-1]) / 4
    return np.stack([np.interp(at, x, c, right=0) for c in z])


def rocking(r, f0, first, n=11):
    """A glass that nearly went over, coming to rest on its foot: every turn quicker and quieter than the one before."""
    y = np.zeros(ns(1.7))
    at, gap, v = 0.0, first, 1.0
    for _ in range(n):
        add(y, glass(r, ns(.22), f0=f0 * r.uniform(.985, 1.015), vel=v, ring=.13, hard=.62), at)
        add(y, wood(r, ns(.10), size=.40, vel=.34 * v, hard=.8, ring=.5), at)
        at += gap * r.uniform(.94, 1.06)
        gap *= .80
        v *= .80
    return y


WICK = dict(rate=9.0, gust=4.5, depth=.55, power=2.0, lo=150, hi=640, air=.11, alo=860, ahi=2600, still=.6, wax=4.0, each=.43, wlo=900, whi=5600, wt=.0010)


def wick(r, N, wild):
    """One flame, close by: air that flutters while it is `wild`, and a grain of wax now and then."""
    t = tt(N)
    s = WICK
    ph = np.cumsum(s["rate"] + s["gust"] * wild + wander(r, N, 2.5, 1.6)) / SR
    flap = np.clip(.5 + .5 * np.sin(2 * np.pi * ph + 1.2 * np.sin(2 * np.pi * ph * .5)), 0, 1) ** s["power"]
    e = (.40 + .60 * wild) * (s["still"] - .5 * wild + (.5 + wild) * flap * s["depth"]) * np.clip(1 + wander(r, N, 5, .25), .2, 2)
    y = np.stack([bp(r.standard_normal(N), s["lo"], s["hi"]) + s["air"] * bp(r.standard_normal(N), s["alo"], s["ahi"]) for _ in range(2)]) * e
    spit = np.zeros(N)
    for at in np.cumsum(r.exponential(s["each"], 90)):
        if at < t[-1] - .1:
            add(spit, bp(r.standard_normal(ns(.02)), s["wlo"], s["whi"], 1) * exp_env(ns(.02), s["wt"]), at, r.uniform(.15, 1) ** 2)
    return y / y.std() + stereo(spit / (np.abs(spit).max() + 1e-9)) * s["wax"]


@sfx(-4.4, ceil=-1.4, out=250, loud=True)
def shot_last(r):
    """The blast, and the weight of it standing in the room while time does. At .65 s time comes back: the walls answer, and everything
    that is loose. By 2.3 there is one flame."""
    N = ns(5.0)
    blast = _gunshot(r, LAST)
    y = hang(blast, N) * curve(N, [(0, 1), (.50, 1), (.64, .5), (1.6, 0), (5, 0)])
    # the walls, far and dull, one after the other
    src = lp(mono(blast)[: ns(.6)], 1100, 2)
    late = np.zeros((2, N))
    for at, g, fc, p, T in ((.63, 0, 900, -.4, .9), (.80, -2, 640, .5, 1.1), (1.02, -6, 420, -.1, 1.3)):
        ir = diffuse_ir(.9, tuple(T * v for v in (1.3, 1.3, 1.1, .9, .7, .5, .3, .2)), 2600, .012, int(at * 100))
        add(late, pan(signal.fftconvolve(stereo(lp(src, fc, 1)), ir, axes=-1), p), at, db(g))
    y += at_level(late * curve(N, [(0, 1), (1.6, 1), (2.45, 0), (5, 0)]), -10.5)
    # everything loose
    z = np.zeros((2, N))
    shake = np.zeros(N)
    for at in .62 + r.gamma(1.6, .16, 60):
        add(shake, hertz(r.uniform(.3, .9)) * r.choice([-1, 1]), at, r.uniform(.2, 1) * np.exp(-(at - .62) / .40))
    f = np.array([143, 211, 287, 402, 566, 731, 1012, 1390, 1870, 2540])
    tin = np.stack([modal(shake, f * (1 + .004 * c), .55 * (f / 143) ** -.45, [.5, .8, 1, 1, .9, .8, .6, .5, .35, .2], N) for c in range(2)])
    z += at_level(tin, -21)                                                          # the sheets of the roof
    add(z, at_level(tremor(r, 1.05, 1, 7), -24), .64)                                # the shelf
    add(z, at_level(pan(rocking(r, 1040, .25), .45), -25), .80)
    for at, v in ((.72, 1), (1.02, .5), (1.13, .32), (1.49, .42), (1.58, .22), (1.98, .20)):      # the chain of the lamp, swinging
        add(z, pan(steel(r, ns(.25), size=r.uniform(.8, 1.1), vel=v, ring=1.3), r.uniform(-.25, .25)), at, .10)
    add(z, at_level(pan(creak(r, .55, [46, 31, 58], [188, 262, 391, 540, 838], .07, [1, .9, .7, .5, .25], .16), -.5), -29), 1.22)
    dust = np.zeros((2, N))
    for at in .85 + r.gamma(2.2, .22, 70):
        if at < 2.6:
            v = r.uniform(.15, 1) ** 1.6 * np.exp(-(at - .85) / .8)
            add(dust, pan(wood(r, ns(.05), size=r.uniform(.20, .40), vel=v, hard=.85, ring=.4), r.uniform(-.8, .8)), at)
            add(dust, pan(plastic(r, ns(.03), size=r.uniform(.5, .9), vel=v, hard=.8), r.uniform(-.8, .8)), at)
    z += at_level(dust, -30)
    y += fit(verb(z, "room", -10), N)
    # and what is left
    wild = curve(N, [(0, 1), (2.1, 1), (3.1, .12), (5, 0)])
    y += at_level(wick(r, N, wild) * curve(N, [(0, 0), (1.7, 0), (2.25, 1), (5, 1)]), -24) * curve(N, [(0, 1), (3.9, 1), (5, 0)])
    return y


# ---------------------------------------------------------------- the last breath
FIGHT = 2.6                                                                          # lib/stage/scenes_finale.dart, lastBreath: the flame is out by then
BLOW = dict(jet=.045, center=1.2, wide=.70, mouth=.08, open=.96, tilt=-1.6, whistle=.035, puff=.020, inhale=.32, flap=.07, stand=.10, wax=.10, rough=.10)


@sfx(-18.0, ceil=-6, out=160)
def breath_last(r):
    """The same mouth that takes any candle, in no hurry, against a flame that will not go. It blows and the flame lies down (.58); it draws breath and
    the flame stands up again (1.16); it blows harder (1.73); draws what it can (2.31), and spends it, and at 2.60 it is over."""
    N = ns(3.1)
    t = tt(N)
    s = BLOW
    v = np.clip(t / FIGHT, 0, 1)
    fight = np.cos(v * 4.5 * np.pi)                                                  # 1 when the flame stands, -1 when it lies down, as the picture has it
    out = curve(N, [(0, 0), (.004, .12), (.03, .18), (.20, .42), (.46, .84), (.62, .80), (.80, .42), (.95, .10), (1.02, 0), (1.27, 0), (1.31, .22), (1.52, .85), (1.70, 1), (1.84, .92),
                    (2.02, .42), (2.14, .06), (2.18, 0), (2.36, 0), (2.41, .34), (2.54, .62), (2.64, .50), (2.80, .14), (2.98, 0), (3.1, 0)])
    into = curve(N, [(0, 0), (1.03, 0), (1.08, .40), (1.17, 1), (1.225, .85), (1.25, 0), (2.17, 0), (2.21, .35), (2.29, .8), (2.335, .6), (2.35, 0), (3.1, 0)])
    shiver = np.clip(1 + wander(r, N, 27, s["rough"]) + wander(r, N, 8, s["rough"] * .6), .1, 2.2)
    e = out * shiver
    y = np.zeros((2, N))
    k = s["open"]
    F = [(380 * k, 1000 * k, 2450), (460 * k, 1250 * k, 2650), (350 * k, 950 * k, 2400), (480 * k, 1330 * k, 2750), (350 * k, 950 * k, 2400), (430 * k, 1150 * k, 2500)]
    for c in range(2):
        jet = sweep_bp(r.standard_normal(N), [0, .50, .95, 1.31, 1.70, 2.14, 2.5, 3.1], [f * s["center"] for f in (900, 1500, 800, 1150, 1700, 850, 1250, 650)], s["wide"])
        y[c] += jet / jet.std() * e * s["jet"]
        y[c] += breath(r, 3.1, [(0, 1), (3.1, 1)], F, tilt=s["tilt"], air=.20)[:N] * e * s["mouth"]
        y[c] += breath(r, 3.1, [(0, 1), (3.1, 1)], [(560, 1750, 2700), (640, 1950, 2950)], tilt=-1.0, air=.16)[:N] * into * shiver * s["mouth"] * s["inhale"]
    f = 1650 + 300 * out                                                             # the lips nearly whistle
    ph = np.exp(2j * np.pi * np.cumsum(f + wander(r, N, 5, 45)) / SR)
    w = np.real(signal.lfilter(*signal.butter(1, 26 / (SR / 2)), r.standard_normal(N) * np.conj(ph)) * ph)
    y += stereo(w / w.std() * e ** 2) * s["whistle"]
    puff = bp(r.standard_normal(N), 45, 160, 1) * e ** 1.5 * np.clip(1 + wander(r, N, 7, .5), 0, 2.5)        # so close that the air itself is heard
    y += stereo(puff / puff.std()) * s["puff"]
    # the flame: it flaps when it is pushed, roars softly when it stands up, and has less to burn every time
    power = (1 - v * v) * (.62 + .38 * fight) * (t < FIGHT)
    ph = np.cumsum(6 + 11 * out + wander(r, N, 3, 1.5)) / SR
    flap = np.clip(.5 + .5 * np.sin(2 * np.pi * ph + 1.3 * np.sin(np.pi * ph)), 0, 1) ** 1.6
    air = np.stack([bp(r.standard_normal(N), 170, 760) for _ in range(2)])
    up = np.clip(np.gradient(ndimage.gaussian_filter1d(power, ns(.05))) * SR, 0, None)                       # 1.9 the first time, .3 the second
    y += air / air.std() * (out * flap * (1 - .6 * v) * s["flap"] + (up / 1.9) ** .7 * (.75 + .5 * flap) * s["stand"])
    spit = np.zeros(N)
    for at in np.sort(np.concatenate([.62 + r.gamma(2, .13, 9), 1.78 + r.gamma(2, .13, 7), r.uniform(2.2, 2.6, 4)])):
        if at < 2.75:
            add(spit, bp(r.standard_normal(ns(.03)), 1500, 6500, 1) * exp_env(ns(.03), .003), at, r.uniform(.2, 1) ** 1.5)
    y += stereo(spit / np.abs(spit).max()) * s["wax"]
    return fit(verb(y, "room", -14, tail=.4), N)


# ---------------------------------------------------------------- the question, and its only answer
BEAT = 61740                                                                         # 1.4 s: nobody is in a hurry to finish
N_LAST = BEAT * 48                                                                   # 67.2 s


def gasp(r, dur, v=1.0):
    """The air drawn through the holes before a phrase."""
    N = ns(dur)
    e = curve(N, [(0, 0), (dur * .62, 1), (dur * .88, .5), (dur, 0)])
    n = eq(bp(r.standard_normal(N), 420, 5200, 1), 1750, 6, .8) * e * np.clip(1 + wander(r, N, 9, .2), .2, 2)
    ir = comb(HARP["size"], HARP["hill"], HARP["body"], HARP["dry"], HARP["ring"])
    return np.stack([signal.fftconvolve(n, h) for h in ir]) * v


def music_last(r):
    """The four notes of the menu, asked four times by one mouth organ and never answered. Bare. With a D under it, where the last note reaches for
    the A above it and sinks back. Low. And high, where the last note does not come at all."""
    y = np.zeros((2, N_LAST))
    b = BEAT / SR
    phrases = (
        (0, [(0, 1.93, 62, .62, .28, .25), (2.03, 2.96, 69, .58, .16, .12), (3, 4.95, 70, .74, .20, .25), (5.06, 8.5, 68, .70, .24, 2.6)]),
        (12, [(0, 1.93, 62, .60, .28, .22), (3.02, 4.92, 62, .36, .20, .25), (5.9, 9.4, 62, .42, .5, 2.6),                 # the D breathes with the rest: nobody blows for 13 s
              (2.02, 2.95, 69, .54, .16, .12), (3.02, 4.92, 70, .72, .20, .25),
              (5.05, 9.7, 68, .74, .24, 2.8, [(0, 0), (1.9, 0), (3.1, 57), (3.8, 50), (5.0, -8), (6.5, -16)])]),
        (24, [(0, 1.94, 57, .66, .30, .25), (2.03, 2.96, 64, .58, .16, .12), (3, 4.93, 65, .74, .20, .25), (5.06, 8.7, 63, .68, .24, 2.6), (6.3, 9.0, 57, .32, .9, 2.2)]),
        (36, [(0, 1.93, 74, .46, .30, .25), (2.03, 2.96, 81, .40, .18, .12), (3.02, 5.4, 82, .44, .22, 1.5)]))
    for at, notes in phrases:
        notes = [(q[0] * b, q[1] * b, *q[2:]) for q in notes]
        addc(y, harp(r, notes, 1.6), (at * b - .5) * SR)
        addc(y, gasp(r, .75), (at * b - .80) * SR, .035)
    addc(y, gasp(r, 1.5), (36 + 6.1) * BEAT, .030)                                   # breath, where the note should be
    wet = filt_circ(y, lambda f: 1 / np.sqrt(1 + (200 / f) ** 6))
    y = y + conv_circ(wet, room_ir("dark"), -13)
    return ease(y, -19.0, -6.0, drive=1.0, ratio=1.25, lead=-ns(.9))


@sfx(-15.0, ceil=-3, out=1200, inn=5)
def match_last(r):
    """Asked once more, without the note it always began on, and answered. All night the last note leaned towards the A and sank back; now it gets there
    (3.2 s), and the table takes it home on its own piano to the D that was missing (4.1 s, as the bill comes), with the light of a major third coming
    in late. Whoever was playing breathes out."""
    N = ns(9.0)
    b = .45
    A, D = 7.05 * b, 9.1 * b
    h = harp(r, [(0, 1.9 * b, 69, .50, .30, .20), (2.05 * b, 4.6 * b, 70, .70, .20, .25), (4.75 * b, A - .05, 68, .72, .20, .14), (A, D + .10, 69, .72, .10, .75)], 1.0, HARP | dict(sag=0))
    w = np.zeros((2, N))
    for m, g in ((57, .8), (61, .5), (64, .6)):                                      # the room that was listening
        add(w, bowed(r, m, D - A, .6, .9, bright=.4, shimmer=.45), A - .10, g)
    for m, g, late in ((50, .8, -.12), (57, .7, -.12), (62, .8, -.12), (74, .25, -.12), (66, .55, .55)):
        add(w, bowed(r, m, 2.6 - max(late, 0), 1.0, 1.9, bright=.4, shimmer=.45), D + late, g)
    p = np.zeros((2, N))
    for m, at, v in ((57, A, .52), (45, A + .01, .46), (33, A, .42), (50, D, .56), (38, D + .012, .56), (26, D, .50), (57, D + .03, .30), (54, D + .90, .26)):
        add(p, piano(r, m, 3.4 if at >= D else 1.2, v, rot=6.5, bright=.8), at)
    top = lambda x: x / np.abs(x).max()
    y = top(h)[:, ns(.5):]
    y = add(np.zeros((2, N)), y) + top(w) * .70 + top(p) * 1.25
    add(y, gasp(r, 1.7), D + .35, .12)
    return fit(verb(y, "dark", -6), N)


TRACKS = dict(music_last=music_last)

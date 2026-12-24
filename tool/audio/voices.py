"""CHUMBO voices: the instruments that belong to one table each.

quick   caixa de fosforos, muted cavaquinho, seven-string guitar, tamborim, surdo
bluff   musical saw, rubbed glass, two hearts
chaos   street organ (flue pipes, one reed rank) and the machine that blows it
wager   bandoneon, plucked double bass, knuckles on the table
house   two blown bottles, one for each person; a length of lead pipe, for the house; gas burning blue

Strings are sums of stiff, damped partials driven at a real plucking point; reeds and pipes read
band-limited wave tables through a phase that is never quite steady. Bodies are applied to a whole bus.
"""
from instruments import *

TAB = 8192


def table(amps, phases=None):
    """One period of a sum of harmonics, ready for `read`."""
    amps = np.asarray(amps, float)
    X = np.zeros(TAB // 2 + 1, complex)
    p = np.arange(len(amps)) ** 2 * .37 if phases is None else np.asarray(phases, float)
    X[1:len(amps) + 1] = amps * np.exp(1j * p)
    t = sfft.irfft(X, TAB) * TAB / 2
    return np.append(t, t[0])


def read(tab, ph):
    """Wave table at phase `ph` (in periods), linear interpolation."""
    p = (ph % 1.0) * TAB
    i = p.astype(np.int64)
    u = p - i
    return tab[i] * (1 - u) + tab[np.minimum(i + 1, TAB)] * u


# ---------------------------------------------------------------- plucked strings
#             stiffness, T60 (s) low, per Hz, per Hz^2, pick point, softness of the finger, attack bend (cents), click of the nail,
#             knock: the jerk that lets go of the string and shakes the whole box, and how many ms it takes
STRINGS = dict(
    cavaco=dict(B=1.0e-4, t0=2.4, c1=3.2e-4, c2=5.0e-8, pos=.17, soft=.030, bend=6, click=.55, knock=.6, ms=.8),       # steel, short and hard
    nylon=dict(B=4.6e-5, t0=4.6, c1=3.0e-4, c2=2.1e-7, pos=.175, soft=.055, bend=9, click=.38, knock=2.2, ms=3.2),
    seven=dict(B=4.1e-5, t0=4.1, c1=5.2e-4, c2=4.5e-8, pos=.16, soft=.050, bend=16, click=.85, knock=.5, ms=1.3),      # thumb pick on wound strings
    baixo=dict(B=6.0e-5, t0=2.6, c1=9.0e-4, c2=2.0e-6, pos=.15, soft=.080, bend=30, click=.80, knock=.5, ms=4.0),
)


def pluck(r, midi, dur, vel=.8, kind="nylon", mute=0.0, pos=None, release=.07, bright=1.0, harmonic=1, slide=0.0):
    """One plucked string, as the force it puts on its bridge (convolve the bus with `body`).

    mute 0 open .. 1 heel of the hand on the strings; harmonic 2, 3, 4 touches a node; slide in semitones into the note."""
    s = STRINGS[kind]
    f0 = float(hz(midi)) / harmonic
    N = ns(dur + release)
    t = tt(N)
    p = (s["pos"] if pos is None else pos) + r.normal(0, .016)
    n = np.arange(1, min(90, int(11000 / f0)) + 1)
    n = n[n % harmonic == 0]
    a = np.sin(np.pi * n * p) / n ** .92 * np.exp(-(n * s["soft"] * (1.5 - .75 * vel) / bright) ** 1.25)
    a = np.where(np.abs(a) < 1e-4, 0, a) * r.lognormal(0, .14, len(n))
    q = n * np.sqrt(1 + s["B"] * 2 ** ((midi - 52) / 12.0) * n * n)
    f = f0 * q
    rate = (1 / s["t0"] + s["c1"] * f + s["c2"] * f * f) * r.lognormal(0, .10, len(n))
    if mute:
        rate = rate + mute * (5.2 + .0085 * f + 1.2e-6 * f * f)
    cents = s["bend"] * vel ** 1.5 * np.exp(-t / .035) + r.normal(0, 1.2)
    if slide:
        cents = cents - 100 * slide * np.exp(-(t / .055) ** 2)
    ph = 2 * np.pi * f0 * np.cumsum(2 ** (cents / 1200)) / SR
    y = np.zeros(N)
    for k in range(len(n)):
        if a[k] == 0 or f[k] > 15000:
            continue
        d = 6.908 * rate[k]
        m = min(N, ns(9.2 / d))                                                      # below -80 dB nobody hears it
        z = np.cos(q[k] * ph[:m]) * np.exp(-d * t[:m])
        if n[k] <= 12 and mute < .3:                                                 # the string also swings sideways: slower, a hair off
            z = z * .72 + np.cos(q[k] * ph[:m] * (1 + .0004 * r.uniform(.5, 1.6)) + r.uniform(0, 6.28)) * np.exp(-d * r.uniform(.35, .6) * t[:m]) * .28
        y[:m] += a[k] * z
    c = ns(.012)
    y[:c] += bp(r.standard_normal(c), 1400, 7500, 1) * np.exp(-tt(c) / .0016) * s["click"] * vel * .55
    h = hertz(s["ms"] * r.uniform(.85, 1.15))
    add(y, np.concatenate([h, -.55 * h]) * len(h) / 40, 0, s["knock"] * vel)
    if mute:
        y = y + fit(hit(r, [92, 148, 231, 340], [.07, .06, .045, .03], [1, .9, .6, .35], ns(.12), contact=2.6), N) * .30 * mute
    g = np.ones(N)
    k = ns(dur)
    g[k:] = np.exp(-tt(N - k) / (release / 4))
    return fade(y * g * vel, .5, 12)


BODIES = dict(
    # dry: the string that reaches us anyway. (modes in Hz, T60 in s, gains) one can name, and a cloud of the ones nobody can: how many, from, to, gain, tilt, T60 at 500 Hz
    cavaco=dict(dry=.40, modes=([292, 455, 560, 705, 930], [.085, .07, .065, .055, .045], [.75, .45, 1.0, .7, .75]), cloud=(70, 420, 8000, 1.0, -.25, .050), strings=((62, 67, 71, 74), .06)),
    violao=dict(dry=.36, modes=([97, 198, 241, 372, 505], [.20, .15, .12, .09, .075], [.9, 1.0, .5, .6, .55]), cloud=(90, 260, 7000, .70, -.57, .095), strings=((40, 45, 50, 55, 59, 64), .22)),
    baixo=dict(dry=.80, modes=([58, 97, 143, 196, 262, 341], [.26, .22, .18, .14, .12, .10], [.6, 1.0, .8, .75, .65, .6]), cloud=(80, 180, 4500, .74, -.85, .110), strings=((28, 33, 38, 43), .15)),
    realejo=dict(dry=.48, modes=([118, 171, 246, 338, 471, 655], [.10, .09, .08, .065, .05, .04], [.35, .45, .55, .6, .5, .45]), cloud=(60, 300, 5000, 1.2, -.6, .024)),
    bandoneon=dict(dry=.52, modes=([232, 415, 610, 890, 1340], [.05, .045, .04, .032, .025], [.35, .55, .75, .8, .6]), cloud=(50, 350, 6000, .9, -.31, .037)),
)


@functools.lru_cache(maxsize=8)
def body(kind):
    """Wooden box around an instrument, as an impulse response (2, L): left and right hear the modes with other signs."""
    b = BODIES[kind]
    r = rng("body " + kind)
    n, lo, hi, gain, tilt, t5 = b["cloud"]
    fc = lo * (hi / lo) ** np.sort(r.random(n))
    f = np.concatenate([b["modes"][0], fc])
    t60 = np.concatenate([b["modes"][1], t5 * (fc / 500) ** -.55 * r.lognormal(0, .25, n)])
    a = np.concatenate([b["modes"][2], gain * r.rayleigh(.8, n) * (fc / 500) ** tilt * r.choice([-1, 1], n)])
    for m in b.get("strings", ((), 0))[0]:                                           # the open strings answer everything, very softly
        h = np.arange(1, 9)
        f, t60 = np.append(f, float(hz(m)) * h), np.append(t60, 1.5 / (1 + .25 * h))
        a = np.append(a, b["strings"][1] * h ** -.5 * r.choice([-1, 1], 8))
    L = ns(max(t60) * 1.2)
    t = tt(L)
    ir = np.zeros((2, L))
    for fk, tk, ak in zip(f, t60, a):
        z = np.exp(-6.908 * t / tk) * 2 / (tk / 6.908 * SR) * ak
        ph = r.uniform(-.5, .5)
        for c in range(2):
            ir[c] += z * np.sin(2 * np.pi * fk * t + ph + (c - .5) * r.uniform(.2, .9)) * r.uniform(.8, 1.2)
    ir[:, 0] += b["dry"]
    return ir


def tamborim(r, vel=1.0, tone=1.0, damp=0.0):
    """Six-inch frame drum hit with a stick, finger behind the skin."""
    N = ns(.16)
    f = np.array([512, 803, 1085, 1180, 1420, 1790, 2250]) * tone
    y = hit(r, f, np.array([.085, .06, .05, .045, .035, .03, .02]) * (1 - .6 * damp), [1, .8, .6, .5, .4, .3, .2], N, contact=.45, noise=.5,
            noise_ms=1.0, jit=.01)
    y += bp(r.standard_normal(N), 1500, 6500) * exp_env(N, .0045) * .22
    return fade(sat(y * vel, 1.8), 0, 20)


def surdo(r, vel=1.0, open_=1.0, f0=62.0):
    """Second-line surdo: felt on a big skin; the other hand lets it ring or not."""
    N = ns(.30 + .55 * open_)
    t = tt(N)
    y = np.zeros(N)
    for q, a, d in ((1, 1, .30), (1.59, .55, .16), (2.14, .35, .10), (2.65, .22, .07), (3.6, .14, .04)):
        y += a * np.sin(2 * np.pi * np.cumsum(f0 * q * (1 + .16 * np.exp(-t / .03))) / SR) * np.exp(-t / (d * (.35 + .75 * open_)))
    y += bp(r.standard_normal(N), 120, 900) * exp_env(N, .012) * .35
    return fade(sat(y * vel, 2.6, bias=.15), .5, 40)


def boxtap(r, vel=1.0, tone=1.0):
    """Thumb on the lid of the matchbox: hollow card, with the matches jumping inside."""
    N = ns(.09)
    y = hit(r, np.array([640, 980, 1420, 2100, 3050]) * tone, [.030, .026, .020, .014, .010], [.7, 1, .8, .5, .3], N, contact=.5, noise=.7, noise_ms=1.2, jit=.02)
    g = grains(r, N, 1500 * np.exp(-tt(N) / .018), heavy=.6)
    y += modal(g, [2300, 3600, 5200], [.008, .006, .005], [.4, .6, .4], N) * .35
    return fade(y * vel, 0, 12)


# ---------------------------------------------------------------- saw and glass
SAW = dict(rate=5.05, vib=35.0, am=.09, two=.18, three=.019, up=.045, jitter=.08, grit=.11, hiss=.007)


def saw(r, notes, vib=1.0, rosin=1.0, ring=2.2):
    """Bowed carpenter's saw. notes = [(second it arrives, midi, seconds of glide, loudness 0..1), ...], last one = the bow leaves.

    One sine that has to be bent into every pitch: it always slides, shakes with the leg, and rings on when the bow is gone."""
    s = SAW
    T = notes[-1][0] + ring
    N = ns(T)
    t = tt(N)
    m = np.full(N, float(notes[0][1]))
    for (a, mid, gl, _), prev in zip(notes[1:], notes[:-1]):
        u = np.clip((t - (a - gl)) / max(gl, 1e-3), 0, 1)
        m += (mid - prev[1]) * (u * u * (3 - 2 * u))
    pts = [(0, 0.0)]
    for k, (a, _, gl, v) in enumerate(notes):
        pts.append((max(a + (.16 if k else .10), pts[-1][0] + .01), v))
    env = np.interp(t, [p[0] for p in pts], [p[1] for p in pts])
    end = notes[-1][0]
    env = np.where(t < end, env, np.interp(end, [p[0] for p in pts], [p[1] for p in pts]) * np.exp(-(t - end) / (ring / 4.6)))
    env = ndimage.uniform_filter1d(ndimage.uniform_filter1d(env, ns(.09)), ns(.07))
    bow = np.where(t < end, env, 0)
    bow = np.maximum(ndimage.uniform_filter1d(bow, ns(.05)), 0)
    # the leg starts to shake once the pitch has been found
    calm = np.ones(N)
    for a, _, gl, _ in notes[:-1]:
        calm = np.minimum(calm, np.clip((np.abs(t - a - .10) - .02) / .45, .12, 1))
    leg = 2 * np.pi * np.cumsum(s["rate"] + wander(r, N, .8, .28)) / SR
    cents = vib * s["vib"] * calm * np.sin(leg) + wander(r, N, 2.6, 5.0) - 14 * np.exp(-t / .05)
    f = hz(m + cents / 100)
    ph = 2 * np.pi * np.cumsum(f) / SR
    am = 1 + s["am"] * calm * np.sin(leg + 1.9) + wander(r, N, 6.5, .07)
    y = np.zeros((2, N))
    jit = lp(r.standard_normal(N), 38, 2)
    jit = jit / jit.std()
    tone = np.sin(ph + s["jitter"] * jit * (.3 + bow)) * (1 + s["grit"] * jit * (.2 + bow))
    two = np.sin(2 * ph + .7) * s["two"] * env + np.sin(3 * ph + 1.9) * s["three"] * env ** 2
    up = np.sin(2.76 * ph + 3 * wander(r, N, 1.2, .6)) * s["up"]                       # the mode that will not stay trapped
    for c in range(2):
        y[c] = (tone + two + up * (1 if c else -1)) * env * am * (1 + (c - .5) * .16 * np.sin(leg * .5 + 1))
    # hair and rosin on a steel edge
    g = pulses(r, N, np.clip(f / 6, 40, 240), .25, .6) * 5 + r.standard_normal(N) * .6
    h = bp(g, 1900, 7600, 2)
    h = h / (h.std() + 1e-9) * bow ** 1.4 * np.clip(1 + wander(r, N, 14, .45), 0, 3) * s["hiss"] * rosin
    y += pan(h, .15)
    return fade(y, 30, 120)


GLASS = dict(am=.42, am2=.20, jitter=.028, grit=.06, two=.09, hum=.010, top=.025, skin=.008, drift=4.2)


def rub(r, midi, dur, vel=.7, attack=.7, release=1.5, turn=1.6, wet=1.0):
    """Wet finger going round the rim of a glass: pure, slow to speak, louder twice per turn."""
    s = GLASS
    f0 = float(hz(midi))
    N = ns(dur + release)
    t = tt(N)
    env = curve(N, [(0, 0), (attack * .45, .25), (attack, 1), (max(dur, attack + .01), .92), (dur + release * .35, .32), (dur + release, 0)])
    spin = 2 * np.pi * np.cumsum(turn * (1 + wander(r, N, .5, .06))) / SR + r.random() * 6.28
    out = np.zeros((2, N))
    for c in range(2):
        am = 1 + s["am"] * np.sin(2 * spin + c * .9) + s["am2"] * np.sin(4 * spin + 1 + c) + wander(r, N, 5, .05)
        jit = lp(r.standard_normal(N), 22, 2)
        jit /= jit.std()
        cents = wander(r, N, 1.6, s["drift"]) + (c - .5) * 2.2 - 7 * np.exp(-t / (attack * .4))
        ph = 2 * np.pi * np.cumsum(f0 * 2 ** (cents / 1200)) / SR + r.random() * 6
        y = np.sin(ph + s["jitter"] * jit) * (1 + s["grit"] * jit)
        y += np.sin(2 * ph + .4) * s["two"] * env + np.sin(2.32 * ph + 1) * s["hum"] + np.sin(4.25 * ph + 2) * s["top"]
        out[c] = y * am
    skin = bp(r.standard_normal(N), 2200, 7000) * np.clip(np.sin(2 * spin + .6), 0, 1) ** 2
    out += skin / (skin.std() + 1e-9) * s["skin"] * wet
    return fade(out * env * vel, 10, 80)


# ---------------------------------------------------------------- the street organ
PIPE = dict(tilt=.54, fc=4100, second=.64, cough=.11, air=.008, slow=.044, early=.25, wob=1.2, bite=.6)


def _rank(kind, f0):
    h = np.arange(1, 41)
    f = h * f0
    if kind == "bourdon":                                                            # stopped wood: hollow, odd
        a = np.array([1, .05, .30, .035, .12, .02, .055, .012, .025, .006, .012])
    elif kind == "flauta":
        a = np.array([1, .46, .17, .085, .04, .022, .012, .006])
    elif kind == "viola":                                                            # thin and stringy, the tune
        a = h ** -PIPE["tilt"] * np.array([.72, PIPE["second"], .95, .8] + [.7] * 36) / np.sqrt(1 + (f / PIPE["fc"]) ** 4)
    else:                                                                            # palheta: beating reed in a short conical boot
        form = sum(g * np.exp(-.5 * (np.log2(f / c) / w) ** 2) for c, w, g in ((560, .55, 1.0), (1150, .40, .75), (2300, .35, .30)))
        a = h ** -.35 * (.16 + form) / np.sqrt(1 + (f / 4200) ** 4)
    a = a[: max(1, int(np.searchsorted(f, 10500)))] if len(a) > np.searchsorted(f[: len(a)], 10500) else a
    return a / np.sqrt((a ** 2).sum())


def opipe(r, midi, dur, vel=.8, kind="flauta", cents=0.0, chiff=.5, release=.055):
    """One organ pipe behind its pallet: a cough of wind, the upper partials first, then the note."""
    f0 = float(hz(midi)) * 2 ** (cents / 1200)
    N = ns(dur + release)
    t = tt(N)
    slow = np.clip((330 / f0) ** .45, .6, 1.8)
    a = _rank(kind, f0)
    reed = kind == "palheta"
    ta = (.010 if reed else PIPE["slow"]) * slow
    hi = a.copy()
    hi[0] *= .25
    lo = a.copy()
    lo[1:] *= .35
    c = (22 if reed else -26) * np.exp(-t / (.016 if reed else .030 * slow)) + wander(r, N, 5, PIPE["wob"] if not reed else 2.6)
    ph = f0 * np.cumsum(2 ** (c / 1200)) / SR + r.random()
    e1, e2 = 1 - np.exp(-t / ta), 1 - np.exp(-t / (ta * PIPE["bite"]))
    y = read(table(lo), ph) * e1 ** 2 + read(table(hi), ph) * e2 * (PIPE["early"] + (1 - PIPE["early"]) * e1)
    g = np.ones(N)
    k = ns(dur)
    g[k:] = np.exp(-tt(N - k) / (release / 3.5))
    y = y * (1 + wander(r, N, 9, .022)) * .6
    air = bp(r.standard_normal(N), min(f0 * 1.6, 3000), min(f0 * 9, 9500), 1)
    air = air / air.std() * (PIPE["air"] + chiff * PIPE["cough"] * np.exp(-t / (.016 * slow)) * (1 - np.exp(-t / .002)))
    return fade((y + air) * g * vel, 1.5, 12)


def deadpipe(r, midi, dur, vel=.8):
    """A pipe whose mouth is broken: the pallet opens and only the wind comes out."""
    f0 = float(hz(midi))
    N = ns(dur + .10)
    t = tt(N)
    x = r.standard_normal(N)
    y = modal(x, f0 * np.array([1, 2, 3, 4.1]), [.045, .035, .03, .02], [.9, 1, .8, .5], N)
    y = y / y.std() * .10 + bp(x, 700, 6000, 1) * .035
    e = np.minimum(1 - np.exp(-t / .012), 1) * (.55 + .45 * np.exp(-t / .09)) * np.where(t < dur, 1, np.exp(-(t - dur) / .022))
    return fade(y * e * vel * np.clip(1 + wander(r, N, 18, .20), 0, 2), 1, 15)


def pallet(r, vel=1.0):
    """Valve and its little lever, felt on wood."""
    N = ns(.06)
    y = wood(r, N, size=.30, vel=.8, hard=.35, ring=.45) + steel(r, N, size=1.3, vel=.16, hard=.5, ring=.25)
    return fade(y * vel, 0, 10)


def crank(r, dur, vel=1.0):
    """One turn of an iron crank in a dry bush: it complains twice, on the way up and over the top."""
    N = ns(dur)
    t = tt(N)
    u = t / dur
    load = .30 + .70 * np.exp(-.5 * ((u - .30) / .11) ** 2) + .55 * np.exp(-.5 * ((u - .74) / .08) ** 2)
    p = pulses(r, N, 24 + 60 * load, .22, .5)
    y = modal(p * load, np.array([410, 655, 1120, 1730, 2480]) * r.uniform(.97, 1.03), [.05, .04, .03, .022, .015], [.8, 1, .8, .4, .2], N)
    rub_ = bp(r.standard_normal(N), 300, 2400) * load * .035
    return fade(y * .22 * vel + rub_ * vel, 25, 25)


def bellows(r, dur, vel=1.0):
    """Leather lung: air in through the flap, a soft knock when it closes."""
    N = ns(dur)
    t = tt(N)
    e = np.sin(np.pi * np.clip(t / (dur * .86), 0, 1)) ** 1.4
    y = sweep_bp(r.standard_normal(N), [0, dur * .5, dur], [420, 900, 380], 1.5)
    y = y / y.std() * e * .12
    k = hit(r, [76, 121, 188, 290], [.08, .07, .05, .035], [1, .8, .5, .3], ns(.12), contact=4.5, noise=.3, noise_ms=4)
    add(y, k, dur * .84, .45)
    return fade(y * vel, 20, 20)


# ---------------------------------------------------------------- bandoneon
REED = dict(dark=1.05, bright=.27, low=.13, high=.25, floor=.02, odd=.83, fc_dark=880, fc_bright=4100, octave=.70, scoop=22, sag=8.0, air=.020)


@functools.lru_cache(maxsize=256)
def reed_tables(midi, side):
    """Dark and bright wave tables of a free reed: a narrow, lopsided puff of air through a slot."""
    c = REED
    f0 = float(hz(midi))
    h = np.arange(1, max(3, min(60, int(9500 / f0))) + 1)
    f = h * f0
    puff = np.abs(np.sin(np.pi * h * c[side])) ** .7 + c["floor"]
    odd = np.where(h % 2, 1.0, c["odd"])
    b = h ** -c["bright"] * puff * odd / np.sqrt(1 + (f / c["fc_bright"]) ** 4)
    d = h ** -c["dark"] * puff * odd / np.sqrt(1 + (f / c["fc_dark"]) ** 4)
    return table(d / np.sqrt((d ** 2).sum())), table(b / np.sqrt((b ** 2).sum()))


def reed(r, midi, dur, vel=.8, attack=.022, release=.05, bright=.6, swell=0.0, octave=None, shake=0.0, click=1.0, cents=0.0):
    """One bandoneon button: two free reeds an octave apart, pushed by the same bellows.

    swell > 0 leans into the note, < 0 lets it die away; shake is the player's knee under a long note."""
    s = REED
    N = ns(dur + release)
    t = tt(N)
    k = ns(dur)
    env = 1 - np.exp(-t / (attack * np.clip((220 / float(hz(midi))) ** .35, .6, 1.7) / 2.2))
    u = np.clip(t / dur, 0, 1)
    env = env * np.interp(u, [0, .5, 1], [1 - .55 * max(swell, 0), 1 - .12 * abs(swell), 1 + .75 * min(swell, 0)])
    if shake:
        env = env * (1 + shake * np.clip((t - .45) / .7, 0, 1) * np.sin(2 * np.pi * np.cumsum(4.7 + wander(r, N, 1, .2)) / SR))
    env = env * np.clip(1 + wander(r, N, 7, .025), .5, 1.5)
    env[k:] *= np.exp(-tt(N - k) / (release / 4))
    push = np.clip(env * (.35 + .65 * vel), 0, 1.1)
    b = np.clip(bright * push ** 1.3 * 1.25, 0, 1)
    out = np.zeros((2, N))
    for j, (m, g) in enumerate(((midi, 1.0), (midi + 12, s["octave"] if octave is None else octave))):
        if g == 0:
            continue
        dk, br = reed_tables(m, "high" if j else "low")
        c = cents - s["sag"] * push - s["scoop"] * np.exp(-t / .018) + wander(r, N, 3.0, 1.3) + r.normal(0, 1.0) + (1.3 if j else 0)
        ph = float(hz(m)) * np.cumsum(2 ** (c / 1200)) / SR + r.random()
        z = (read(dk, ph) * (1 - b) + read(br, ph) * b) * g
        out += pan(z, (.22 if j else -.22))
    air = bp(r.standard_normal(N), 700, 5200, 1)
    out += pan(air / air.std() * push ** 1.5 * s["air"], 0)
    out = out * env * (.35 + .65 * vel) * .5
    if click:
        add(out, pan(plastic(r, ns(.04), 1.1, .16 * click, .5) + wood(r, ns(.04), .28, .10 * click, .5, .4), .1), 0)
        add(out, pan(wood(r, ns(.04), .34, .07 * click, .3, .4), .1), max(0, dur - .004))
    return fade(out, .5, 10)


def chicharra(r, dur=.16, vel=1.0, up=True):
    """Violin bowed behind the bridge at the frog: the sandpaper cricket of old tango bands."""
    N = ns(dur + .05)
    t = tt(N)
    rate = np.interp(t, [0, dur], [150, 330] if up else [330, 160])
    p = pulses(r, N, rate, .10, .35) * 4 + r.standard_normal(N) * .5
    y = modal(p, [980, 1660, 2380, 3150, 4400], [.012, .011, .009, .008, .006], [.6, 1, .9, .7, .35], N)
    e = curve(N, [(0, 0), (dur * .35, 1), (dur * .8, .8), (dur, 0), (dur + .05, 0)])
    return fade(y / (np.abs(y).max() + 1e-9) * e * vel, 1, 15)


# ---------------------------------------------------------------- the house
BOTTLE = dict(q=22, breath=.17, jet=.07, two=.035, three=.017, rise=18, slow=.085, flutter=.05)


def bottle(r, midi, dur, vel=.8, release=.14, air=1.0, flutter=0.0, attack=1.0):
    """Somebody blowing across the neck of a bottle: first only breath, then one round note that the breath keeps pushing about.
    `flutter` rolls the tongue, that many times a second."""
    s = BOTTLE
    f0 = float(hz(midi))
    N = ns(dur + release)
    t = tt(N)
    a = attack * s["slow"] * (260 / f0) ** .3 / (.45 + .6 * vel)
    push = (1 - np.exp(-t / a)) * np.interp(t, [0, dur * .35, dur, dur + release], [1, 1, .80, 0]) ** 1.2
    push = push * np.clip(1 + wander(r, N, 5.5, s["flutter"]) + wander(r, N, 1.1, .05), .3, 1.6)
    if flutter:
        push = push * (.52 + .48 * np.sin(2 * np.pi * np.cumsum(flutter * (1 + wander(r, N, 2, .05))) / SR))
    push = np.clip(push, 0, None)
    tone = push ** 1.5                                                               # below a certain push the bottle does not speak
    cents = s["rise"] * (push * vel - .78) + wander(r, N, 3.5, 3.0) + wander(r, N, .6, 3.0)
    ph = 2 * np.pi * np.cumsum(f0 * 2 ** (cents / 1200)) / SR + r.random() * 6
    y = np.sin(ph) + s["two"] * tone * np.sin(2 * ph + .6) + s["three"] * tone ** 2 * np.sin(3 * ph + 1.1)
    white_ = r.standard_normal(N)
    neck = modal(white_, [f0, f0 * 5.3], [2.2 * s["q"] / f0, .02], [1.0, .10], N)    # the breath, heard through the bottle
    jet = bp(white_, 550, 6500, 1) * (1 + 2.2 * np.exp(-t / .045))
    out = y * tone + air * push ** .7 * (s["breath"] * neck / neck.std() * .7 + s["jet"] * jet / jet.std())
    return fade(out * vel, 4, 20)


LEAD_PIPE = dict(thirds=.28, rest=.65, tilt=.23, odd=.33, f1=369, f2=973, open1=171, open2=709, w1=.38, w2=.145, second=.65, spit=.027, half=.264, shim=.10, jit=.54, wind=.021, drive=1.97)


def lead_pipe(r, midi, dur, vel=.8, vowel=((0, .3), (.5, .7), (1, .2)), growl=.25, attack=.45, release=.6, slide=0.0):
    """Two metres of lead pipe and very large lungs. A slow lip buzz behind a mouth that moves: that is what makes it somebody.
    When it growls every second puff is smaller, as in the throat of an animal. `slide`: semitones it comes from."""
    s = LEAD_PIPE
    f0 = float(hz(midi))
    N = ns(dur + release)
    t = tt(N)
    v = np.interp(t / dur, [p[0] for p in vowel], [p[1] for p in vowel])             # 0 closed "oo" .. 1 open "ah"
    v = np.clip(ndimage.uniform_filter1d(v + wander(r, N, 1.6, .06), ns(.16), mode="nearest"), 0, 1.2)
    e = curve(N, [(0, 0), (min(attack, dur * .5), 1), (dur, .85), (dur + release, 0)])
    f1, f2 = s["f1"] + s["open1"] * v, s["f2"] + s["open2"] * v
    cyc = int(f0 * (dur + release) * 1.3) + 4                                        # each puff has its own size and its own moment
    ph = np.cumsum(f0 * 2 ** ((wander(r, N, 2.6, 6) - 35 * np.exp(-t / .12) + slide * 100 / (1 + np.exp((t - .22) / .045))) / 1200)) / SR
    k = np.arange(cyc)
    size = np.interp(ph, k, 1 + s["shim"] * np.clip(r.standard_normal(cyc), -2, 2)) * (1 + np.clip(growl * s["half"] * 2, 0, .8) * np.cos(np.pi * ph) * (.35 + .65 * v))
    ph = ph + np.interp(ph, k, r.standard_normal(cyc)) * s["jit"] * .01
    y = np.zeros(N)
    for n in range(1, min(46, int(3600 / f0)) + 1):
        f = n * f0
        g = np.exp(-.5 * (np.log2(f / f1) / s["w1"]) ** 2) + s["second"] * np.exp(-.5 * (np.log2(f / f2) / s["w2"]) ** 2) + (.50 if n == 1 else .25 if n == 2 else .10 if n == 3 else .015)
        g *= 1.0 if n in (1, 2, 3, 4, 6, 8, 12, 16, 24, 32) else s["thirds"] if n % 5 == 0 else s["rest"]       # root and fifth: it takes no side between minor and major
        y += g * n ** -s["tilt"] * (1.0 if n % 2 else s["odd"]) * np.sin(2 * np.pi * n * ph + n * n * .21)
    puff = np.clip(np.sin(2 * np.pi * ph), 0, 1) ** 2
    spit = bp(r.standard_normal(N), 420, 2600, 1)                                    # the air that gets past the lips comes in puffs too
    wind = bp(r.standard_normal(N), 180, 1200, 1)
    y = y * .34 * size + spit / spit.std() * puff * s["spit"] * (.3 + .7 * v) * size + wind / wind.std() * s["wind"]
    y = np.tanh(y * s["drive"]) / s["drive"]
    return fade(y * e * vel, 5, 60)


def blue_gas(r, N, flick=1.0, body=1.0):
    """Gas burning blue: hollow, even, closer to a breath than to a fire. Periodic over N."""
    am = np.clip(1 + flick * (wander(r, N, 11, .22, periodic=True) + wander(r, N, 3.1, .22, periodic=True)), .1, 2.5)
    roar = filt_circ(colored(r, N, -3.0), lambda f: np.exp(-.5 * (np.log2(np.maximum(f, 1) / 460) / .62) ** 2))
    hiss = filt_circ(colored(r, N, -1.0), lambda f: np.exp(-.5 * (np.log2(np.maximum(f, 1) / 3000) / .85) ** 2))
    return (roar / roar.std() * body + hiss / hiss.std() * .75) * am * .2


def cup(r, midi, dur=3.2, vel=.8, hard=.35, ring=1.0):
    """A brass cup that holds a flame, touched with something soft: few partials, and every one of them two that beat."""
    f0 = float(hz(midi))
    N = ns(dur)
    q = np.array([1, 2.71, 5.15, 8.10, 11.6])
    a = np.array([1, .62, .34, .16, .08])
    split = r.uniform(.0014, .0040, 5)
    t60 = 3.4 * ring * (440 / f0) ** .35 / q ** .75
    y = [hit(r, np.concatenate([f0 * q * (1 - split / 2), f0 * q * (1 + split / 2)]) * (1 + (c - .5) * 5e-4), np.tile(t60, 2), np.tile(a, 2) * r.uniform(.7, 1.2, 10) * .5, N,
             contact=3.4 - 3.0 * hard, noise=.12, noise_ms=1.5) for c in range(2)]
    return fade(np.stack(y) * vel, 0, 250)


TREMOR = dict(lo=1500, hi=4900, ring=.080, dirt=1.5, wide=.08, rate=44)


def tremor(r, dur=.34, vel=1.0, n=5):
    """The cups shiver on their feet after a blow: each one chatters by itself until it stands still again."""
    s = TREMOR
    N = ns(dur + .25)
    y = np.zeros((2, N))
    for k in range(n):
        f = r.uniform(s["lo"], s["hi"])
        rate = s["rate"] * r.uniform(.8, 1.27)                                        # rattles a second
        t, v, g = r.uniform(.004, .030), 1.0, np.zeros(N)
        while t < dur and v > .04:
            i = ns(t)
            g[i] += v
            m = min(N - i, ns(.0016))
            g[i:i + m] += v * s["dirt"] * r.standard_normal(m) * np.exp(-tt(m) / .0005)
            t += r.uniform(.70, 1.30) / rate
            v *= r.uniform(.62, .88)
            rate *= 1.06
        q = np.array([1, 1.53, 2.09, 2.71, 3.4]) * (1 + s["wide"] * r.uniform(-.2, .2, 5))
        z = modal(g, f * q, s["ring"] * r.uniform(.6, 1.6, 5), [1, .7, .8, .55, .4], N)
        y += pan(z, r.uniform(-.8, .8)) * r.uniform(.5, 1)
    return fade(y / (np.abs(y).max() + 1e-9) * vel, 0, 30)


UNDER = dict(low=1.0, t0=.30, slope=.88, contact=3.0, tilt=.42, drop=.25, fall=.55, tau=.066, skin=.06, sk_tau=.008, knock=.09, drive=1.9, hollow=.62)


def under(r, vel=1.0, dur=.75, hard=.35, deep=1.0):
    """Something heavy hits the table from below, through oak and leather."""
    s = UNDER
    N = ns(dur)
    t = tt(N)
    f = 58 * s["low"] / deep * np.array([1, 1.48, 2.13, 2.71, 3.66, 4.9, 6.4, 8.8, 11.9, 15.7]) * r.uniform(.98, 1.02, 10)
    k = np.arange(10)
    y = hit(r, f, s["t0"] * (f[0] / f) ** s["slope"], 10 ** (-s["tilt"] * k / 5), N, contact=s["contact"] * (1.35 - hard), noise=s["knock"], noise_ms=4, jit=.012)
    y = y / np.abs(y).max()
    fall = np.sin(2 * np.pi * np.cumsum(46 / deep * (1 + s["fall"] * np.exp(-t / .028))) / SR) * np.exp(-t / s["tau"]) * (1 - np.exp(-t / .003))
    skin = bp(r.standard_normal(N), 260, 1900) * exp_env(N, s["sk_tau"], .002) * s["skin"] * (.6 + hard)
    board = hit(r, np.array([318, 437, 562, 731, 968]) * r.uniform(.985, 1.015, 5), [.070, .060, .046, .034, .024], [.9, 1, .8, .5, .25], N, contact=2.2, noise=.3)
    y = y * .8 + board / np.abs(board).max() * s["hollow"]                           # the part of it that a phone can play
    y = sat((y + fall * s["drop"] + skin) * (.5 + .7 * vel), s["drive"], bias=.10)
    return fade(y * vel, .5, 40)

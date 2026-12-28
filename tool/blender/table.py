"""Table top. Core play area is 10 x 22.22 units, rendered with margins (14 x 26).

    blender -b --factory-startup -P tool/blender/table.py -- [draft] [px=61] [only=table_a,L_lamp] [crop=x0,y0,x1,y1] [tag=_t | patch]

The wood and the leather are painted as numpy maps (colour, height, roughness) and lit by Cycles; brass, trays and wax
are real geometry. Units: origin at the roulette axis, player 1 at -y, player 2 at +y.
"""
import sys, os; sys.path.insert(0, os.path.dirname(__file__))
from lib import *
import morning
import random
W, H, R = 14, 26, 4.18
TRAY_Y, TRAY_H = 6.34, 3.72   # centre distance and height of the item trays
CELL_W, CELL_H = 2.34, 1.80
CAN_Y = 9.0                   # candle row
TX, TY = 7.3, 13.3            # half size of the painted wood
MAP_PX = int(arg('map', 110 if DRAFT else 210)); VERSION = source_version(__file__, morning.__file__, map=MAP_PX, px=arg('px'))
F = np.float32

# ================================================================ painted wood
def plank(ny, nx, P, seed, tone, hue, knots=()):
    """One board sawn out of a virtual log: annual rings are distances to a wandering heart line, so cathedrals,
    straight quarter grain and the flow around knots all come from the same field."""
    g = np.random.default_rng(seed); s = seed * 100
    u = (((np.arange(nx) + .5) - nx / 2) / P)[None].astype(F); v = ((np.arange(ny) + .5) / P)[:, None].astype(F)
    n1 = lambda feat, k: gnoise(ny, 1, P, feat, s + k, 2.6)
    a = g.uniform(-1.1, 1.1) + .16 * n1(9, 1); b = np.abs(g.uniform(.30, 1.3) + .24 * n1(7, 2)) + .04
    r = np.hypot(u - a, b) + .040 * gnoise(ny, nx, P, 1.6, s + 3, 2.2, ay=9) + .005 * gnoise(ny, nx, P, .20, s + 4, 1.7, ay=14)
    kmask = np.zeros((ny, nx), F); kcol = kmask.copy(); kh = kmask.copy()
    for ku, kv, kr in knots:
        du, dv = u - ku, v - kv; wob = .12 * kr * np.sin(3 * np.arctan2(dv, du) + ku * 9) + .05 * kr * np.sin(7 * np.arctan2(dv, du) + kv)
        r = r + 1.9 * kr * np.exp(-(du / (1.9 * kr)) ** 2 - (dv / (5.5 * kr)) ** 2)
        d = np.hypot(du, dv / 1.25) + wob; m = sm(kr * 1.05, kr * .86, d); kmask = np.maximum(kmask, m)
        t = np.modf(d / kr * 5.2)[0]; crack = sm(.10, .0, np.abs(np.sin(2.5 * np.arctan2(dv, du) + 1.3 * ku)) * d / kr) * sm(.95, .5, d / kr)
        kcol = np.where(m > 0, .30 + .16 * t - .30 * sm(.70, .98, d / kr) - .35 * crack, kcol); kh = np.where(m > 0, -.008 * crack - .006 * sm(.75, 1., d / kr), kh)
    f = g.uniform(11, 16); q = r * f; lut = g.standard_normal(4096).astype(F); lut = np.convolve(np.r_[lut, lut[:7]], np.ones(7) / 7, 'valid')[:4096] * 2.4
    ip = lambda x: np.interp(x, np.arange(4096), lut).astype(F)
    q = q + 1.1 * ip(200 + q * .35); n = np.floor(q); t = q - n
    amp = g.random(4096).astype(F)[(n.astype(np.int32) % 4096)] ** 1.7
    late = np.clip(t, 0, 1) ** 2.4 * sm(1., .90, t) * (.22 + .95 * amp)
    broad = gnoise(ny, nx, P, 1.1, s + 5, 1.7, ay=16); fibre = gnoise(ny, nx, P, .07, s + 6, 1.15, ay=42)
    pore = gblur(np.random.default_rng(s + 7).standard_normal((ny, nx), F), .085 * P, .0050 * P); pore /= pore.std()
    pore = sm(1.45, 2.4, pore) * (1 - .65 * np.clip(late * 1.6, 0, 1))
    k = .56 + .105 * broad - .56 * late + .052 * fibre + .10 * ip(900 + q * .08)
    k = k * (1 - kmask) + kcol * kmask
    stops = ([0, .28, .52, .78, 1.], np.array([(.012, .0050, .0028), (.036, .0140, .0062), (.090, .0370, .0148), (.165, .0740, .0300), (.250, .1240, .0540)], F) * np.array(hue, F))
    c = np.stack([np.interp(k, stops[0], stops[1][:, i]) for i in range(3)], -1).astype(F) * tone
    c *= (1 - .52 * pore)[..., None]
    h = .0005 * fibre - .0020 * pore + .0022 * late + kh + .0020 * broad
    return c, h.astype(F), (.50 + .10 * pore - .06 * late).astype(F)

class Board:
    """The whole table top as three images plus local-window painting tools."""
    def __init__(s):
        s.P = P = MAP_PX; s.nx, s.ny = int(2 * TX * P), int(2 * TY * P); s.g = np.random.default_rng(11)
        s.x = ((np.arange(s.nx) + .5) / P - TX).astype(F); s.y = ((np.arange(s.ny) + .5) / P - TY).astype(F)
        s.c = np.zeros((s.ny, s.nx, 3), F); s.h = np.zeros((s.ny, s.nx), F); s.r = np.full((s.ny, s.nx), .5, F); s.bare = np.zeros((s.ny, s.nx), F)
    def win(s, cx, cy, rx, ry=None):
        ry = ry or rx; P = s.P
        i0, i1 = max(0, int((cx - rx + TX) * P)), min(s.nx, int((cx + rx + TX) * P) + 1); j0, j1 = max(0, int((cy - ry + TY) * P)), min(s.ny, int((cy + ry + TY) * P) + 1)
        sl = (slice(j0, j1), slice(i0, i1)); X, Y = np.meshgrid(s.x[sl[1]] - cx, s.y[sl[0]] - cy); return sl, X, Y
    def raw(s, sl, X, seed=0):
        """Freshly exposed wood: pale fibres along the grain."""
        n = gnoise(*X.shape, s.P, .05, 7000 + seed, 1.2, ay=26); return np.array([.33, .185, .085], F) * (1 + .33 * n)[..., None]

    def boards(s):
        g = np.random.default_rng(23); w = g.uniform(1.30, 1.86, 9); w *= 2 * TX / w.sum(); e = np.r_[0, np.cumsum(w)] - TX
        tones = [.92, 1.12, .74, 1.02, .86, 1.16, .80, 1.05, .88]; hues = [(1, 1, 1), (1.04, .98, .92), (.95, .97, 1.02), (1.05, .95, .86), (1, 1, 1), (.98, 1.02, 1.02), (1.06, .94, .86), (1, 1, 1), (.96, 1, 1)]
        kn = {1: [(.30, 4.2, .15), (-.25, 21.6, .10)], 3: [(-.28, 9.05, .11)], 5: [(.22, 17.35, .13), (.35, 25., .16)], 7: [(-.20, 8.9, .17), (.32, 22.4, .09)], 0: [(.1, 14., .14)], 8: [(-.1, 11.8, .16)]}
        s.edges = e
        for i in range(9):
            i0, i1 = int(round((e[i] + TX) * s.P)), int(round((e[i + 1] + TX) * s.P)); nx = i1 - i0
            c, h, r = plank(s.ny, nx, s.P, 40 + i, tones[i], hues[i], kn.get(i, ()))
            d = (np.minimum(np.arange(nx) + .5, nx - np.arange(nx) - .5) / s.P)[None].astype(F)
            j = .008 * gnoise(s.ny, 1, s.P, .9, 600 + i, 1.7) + .005 * gnoise(s.ny, nx, s.P, .16, 620 + i, 1.5, ay=5); chip = np.clip(gnoise(s.ny, nx, s.P, 1.0, 640 + i, 1.8, ay=2) - 1.45, 0, 1) * .055
            d = d - np.clip(j + chip, -.005, .07)
            h = h - .055 * sm(.055, -.004, d) ** 1.6 - .012 * sm(.16, .02, d)
            s.bare[:, i0:i1] = np.exp(-((d - .045) / .030) ** 2) * .80     # rubbed arrises
            gap = sm(.020, .008, d); mixc(c, (.0045, .0032, .0026), gap * .96); c *= (1 - .50 * np.exp(-np.maximum(d, 0) / .030) * (1 - gap))[..., None]; r = r + .3 * gap; h -= .05 * gap
            s.c[:, i0:i1] = c; s.h[:, i0:i1] = h + g.uniform(-.004, .004); s.r[:, i0:i1] = r

    def finish(s):
        """Old shellac worn through where arms, glasses and guns rub; decades of smoke and grease elsewhere."""
        P2 = s.P // 2; ny, nx = s.ny // 2 + 1, s.nx // 2 + 1
        up = lambda a: np.repeat(np.repeat(a, 2, 0), 2, 1)[:s.ny, :s.nx]
        X, Y = np.meshgrid(((np.arange(nx) + .5) / P2 - TX).astype(F), ((np.arange(ny) + .5) / P2 - TY).astype(F)); ax, ay = np.abs(X), np.abs(Y)
        n = gnoise(ny, nx, P2, 2.4, 801, 1.55, ay=1.7); fine = gnoise(ny, nx, P2, .16, 802, 1.1, ay=3.5)
        rr = np.hypot(X, Y)
        z = .9 * np.exp(-((rr - 4.75) / .42) ** 2) * sm(2.6, 4.4, ax) + .75 * np.exp(-((ay - 8.6) / .75) ** 2) * sm(3.6, 4.7, ax) + .55 * np.exp(-((ax - 5.3) / .45) ** 2) * sm(3.2, 1.0, ay)
        w = n * .55 + fine * .16 + z * 1.25 - 1.28 - .55 * np.exp(-((ay - 10.7) / .55) ** 2)
        bare = up(sm(-.10, .16, w)); bare = np.maximum(bare, s.bare * sm(-.5, .5, up(fine) * .5 + up(n) * .5 + .1)); lum = s.c @ np.array([.3, .59, .11], F)
        s.c = s.c * (np.array([.80, .70, .58], F) * (1 - bare)[..., None] + bare[..., None] * np.array([.78, .80, .84], F)) + (bare * lum)[..., None] * np.array([.72, .66, .58], F)
        s.r = (s.r + .10) * bare + (1 - bare) * (.37 + .05 * up(np.abs(fine)) + .25 * (s.r - .5)); s.h += -.0035 * bare
        smoke = gnoise(ny, nx, P2, 5.5, 803, 1.9); grime = gnoise(ny, nx, P2, 1.0, 804, 1.4)
        k = 1 - .30 * sm(-.2, 1.7, smoke) - .20 * sm(.3, 1.8, grime)
        k *= 1 - .55 * np.exp(-np.maximum(rr - 4.40, 0) / .10) * (rr > 4.35)                                              # dirt packed against the brass
        bx = np.hypot(np.maximum(ax - 4.72, 0), np.maximum(np.abs(ay - TRAY_Y) - 1.90, 0)); k *= 1 - .55 * np.exp(-bx / .09)
        rl = np.hypot(np.maximum(ax - 3.80, 0), np.maximum(np.abs(ay - CAN_Y) - .40, 0)); k *= 1 - .50 * np.exp(-rl / .10)
        edge = ((ax / 7.) ** 5 + (ay / 13.) ** 5) ** .2; k *= 1 - .62 * sm(.70, 1.04, edge)
        s.c *= up(k)[..., None]; s.r += .10 * up(sm(.3, 1.8, grime))

    # ---- marks
    def glass_ring(s, cx, cy, r, k=.7, seed=0, white=0.):
        sl, X, Y = s.win(cx, cy, r + .14); th = np.arctan2(Y, X); d = np.hypot(X, Y * 1.01) + .012 * np.sin(2 * th + seed) + .004 * gnoise(*X.shape, s.P, .15, 300 + seed, 1.2)
        arc = np.clip(.62 + .55 * np.sin(th * 1. + seed * 1.7) + .25 * np.sin(3 * th + seed), 0, 1); m = np.exp(-((d - r) / .020) ** 2) + .55 * np.exp(-((d - r + .048) / .010) ** 2) + .16 * sm(r + .01, r - .02, d) * sm(r - .5, r, d)
        m = np.clip(m * arc * (.8 + .25 * gnoise(*X.shape, s.P, .06, 320 + seed, 1.)), 0, 1); c = s.c[sl]
        if white: mixc(c, c * 1.0 + np.array([.060, .050, .040], F), m * white); s.r[sl] += .25 * m
        else: c *= (1 - k * m)[..., None]; s.r[sl] += .12 * m
    def burn(s, cx, cy, ang, ln=.42, wd=.055, seed=0):
        sl, X, Y = s.win(cx, cy, ln + .3); ca, sa = math.cos(ang), math.sin(ang); a, b = X * ca + Y * sa, -X * sa + Y * ca
        n = gnoise(*X.shape, s.P, .18, 340 + seed, 1.3); d = np.hypot(np.maximum(np.abs(a) - ln / 2, 0), b * (1 + .35 * a / ln)) - wd + .010 * n; c = s.c[sl]
        c *= (1 - .75 * sm(.17, -.01, d) ** 1.5)[..., None] ** np.array([.75, 1., 1.15], F); mixc(c, (.0050, .0042, .0038), sm(.012, -.02, d)); mixc(c, (.060, .055, .050), sm(-.028, -.055, d) * sm(.2, 1.2, n) * .5)
        s.h[sl] -= .020 * sm(.02, -.05, d) + .003 * n * sm(0, -.03, d); s.r[sl] += .4 * sm(.01, -.02, d)
    def gouge(s, p, q, wd=.030, dep=.030, seed=0, fresh=.55, taper=.18):
        """A knife cut from p to q: ragged V groove, dark bottom, pale raised lips."""
        p, q = np.array(p, float), np.array(q, float); m = (p + q) / 2; L = float(np.hypot(*(q - p))); sl, X, Y = s.win(m[0], m[1], abs(q - p)[0] / 2 + wd * 3, abs(q - p)[1] / 2 + wd * 3)
        ux, uy = (q - p) / L; a, b = X * ux + Y * uy, -X * uy + Y * ux; g = np.random.default_rng(9000 + seed); t = np.clip(a / L + .5, 0, 1)
        ks = np.linspace(0, 1, 9); b = b - np.interp(t, ks, g.normal(0, wd * .28, 9)) - np.interp(t, np.linspace(0, 1, 40), g.normal(0, wd * .07, 40))
        w = wd * np.interp(t, ks, g.uniform(.75, 1.15, 9)) * sm(0, taper, t + .03) * sm(1, 1 - taper * 1.6, t - .02); over = np.maximum(np.abs(a) - L / 2, 0)
        d = np.hypot(b, over); x = d / np.maximum(w, 1e-4); ins = sm(1.08, .86, x) * (w > wd * .08); c = s.c[sl]
        lip = np.exp(-((x - 1.30) / .26) ** 2) * sm(.1, .5, w / wd)
        mixc(c, s.raw(sl, X, seed) * fresh * .62, ins * .92); mixc(c, (.0065, .0040, .0030), sm(.80, .25, x) * ins * .95); mixc(c, c * 2.1 + np.array([.030, .016, .007], F), lip * .50)
        s.h[sl] += -dep * np.clip(1 - x, 0, 1) * ins + .22 * dep * lip; s.r[sl] = np.maximum(s.r[sl], .72 * ins)
    def tally(s, cx, cy, counts, ang=0., hgt=.36, seed=0, step=.105):
        """Groups of five scratched marks: `counts` strokes per group (5 = four strokes and a slash)."""
        g = np.random.default_rng(seed + 77); ca, sa = math.cos(ang), math.sin(ang); at = lambda x, y: (cx + x * ca - y * sa, cy + x * sa + y * ca); x = 0; k = seed * 50
        for n in counts:
            for i in range(min(n, 4)):
                j = g.normal(0, .016, 4); s.gouge(at(x + j[0], hgt / 2 + j[1]), at(x + j[2] + .02, -hgt / 2 + j[3] * 1.6), g.uniform(.017, .024), g.uniform(.022, .032), k, g.uniform(.5, .8)); k += 1; x += step + g.normal(0, .008)
            if n == 5: s.gouge(at(x - step * 4.55, -hgt * .30 + g.normal(0, .02)), at(x - step * .35, hgt * .34 + g.normal(0, .02)), .022, .032, k, .7); k += 1
            x += step * 1.25
    def scratch(s, p, q, wd=.008, k=.5, bend=.1, seed=0):
        p, q = np.array(p, float), np.array(q, float); m = (p + q) / 2; L = float(np.hypot(*(q - p))); ux, uy = (q - p) / L
        sl, X, Y = s.win(m[0], m[1], abs(q - p)[0] / 2 + abs(bend) + .05, abs(q - p)[1] / 2 + abs(bend) + .05); a, b = X * ux + Y * uy, -X * uy + Y * ux; t = np.clip(a / L * 2, -1, 1)
        x = np.abs(b - bend * (1 - t * t)) / (wd * (1.05 - .8 * np.abs(t))); n = gnoise(*X.shape, s.P, .10, 9100 + seed, 1.); f = sm(1.1, .5, x) * sm(-1.1, .3, n) * (np.abs(t) < 1)
        c = s.c[sl]; mixc(c, c * 1.9 + .012, f * k); s.h[sl] -= .005 * f; s.r[sl] += .15 * f
    def dent(s, cx, cy, r, dep=.03, seed=0):
        sl, X, Y = s.win(cx, cy, r * 2.6); d = np.hypot(X, Y * .9) * (1 + .10 * np.sin(3 * np.arctan2(Y, X) + seed)); s.h[sl] -= dep * np.exp(-(d / r) ** 4); c = s.c[sl]; c *= (1 - .45 * np.exp(-(d / r / .8) ** 2))[..., None]
        mixc(c, c * 1.7 + .01, np.exp(-((d - r * 1.05) / (r * .16)) ** 2) * .45)
    def hole(s, cx, cy, r=.052, spl=.30, seed=0, lead=False):
        """One buckshot pellet: the fibres tear along the grain, so the scar is a ragged spindle around a round hole."""
        g = np.random.default_rng(500 + seed); up, dn = spl * g.uniform(.5, 1.3), spl * g.uniform(.5, 1.3); sl, X, Y = s.win(cx, cy, r * 4, max(up, dn) + r * 2); c = s.c[sl]
        teeth = gnoise(1, X.shape[1], s.P, .035, 510 + seed, .8)[0]; ext = np.where(Y > 0, up, dn) * np.clip(.62 + .42 * teeth, .08, 1.5)[None]
        wx = r * 1.9 * np.clip(1 - np.abs(Y) / np.maximum(ext, .02), 0, 1) ** .75; tear = sm(1.0, .72, np.abs(X + .012 * np.sin(Y * 30 + seed)) / np.maximum(wx, 1e-3)) * (np.abs(Y) < ext)
        mixc(c, s.raw(sl, X, 40 + seed) * g.uniform(.42, .66), tear * .92); c *= (1 - .55 * tear * sm(.55, .95, np.abs(X) / np.maximum(wx, 1e-3)))[..., None]
        s.h[sl] += tear * (-.020 * np.clip(1 - np.abs(Y) / np.maximum(ext, .02), 0, 1) + .008 * gnoise(*X.shape, s.P, .05, 530 + seed, 1.1, ay=14)); s.r[sl] = np.maximum(s.r[sl], .8 * tear)
        d = np.hypot(X, Y) + r * .045 * np.sin(3 * np.arctan2(Y, X) + seed) + r * .06 * gnoise(*X.shape, s.P, .05, 540 + seed, 1.2); c *= (1 - .5 * np.exp(-np.maximum(d - r, 0) / (r * .6)))[..., None]; m = sm(r * 1.05, r * .82, d)
        if lead:
            n = np.sqrt(np.clip(1 - (d / r) ** 2, 0, 1)); mixc(c, (.115, .118, .125), m); c *= (1 - .75 * np.exp(-((d - r) / (r * .22)) ** 2))[..., None]; s.h[sl] = s.h[sl] * (1 - m) + m * (-.035 + .045 * n); s.r[sl] = s.r[sl] * (1 - m) + .42 * m
        else: mixc(c, (.0028, .0022, .0020), m); s.h[sl] -= .10 * m; s.r[sl] = np.maximum(s.r[sl], .9 * m)
    def nail(s, cx, cy, r=.062, seed=0):
        sl, X, Y = s.win(cx, cy, .22, .75); n = gnoise(*X.shape, s.P, .12, 560 + seed, 1.3, ay=6); c = s.c[sl]; c *= (1 - .60 * np.exp(-(X / .055) ** 2 - np.abs(Y) / .26) * np.clip(1 + .4 * n, 0, 1.4))[..., None]
        d = np.hypot(X, Y) + .003 * n; m = sm(r, r * .88, d); mixc(c, np.array([.036, .024, .018], F) * (1 + .4 * n)[..., None], m); s.h[sl] += -.012 * np.exp(-((d - r) / .012) ** 2) + .012 * m * np.sqrt(np.clip(1 - (d / r / 1.1) ** 2, 0, 1)); s.r[sl] = s.r[sl] * (1 - m) + .55 * m
    def crack(s, x, y0, y1, wd=.018, seed=0):
        """A drying check that follows the grain and thins out towards y1."""
        ym, hy = (y0 + y1) / 2, abs(y1 - y0) / 2; sl, X, Y = s.win(x, ym, .22, hy); t = np.clip((Y + ym - y0) / (y1 - y0), 0, 1); wob = (.030 * gnoise(X.shape[0], 1, s.P, 1.5, 580 + seed, 1.6) + .004 * gnoise(X.shape[0], 1, s.P, .06, 590 + seed, 1.))
        w = wd * (1 - t) ** .7 * np.clip(1 + .4 * gnoise(X.shape[0], 1, s.P, .3, 595 + seed, 1.2), .2, 2); d = np.abs(X - wob) / np.maximum(w, 1e-4); m = sm(1.15, .75, d) * (w > .0025); c = s.c[sl]
        mixc(c, (.0045, .0030, .0024), m * .95); mixc(c, c * 1.7, np.exp(-((d - 1.5) / .4) ** 2) * .3); s.h[sl] -= .045 * m; s.r[sl] = np.maximum(s.r[sl], .85 * m)
    def spill(s, cx, cy, r, k=.35, seed=0):
        sl, X, Y = s.win(cx, cy, r * 1.7); d = np.hypot(X, Y * .8) + r * .22 * gnoise(*X.shape, s.P, r * 1.6, 700 + seed, 2.0); m = sm(r + .01, r - .02, d); rim = np.exp(-((d - r + .02) / .022) ** 2); c = s.c[sl]; c *= (1 - k * m - k * .9 * rim)[..., None]; s.r[sl] += .08 * m - .05 * rim

def wood_maps():
    b = Board(); b.boards(); g = np.random.default_rng(5)
    for i, (x, y0, y1, w) in enumerate(((-4.86, -11.9, -9.35, .020), (4.55, 12.6, 9.6, .022), (-6.3, 13.2, 8.2, .026), (6.35, -13.2, -7.5, .026), (4.66, -2.4, -1.5, .010), (-4.72, -2.6, -1.7, .011), (5.9, 3., 6.4, .016), (.62, -13.2, -11.5, .02), (-1.5, 13.2, 11.6, .02))): b.crack(x, y0, y1, w, i)
    b.finish()
    b.spill(5.3, -9.9, .75, .30, 1); b.spill(-5.6, 3.4, .95, .28, 2); b.spill(-4.55, 9.3, .40, .22, 3)
    # The corners at (4.08, -3.55) and (-4.08, 3.55) stay calm: the app puts a round peephole (r .84) there. The two others
    # hold the tallies (spent hulls pile up on them during a match); the loud marks live on the side strips.
    b.glass_ring(4.98, -.98, .40, .72, 1); b.glass_ring(5.10, -.80, .40, .45, 5); b.glass_ring(5.75, 1.2, .46, .62, 2); b.glass_ring(-5.9, -6.9, .46, .6, 3); b.glass_ring(6.0, 8.6, .44, 0, 4, white=.75); b.glass_ring(5.02, 2.05, .38, 0, 6, white=.50)
    b.burn(4.74, .52, 1.35, .34, .050, 1); b.burn(4.78, -9.55, 1.9, .36, .048, 2); b.burn(-4.86, -1.35, 1.75, .32, .045, 3); b.burn(6.1, -2.7, .1, .42, .055, 4); b.burn(-6.15, 6.0, .4, .40, .055, 5); b.burn(-4.70, -8.62, .7, .32, .046, 6)
    b.tally(-4.78, -3.55, (5, 5, 3), 0, .44, 1, .098); b.tally(4.78, 3.55, (5, 4), math.pi, .44, 2, .098); b.tally(5.60, -5.6, (5, 5, 5, 2), math.pi / 2, .40, 3, .10)
    # one blast of buckshot, between the ring, the far peephole and the edge of a 9:20 screen
    g.normal(0, 1, 24)                                                                                                # (draws of an earlier layout: keeps every scratch below where it was)
    for i, p in enumerate(((-4.22, 1.95), (-4.59, 1.38), (-4.62, 2.37), (-4.73, 1.79), (-4.37, 2.38), (-4.48, 1.12), (-4.60, 2.00), (-4.50, 1.74), (-4.49, 2.22), (-4.75, 1.94), (-4.22, 2.20))): b.hole(p[0], p[1], .046 + .008 * g.random(), .30, i, lead=i in (2, 6))
    for i, (x, y) in enumerate(((-5.6, -2.2), (-6.2, -1.7), (6.3, 5.2), (-4.62, -4.12))): b.hole(x, y, .05, .34, 30 + i, lead=i == 1)
    for i in range(14): b.dent(*[(4.9, -1.2), (-4.75, .55), (4.72, .9), (-4.9, -2.6), (-4.66, -2.05), (4.70, 2.75), (-5.6, 10.2), (5.4, 10.6), (-4.86, 8.4), (4.85, 8.9), (4.86, -2.3), (5.9, -8.), (-6.3, -10.), (6.5, .3)][i], g.uniform(.05, .10), g.uniform(.015, .035), i)
    for i in range(70):
        x, y = g.uniform(-6.8, 6.8), g.uniform(-12.8, 12.8); a = g.normal(math.pi / 2, .9); L = g.uniform(.25, 1.7)
        if 10.2 < abs(y) < 11.2 and abs(x) < 4.6: continue
        b.scratch((x, y), (x + L * math.cos(a), y + L * math.sin(a)), g.uniform(.004, .010), g.uniform(.25, .7), g.normal(0, .06), i)
    for i in range(9):                                                                                                # nails into the hidden battens
        xc = (b.edges[i] + b.edges[i + 1]) / 2
        for j, y in enumerate((-11.62, 11.62)):
            for o in (-.42, .42): b.nail(xc + o + g.normal(0, .03), y + g.normal(0, .03), .055, i * 7 + j * 3 + (o > 0))
    return b.c, b.h, b.r

# ================================================================ painted leather
LR = 4.0
def leather_maps():
    P = int(MAP_PX * 1.45); n = int(2 * LR * P); ax = ((np.arange(n) + .5) / P - LR).astype(F); X, Y = np.meshgrid(ax, ax); r = np.hypot(X, Y); th = np.arctan2(Y, X)
    N = lambda feat, seed, beta=1.6, **k: gnoise(n, n, P, feat, 1200 + seed, beta, **k)
    wx, wy = .05 * N(.5, 1), .05 * N(.5, 2); f1, f2, idd = cells(X + wx + 9, Y + wy + 9, .052, 1); g1, g2, _ = cells(X - wy + 9, Y + wx + 9, .019, 2)
    big, mid, fine = N(2.6, 3, 1.7), N(.7, 4, 1.5), N(.08, 5, 1.1)
    crease = sm(.24, .02, f2 - f1) * np.clip(.65 + .35 * mid, .1, 1.3); h = .0075 * (1 - crease) * (1 - .35 * f1) + .0014 * sm(.05, .3, g2 - g1)
    fold = np.exp(-(N(1.5, 6, 1.9, ay=1.6) / .045) ** 2) * sm(.2, 1.3, N(2.2, 7, 1.8)); h -= .009 * fold      # long wrinkles
    # wear: rubbed around the rim and on the circle the stock and the barrel sweep
    # (the gun lives here), kept dark and greasy at the axis
    wear = sm(.0, 1.5, .55 * big + .35 * mid + 1.25 * np.exp(-((r - 3.86) / .10) ** 2) + .55 * np.exp(-((r - 2.6) / .55) ** 2) - .35 + .22 * fine)
    c = np.empty((n, n, 3), F); c[:] = (.090, .0108, .0088); c *= (1 + .22 * (idd - .5) + .06 * fine)[..., None]
    mixc(c, (.040, .0050, .0050), .80 * sm(-.1, 1.6, big * .8 - mid * .3 + .9 * np.exp(-(r / 1.1) ** 2))); mixc(c, (.170, .036, .024), wear * .46 * (1 - crease)); mixc(c, (.017, .0028, .0028), crease * .78); mixc(c, (.018, .003, .003), fold * .7)
    rough = .47 + .10 * (1 - wear) + .05 * mid + .06 * crease
    # circular scuffs, painted in polar space and unrolled
    nt, nr = 4096, int(LR * P); q = gblur(np.random.default_rng(9).standard_normal((nr, nt), F), .006 * P, 90); q /= q.std(); ri, ti = np.minimum((r * P).astype(np.int32), nr - 1), ((th / (2 * np.pi) + .5) * nt).astype(np.int32) % nt
    q = q[ri, ti]; sc = sm(2.1, 3.1, q) * sm(.5, 1.3, r) * sm(3.7, 3.3, r); mixc(c, (.26, .070, .045), sc * .45); h -= .0022 * sc; rough += .12 * sc
    # blind and gold tooling
    gold = np.zeros((n, n), F); blind = gold.copy()
    def line(d, w=.012, k=1.):
        nonlocal gold, h; m = np.exp(-(d / w) ** 2); gold = np.maximum(gold, m * k); h = h - .012 * m
    for rr, w, k in ((3.665, .011, 1), (3.60, .007, .9), (3.165, .007, .9), (3.10, .013, 1), (.93, .010, 1), (.87, .006, .8)): line(r - rr, w, k)
    star = np.full((n, n), 9., F); side = np.zeros((n, n), F)
    for k in range(16):                                                                                               # compass rose; the long points look at the players
        a = math.pi / 2 + k * math.pi / 8; L, wd = (3.00, .30) if k % 8 == 0 else (2.45, .27) if k % 4 == 0 else (1.95, .22) if k % 2 == 0 else (1.42, .085)
        if k % 2: s_ = 1.02
        else: s_ = .0
        ca, sa = math.cos(a), math.sin(a); u, v = X * ca + Y * sa, np.abs(-X * sa + Y * ca); t0 = wd * 1.25
        nl = math.hypot(L - t0, wd); d = np.where(u > t0, (v * (L - t0) + (u - L) * wd) / nl, v - u * .8); d = np.where(u < s_, 9, d); d = np.where((u < 0) | (u > L + .1), 9, d)
        lower = star < .004; use = (d < star) & ~lower; side = np.where(use, np.sign(-X * sa + Y * ca), side); star = np.where(use, d, star)
    inside = sm(.004, -.012, star) * sm(.93, .97, r); blind = np.maximum(blind, inside); half = (side > 0) * inside
    h -= .010 * inside * sm(0, -.05, star); mixc(c, (.026, .0040, .0040), inside * .55); mixc(c, (.012, .0025, .0025), half * .62); line(np.where(r > .95, star, 9), .009, .95)
    k = 48; s_ = th * k / (2 * np.pi) + .5; fr = s_ - np.floor(s_) - .5; odd = np.floor(s_).astype(np.int32) % 2 == 0; du, dv = fr * 2 * np.pi * 3.38 / k, 3.383 - r    # stamped border: shells and pellets
    bx = lambda x, y, hx, hy, q: np.hypot(np.maximum(np.abs(x) - hx + q, 0), np.maximum(np.abs(y) - hy + q, 0)) + np.minimum(np.maximum(np.abs(x) - hx + q, np.abs(y) - hy + q), 0) - q
    shell = np.minimum(bx(du, dv + .012, .066, .128, .016), bx(du, dv - .128, .082, .017, .006)); sd = np.where(odd, shell, np.hypot(du, dv) - .052); band = np.abs(dv) < .2
    m = sm(.006, -.010, sd) * band; h -= .013 * m; mixc(c, (.020, .0036, .0036), m * .74); line(np.where(band, sd, 9), .0085, .95)
    line(np.where(band & odd & (np.abs(du) < .062), dv - .050, 9), .0065, .85); line(np.where(band & ~odd, np.hypot(du, dv) - .018, 9), .007, .8)
    k2 = 96; s2 = th * k2 / (2 * np.pi); e2 = (s2 - np.floor(s2) - .5) * 2 * np.pi * 3.04 / k2; line(np.where(r < 3.075, np.abs(np.hypot(e2, r - 3.075) - .070), 9), .006, .75)      # scalloped lace inside the double line
    for rr, w in ((.395, .010), (.455, .007)): g0 = np.exp(-((r - rr) / w) ** 2); h -= .008 * g0; mixc(c, (.024, .0038, .0038), g0 * .55)
    pet = np.abs(np.hypot((np.abs(((th * 12 / (2 * np.pi)) % 1) - .5)) * 2 * np.pi * .655 / 12, r - .655) - .118); g0 = np.exp(-(pet / .008) ** 2) * (np.abs(r - .655) < .19); h -= .007 * g0; mixc(c, (.024, .0038, .0038), g0 * .45)
    leaf = sm(-.75, .75, N(.45, 21, 1.3) + .5 * fine - 1.0 * wear * 1.1 + .35) * (1 - .5 * crease)
    g_ = gold * leaf; mixc(c, (.52, .315, .095), g_ * .92); mixc(c, (.030, .0050, .0040), gold * (1 - leaf) * .7); rough = rough * (1 - g_) + .33 * g_
    # an old stain that never came out, and dirt in the seam next to the brass
    d = np.hypot(X - .95, (Y + 1.25) * 1.15) + .30 * N(1.4, 22, 2.) - .62; c *= (1 - .42 * sm(.03, -.05, d) - .30 * np.exp(-(d / .035) ** 2))[..., None]
    d = np.hypot(X + 1.7, (Y - 1.9) * .9) + .22 * N(1.1, 23, 2.) - .36; c *= (1 - .36 * sm(.03, -.05, d) - .28 * np.exp(-(d / .03) ** 2))[..., None]
    seam = np.exp(-((r - 3.765) / .035) ** 2); h -= .016 * seam; c *= (1 - .45 * seam)[..., None]; c *= (1 - .72 * sm(3.80, 3.93, r))[..., None]
    return c, h, rough

# ================================================================ geometry
def velvet_mat():
    """Bottle green velvet: visible short pile, patches brushed the other way, bald spots where glasses stood."""
    s = NT('velvet'); c = s.coord(); lay = s.noise(c, 1.15, 3, .5, .6); hand = s.noise(s.coord((1, 1.7, 1), rot=(0, 0, .9)), 2.7, 2, .5, .4); pile = s.noise(c, 30, 3, .75); tuft = s.noise(c, 66, 2, .8); thr = s.noise(c, 1.7, 7, .68)
    v = s.ramp(s.math('ADD', s.math('MULTIPLY', lay, .55), s.math('MULTIPLY', hand, .45)), [(.40, 0.), (.60, 1.)]); col = s.mix(v, (.0060, .0205, .0180), (.0135, .0420, .0360))
    g = s.math('ADD', s.math('MULTIPLY', pile, .62), s.math('MULTIPLY', tuft, .38)); col = s.mix(s.math('MULTIPLY', s.ramp(g, [(.36, 1.), (.52, 0.)]), .70), col, (.0022, .0070, .0064)); col = s.mix(s.math('MULTIPLY', s.ramp(g, [(.52, 0.), (.68, 1.)]), .55), col, (.0270, .0700, .0580))
    weave = s.math('MULTIPLY', s.ramp(s.math('ADD', thr, s.math('MULTIPLY', pile, .10)), [(.665, 0.), (.735, 1.)]), .55); col = s.mix(weave, col, (.036, .050, .038))    # threadbare
    return s.done(col, .88, 0., s.bump(g, .85, .02), sheen=.45)

def mahogany():
    s = NT('mahogany'); c = s.coord((.10, 1, 1)); n = s.noise(c, 3.2, 7, .60, .9); fib = s.noise(s.coord((.035, 1, 1)), 46, 4, .7); fine = s.noise(s.coord(), 26, 4, .7)
    col = s.ramp(s.math('ADD', s.math('MULTIPLY', n, .72), s.math('MULTIPLY', fib, .28)), [(.36, (.0125, .0038, .0026)), (.50, (.040, .0110, .0056)), (.66, (.088, .0270, .0115))])
    e = s.math('MULTIPLY', s.edge(.03), s.ramp(fine, [(.36, 0.), (.60, .75)])); col = s.mix(e, col, (.19, .083, .036))
    ao = s.n('AmbientOcclusion', samples=8, i_Distance=.10).outputs['AO']; col = s.mix(s.ramp(ao, [(.45, .85), (.92, 0.)]), col, (.006, .003, .002))
    return s.done(col, s.math('ADD', .24, s.math('MULTIPLY', fine, .22)), 0., s.bump(fib, .14, .02), coat=.35)

def wax_mat():
    """Candle wax, a shade warmer than the candles: ivory where it is thick, amber where the edge lets the brass through."""
    s = NT('wax'); c = s.coord(); n = s.noise(c, 2.2, 4, .55); f = s.noise(c, 26, 4, .7); col = s.mix(s.ramp(n, [(.36, 0.), (.68, 1.)]), (.66, .520, .325), (.54, .395, .220))
    col = s.mix(s.ramp(s.n('Attribute', attribute_name='thick').outputs['Fac'], [(.0, .95), (.30, .72), (.62, .22), (1., 0.)]), col, (.300, .150, .045)); col = s.mix(s.ramp(f, [(.68, 0.), (.77, .40)]), col, (.13, .09, .05))
    ao = s.n('AmbientOcclusion', samples=8, i_Distance=.08).outputs['AO']; col = s.mix(s.ramp(ao, [(.40, .70), (.90, 0.)]), col, (.17, .090, .035))
    m = s.done(col, s.math('ADD', .15, s.math('MULTIPLY', f, .14)), 0., s.bump(n, .04, .02), coat=.5); p = s.t.nodes['BEAUTY']; p.inputs['Subsurface Weight'].default_value = .55; p.inputs['Subsurface Radius'].default_value = (1., .45, .20); p.inputs['Subsurface Scale'].default_value = .07; return m

RAIL_W, RAIL_H = 7.62, .80
def rail_z(X, Y):
    """Height of the drip pan (centred on y = CAN_Y) so wax can sit on it and run over the lip."""
    qx, qy = np.abs(X) - RAIL_W / 2 + .39, np.abs(Y - CAN_Y) - RAIL_H / 2 + .39; d = np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0) - .39
    return np.interp(-d, [0, .005, .025, .05, .075, .11, .20, 1.], [0, .05, .078, .074, .030, .016, .014, .014]).astype(F)

def spline(pts, n=10):
    p = np.array([pts[0], *pts, pts[-1]], float); out = []
    for i in range(1, len(p) - 2):
        for t in np.linspace(0, 1, n, endpoint=False): out.append(.5 * (2 * p[i] + (p[i + 1] - p[i - 1]) * t + (2 * p[i - 1] - 5 * p[i] + 4 * p[i + 1] - p[i + 2]) * t * t + (3 * p[i] - p[i - 1] - 3 * p[i + 1] + p[i + 2]) * t ** 3))
    return np.array(out + [p[-2]])

def wax(name, seed, sgn, mat, blobs, runs):
    """Union of puddles, drips and runs as one smooth height field with fat rounded rims, poured over the pan."""
    P = 70 if DRAFT else 150; x0, x1, y0, y1 = -5.0, 5.0, 8.1, 10.35; nx, ny = int((x1 - x0) * P), int((y1 - y0) * P); X, Y = np.meshgrid(np.linspace(x0, x1, nx, dtype=F), np.linspace(y0, y1, ny, dtype=F))
    warp = [.030 * gnoise(ny, nx, P, .9, 1500 + seed + k, 2.6) for k in (0, 1)]; Xw, Yw = X + warp[0], Y + warp[1]
    def union(items, k):
        d = np.full(X.shape, 9., F)
        for e, kk in items: m = np.clip(.5 + .5 * (d - e) / (kk or k), 0, 1); d = d * (1 - m) + e * m - (kk or k) * m * (1 - m)
        return d
    pud = [((np.hypot((Xw - cx) / a_, (Yw - cy) / b_) - 1) * min(a_, b_), 0) for cx, cy, a_, b_ in blobs]; run = []
    for path, w0, w1 in runs:
        q = spline(path, 9); ws = np.linspace(w0, w1, len(q))
        for (ax_, ay_), w in zip(q, ws): run.append((np.hypot(Xw - ax_, Yw - ay_) - w, .035))
        run.append((np.hypot(Xw - q[-1][0], Yw - q[-1][1]) - w1 * 1.45, .05))                                          # the bead where it froze
    dome = lambda d, ed: np.sqrt(np.clip(1 - (1 - np.clip(-d / ed, 0, 1)) ** 2, 0, 1)); dp, dr = union(pud, .09), union(run, .035); d = np.minimum(dp, dr)
    lip = np.exp(-((-dp - .055) / .032) ** 2) * (dp < 0); t = np.maximum(.024 * dome(dp, .050) + .010 * lip + .007 * sm(.10, .30, -dp), .046 * dome(dr, .050)) + .010 * dome(dr, .05) * (dp < 0)
    base = rail_z(X, Y); soft = np.maximum(gblur(base, .035 * P), base * .92); z = np.where(d < 0, soft + t * (1 + .06 * gnoise(ny, nx, P, .5, 1520 + seed, 2.6)), 0)
    o = heightfield(name, np.where(d < 0, np.maximum(z, base + .003), 0), x0, y0, (nx - 1) / (x1 - x0), mat); o.location.z = .003
    if sgn < 0: o.rotation_euler.z = math.pi
    me = o.data; co = np.empty(len(me.vertices) * 3, F); me.vertices.foreach_get('co', co); co = co.reshape(-1, 3); k = (nx - 1) / (x1 - x0)          # thickness drives the translucency
    i, j = np.clip(np.rint((co[:, 0] - x0) * k).astype(int), 0, nx - 1), np.clip(np.rint((co[:, 1] - y0) * k).astype(int), 0, ny - 1)
    me.attributes.new('thick', 'FLOAT', 'POINT').data.foreach_set('value', np.clip(-d / .15 + t / .16, 0, 1)[j, i].astype(F)); return o

def mount_mesh(big, brass):
    """Corner mount sculpted as a distance field: scallop fan in the corner, guilloche arms, trefoil ends."""
    P = (80 if DRAFT else 190) * (1 if big else 2.1); n = int(1.62 * P); X, Y = np.meshgrid(np.arange(n) / P - .02, np.arange(n) / P - .02)
    C = lambda cx, cy, r: np.hypot(X - cx, Y - cy) - r
    def su(a, b, k=.045): m = np.clip(.5 + .5 * (b - a) / k, 0, 1); return b * (1 - m) + a * m - k * m * (1 - m)
    r, th = np.hypot(X, Y), np.arctan2(np.maximum(Y, 1e-5), np.maximum(X, 1e-5)); nf = 7; fl = np.abs(np.sin(th * 2 * nf / 2 * 1.0)); L = 1.24 if big else .70; w = .118
    d = r - (.655 + .040 * fl ** .6)
    for sw in (0, 1):
        x, y = (X, Y) if not sw else (Y, X); arm = np.maximum(np.abs(x - L / 2) - L / 2, np.abs(y - w) - w); d = su(d, arm, .07)
        c = lambda cx, cy, q: np.hypot(x - cx, y - cy) - q
        for e in (c(L - .03, w + .105, .078), c(L + .085, w, .088), c(L - .03, w - .105, .078)): d = su(d, e, .02)
        if big: d = su(d, c(.86, .262, .060), .03)
    d = np.maximum(d, np.maximum(.002 - X, .002 - Y)); t = np.clip(-d / .028, 0, 1); z = .046 * np.sqrt(np.clip(1 - (1 - t) ** 2, 0, 1)); G = lambda e, q: np.exp(-(e / q) ** 2)
    env = sm(.17, .25, r) * sm(.665, .60, r); z += (.034 * fl ** .75 - .014) * env - .013 * G(d + .036, .0085) - .012 * G(r - .185, .010) + .016 * np.sqrt(np.clip(1 - (r / .165) ** 2, 0, 1))
    for sw in (0, 1):
        x, y = (X, Y) if not sw else (Y, X); g = sm(.70, .76, x) * sm(L - .05, L - .12, x) * (np.abs(y - w) < .1)
        for ph in (0, 1): z -= .011 * G(y - w - .048 * np.sin(2 * np.pi * (x - .72) / .215 + ph * np.pi), .0085) * g
        z -= .012 * G(np.hypot(x - L - .055, y - w) - .062, .008)
    return heightfield('mount', np.where(d < 0, np.maximum(z, .004), 0), -.02, -.02, P, brass)

def corner_mounts(brass, dark):
    big, small = mount_mesh(True, brass), mount_mesh(False, brass)
    for sx in (1, -1):
        for sy in (1, -1):
            dup(big, (sx * 4.95, sy * 11.0, .004), scale=(-sx * 1.05, -sy * 1.05, 1))
            for u, v in ((1.36, .124), (.124, 1.36)): screw((sx * (4.95 - u), sy * (11.0 - v), .046), .046, brass, dark, u * 7 + sx)
            for ty in (1, -1): dup(small, (sx * (2 * CELL_W + .090), sy * TRAY_Y + ty * (CELL_H + .118), .060), scale=(-sx * .60, -ty * .60, .72))
    for o in (big, small): bpy.data.objects.remove(o)

def screw(loc, r, mat, dark, a=0., parent=None):
    lathe('screw', [(0, .020), (r * .6, .019), (r * .92, .010), (r, 0)], mat, loc, seg=24, parent=parent)
    box('slot', (r * 1.75, r * .28, .008), (loc[0], loc[1], loc[2] + .0185), dark, 0, (0, 0, a), parent=parent)

def tray(sgn, wd, vel, brass, dark):
    """A dovetailed pistol case let into the table: eight velvet wells with real depth, brass beading, corner mounts."""
    cy = sgn * TRAY_Y; hw, hh = 2 * CELL_W, CELL_H
    ow, oh = hw * 2 + .05, TRAY_H + .02
    loft('case', [(rrect(0, cy, ow + .10, oh + .10, .10), -.01, 0), (rrect(0, cy, ow + .09, oh + .09, .10), .045, 0), (rrect(0, cy, ow + .055, oh + .055, .09), .080, 0), (rrect(0, cy, ow + .02, oh + .02, .08), .080, 0), (rrect(0, cy, ow, oh, .075), .062, 0)], [brass], cap=False)
    for c in range(4):
        for r in range(2):
            px, py = (c - 1.5) * CELL_W, cy + (r - .5) * CELL_H; w, h = CELL_W - .150, CELL_H - .150
            # tile rim: from the shared border (square) to the opening; outer cells stretch to meet the brass
            x0, x1, y0, y1 = px - CELL_W / 2 - (.03 if c == 0 else 0), px + CELL_W / 2 + (.03 if c == 3 else 0), py - CELL_H / 2 - (.055 if r == 0 else 0), py + CELL_H / 2 + (.055 if r == 1 else 0)
            loops = [(rrect((x0 + x1) / 2, (y0 + y1) / 2, x1 - x0, y1 - y0, .002), .062, 0), (rrect(px, py, w + .030, h + .030, .135), .062, 0), (rrect(px, py, w + .018, h + .018, .13), .054, 0),
                     (rrect(px, py, w + .016, h + .016, .13), .066, 1), (rrect(px, py, w - .006, h - .006, .122), .074, 1), (rrect(px, py, w - .030, h - .030, .112), .066, 1), (rrect(px, py, w - .036, h - .036, .11), .03, 1),
                     (rrect(px, py, w - .040, h - .040, .11), .012, 2), (rrect(px, py, w - .085, h - .085, .115), .000, 2), (rrect(px, py, w - .125, h - .125, .12), -.050, 2), (rrect(px, py, w - .185, h - .185, .13), -.170, 2), (rrect(px, py, w - .27, h - .27, .15), -.235, 2), (rrect(px, py, w - .42, h - .42, .16), -.262, 2), (rrect(px, py, w * .45, h * .45, .1), -.268, 2), (rrect(px, py, w * .1, h * .1, .02), -.262, 2)]
            loft('well', loops, [wd, brass, vel], split=55)
    for c in (1, 2, 3):                                                                                                # lozenge inlays where the partitions cross
        x = (c - 2) * CELL_W; slab('loz', [(x + .105, cy), (x, cy + .105), (x - .105, cy), (x, cy - .105)], .022, brass, .006, (0, 0, .066), smooth_pts=False, res=2); lathe('pin', [(0, .020), (.020, .016), (.028, 0)], dark, (x, cy, .076), seg=16)
    for sx in (1, -1):
        lathe('hinge', [(0, -.30), (.040, -.30), (.044, -.10), (.040, -.10), (.044, .10), (.040, .10), (.044, .30), (0, .30)], brass, (sx * (hw + .075), cy, .06), (math.pi / 2, 0, 0), seg=20)

def ring(brass, dark):
    """Roulette bezel: rolled flange, engraved flat band, inner bead."""
    P = [(3.905, 0), (3.915, .055), (3.935, .090), (3.965, .112), (3.995, .112), (4.022, .092), (4.030, .070), (4.040, .066), (4.050, .078), (4.302, .078), (4.314, .066), (4.324, .066), (4.334, .080), (4.356, .086), (4.384, .074), (4.404, .046), (4.410, 0)]
    lathe('ring', P, brass, seg=256 if not DRAFT else 160)
    z = .0785; at = lambda r, a: (r * math.cos(a), r * math.sin(a), z)
    def ch(b, a, face, sz): text('rl', b, sz, dark, at(4.170, a), (0, 0, a + (math.pi / 2 if face else -math.pi / 2)), .0015, 0).data.offset = .004
    adv = {'I': .60, 'L': .80, 'E': .85, 'T': .85, 'A': .95, 'V': .95, 'M': 1.18, 'N': 1.02, ' ': .62}
    def arc(msg, mid, sz, track=1.16):
        w = [adv.get(m, .92) * sz * .70 * track / 4.17 for m in msg]; a = mid - sum(w) / 2
        for m, k in zip(msg, w):
            if m != ' ': ch(m, a + k / 2, True, sz)
            a += k
        return sum(w) / 2
    free = []
    for mid in (-math.pi / 2, math.pi / 2):
        half = arc('SÓ UM SE LEVANTA', mid, .232); free.append((mid, half + .045))
        for s in (1, -1): lathe('dot', [(0, .001), (.030, .0008), (.032, 0)], dark, at(4.170, mid + s * (half + .03)), seg=20)
    for k in range(120):
        a = 2 * math.pi * k / 120
        if any(abs((a - m + math.pi) % (2 * math.pi) - math.pi) < f for m, f in free): continue
        big = k % 10 == 0; mid = k % 5 == 0
        if big: slab('tk', [(0, .034), (.075, 0), (0, -.034), (-.075, 0)], .002, dark, .0004, at(4.170, a), smooth_pts=False, res=1).rotation_euler.z = a
        else: box('tk', (.15 if mid else .085, .016 if mid else .010, .002), at(4.205 if not mid else 4.175, a), dark, 0, (0, 0, a))
    for k in range(8):
        a = math.pi / 8 + k * math.pi / 4; screw((4.360 * math.cos(a), 4.360 * math.sin(a), .083), .024, brass, dark, k * 1.7)

def boss(brass, dark):
    """Pivot stud: small, flat, flush with the leather and matte, so nothing laid on the centre has to compete with it."""
    br = aged_brass('pivo', (.085, .046, .019), .62, patina=.9, green=.15, wear=.22, bump=.10); s = br.node_tree.nodes['BEAUTY']; s.inputs['Specular IOR Level'].default_value = .2
    lathe('stud', [(r, .0140) for r in np.linspace(0, .252, 10)] + [(.254, .0112), (.264, .0112), (.266, .0140), (.280, .0140), (.300, .0139), (.322, .0126), (.336, .0085), (.342, 0)], br, seg=128); box('studslot', (.330, .034, .002), (0, 0, .0140), dark, 0, (0, 0, .9))

def stitches(mat):
    pts = [(-.044, 0, 0), (-.034, 0, .012), (0, 0, .018), (.034, 0, .012), (.044, 0, 0)]; first = None; g = random.Random(3)
    for k in range(172):
        a = 2 * math.pi * k / 172; loc = (3.765 * math.cos(a), 3.765 * math.sin(a), .006); rot = (0, 0, a + math.pi / 2 + .16 + g.gauss(0, .05))
        if g.random() < .02: continue
        if first is None: first = wire('st', pts, .0125, mat, loc, rot=rot)
        else: dup(first, loc, rot, (g.uniform(.9, 1.08), 1, 1))

def rail(sgn, brass, dark, wx):
    """Long pierced drip pan: holes every half pitch, so any number of candles (1 to 6) sits on a pattern point."""
    y = sgn * CAN_Y; w, h = RAIL_W, RAIL_H
    loft('rail', [(rrect(0, y, w, h, .39, 14), 0, 0), (rrect(0, y, w - .01, h - .01, .39, 14), .050, 0), (rrect(0, y, w - .05, h - .05, .37, 14), .078, 0), (rrect(0, y, w - .10, h - .10, .35, 14), .074, 0), (rrect(0, y, w - .15, h - .15, .33, 14), .030, 0), (rrect(0, y, w - .22, h - .22, .30, 14), .016, 0), (rrect(0, y, w - .40, h - .40, .20, 14), .014, 0)], [brass])
    for k in range(-5, 6):
        for dy in (-.17, .17): lathe('pierce', [(0, .0152), (.030, .0152), (.034, .0185), (.040, .0150)], dark, (k * .61 + .305 * (1 if k < 5 else -21), y + dy, 0), seg=18)
        lathe('spot', [(.10, .0145), (.106, .0205), (.114, .0205), (.12, .0145)], brass, (k * .61, y, 0), seg=28)
    for s in (1, -1): screw((s * 3.60, y, .016), .050, brass, dark, s * .8)

def match(loc, a, wood_, char, burnt=.35):
    c, s = math.cos(a), math.sin(a); L = .62
    box('match', (L * (1 - burnt), .034, .030), (loc[0], loc[1], .016), wood_, .003, (0, 0, a)); q = L * (1 - burnt) / 2
    pts = [(loc[0] + c * (q + t * L * burnt) - s * .05 * t * t, loc[1] + s * (q + t * L * burnt) + c * .05 * t * t, .016 + .02 * t) for t in np.linspace(-.05, 1, 5)]; wire('mchar', pts, .0135, char)
    lathe('mhead', [(0, -.036), (.018, -.028), (.026, 0), (.020, .026), (0, .034)], char, pts[-1], (0, math.pi / 2, a), seg=14)

def cap_(loc, a, mat, liner):
    pr = [(0, .062), (.17, .060), (.195, .050), (.215, .0)]; o = lathe('cap', pr, mat, loc, (0, 0, a), seg=84)
    for v in o.data.vertices:
        r = math.hypot(v.co.x, v.co.y)
        if r > .18: k = 1 + .045 * math.cos(21 * math.atan2(v.co.y, v.co.x)) * (r - .18) / .035; v.co.x *= k; v.co.y *= k
    lathe('capring', [(.135, .0615), (.140, .0635), (.146, .0615)], liner, loc, seg=60)

def build(props=True):
    random.seed(4)
    ver = 'v1 px%d ' % MAP_PX; maps('wood', ver + 'w6', wood_maps); maps('leather', ver + 'l5', leather_maps)
    top = painted('tampo', 'wood', -TX, -TY, 2 * TX, 2 * TY, spec=.32); lea = painted('couro', 'leather', -LR, -LR, 2 * LR, 2 * LR, spec=.40)
    # table top with the two tray openings cut out
    xs = [-TX, -2 * CELL_W - .02, 2 * CELL_W + .02, TX]; ys = [-TY, -TRAY_Y - 1.86, -TRAY_Y + 1.86, TRAY_Y - 1.86, TRAY_Y + 1.86, TY]
    vs = [(x, y, 0) for y in ys for x in xs]; fs = [(j * 4 + i, j * 4 + i + 1, j * 4 + i + 5, j * 4 + i + 4) for j in range(5) for i in range(3) if not (i == 1 and j in (1, 3))]
    me = bpy.data.meshes.new('top'); me.from_pydata(vs, [], fs); me.update(); _top = bpy.data.objects.new('top', me); bpy.context.scene.collection.objects.link(_top); me.materials.append(top)
    lathe('disc', [(0, .006), (2., .006), (3.6, .006), (3.86, .010), (3.93, .004)], lea, seg=160)
    brass = aged_brass('latao'); dark = plain('dark', (.0105, .0075, .0060), .55, 0.); thread = plain('thread', (.36, .235, .105), .8, var=.6)
    ring(brass, dark); boss(brass, dark); stitches(thread)
    vel, mah, wx = velvet_mat(), mahogany(), wax_mat(); g = random.Random(8)
    for sgn in (1, -1):
        tray(sgn, mah, vel, brass, dark); rail(sgn, brass, dark, wx)
    corner_mounts(brass, dark)
    wax('wax1', 1, -1, wx, [(-2.32, 9.03, .31, .205), (.52, 9.05, .36, .19), (3.16, 9.02, .30, .215), (-1.25, 8.96, .16, .115), (-.90, 9.15, .045, .042), (1.90, 8.97, .19, .13), (2.24, 9.12, .045, .042), (2.55, 9.52, .085, .075), (2.74, 9.61, .035, .033), (-4.15, 9.35, .105, .095), (-4.36, 9.20, .042, .040), (3.92, 8.74, .050, .046), (-.25, 9.62, .042, .038)],
        [([(-2.38, 9.15), (-2.43, 9.42), (-2.39, 9.60), (-2.45, 9.76)], .072, .034), ([(-2.16, 9.15), (-2.12, 9.38), (-2.15, 9.50)], .052, .030), ([(3.28, 9.1), (3.56, 9.30), (3.72, 9.46), (3.76, 9.66)], .078, .036), ([(.62, 8.9), (.66, 8.66), (.62, 8.54)], .056, .032)])
    wax('wax2', 2, 1, wx, [(-3.05, 9.02, .32, .20), (-.95, 9.00, .28, .19), (2.18, 9.02, .34, .21), (.45, 8.95, .17, .12), (.78, 9.13, .045, .042), (3.42, 8.97, .16, .12), (-4.05, 9.40, .095, .085), (4.10, 9.30, .085, .08), (-4.22, 9.62, .045, .042), (.95, 9.60, .050, .045), (1.12, 9.70, .028, .026)],
        [([(2.25, 9.12), (2.30, 9.40), (2.24, 9.58), (2.27, 9.82)], .078, .035), ([(-1.0, 9.12), (-1.05, 9.38), (-1.02, 9.52)], .058, .032), ([(-3.2, 9.1), (-3.50, 9.29), (-3.66, 9.48)], .070, .036), ([(2.02, 9.12), (1.97, 9.40)], .050, .030)])
    if props:
        mw = plain('mwood', (.30, .185, .090), .7); ch = plain('char', (.012, .010, .009), .85); led = metal('chumbo', (.13, .135, .145), .42, wear=(.34, .35, .37), grime=.6)
        for p, a, b in (((4.28, -8.62), 2.5, .4), ((4.52, -8.78), 1.05, .62), ((-4.42, 8.66), -.4, .45), ((-5.7, -9.4), .8, .5), ((5.6, 9.7), 2.2, .3)): match(p, a, mw, ch, b)
        for x, y in ((-4.62, -9.92), (-4.44, -9.98), (-4.70, -9.74), (4.66, 10.02), (4.80, 9.80), (-5.8, .9), (5.7, -6.7), (5.95, -6.55)): lathe('pel', [(0, -.055), (.032, -.046), (.055, 0), (.032, .046), (0, .055)], led, (x, y, .052), (g.uniform(0, 3), 1, 0), seg=20)
        cp = aged_brass('capa', (.30, .22, .10), .42, patina=1., green=.6); cl = plain('capb', (.42, .33, .20), .5); cap_((-6.05, -4.6, 0), .3, cp, cl); cap_((6.2, 11.2, 0), 1.1, cp, cl)

# ================================================================ lights
def L_lamp():
    area((0, 0, 10), 2.4, 1500); area((0, 0, 14), 11, 900, size_y=20)
def L_fill(): world((1, 1, 1), .34); area((-13, 3, 7), 6, 700); area((13, -3, 7), 6, 700)
def L_muzzle(): point((0, 0, 2.3), 1000, .45)
def L_can(s):
    for k in range(6): point(((k - 2.5) * 1.22, s * CAN_Y, 1.55), 44, .16)
    area((0, s * 9.6, 5.2), 7, 260, size_y=1.6, target=(0, s * 4.5, 0))                                               # the glow the smoky air adds
def L_red(): area((-10, 12, 4.5), 4, 1700, target=(0, 0, 0)); area((10, -12, 4.5), 4, 1700, target=(0, 0, 0))

# The night ends (docs/FOLHINHA.md, 2): the sun comes in over one of the long sides, low, and then higher; the shadows of all that stands up get
# shorter between the two. The blind is not in these: the shader hangs it, by the sums of morning.Window.through() and the numbers of WINDOW,
# because only there can its slats open and its stripes climb, over the wood and over whatever lies on it alike.
WINDOW = dict(way=35, off=15.4, u0=-34, u1=12, z0=.35, z1=17.5, tapes=(-31.5, -25, -18.5, -12, -5.5, 1, 7.5), slipped={11: (-12., -1, .62)})
SUN = dict(low=(-22., 19.), high=(-22., 26.))
def patina(metal):
    """Brass that nobody polished takes the light like paint does, or the stripes would stop at the ring."""
    for n in ('latao', 'pivo'): bpy.data.materials[n].node_tree.nodes['BEAUTY'].inputs['Metallic'].default_value = metal
def L_sun(k):
    morning.away(); morning.sun(SUN[k], math.pi / math.sin(math.radians(SUN[k][1]))); patina(.45)
def L_sky():
    morning.away(); patina(.9); w = morning.Window(**WINDOW); c = w.out * (w.off - .5) + w.t * -9 + Vector((0, 0, 7.5)); area(c, 26, 5200, size_y=11, target=(0, 0, 0)); world((1, 1, 1), .10)
LIGHTS = dict(lamp=L_lamp, fill=L_fill, muzzle=L_muzzle, can1=lambda: L_can(-1), can2=lambda: L_can(1), red=L_red,
              sun_low=lambda: L_sun('low'), sun_high=lambda: L_sun('high'), sky=L_sky)

def shoot(name, *a, **kw):
    """render(), or with `patch crop=...` re-render only that rectangle and blend it into the existing full raw image."""
    if 'patch' not in ARGS: render(name + arg('tag', ''), *a, **kw); return stamp(VERSION, name + arg('tag', ''))               # tag=_t keeps a test from touching the real files
    render('patch', *a, **kw); f = os.path.join(OUT, name + '.npy'); full = np.load(f); new = np.load(os.path.join(OUT, 'patch.npy')); h, w = new.shape[:2]; y = full.shape[0] - ROW - h
    e = lambda n: np.minimum(np.arange(n), np.arange(n)[::-1]); k = np.clip(np.minimum(e(h)[:, None], e(w)[None]) / 8., 0, 1)[..., None]; old = full[y:y + h, COL:COL + w].astype(np.float32)
    edge = (k > .1) & (k < .6); print('PATCH %s at %d,%d  border difference %.4f (level %.4f)' % (name, COL, y, np.abs(new - old)[edge[..., 0]].mean(), old[edge[..., 0]].mean()), flush=True)
    full[y:y + h, COL:COL + w] = old * (1 - k) + new * k; np.save(f + '.tmp.npy', full); os.replace(f + '.tmp.npy', f); stamp(VERSION, name)

if __name__ == '__main__':
    PX = int(arg('px', 40 if DRAFT else 122)); only = arg('only'); cr = arg('crop')
    reset(); build(); ortho(W, H, PX)
    if cr:
        x0, y0, x1, y1 = (float(v) for v in cr.split(',')); nx, ny = bpy.context.scene.render.resolution_x, bpy.context.scene.render.resolution_y; COL, ROW = round((x0 + W / 2) * PX), round((y0 + H / 2) * PX)
        crop((COL + .01) / nx, (ROW + .01) / ny, (round((x1 + W / 2) * PX) + .01) / nx, (round((y1 + H / 2) * PX) + .01) / ny)
    if not only or 'table_a' in only: shoot('table_a', 'ALBEDO', 96, alpha=False)
    for n, f in LIGHTS.items():
        if only and 'L_' + n not in only.split(','): continue
        no_lights(); world((0, 0, 0), 0); f(); shoot('L_' + n, spp=int(arg('spp', 160)), alpha=False)

"""2D art for the props, drawn from scratch in a cordel / xilogravura (Brazilian woodcut) language: solid ink shapes carved
with tapered gouge strokes, printed slightly off-register on worn paper. System python, numpy + Pillow.

    python tool/blender/props_art.py [names]     -> build/props_tex/*.png (textures, height maps)
"""
import math, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageChops, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
TEX = os.path.join(ROOT, 'build', 'props_tex'); os.makedirs(TEX, exist_ok=True)
INK, RED, OCHRE, BLUE, BONE = (26, 17, 14), (134, 24, 18), (196, 132, 42), (52, 66, 80), (226, 210, 176)
tau = 2 * math.pi

class RNG:
    """Small splitmix64 generator. numpy.random pulls in OpenSSL through `secrets`; this keeps the art independent of it
    and byte-for-byte reproducible across numpy versions."""
    def __init__(s, seed): s.i = np.array([(seed * 0x9E3779B97F4A7C15 + 0x1234567) % 2 ** 64], np.uint64)
    def random(s, size=None, dtype=np.float64):
        n = 1 if size is None else int(np.prod(size)); z = s.i + np.arange(1, n + 1, dtype=np.uint64) * np.uint64(0x9E3779B97F4A7C15); s.i = z[-1:]
        z = (z ^ (z >> np.uint64(30))) * np.uint64(0xBF58476D1CE4E5B9); z = (z ^ (z >> np.uint64(27))) * np.uint64(0x94D049BB133111EB); z ^= z >> np.uint64(31)
        r = (z >> np.uint64(11)).astype(np.float64) / 2 ** 53; return float(r[0]) if size is None else r.reshape(size).astype(dtype)
    def uniform(s, a=0., b=1., size=None): return a + (b - a) * s.random(size)
    def normal(s, m=0., sd=1., size=None): return m + sd * np.sqrt(-2 * np.log(1 - s.random(size))) * np.cos(tau * s.random(size))
    def choice(s, q): return q[int(s.random() * len(q))]

# ---------------------------------------------------------------- helpers
def fbm(w, h, cell, octaves=5, seed=0, gain=.55):
    """Fractal value noise in 0..1."""
    rng = RNG(seed); out = np.zeros((h, w), np.float32); amp = tot = 0; a = 1.
    for o in range(octaves):
        c = max(2., cell / 2 ** o); gw, gh = int(w / c) + 3, int(h / c) + 3
        g = Image.fromarray(rng.random((gh, gw), np.float32)); x0, y0 = rng.random(2)
        out += a * np.asarray(g.transform((w, h), Image.AFFINE, (1 / c, 0, x0, 0, 1 / c, y0), Image.BICUBIC)); tot += a; a *= gain
    return out / tot

def warp(im, amp, cell, seed=0):
    """Wobbles a drawing the way a hand-cut block does."""
    a = np.asarray(im, np.float32); h, w = a.shape[:2]
    dx = (fbm(w, h, cell, 3, seed) - .5) * 2 * amp; dy = (fbm(w, h, cell, 3, seed + 1) - .5) * 2 * amp
    y, x = np.mgrid[0:h, 0:w]; xi = np.clip((x + dx).round().astype(int), 0, w - 1); yi = np.clip((y + dy).round().astype(int), 0, h - 1)
    return a[yi, xi]

def gblur(a, r):
    """Separable Gaussian for float maps (Pillow only blurs 8-bit images)."""
    a = np.asarray(a, np.float32); n = max(1, int(r * 3)); k = np.exp(-.5 * (np.arange(-n, n + 1) / r) ** 2); k = (k / k.sum()).astype(np.float32)
    for ax in (0, 1):
        q = np.pad(a, [(n, n) if i == ax else (0, 0) for i in range(2)], 'edge'); L = a.shape[ax]
        a = sum(w * (q[i:i + L] if ax == 0 else q[:, i:i + L]) for i, w in enumerate(k))
    return a

def smooth(a, lo, hi):
    t = np.clip((a - lo) / (hi - lo), 0, 1); return t * t * (3 - 2 * t)

def cat(pts, n=14, closed=True):
    P = np.array(pts, float); L = len(P); out = []
    g = (lambda i: P[i % L]) if closed else (lambda i: P[min(max(i, 0), L - 1)])
    for i in range(L if closed else L - 1):
        p0, p1, p2, p3 = g(i - 1), g(i), g(i + 1), g(i + 2)
        for t in np.linspace(0, 1, n, endpoint=False):
            out.append(.5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3))
    if not closed: out.append(P[-1])
    return [tuple(p) for p in out]

class Block:
    """One woodblock: a grayscale plate (255 = ink). Units are the caller's; `t` maps units to pixels."""
    def __init__(s, w, h, scale, origin, ss=2):
        s.w, s.h, s.ss, s.k, s.o = w, h, ss, scale * ss, (origin[0] * ss, origin[1] * ss)
        s.im = Image.new('L', (w * ss, h * ss), 0); s.d = ImageDraw.Draw(s.im); s.rng = RNG(7)
    def p(s, q): return (s.o[0] + q[0] * s.k, s.o[1] - q[1] * s.k)
    def poly(s, pts, ink=255): s.d.polygon([s.p(q) for q in pts], fill=ink)
    def blob(s, pts, ink=255, n=14): s.poly(cat(pts, n), ink)
    def disc(s, c, r, ink=255, ry=None):
        ry = ry or r; x, y = s.p(c); s.d.ellipse((x - r * s.k, y - ry * s.k, x + r * s.k, y + ry * s.k), fill=ink)
    def ringd(s, c, r, w, ink=255):
        x, y = s.p(c); s.d.ellipse((x - r * s.k, y - r * s.k, x + r * s.k, y + r * s.k), outline=ink, width=max(1, round(w * s.k)))
    def gouge(s, a, b, w, ink=0, bend=0., head=.35, jit=.0):
        """Tapered cut from a to b: thin entry, belly at `head`, thin exit."""
        a, b = np.array(a, float), np.array(b, float); d = b - a; L = np.linalg.norm(d)
        if L < 1e-6: return
        if jit: a, b = a + s.rng.normal(0, jit * L, 2), b + s.rng.normal(0, jit * L, 2); d = b - a; L = np.linalg.norm(d)
        n = np.array((-d[1], d[0])) / L; T = np.linspace(0, 1, 14); up, dn = [], []
        for t in T:
            c = a + d * t + n * bend * L * 4 * t * (1 - t)
            q = (t / head) ** .8 if t < head else ((1 - t) / (1 - head)) ** .75; ww = w * .5 * q
            up.append(tuple(c + n * ww)); dn.append(tuple(c - n * ww))
        s.poly(up + dn[::-1], ink)
    def line(s, pts, w, ink=255, taper=True, closed=False):
        """Brush/knife line with a living width."""
        P = np.array(pts, float); n = len(P); up, dn = [], []
        for i in range(n):
            t = P[(i + 1) % n if closed else min(i + 1, n - 1)] - P[(i - 1) % n if closed else max(i - 1, 0)]; t /= max(np.linalg.norm(t), 1e-9)
            m = np.array((-t[1], t[0])); f = 1. if not taper or closed else min(1., 3.2 * min(i, n - 1 - i) / n + .12)
            up.append(tuple(P[i] + m * w * f / 2)); dn.append(tuple(P[i] - m * w * f / 2))
        if closed: s.poly(up + up[:1] + dn[:1] + dn[::-1], ink)
        else: s.poly(up + dn[::-1], ink)
    def plate(s, wobble=1.6, seed=3):
        im = Image.fromarray(np.clip(warp(s.im, wobble * s.ss, 26 * s.ss, seed), 0, 255).astype(np.uint8))
        return np.asarray(im.resize((s.w, s.h), Image.LANCZOS), np.float32) / 255

def paper(w, h, seed=1, tone=(214, 190, 146), age=1.):
    c = np.array(tone, np.float32) / 255; a = np.ones((h, w, 3), np.float32) * c
    st = fbm(w, h, w * .55, 6, seed); fb = fbm(w, h, 7, 3, seed + 5); lng = np.asarray(Image.fromarray(fbm(w, max(8, h // 14), 5, 2, seed + 8)).resize((w, h), Image.BICUBIC))
    a *= (1 - age * .34 * smooth(st, .50, .78))[..., None] * np.array((1, .95, .86)) ** (age * smooth(st, .45, .8)[..., None] * 1.6)
    a *= (.93 + .14 * fb + .06 * (lng - .5))[..., None]
    rng = RNG(seed + 3); y, x = np.mgrid[0:h, 0:w]
    for _ in range(int(26 * age)):                                # foxing
        cx, cy, r = rng.random() * w, rng.random() * h, rng.uniform(.002, .010) * w
        d = np.hypot(x - cx, y - cy); a *= 1 - (.28 * rng.random() * smooth(r * 1.8 - d, 0, r * 1.4))[..., None] * np.array((.5, .8, 1.))
    e = np.minimum(np.minimum(x, w - 1 - x), np.minimum(y, h - 1 - y)) / w + (fbm(w, h, 60, 4, seed + 9) - .5) * .09
    return a * (1 - age * .55 * (1 - smooth(e, -.02, .075))[..., None] * np.array((.55, .8, 1.)))

def ink(base, plate, col, seed=0, cover=.96, salt=.55, off=(0, 0)):
    """Prints a plate: uneven pressure, salty dropouts, slight mis-registration."""
    h, w = plate.shape; m = np.roll(plate, off, (1, 0)) if off != (0, 0) else plate
    press = fbm(w, h, w * .3, 4, seed + 20); grain = fbm(w, h, 5, 2, seed + 21)
    k = np.clip(m * (cover - .22 * smooth(press, .5, .8)) * (1 - salt * smooth(grain + press * .35, .80, .93)), 0, 1)[..., None]
    c = (np.array(col, np.float32) / 255) * (.92 + .22 * (fbm(w, h, 40, 4, seed + 22) - .5))[..., None]
    return base * (1 - k) + c * k * (.88 + .12 * base)

def rub(a, seed=0, edge=.02, amt=1., light=(232, 216, 186)):
    """Handling wear: pale scuffs, creases, frayed bright rim."""
    h, w = a.shape[:2]; y, x = np.mgrid[0:h, 0:w]; c = np.array(light, np.float32) / 255
    e = np.minimum(np.minimum(x, w - 1 - x), np.minimum(y, h - 1 - y)) / w
    n = fbm(w, h, 30, 5, seed + 40); k = smooth(edge * (.25 + 1.6 * n) - e, 0, .006) * .85
    sc = smooth(fbm(w, h, w * .22, 6, seed + 41, .72), .62, .72) * .38 * smooth(fbm(w, h, 6, 3, seed + 42), .40, .62)
    k = np.clip((k + sc) * amt, 0, 1)[..., None]; return a * (1 - k) + c * k

def crease(a, p, q, amt=.5, w=2.2, seed=0):
    h, wd = a.shape[:2]; y, x = np.mgrid[0:h, 0:wd]; p, q = np.array(p, float), np.array(q, float); d = q - p; L = np.linalg.norm(d); n = np.array((-d[1], d[0])) / L
    t = ((x - p[0]) * d[0] + (y - p[1]) * d[1]) / L ** 2; s = (x - p[0]) * n[0] + (y - p[1]) * n[1] + (fbm(wd, h, 50, 4, seed) - .5) * 14
    m = smooth(t, 0, .08) * smooth(1 - t, 0, .08); g = smooth(fbm(wd, h, 9, 3, seed + 1), .35, .6)
    a = a + (np.exp(-(s / w) ** 2) * m * amt * .5 * g)[..., None]; return np.clip(a * (1 - (np.exp(-((s - w * 1.8) / (w * 1.6)) ** 2) * m * amt * .42)[..., None]), 0, 1)

def save(name, a):
    a = np.asarray(a); Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype(np.uint8)).save(os.path.join(TEX, name + '.png')); print('art', name, a.shape)
def save16(name, a):
    np.save(os.path.join(TEX, name + '.npy'), a.astype(np.float32)); print('height', name, a.shape, float(a.min()), float(a.max()))

# ---------------------------------------------------------------- motifs
def rays(b, c, r0, r1, n, w, ink_=255, phase=0., alt=.72, jit=.02):
    for i in range(n):
        a = tau * (i + phase) / n + b.rng.normal(0, jit); R = r1 if i % 2 == 0 else r0 + (r1 - r0) * alt; u = np.array((math.cos(a), math.sin(a))); v = np.array((-u[1], u[0])); c_ = np.array(c)
        h = w * (1 if i % 2 == 0 else .7); b.poly([tuple(c_ + u * r0 + v * h / 2), tuple(c_ + u * (r0 + (R - r0) * .55) + v * h * .42), tuple(c_ + u * R), tuple(c_ + u * (r0 + (R - r0) * .55) - v * h * .42), tuple(c_ + u * r0 - v * h / 2)], ink_)

def frame(b, w, h, m, t=.012, teeth=True, inner=.052):
    """Border: heavy rule, sawtooth band, hairline. w, h, m in units (half sizes)."""
    def rect(x, y, tk, ink_=255):
        for a, c in (((-x, y), (x, y)), ((x, y), (x, -y)), ((x, -y), (-x, -y)), ((-x, -y), (-x, y))): b.line([a, tuple((np.array(a) + c) / 2), c], tk, ink_, taper=False)
        for sx in (1, -1):
            for sy in (1, -1): b.disc((sx * x, sy * y), tk / 2, ink_)
    x, y = w - m, h - m; rect(x, y, t * 1.9)
    if teeth:
        x2, y2 = x - inner * .55, y - inner * .55
        for (ax, ay), (bx, by) in (((-x2, y2), (x2, y2)), ((x2, y2), (x2, -y2)), ((x2, -y2), (-x2, -y2)), ((-x2, -y2), (-x2, y2))):
            L = math.hypot(bx - ax, by - ay); n = max(3, round(L / (inner * .92))); ux, uy = (bx - ax) / L, (by - ay) / L; nx, ny = uy, -ux
            for i in range(n):
                p = L * (i + .5) / n; q = L / n * .43; hh = inner * .40
                cx, cy = ax + ux * p, ay + uy * p
                b.poly([(cx - ux * q + -nx * hh, cy - uy * q - ny * hh), (cx + ux * q - nx * hh, cy + uy * q - ny * hh), (cx + nx * hh, cy + ny * hh)])
    rect(x - inner * 1.15, y - inner * 1.15, t * .75)
    return x - inner * 1.15, y - inner * 1.15

def eye(b, c, w, h, iris=None, lashes=True):
    """Woodcut eye. b: black plate. Returns outline so other plates can align."""
    cx, cy = c; up = [(cx - w, cy - h * .06), (cx - w * .55, cy + h * .58), (cx, cy + h * .86), (cx + w * .52, cy + h * .62), (cx + w, cy + h * .04)]
    lo = [(cx + w, cy + h * .04), (cx + w * .5, cy - h * .58), (cx, cy - h * .80), (cx - w * .5, cy - h * .62), (cx - w, cy - h * .06)]
    U, L = cat(up, 12, False), cat(lo, 12, False); out = U + L[1:]
    grow = [(cx + (x - cx) * 1.13, cy + (y - cy) * 1.34) for x, y in out]; b.poly(grow, 255); b.poly(out, 0)
    r = iris or h * .66
    b.disc((cx, cy + h * .02), r, 255); b.disc((cx, cy + h * .02), r * .88, 0)
    for i in range(30):                                            # iris gouges
        a = tau * i / 30 + b.rng.normal(0, .03); u = (math.cos(a), math.sin(a)); o = (cx, cy + h * .02); q = r * (.50 + .10 * (i % 2))
        b.gouge((o[0] + u[0] * r * .92, o[1] + u[1] * r * .92), (o[0] + u[0] * q, o[1] + u[1] * q), r * .13, 255, head=.2)
    b.disc((cx, cy + h * .02), r * .46, 255); b.disc((cx - r * .20, cy + h * .02 + r * .24), r * .14, 0); b.disc((cx + r * .17, cy + h * .02 - r * .16), r * .06, 0)
    for k, sx in ((9, -1), (9, 1)):                                # veins / shading at the corners
        for i in range(k):
            t = (i + .5) / k * 2 - 1; x0 = cx + sx * w * (.93 - .10 * abs(t)); y0 = cy + t * h * .30; b.gouge((x0, y0), (cx + sx * (r + (w - r) * .32), cy + t * h * .62), h * .045, 255, head=.15)
    # lid folds
    for q, tk in ((1.62, .050), (1.98, .034)):
        b.line([(cx + (x - cx) * (1.0 + .03 * q), cy + h * .10 + (y - cy) * q * .93) for x, y in U[3:-3]], h * tk * 1.7, 255)
    if lashes:
        for i in range(13):
            t = i / 12; j = int(4 + t * (len(U) - 9)); x, y = U[j]; dx = (x - cx) / w; b.gouge((cx + (x - cx) * 1.10, cy + (y - cy) * 1.28), (cx + (x - cx) * 1.24 + dx * h * .34, cy + (y - cy) * 1.28 + h * (.98 - .34 * abs(dx))), h * .105, 255, bend=-.05 * dx, head=.25)
    return out, grow, r

def skull(b, c, s, jaw=True, shade=True):
    """Front-facing skull, s = half height. Drawn as ink outline + ink hollows on paper; returns its silhouette."""
    X = lambda pts: [(c[0] + x * s, c[1] + y * s) for x, y in pts]
    sil = [(0, 1.), (.42, .93), (.72, .66), (.80, .28), (.70, -.02), (.69, -.20), (.60, -.38), (.44, -.46), (.41, -.62), (.36, -.86), (.17, -.97), (0, -.985)]
    sil = sil + [(-x, y) for x, y in sil[-2:0:-1]]
    big = cat(X([(x * 1.075, y * 1.055 + .0) for x, y in sil]), 10); b.poly(big, 255); b.poly(cat(X(sil), 10), 0)
    for sx in (1, -1):                                             # sockets, cheek cuts
        b.blob(X([(sx * .14, .02), (sx * .22, .22), (sx * .44, .24), (sx * .58, .08), (sx * .54, -.14), (sx * .36, -.22), (sx * .19, -.14)]))
        for i in range(5): b.gouge(X([(sx * (.24 + .06 * i), .17 - .012 * i)])[0], X([(sx * (.27 + .045 * i), .02 + .01 * i)])[0], s * .020, 0)
        b.blob(X([(sx * .70, -.16), (sx * .52, -.26), (sx * .46, -.42), (sx * .55, -.40), (sx * .66, -.30)]))
        b.line(X(cat([(sx * .13, .30), (sx * .30, .38), (sx * .54, .32), (sx * .66, .16)], 8, False)), s * .035)
    b.blob(X([(0, -.02), (.055, -.12), (.115, -.28), (.055, -.31), (0, -.25), (-.055, -.31), (-.115, -.28), (-.055, -.12)]))
    b.line(X(cat([(-.40, -.48), (-.2, -.45), (0, -.44), (.2, -.45), (.40, -.48)], 8, False)), s * .030); b.line(X(cat([(-.37, -.66), (-.18, -.665), (0, -.668), (.18, -.665), (.37, -.66)], 8, False)), s * .042)
    for i in range(-4, 5):
        x = i * .083; b.gouge(X([(x, -.455)])[0], X([(x * .97, -.665)])[0], s * .030, 255, head=.5)
        if abs(i) < 4: b.gouge(X([(x + .04, -.66)])[0], X([((x + .04) * .93, -.82)])[0], s * .028, 255, head=.3)
    if shade:
        for i in range(15):                                        # cranium shading follows the dome
            t = i / 14; a0 = 1.42 - t * 1.62; x0, y0 = .75 * math.cos(a0), .30 + .66 * math.sin(a0); L = .30 + .16 * math.sin(t * 3.1)
            b.gouge(X([(x0, y0)])[0], X([(x0 - L * math.cos(a0 * .8) , y0 - L * .55 * math.sin(a0))])[0], s * .036, 255, bend=.06, head=.12)
        for i in range(8):
            t = i / 7; a0 = math.pi - (1.25 - t * 1.0); x0, y0 = .76 * math.cos(a0), .30 + .66 * math.sin(a0); b.gouge(X([(x0, y0)])[0], X([(x0 + .13, y0 - .05)])[0], s * .028, 255, head=.12)
        b.line(X([(.06, .98), (.02, .86), (.08, .78), (.01, .68), (.05, .60)]), s * .020)
    return big

def shell(b, c, L, r, colour=None, bands=False, crimp=True, ribs=9, brass=.30):
    """Upright cartridge. `b` black plate, `colour` hull plate. L total length, r radius."""
    cx, cy = c; y0 = cy - L / 2; yb = y0 + L * brass; y1 = cy + L / 2; o = r * .10
    b.poly(cat([(cx - r * 1.16 - o, y0 - o), (cx + r * 1.16 + o, y0 - o), (cx + r * 1.16 + o, y0 + L * .06 + o), (cx - r * 1.16 - o, y0 + L * .06 + o)], 2), 255)
    b.poly([(cx - r * 1.06 - o, y0), (cx + r * 1.06 + o, y0), (cx + r * 1.06 + o, yb), (cx - r * 1.06 - o, yb)], 255)
    top = [(cx - r - o, yb), (cx - r - o, y1 - r * .15), (cx - r * .80, y1 + o * 1.4), (cx + r * .80, y1 + o * 1.4), (cx + r + o, y1 - r * .15), (cx + r + o, yb)]
    b.poly(top, 255); hull = [(cx - r, yb), (cx - r, y1 - r * .17), (cx - r * .74, y1), (cx + r * .74, y1), (cx + r, y1 - r * .17), (cx + r, yb)]
    b.poly(hull, 0)
    if colour is not None: colour.poly(hull, 255)
    # brass: carved light on ink, light from the left
    b.poly([(cx - r * 1.16, y0), (cx + r * 1.16, y0), (cx + r * 1.16, y0 + L * .055), (cx - r * 1.16, y0 + L * .055)], 0)
    b.poly([(cx - r * 1.06, y0 + L * .075), (cx + r * 1.06, y0 + L * .075), (cx + r * 1.06, yb - L * .012), (cx - r * 1.06, yb - L * .012)], 0)
    n = 15
    for i in range(n):
        t = (i + .5) / n; x = cx + r * 1.06 * math.sin((t - .5) * math.pi) ; q = abs(t - .33); w = r * .11 * smooth(np.float64(q), .06, .50)
        if w > .002 * L: b.gouge((x, y0 + L * .07), (x, yb - L * (.02 + .03 * (i % 2))), w * 1.6, 255, head=.5 if t > .4 else .2); b.gouge((x, y0 + L * .004), (x, y0 + L * .052), w, 255, head=.5)
    # hull ribs
    for i in range(ribs):
        t = (i + .5) / ribs; x = cx + r * math.sin((t - .5) * math.pi) * .97; w = r * (.035 + .16 * smooth(np.float64(t), .45, 1.) + .06 * (t < .12))
        b.gouge((x, yb + L * .01), (x, y1 - r * (.20 if crimp else .05)), w, 255, head=.55)
    if crimp:
        for i in range(7):
            t = i / 6 * 2 - 1; b.gouge((cx + t * r * .92, y1 - r * .22), (cx + t * r * .30, y1 - r * .01), r * .085, 255, head=.2)
        b.line([(cx - r * .97, y1 - r * .20), (cx, y1 - r * .28), (cx + r * .97, y1 - r * .20)], r * .06, 255, taper=False)
    if bands:
        for q in (.56, .74):
            y = y0 + L * q; h = L * .058
            b.poly([(cx - r, y), (cx + r, y), (cx + r, y + h), (cx - r, y + h)], 255)
            for i in range(3): b.gouge((cx - r * .80, y + h * (.25 + .25 * i)), (cx - r * (.15 + .1 * i), y + h * (.25 + .25 * i)), h * .13, 0, head=.3)
    return hull

# ---------------------------------------------------------------- finished pieces
CW, CH, CK = 1200, 1920, 600     # card art: 3x the final 400 x 640; 1 unit = half width
def card_face(kind, seed):
    HX, HY = 1., 1.6; b = Block(CW, CH, CK, (CW / 2, CH / 2)); c = Block(CW, CH, CK, (CW / 2, CH / 2)); d = Block(CW, CH, CK, (CW / 2, CH / 2))
    b.rng = RNG(seed); live = kind == 'live'
    if live:
        rays(b, (0, .0), .60, 1.9, 44, .115, 255, 0, .86); rays(c, (0, 0), .60, 1.55, 22, .05, 255, .25, 1.)
        for bb in (b, c):                                          # clear a margin, then the medallion
            pass
        clear(b, .80, 1.40); clear(c, .80, 1.40)
        b.disc((0, 0), .70, 255); b.disc((0, 0), .665, 0); c.disc((0, 0), .665, 0)
        for i in range(64): a = tau * i / 64; b.gouge((.655 * math.cos(a), .655 * math.sin(a)), (.595 * math.cos(a), .595 * math.sin(a)), .030, 255, head=.2)
        b.poly([(-.36, -1.02), (.36, -1.02), (.36, .99), (-.36, .99)], 0) if False else None
        halo(b, 0, .02, 1.86, .30); halo(c, 0, .02, 1.86, .30)
        shell(b, (0, .02), 1.78, .285, c, False, ribs=9, brass=.31); brass_plate(d, (0, .02), 1.78, .285, .31)
    else:
        for i in range(13):                                        # still water: concentric broken arcs
            R = .62 + i * .105; n = 9 + i * 2
            for j in range(n):
                a0 = tau * (j + (i % 2) * .5) / n + b.rng.normal(0, .02); a1 = a0 + tau / n * .84; am = (a0 + a1) / 2
                pts = [(R * math.cos(t), R * math.sin(t)) for t in np.linspace(a0, a1, 14)]; b.line(pts, .034 + .010 * (i % 2), 255)
        clear(b, .80, 1.40)
        b.disc((0, 0), .60, 0); b.ringd((0, 0), .575, .022); d.disc((0, 0), .555, 255)
        # waning moon behind the shell
        halo(b, 0, .02, 1.86, .30); halo(d, 0, .02, 1.86, .30)
        shell(b, (0, .02), 1.78, .285, None, True, ribs=7, brass=.20); brass_plate(c, (0, .02), 1.78, .285, .20)
    ix, iy = frame(b, HX, HY, .085)
    for sx in (1, -1):                                             # corner pips
        for sy in (1, -1):
            x, y = sx * (ix - .115), sy * (iy - .17); b.poly([(x - .115, y - .175), (x + .115, y - .175), (x + .115, y + .175), (x - .115, y + .175)], 0)
            for q in (c, d): q.poly([(x - .125, y - .185), (x + .125, y - .185), (x + .125, y + .185), (x - .125, y + .185)], 0)
            if live: b.disc((x, y), .078); c.disc((x, y), 0.001); rays(b, (x, y), .085, .15, 12, .030)
            else: b.disc((x, y), .098); b.disc((x, y), .068, 0); b.disc((x, y), .026)
    a = paper(CW, CH, seed, (219, 194, 148) if live else (212, 200, 172), 1.)
    if live: a = ink(ink(a, d.plate(), OCHRE, seed + 5, .90, .45, (-4, 3)), c.plate(), RED, seed, .94, .5, (5, -4))
    else: a = ink(ink(a, d.plate() * .80, (138, 152, 158), seed, .9, .5, (-5, 4)), c.plate(), (176, 160, 118), seed + 5, .85, .45, (-4, 3))
    a = ink(a, b.plate(), INK if live else (30, 36, 46), seed + 1)
    return rub(crease(a, (CW * .02, CH * .80), (CW * .30, CH * .985), .6, 3, seed), seed, .013)

def brass_plate(q, c, L, r, brass):
    """Colour plate for the head of a printed cartridge."""
    y0 = c[1] - L / 2; q.poly([(c[0] - r * 1.14, y0), (c[0] + r * 1.14, y0), (c[0] + r * 1.14, y0 + L * .058), (c[0] - r * 1.14, y0 + L * .058)]); q.poly([(c[0] - r * 1.04, y0 + L * .07), (c[0] + r * 1.04, y0 + L * .07), (c[0] + r * 1.04, y0 + L * brass - L * .008), (c[0] - r * 1.04, y0 + L * brass - L * .008)])

def clear(b, x, y):
    X, Y = 1.05, 1.65
    for r in ([(-X, Y), (X, Y), (X, y), (-X, y)], [(-X, -Y), (X, -Y), (X, -y), (-X, -y)], [(-X, Y), (-x, Y), (-x, -Y), (-X, -Y)], [(X, Y), (x, Y), (x, -Y), (X, -Y)]): b.poly(r, 0)

def halo(b, cx, cy, L, r):
    r *= 1.30; b.poly(cat([(cx - r, cy - L / 2), (cx + r, cy - L / 2), (cx + r, cy + L / 2 - r * .3), (cx + r * .7, cy + L / 2), (cx - r * .7, cy + L / 2), (cx - r, cy + L / 2 - r * .3)], 4), 0)

def card_back(seed=31):
    HX, HY = 1., 1.6; b = Block(CW, CH, CK, (CW / 2, CH / 2)); o = Block(CW, CH, CK, (CW / 2, CH / 2)); b.rng = RNG(seed)
    # bone lines carved out of an oxblood field: lozenge lattice, compass star, central eye
    st = .235
    for i in range(-14, 15):
        for sgn in (1, -1):
            b.line([(i * st - 2 * sgn, -3.2), (i * st, 0), (i * st + 2 * sgn, 3.2)], .013, 255, taper=False)
    for i in range(-9, 10):
        for j in range(-15, 16):
            x, y = i * st / 2 * 1., j * st * .8
            if (i + j) % 2 == 0: b.disc((x, y), .017)
            else: b.poly([(x, y + .030), (x + .018, y), (x, y - .030), (x - .018, y)])
    clear(b, .80, 1.40)
    def star(R, r, n, ph=0., q=b, ink_=255): q.poly([((R if k % 2 == 0 else r) * math.cos(tau * k / (2 * n) + ph), (R if k % 2 == 0 else r) * math.sin(tau * k / (2 * n) + ph)) for k in range(2 * n)], ink_)
    b.disc((0, 0), .715, 0); b.ringd((0, 0), .705, .030); b.ringd((0, 0), .655, .010)
    for k in range(4):                                             # long blades split light / dark
        a = tau * k / 4 + tau / 4; u = np.array((math.cos(a), math.sin(a))); v = np.array((-u[1], u[0])); R = 1.18 if k % 2 == 0 else .645
        b.poly([tuple(u * R * 1.035 + v * 0), tuple(v * .20), tuple(-v * .20)], 0)
        b.poly([tuple(u * R), tuple(v * .165), (0, 0)], 255); o.poly([tuple(u * R), tuple(-v * .165), (0, 0)], 255)
        a += tau / 8; u = np.array((math.cos(a), math.sin(a))); v = np.array((-u[1], u[0])); b.poly([tuple(u * .56), tuple(v * .11), (0, 0)], 255); o.poly([tuple(u * .56), tuple(-v * .11), (0, 0)], 255)
    for i in range(48): a = tau * (i + .5) / 48; b.gouge((.64 * math.cos(a), .64 * math.sin(a)), (.585 * math.cos(a), .585 * math.sin(a)), .020, 255, head=.2)
    b.disc((0, 0), .335, 0); o.disc((0, 0), .335, 0); b.ringd((0, 0), .325, .024)
    e = Block(CW, CH, CK, (CW / 2, CH / 2)); e.rng = RNG(3); eye(e, (0, 0), .235, .165, lashes=False)
    b.im = ImageChops.lighter(b.im, e.im); b.d = ImageDraw.Draw(b.im)
    for sy in (1, -1):                                             # crossed cartridges above and below the medallion
        for ang in (.62, -.62):
            t = Block(CW, CH, CK, (CW / 2, CH / 2)); shell(t, (0, 0), .56, .078, None, False, ribs=3, brass=.33)
            m = Block(CW, CH, CK, (CW / 2, CH / 2)); halo(m, 0, 0, .64, .085)
            f = Block(CW, CH, CK, (CW / 2, CH / 2)); f.poly([(-.12, -.31), (.12, -.31), (.12, .31), (-.12, .31)])
            sh = (0, -sy * 1.03 * b.k)
            pass
    ix, iy = frame(b, HX, HY, .085)
    a = np.ones((CH, CW, 3), np.float32) * (np.array((92, 17, 15), np.float32) / 255) * (.80 + .40 * fbm(CW, CH, 420, 6, seed))[..., None]
    a = ink(a, o.plate(), OCHRE, seed + 2, .85, .5, (3, 3)); a = ink(a, b.plate(), BONE, seed + 1, .92, .55)
    y, x = np.mgrid[0:CH, 0:CW]; e = np.minimum(np.minimum(x, CW - 1 - x), np.minimum(y, CH - 1 - y)) / CW
    a *= (.62 + .38 * smooth(e + (fbm(CW, CH, 90, 4, 5) - .5) * .06, 0, .09))[..., None]
    return rub(crease(a, (CW * .70, CH * .01), (CW * .99, CH * .15), .5, 3, seed), seed, .022, 1.1)

def tarot_eye(seed=51):
    b = Block(CW, CH, CK, (CW / 2, CH / 2)); c = Block(CW, CH, CK, (CW / 2, CH / 2)); o = Block(CW, CH, CK, (CW / 2, CH / 2)); b.rng = RNG(seed)
    rays(b, (0, .05), .50, 2., 36, .13, 255, .5, .80); rays(o, (0, .05), .5, 1.7, 18, .10, 255, .0, 1.); clear(b, .80, 1.40); clear(o, .80, 1.40)
    m = [(.94 * math.cos(t) * .84, .05 + .70 * math.sin(t)) for t in np.linspace(0, tau, 60, endpoint=False)]; b.poly(m, 0); o.poly(m, 0); c.poly([(x * .985, .05 + (y - .05) * .985) for x, y in m], 255)
    b.line(m, .040, closed=True)
    ew, eh = .60, .36; out, grow, r = eye(b, (0, .0), ew, eh); c.poly(out, 0); o.poly(out, 0); o.disc((0, .0 + eh * .02), r * .9, 255)
    # drops of lead
    for i, (x, y, s) in enumerate(((-.0, -.93, .105), (-.30, -.86, .07), (.30, -.86, .07))):
        d = [(x, y + s * 1.9), (x + s * .62, y + s * .35), (x + s * .72, y - s * .35), (x, y - s), (x - s * .72, y - s * .35), (x - s * .62, y + s * .35)]
        b.blob([(x + (px - x) * 1.45, y + (py - y) * 1.35) for px, py in d], 0); o.blob([(x + (px - x) * 1.45, y + (py - y) * 1.35) for px, py in d], 0); b.blob(d); b.gouge((x - s * .38, y + s * .45), (x - s * .28, y - s * .55), s * .26, 0)
    for x in (-.42, 0, .42):
        b.disc((x, 1.06), .115, 0); o.disc((x, 1.06), .115, 0); b.disc((x, 1.06), .062); rays(b, (x, 1.06), .070, .118, 10, .026)
    frame(b, 1., 1.6, .085); a = paper(CW, CH, seed, (222, 198, 152)); a = ink(a, o.plate(), OCHRE, seed, .85, .5, (-4, 3)); a = ink(a, c.plate(), RED, seed + 3, .92, .5, (5, -4)); a = ink(a, b.plate(), INK, seed + 1)
    return rub(crease(a, (CW * .60, CH * .985), (CW * .985, CH * .82), .7, 3, seed), seed, .020)

def tarot_moon(seed=61):
    b = Block(CW, CH, CK, (CW / 2, CH / 2)); o = Block(CW, CH, CK, (CW / 2, CH / 2)); b.rng = RNG(seed)
    b.poly([(-.80, 1.4), (.80, 1.4), (.80, -1.4), (-.80, -1.4)])
    for i in range(150):                                           # night sky cut with short strokes
        x, y = b.rng.uniform(-.78, .78), b.rng.uniform(-1.38, 1.38); a = math.atan2(y - .2, x) + 1.57; L = b.rng.uniform(.06, .14); b.gouge((x, y), (x + L * math.cos(a), y + L * math.sin(a)), .013, 0)
    b.disc((0, .25), .60, 0); o.disc((0, .25), .575, 255); b.disc((.24, .33), .47, 255); o.disc((.24, .33), .485, 0)
    for i in range(22): a = 2.0 + i * .135; b.gouge((.57 * math.cos(a), .25 + .57 * math.sin(a)), (.40 * math.cos(a) - .03, .25 + .40 * math.sin(a)), .030, 255, head=.15)
    for (x, y, s) in ((.30, .42, .15), (.52, .05, .08), (.10, .12, .07), (-.55, 1.1, .10), (.5, 1.12, .08), (0, 1.02, .06)): star5(b, x, y, s, 0)
    for k in range(4):
        y = -.62 - k * .20; pts = [(x, y + .055 * math.sin(x * 9 + k * 1.7)) for x in np.linspace(-.76, .76, 60)]; b.line(pts, .050, 0)
    frame(b, 1., 1.6, .085); a = paper(CW, CH, seed, (205, 184, 142)); a = ink(a, o.plate(), OCHRE, seed, .9, .5, (4, 3)); return rub(ink(a, b.plate(), (24, 30, 40), seed + 1), seed, .022)

def star5(b, x, y, s, ink_=255, n=8):
    b.poly([(x + (s if k % 2 == 0 else s * .30) * math.cos(tau * k / (2 * n) + .39), y + (s if k % 2 == 0 else s * .30) * math.sin(tau * k / (2 * n) + .39)) for k in range(2 * n)], ink_)

def tarot_skull(seed=71):
    b = Block(CW, CH, CK, (CW / 2, CH / 2)); c = Block(CW, CH, CK, (CW / 2, CH / 2)); b.rng = RNG(seed)
    rays(c, (0, .2), .4, 2., 40, .12, 255, 0, .9); clear(c, .80, 1.40); sil = skull(b, (0, .25), .66); c.poly(sil, 0)
    for sgn in (1, -1):
        p = [(-.62 * sgn, -.62), (.62 * sgn, -1.12)]; b.line([p[0], tuple((np.array(p[0]) + p[1]) / 2), p[1]], .17, 255, False); b.line([p[0], tuple((np.array(p[0]) + p[1]) / 2), p[1]], .115, 0, False)
        for q in p:
            for dy in (.06, -.06): b.disc((q[0] + math.copysign(.03, q[0]), q[1] + dy), .092); b.disc((q[0] + math.copysign(.03, q[0]), q[1] + dy), .064, 0)
    frame(b, 1., 1.6, .085); a = paper(CW, CH, seed, (212, 188, 146)); a = ink(a, c.plate(), RED, seed, .9, .5, (4, 3)); return rub(ink(a, b.plate(), INK, seed + 1), seed, .022)

def label(seed=81):
    """Pharmacy label: skull, crossed bones, red band. 900 x 700."""
    W, H, K = 900, 700, 350; b = Block(W, H, K, (W / 2, H / 2)); c = Block(W, H, K, (W / 2, H / 2)); X, Y = W / 2 / K, H / 2 / K; b.rng = RNG(seed)
    for sgn in (1, -1):
        p, q = np.array((-.80 * sgn, .52)), np.array((.80 * sgn, -.52)); b.line([tuple(p), tuple((p + q) / 2), tuple(q)], .17, 255, False); b.line([tuple(p), tuple((p + q) / 2), tuple(q)], .110, 0, False)
        for e in (p, q):
            u = (e - (p + q) / 2); u /= np.linalg.norm(u); v = np.array((-u[1], u[0]))
            for s in (1, -1): b.disc(tuple(e + u * .035 + v * s * .075), .100); b.disc(tuple(e + u * .035 + v * s * .075), .068, 0)
        for i in range(9):
            t = .16 + .08 * i; m = p + (q - p) * t; b.gouge(tuple(m + (0, -.045)), tuple(m + (0.03, -.005)), .022)
    m = Block(W, H, K, (W / 2, H / 2)); sil = skull(m, (0, .03), .80); b.poly([(x * 1.06, .03 + (y - .03) * 1.05) for x, y in sil], 0); b.im = ImageChops.lighter(b.im, m.im); b.d = ImageDraw.Draw(b.im)
    frame(b, X, Y, .075, .012, False)
    for s in (1, -1): c.poly([(-X + .13, s * (Y - .15)), (X - .13, s * (Y - .15)), (X - .13, s * (Y - .215)), (-X + .13, s * (Y - .215))])
    a = paper(W, H, seed, (216, 196, 154), 1.3); a = ink(a, c.plate(), RED, seed, .9, .6, (2, 2)); a = ink(a, b.plate(1.2), INK, seed + 1)
    return rub(crease(a, (W * .1, H * .9), (W * .85, H * .72), .5, 2.5, seed), seed, .016)

def scrap(seed=91):
    """Torn page of a gunsmith's catalogue: a cartridge in a sunburst and, below it, a chart of buckshot sizes. RGBA 960 x 1200."""
    W, H, K = 960, 1200, 450; b = Block(W, H, K, (W / 2, H * .36)); c = Block(W, H, K, (W / 2, H * .36)); b.rng = RNG(seed)
    for i in range(40):
        t = tau * i / 40; r0, r1 = .43, (.66 if i % 2 else .57); b.gouge((r0 * math.cos(t), r0 * math.sin(t)), (r1 * math.cos(t), r1 * math.sin(t)), .026, 255, head=.3)
    b.ringd((0, 0), .405, .016); b.ringd((0, 0), .375, .006); halo(b, 0, 0, .74, .14)
    b2 = Block(W, H, K, (W / 2, H * .36)); shell(b2, (0, 0), .69, .142, c, False, ribs=7, brass=.34); b.im = ImageChops.lighter(b.im, b2.im); b.d = ImageDraw.Draw(b.im)
    for sx in (1, -1): b.line([(sx * .205, -.34), (sx * .205, 0), (sx * .205, .34)], .009, 255, False); [b.line([(sx * .175, y), (sx * .205, y), (sx * .235, y)], .009, 255, False) for y in (.34, -.34)]
    y = -1.20                                                       # chart: five pellets, hatched, on a double rule
    for i, r in enumerate((.050, .066, .084, .104, .126)):
        x = -.66 + i * .325; b.disc((x, y + r), r * 1.10); b.disc((x, y + r), r * .93, 0); n = 5 + i
        for j in range(n): q = (j + .5) / n; yy = y + r * (1.75 - 1.6 * q); w = math.sqrt(max(0, 1 - ((yy - y - r) / (r * .93)) ** 2)) * r * .93; b.gouge((x + w, yy), (x + w * (.2 - .75 * q), yy), r * .15, 255, head=.1)
    for q, tk in ((-.035, .016), (-.075, .007)): b.line([(-.84, y + q), (0, y + q), (.84, y + q)], tk, 255, False)
    b.line([(-.84, -.86), (0, -.86), (.84, -.86)], .007, 255, False)
    a = paper(W, H, seed, (222, 202, 160), 1.1); brass_plate(o_ := Block(W, H, K, (W / 2, H * .36)), (0, 0), .69, .142, .34); a = ink(a, o_.plate(), OCHRE, seed + 4, .8, .4, (-2, 1)); a = ink(a, c.plate() * .85, (150, 52, 36), seed, .9, .4, (2, 2)); a = ink(a, b.plate(1.0), INK, seed + 1)
    y, x = np.mgrid[0:H, 0:W]; u, v = (x / W * 2 - 1), (1 - y / H * 2); r = np.maximum(np.abs(u) * .98, np.abs(v)) + (fbm(W, H, 170, 6, seed + 3, .62) - .5) * .26; al = smooth(.89 - r, 0, .012)
    rim = smooth(r, .83, .89)[..., None]; a = a * (1 - rim * .5) + np.array((.90, .84, .70)) * rim * .5
    return np.dstack([a, al])

def word(b, txt, cx, cy, w, h, ink_=255, font='NewRocker-Regular.ttf', grow=0, dx=0., dy=0.):
    """Lettering of the house (New Rocker, OFL, assets/fonts) fitted into a w x h box on a plate."""
    f = ImageFont.truetype(os.path.join(ROOT, 'assets', 'fonts', font), 600); x0, y0, x1, y1 = f.getbbox(txt); m = Image.new('L', (x1 - x0, y1 - y0), 0); ImageDraw.Draw(m).text((-x0, -y0), txt, 255, f)
    m = m.resize((round(w * b.k), round(h * b.k)), Image.LANCZOS)
    if grow: g = round(grow * b.k) | 1; q = Image.new('L', (m.width + 2 * g, m.height + 2 * g), 0); q.paste(m, (g, g)); m = q.filter(ImageFilter.MaxFilter(g)) if g < 40 else q
    x, y = b.p((cx + dx, cy + dy)); b.im.paste(ink_, (round(x - m.width / 2), round(y - m.height / 2)), m); b.d = ImageDraw.Draw(b.im)

def matchbox(seed=101):
    """Label of the bar's matches: the eye of the house inside a rising sun, CHUMBO on a red ribbon. 1260 x 820, very handled."""
    W, H, K = 1260, 820, 410; B = lambda: Block(W, H, K, (W / 2, H / 2)); b, c, o = B(), B(), B(); X, Y = W / 2 / K, H / 2 / K; b.rng = RNG(seed); cy = .27
    n = 26
    for i in range(n):                                             # beams reach the frame, every other one inked in ochre
        a0, a1 = tau * i / n, tau * (i + .5) / n; o.poly([(.3 * math.cos(a0), cy + .3 * math.sin(a0)), (3 * math.cos(a0), cy + 3 * math.sin(a0)), (3 * math.cos(a1), cy + 3 * math.sin(a1)), (.3 * math.cos(a1), cy + .3 * math.sin(a1))])
        for a in (a0, a1): b.gouge((.66 * math.cos(a), cy + .66 * math.sin(a)), (1.75 * math.cos(a), cy + 1.75 * math.sin(a)), .030, 255, head=.08)
    for k in range(20):                                            # flames of the sun, long and short
        a = tau * k / 20 + tau / 40; R = .715 if k % 2 else .80; u = np.array((math.cos(a), math.sin(a))); v = np.array((-u[1], u[0])); q = np.array((0, cy))
        for pl, g in ((b, 1.), (o, None), (c, .72)):
            t = 1. if g is None else g; pl.poly([tuple(q + u * R * (1.05 if g == 1. else .985)), tuple(q + u * .5 + v * .105 * t), tuple(q + u * .5 - v * .105 * t)], 0 if g is None else 255)
        b.poly([tuple(q + u * R * .955), tuple(q + u * .5 + v * .080), tuple(q + u * .5 - v * .080)], 0)
    for pl in (b, o): pl.disc((0, cy), .575, 0)
    b.disc((0, cy), .585); b.disc((0, cy), .548, 0); c.disc((0, cy), .552); o.disc((0, cy), .60, 0)
    e = B(); e.rng = RNG(3); out, grow, r = eye(e, (0, cy - .03), .455, .245); c.poly(out, 0); b.im = ImageChops.lighter(b.im, e.im); b.d = ImageDraw.Draw(b.im); o.disc((0, cy - .03), r * .88, 255)
    y0, y1 = -.875, -.335; rb = [(-1.36, y0 + .02), (-.7, y0 - .012), (0, y0 - .02), (.7, y0 - .012), (1.36, y0 + .02), (1.36, y1 + .02), (.7, y1 - .012), (0, y1 - .02), (-.7, y1 - .012), (-1.36, y1 + .02)]
    for pl in (b, c, o): pl.poly([(x * 1.03, (y - (y0 + y1) / 2) * 1.10 + (y0 + y1) / 2) for x, y in rb], 255 if pl is b else 0)
    b.poly(rb, 0); c.poly(rb, 255); word(c, 'CHUMBO', 0, (y0 + y1) / 2 - .008, 2.42, .400, 0); word(b, 'CHUMBO', 0, (y0 + y1) / 2 - .008, 2.42, .400, 255, dx=.020, dy=-.022)
    m = B(); word(m, 'CHUMBO', 0, (y0 + y1) / 2 - .008, 2.42, .400); b.im = ImageChops.subtract(b.im, m.im); b.d = ImageDraw.Draw(b.im)
    clear(b, X - .065, Y - .065) if False else None; frame(b, X, Y, .035, .016, True, .050); fr = B(); fr.poly([(-X, -Y), (X, -Y), (X, Y), (-X, Y)]); fr.poly([(-X + .045, -Y + .045), (X - .045, -Y + .045), (X - .045, Y - .045), (-X + .045, Y - .045)], 0); o.im = ImageChops.subtract(o.im, fr.im)
    a = paper(W, H, seed, (232, 206, 150), 1.15); a = ink(a, o.plate(), (214, 142, 34), seed, .92, .5, (-3, 2)); a = ink(a, c.plate(), (158, 26, 18), seed + 3, .95, .55, (3, -2)); a = ink(a, b.plate(1.2), INK, seed + 1, .97, .6)
    a = crease(a, (W * .02, H * .30), (W * .33, H * .99), .75, 3.2, seed); a = crease(a, (W * .72, 0), (W * .995, H * .36), .65, 2.8, seed + 4); a = crease(a, (W * .52, H * .0), (W * .56, H * 1.), .28, 2., seed + 7)
    y, x = np.mgrid[0:H, 0:W]; d = np.hypot((x - W * .80), (y - H * .70)) / H                                          # ring left by a wet glass
    rg = smooth(.030 - np.abs(d - .40 - .012 * (fbm(W, H, 200, 3, seed + 60) - .5)), 0, .022) * (.35 + .65 * fbm(W, H, 120, 4, seed + 61)); a = a * (1 - (.34 * rg)[..., None] * np.array((.45, .75, 1.)))
    return rub(a, seed, .026, 1.25)

def striker(seed=111):
    """Side of the matchbox: brown phosphorus dots on paper, polished where matches were struck. 1200 x 260."""
    W, H = 1200, 260; y, x = np.mgrid[0:H, 0:W].astype(np.float32); s = 13.; row = np.floor(y / (s * .866)); dx = ((x + (row % 2) * s / 2) / s) % 1 - .5; dy = (y / (s * .866)) % 1 - .5
    dot = smooth(.43 - np.hypot(dx, dy * .866), 0, .10); wear_ = fbm(W, H, 150, 5, seed); a = np.zeros((H, W, 3), np.float32) + np.array((.52, .27, .19)); a = a * (1 - dot[..., None] * .55) * (.80 + .4 * fbm(W, H, 40, 4, seed + 2))[..., None]
    b = Block(W, H, H / 2, (W / 2, H / 2)); b.rng = RNG(seed)
    for i in range(70):                                            # strikes: long pale streaks, dense in the middle
        cx, cy = b.rng.normal(.3, 1.9), b.rng.normal(0, .42); L = b.rng.uniform(.5, 1.7); t = b.rng.normal(0, .10); b.gouge((cx - L / 2 * math.cos(t), cy - L / 2 * math.sin(t)), (cx + L / 2 * math.cos(t), cy + L / 2 * math.sin(t)), b.rng.uniform(.018, .060), int(b.rng.uniform(70, 230)), head=.15)
    k = np.clip(b.plate(1.) * (.35 + .9 * fbm(W, H, 9, 3, seed + 5)), 0, 1)[..., None] * .95; a = a * (1 - k) + np.array((.86, .70, .55)) * k
    m = smooth(np.minimum(y, H - 1 - y), 13, 17)[..., None]; pa = paper(W, H, seed, (206, 176, 126), 1.4); a = pa * (1 - m) + a * m; return rub(a, seed, .012, .9)

def stamp_live(seed=95):
    """Small sunburst printed on the live hull (white on black, 400 x 400)."""
    W = 400; b = Block(W, W, W / 2, (W / 2, W / 2)); b.rng = RNG(seed); rays(b, (0, 0), .50, .96, 16, .17, 255, 0, .72); b.disc((0, 0), .42); b.disc((0, 0), .31, 0); b.disc((0, 0), .19); return b.plate(1.0)

def lime(seed=5):
    """Cut face of a lime, 700 x 700 RGBA."""
    W = 700; y, x = np.mgrid[0:W, 0:W]; u, v = (x / W * 2 - 1), (1 - y / W * 2); r = np.hypot(u, v); t = np.arctan2(v, u); n = 10
    t2 = t + (fbm(W, W, 200, 3, seed) - .5) * .22; s = np.abs(((t2 / tau * n) % 1) - .5) * 2          # 1 at membranes
    mem = smooth(s * r, r - .075 - .012, r - .035 - .012 * r); pulp = fbm(W, W, 26, 4, seed + 1)
    ang = ((t2 / tau * n) % 1 - .5); cells = np.sin((r * 26 + np.abs(ang) * 9 + pulp * 7)) * .5 + .5; ray = np.sin(ang * 70 + pulp * 9) * .5 + .5
    c = np.zeros((W, W, 3), np.float32) + np.array((.56, .70, .22)); c *= (.62 + .38 * (cells * .5 + ray * .5))[..., None]; c = c * (1 - .28 * smooth(pulp, .5, .8)[..., None]) + np.array((.10, .12, .02)) * (.5 * smooth(pulp, .55, .75))[..., None]
    w = np.array((.84, .88, .62)); k = np.clip(mem + smooth(r, .82, .86) + smooth(.10 - r, 0, .05), 0, 1)[..., None]; c = c * (1 - k) + w * k
    k = smooth(r, .925, .955)[..., None]; c = c * (1 - k) + np.array((.16, .36, .05)) * k
    h = (1 - k[..., 0]) * (.5 + .3 * cells * (1 - mem) - .15 * mem)
    return np.dstack([c, smooth(1. - r, 0, .01)]), h

# ---------------------------------------------------------------- coin relief (height maps, 0..1)
def smax(a, b, k): h = np.clip(.5 + .5 * (a - b) / k, 0, 1); return b * (1 - h) + a * h + k * h * (1 - h)
def smin(a, b, k): return -smax(-a, -b, k)

def coin_base(N, seed):
    y, x = np.mgrid[0:N, 0:N]; u, v = (x + .5) / N * 2 - 1, 1 - (y + .5) / N * 2; r = np.hypot(u, v); t = np.arctan2(v, u)
    h = np.zeros((N, N)); h = np.maximum(h, .80 * smooth(r, .905, .93) * smooth(1.0 - r, 0., .02))                # rim
    n = 64; a = (t / tau * n) % 1 - .5; bd = np.hypot((r - .845), a * tau / n * .845); h = np.maximum(h, .55 * np.sqrt(np.clip(1 - (bd / .030) ** 2, 0, 1)))   # beads
    h = np.maximum(h, .30 * np.exp(-((r - .785) / .009) ** 2)); return u, v, r, t, h

def ell(u, v, cx, cy, rx, ry, h, rot=0.):
    c, s = math.cos(rot), math.sin(rot); a, b = u - cx, v - cy; return h * np.sqrt(np.clip(1 - ((a * c + b * s) / rx) ** 2 - ((-a * s + b * c) / ry) ** 2, 0, 1))

def coin_skull(N=1024):
    u, v, r, t, h = coin_base(N, 1); U, V = u / .76, (v - .015) / .76; au = np.abs(U)
    s = ell(U, V, 0, .24, .74, .72, .95); s = smax(s, ell(U, V, 0, -.10, .60, .52, .80), .10)                # cranium, face
    s = smax(s, ell(au, V, .43, -.17, .20, .13, .78, -.45), .09); s = smax(s, ell(U, V, 0, -.50, .37, .36, .74), .08)      # cheekbones, muzzle
    s = smax(s, ell(U, V, 0, -.80, .34, .19, .62), .06)                                                         # chin
    brow = ell(au, V, .30, .16, .30, .11, .98, -.16); s = smax(s, brow * (s > .02), .06)
    s -= .85 * smooth(1 - ((au - .30) / .205) ** 2 - ((V + .055 + .10 * (au - .3)) / .195) ** 2, 0., .55)      # sockets
    nose = 1 - ((au - .035 - .03 * smooth(-V, .15, .33)) / (.030 + .075 * smooth(-V, .12, .34))) ** 2 - ((V + .27) / .135) ** 2; s -= .62 * smooth(nose, 0, .5)
    s -= .34 * smooth(1 - ((au - .53) / .085) ** 2 - ((V + .43) / .12) ** 2, 0, .8)                              # cheek hollows
    tooth = np.abs(((U + .5) / .092) % 1 - .5) * 2; band = smooth(V, -.76, -.72) * smooth(-V, .46, .50) * (au < .37); s -= .30 * band * smooth(tooth, .70, .98)
    s -= .34 * np.exp(-((V + .615 + .03 * au) / .016) ** 2) * (au < .38); s = np.maximum(s, 0)
    cr = np.abs(U - .18 - .05 * np.sin(V * 21) - .02 * np.sin(V * 47)) + np.clip(.42 - V, 0, 1) * 3; s -= .22 * np.exp(-(cr / .014) ** 2) * (s > .2)   # hairline crack
    # laurel of leaves replaced by crossed cartridges and stars around the field
    f = np.zeros_like(h)
    for k in range(18):
        a = tau * k / 18 + tau / 36
        if abs(math.sin(a)) > .93: continue
        cx, cy = .69 * math.cos(a), .69 * math.sin(a); q = np.hypot(u - cx, v - cy); an = np.arctan2(v - cy, u - cx); f = np.maximum(f, .34 * np.clip(1 - q / (.030 * (1 + .35 * np.cos(5 * an))), 0, 1) ** .5)
    return finish_relief(np.maximum(np.maximum(h, f * (s < .02)), s * .98), r, 5)

def coin_lead(N=1024):
    """Obverse: the round itself, standing in a sunburst."""
    u, v, r, t, h = coin_base(N, 2)
    ray = np.clip(1 - np.abs(((t / tau * 32) % 1) - .5) * 2 / .72, 0, 1) * smooth(r, .30, .40) * smooth(.755 - r, 0, .02); f = .20 * ray ** .7
    w = .205; yb, yt = -.52, .62; body = (v > yb) & (v < .16); prof = np.where(v < .16, w, w * np.sqrt(np.clip(1 - (np.maximum(v - .16, 0) / (yt - .16)) ** 2.3, 0, 1)))
    d = np.clip(1 - (u / np.maximum(prof, 1e-4)) ** 2, 0, 1); s = .95 * np.sqrt(d) * (v > yb) * (v < yt)
    groove = lambda y0, w_, k: k * np.exp(-((v - y0) / w_) ** 2)
    s = s * (1 - groove(-.40, .018, .55) - groove(-.46, .008, .2) - groove(.15, .012, .45) - groove(.06, .010, .28) - groove(.02, .010, .28))
    rim = .97 * np.sqrt(np.clip(1 - (u / (w * 1.18)) ** 2, 0, 1)) * (v > yb - .06) * (v < yb); s = np.maximum(s, rim)
    knock = (np.abs(u) < w * 1.32) & (v > yb - .10) & (v < yt + .04); mask = smooth(1 - np.maximum(np.abs(u) / (prof + .05), 0), 0, .1) * knock
    f = f * (1 - mask); return finish_relief(np.maximum(np.maximum(h, f), s), r, 9)

def finish_relief(h, r, seed):
    N = h.shape[0]; im = gblur(h, N / 640)
    im = im * .94 + .06 * fbm(N, N, 90, 5, seed); hi = np.clip(im - .80, 0, 1); im = im - hi * .55                              # worn high points
    rng = RNG(seed); y, x = np.mgrid[0:N, 0:N]
    for _ in range(26):                                             # dings
        cx, cy, q = rng.random() * N, rng.random() * N, rng.uniform(.006, .016) * N; im = im - .16 * rng.random() * np.exp(-((x - cx) ** 2 + (y - cy) ** 2) / q ** 2)
    return im

# ---------------------------------------------------------------- flat decals
def crack(seed, N=1024, spokes=15):
    """Shattered glass, white on alpha: crushed centre with a clear hole, radial fractures that branch and thin out, broken
    concentric rings, and facets that each tilt a little, so every shard catches the light with its own gradient."""
    rng = RNG(seed); S = 2; M = N * S; L = Image.new('L', (M, M), 0); d = ImageDraw.Draw(L); HL = Image.new('L', (M, M), 0); hd = ImageDraw.Draw(HL); T = Image.new('L', (M, M), 0); td = ImageDraw.Draw(T); ID = Image.new('I', (M, M), 0); idd = ImageDraw.Draw(ID)
    c = np.array((M * (.5 + rng.uniform(-.025, .025)), M * (.5 + rng.uniform(-.025, .025)))); ang = np.sort((np.arange(spokes) + rng.uniform(-.38, .38, spokes)) / spokes * tau); R = np.geomspace(.022, .84, 11) * M
    lens = [rng.uniform(.46, .90) * M if rng.random() > .36 else rng.uniform(.20, .40) * M for _ in ang]; ray = []
    for a in ang:
        p = [c + 0]; q = a
        for i, rr in enumerate(R): q += rng.normal(0, .022 + .010 * i / 10); p.append(c + rr * np.array((math.cos(q), math.sin(q))))
        ray.append(p)
    def seg(a, b, w0, w1, ink=255, dr=d):
        n = b - a; l = np.linalg.norm(n)
        if l < 1: return
        n = np.array((-n[1], n[0])) / l; dr.polygon([tuple(a + n * w0), tuple(b + n * w1), tuple(b - n * w1), tuple(a - n * w0)], fill=ink)
    def rough(a, b, w0, w1, n=5, j=.012, ink=255, dr=d):            # fracture line with small steps
        q = a; L_ = np.linalg.norm(b - a); m = np.array((-(b - a)[1], (b - a)[0])) / max(L_, 1)
        for i in range(1, n + 1): z = a + (b - a) * i / n + (m * rng.normal(0, j) * L_ if i < n else 0); seg(q, z, w0 + (w1 - w0) * (i - 1) / n, w0 + (w1 - w0) * i / n, ink, dr); q = z
    cells = [(0, 0, 0, 0, 1)]
    for i in range(spokes):
        A, B = ray[i], ray[(i + 1) % spokes]; reach = min(lens[i], lens[(i + 1) % spokes])
        for k in range(1, len(R)):
            if R[k - 1] > reach: break
            split = rng.uniform(.35, .65); m0, m1 = A[k] + (B[k] - A[k]) * split, A[k + 1] + (B[k + 1] - A[k + 1]) * split
            for quad in (((A[k], A[k + 1], m1, m0), (m0, m1, B[k + 1], B[k])) if k > 3 and rng.random() < .45 else ((A[k], A[k + 1], B[k + 1], B[k]),)):
                g = sum(quad) / 4; t = rng.random() * tau; sz = np.linalg.norm(quad[1] - quad[0]) + 1; amp = rng.uniform(.0, 1.) ** 2.2 * (.42 - .026 * k); idd.polygon([tuple(q) for q in quad], fill=len(cells)); cells.append((g[0], g[1], math.cos(t) * amp / sz, math.sin(t) * amp / sz, amp))
                if len(quad) and k > 3 and amp > .10: rough(quad[2], quad[3], 1.1, 1.3, 3, .01, 150, hd)
    for i, (p, ln) in enumerate(zip(ray, lens)):
        for k in range(len(p) - 1):
            r0, r1 = (np.linalg.norm(p[k] - c) if k else 0), np.linalg.norm(p[k + 1] - c)
            if r0 > ln: break
            f0, f1 = max(0, 1 - r0 / ln), max(0, 1 - r1 / ln); rough(p[k], p[k + 1], .7 + 2.5 * f0 ** 1.1, .5 + 2.5 * f1 ** 1.1, 4, .010)
            if k > 2 and rng.random() < .50:
                a = math.atan2(*(p[k + 1] - p[k])[::-1]) + rng.choice((-1, 1)) * rng.uniform(.22, .60); q = p[k]; l = rng.uniform(.05, .22) * M
                for j in range(5): z = q + l / 5 * np.array((math.cos(a), math.sin(a))); seg(q, z, 1.9 * (1 - j / 5) + .4, 1.9 * (1 - (j + 1) / 5) + .35); q = z; a += rng.normal(0, .14)
            if k > 1 and rng.random() < .60:                        # hairline running beside the main fracture
                o = np.array((-(p[k + 1] - p[k])[1], (p[k + 1] - p[k])[0])) * rng.uniform(-.10, .10); rough(p[k], p[k + 1] + o, .9, .5, 4, .014, 130, hd)
    for k in range(1, 9):                                           # rings sag towards the hole
        for i in range(spokes):
            j = (i + 1) % spokes
            if R[k - 1] > min(lens[i], lens[j]) * .92 or rng.random() > (.97 if k < 5 else .80 - .07 * k): continue
            e0, e1 = rng.uniform(0, .20, 2); A = ray[i][k] + (ray[i][k + 1] - ray[i][k]) * e0; B = ray[j][k] + (ray[j][k + 1] - ray[j][k]) * e1; m = (A + B) / 2; m += (c - m) * rng.uniform(.02, .09); w = 1.9 - .13 * k; rough(A, m, w * .6, w, 3, .012); rough(m, B, w, w * .4, 3, .012)
    for _ in range(260):                                            # crushed glass
        a, rr = rng.random() * tau, abs(rng.normal(0, .030)) * M + .010 * M; p = c + rr * np.array((math.cos(a), math.sin(a))); s = rng.uniform(.0015, .0075) * M; td.polygon([tuple(p + s * rng.uniform(.4, 1.) * np.array((math.cos(z), math.sin(z)))) for z in np.sort(rng.random(4) * tau)], fill=int(rng.uniform(50, 235)))
    C = np.array(cells, np.float32); idm = np.asarray(ID, np.int32)[::S, ::S]; y, x = np.mgrid[0:N, 0:N].astype(np.float32); q = C[idm]
    F = np.where(idm > 0, np.clip(q[..., 4] * .38 + (x * S - q[..., 0]) * q[..., 2] * .55 + (y * S - q[..., 1]) * q[..., 3] * .55, 0, .5), 0); F = gblur(F, .7)
    L, HL, T = (np.asarray(i.resize((N, N), Image.LANCZOS), np.float32) / 255 for i in (L, HL, T)); r = np.hypot(x - c[0] / S, y - c[1] / S) / N; g = fbm(N, N, 5, 2, seed)
    hole = smooth(.0155 - r + (g - .5) * .012, 0, .004); bloom = gblur(L, 7)
    a = np.clip(L * (.62 + .38 * smooth(.42 - r, 0, .4)) + HL * .42 + F * (.85 + .3 * (g - .5)) + T * .80 + bloom * .42 + .16 * np.exp(-(r / .050) ** 2), 0, 1); a = a * (1 - hole) + hole * .94
    rgb = np.ones((N, N, 3), np.float32) * np.array((.88, .955, 1.)) * (.84 + .16 * np.clip(L + T, 0, 1))[..., None]; rgb = rgb * (1 - hole[..., None]) + np.array((.015, .02, .025)) * hole[..., None]
    return np.dstack([rgb, a])

def blood(seed, N=512):
    """Stylised spatter, closer to spilled lacquer than to gore: flat pools with a rounded rim, near-black oxblood, one cold
    light from the top. The direction of the hit gives it a reading: heavy side, long arms, fine spray."""
    rng = RNG(seed); S = 2; M = N * S; f = np.zeros((M, M), np.float32)
    def drop(cx, cy, r, sx=1., rot=0., k=1.):
        R = 2.0 * r * max(1, sx); x0, x1 = int(max(0, (cx - R + 1) / 2 * M)), int(min(M, (cx + R + 1) / 2 * M) + 1); y0, y1 = int(max(0, (1 - cy - R) / 2 * M)), int(min(M, (1 - cy + R) / 2 * M) + 1)
        if x1 <= x0 or y1 <= y0: return
        y, x = np.mgrid[y0:y1, x0:x1].astype(np.float32); u, v = x / M * 2 - 1 - cx, 1 - y / M * 2 - cy; c, s = math.cos(rot), math.sin(rot); q = ((u * c + v * s) / (r * sx)) ** 2 + ((-u * s + v * c) / r) ** 2; f[y0:y1, x0:x1] += k * np.exp(-q * 1.3) * (q < 4)
    d0 = rng.uniform(0, tau)
    for _ in range(20): a = rng.random() * tau; q = abs(rng.normal(0, .125)); drop(q * math.cos(a) - .06 * math.cos(d0), q * math.sin(a) - .06 * math.sin(d0), rng.uniform(.045, .125), 1, 0, .62)
    for i in range(58):                                             # arms: neck thins out, ends in a bead that let go
        a = d0 + rng.normal(0, .80) if rng.random() < .50 else rng.random() * tau; al = max(0, math.cos(a - d0)); L = rng.uniform(.17, .40) + .50 * al * rng.random() ** 1.6; r = rng.uniform(.009, .026) * (1.25 - L * .7)
        for t in np.linspace(.15, 1, 16): drop(L * t * math.cos(a), L * t * math.sin(a), r * (1.9 - 1.5 * t), 1.7, a, .60 * (1 - .40 * t))
        drop(L * math.cos(a), L * math.sin(a), r * rng.uniform(1.1, 1.8), 1.4, a, .95)
        for j in range(int(rng.uniform(0, 3.4))): q = L + rng.uniform(.05, .10) * (j + 1); drop(min(.95, q) * math.cos(a), min(.95, q) * math.sin(a), r * (.75 - .18 * j), 1.7, a, 1.)
    for _ in range(90): a = d0 + rng.normal(0, 1.2); L = rng.uniform(.30, .95); drop(L * math.cos(a), L * math.sin(a), rng.uniform(.0035, .0125), rng.uniform(1.1, 2.4), a, 1.)
    f += (fbm(M, M, 70, 5, seed) - .5) * .34 * np.clip(f, 0, 1); al = smooth(f, .39, .45); e = np.clip(f - .39, 0, 4)
    h = gblur((1 - np.exp(-e * 5.5)) * .30 + .02 * fbm(M, M, 160, 3, seed + 4) * al, 2.6); gy, gx = np.gradient(h * 60); n = np.dstack([-gx, gy, np.ones_like(h)]); n /= np.linalg.norm(n, axis=-1, keepdims=True)
    l = np.array((-.10, .66, .74)); l /= np.linalg.norm(l); hv = l + (0, 0, 1); hv /= np.linalg.norm(hv); df = np.clip(n @ l, 0, 1); sp = np.clip(n @ hv, 0, 1) ** 70; low = np.clip(n @ np.array((.1, -.80, .59)), 0, 1) ** 10
    flat = smooth(n[..., 2], .985, .9995); sheen = flat * smooth(fbm(M, M, 300, 3, seed + 6), .50, .66) * .010      # broad, uneven reflection on the pool
    depth = smooth(e, .02, .45); body = np.array((.185, .011, .008)) * (1 - .66 * depth[..., None]) * (.30 + .85 * df)[..., None] * (.80 + .40 * fbm(M, M, 90, 4, seed + 1))[..., None]
    c = body + (sp * (1 - .75 * flat) * .62)[..., None] * np.array((1, .84, .76)) + sheen[..., None] * np.array((1, .62, .52)) + (low * .035)[..., None] * np.array((.55, .60, 1.))
    c = np.where(c <= .0031308, c * 12.92, 1.055 * np.clip(c, 1e-6, 1) ** (1 / 2.4) - .055); o = np.dstack([c, al * (.86 + .12 * depth)])
    im = Image.fromarray((np.clip(o, 0, 1) * 255).astype(np.uint8), 'RGBA').resize((N, N), Image.LANCZOS); return np.asarray(im, np.float32) / 255

JOBS = dict(matchbox=lambda: save('matchbox', matchbox()), striker=lambda: save('striker', striker()), card_live=lambda: save('card_live', card_face('live', 11)), card_blank=lambda: save('card_blank', card_face('blank', 21)), card_back=lambda: save('card_back', card_back()),
            tarot_eye=lambda: save('tarot_eye', tarot_eye()), tarot_moon=lambda: save('tarot_moon', tarot_moon()), tarot_skull=lambda: save('tarot_skull', tarot_skull()),
            label=lambda: save('label', label()), stamp_live=lambda: save('stamp_live', stamp_live()), scrap=lambda: save('scrap', scrap()), lime=lambda: (save('lime', lime()[0]), save16('lime_h', lime()[1])),
            coin=lambda: (save16('coin_skull_h', coin_skull()), save16('coin_lead_h', coin_lead())),
            crack_1=lambda: save('decal_crack_1', crack(4, spokes=15)), crack_2=lambda: save('decal_crack_2', crack(12, spokes=19)),
            blood_1=lambda: save('decal_blood_1', blood(3)), blood_2=lambda: save('decal_blood_2', blood(8)), blood_3=lambda: save('decal_blood_3', blood(14)))
if __name__ == '__main__':
    for n in (sys.argv[1:] or JOBS): JOBS[n]()

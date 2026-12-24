"""Corda: the coiled tug rope (item_rope) and the loose pieces of its scene: rope_strand (tiles along x), rope_knot (red ribbon),
rope_end_a / rope_end_b (snapped tips). Everything is the same rope: three strands laid over a radius of .1 units, eight yarns each.

    blender -b --factory-startup -t 4 -P tool/blender/props_rope.py -- only=item_rope,rope_strand,rope_knot,rope_end_a,rope_end_b [draft|fast|spp=N]

The curves come from rope_sim.py. The loose pieces turn with the gun and bend along a mesh, so their light is neutral and has no side: the relief is in _n."""
import sys, os, time; sys.path.insert(0, os.path.dirname(__file__))
from props_lib import *
import rope_sim

RR = .10                                # rope radius
SB, SA = .0478, .0490                   # strand radius, distance of its centre from the rope axis
PITCH = .64                             # one full turn of the lay; four of them per tile
TILE = 2.56
YARNS = 8
sstep = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((np.asarray(x, float) - a) / (b - a), 0, 1))
def tame(P, lim, start=.13):
    """Bends whatever strays past `start` from the rope axis so that nothing passes `lim`: loose fibres never touch their frame."""
    if lim: a = np.abs(P[..., 1]); k = lim - start; P[..., 1] = np.sign(P[..., 1]) * np.where(a < start, a, start + k * np.tanh((a - start) / k))
    return P
unit = lambda v: v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)

# ---------------------------------------------------------------- meshes from arrays
def nmesh(name, V, F, mat, uv=None):
    V, F = np.asarray(V, np.float32).reshape(-1, 3), np.asarray(F, np.int32).reshape(-1, 4); me = bpy.data.meshes.new(name)
    me.vertices.add(len(V)); me.vertices.foreach_set('co', V.ravel()); me.loops.add(F.size); me.loops.foreach_set('vertex_index', F.ravel())
    me.polygons.add(len(F)); me.polygons.foreach_set('loop_start', np.arange(0, F.size, 4, dtype=np.int32)); me.polygons.foreach_set('use_smooth', np.ones(len(F), bool)); me.update(calc_edges=True)
    if uv is not None: me.uv_layers.new(name='uv').data.foreach_set('uv', np.asarray(uv, np.float32).reshape(-1, 2)[F.ravel()].ravel())
    o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); me.materials.append(mat); return o

def quads(n, m, closed=False, count=1):
    """Faces of `count` grids of n rows by m columns; closed: the columns wrap round."""
    j, i = np.mgrid[0:n - 1, 0:m if closed else m - 1]; k = (i + 1) % m; f = np.stack([j * m + i, j * m + k, (j + 1) * m + k, (j + 1) * m + i], -1).reshape(-1, 4)
    return (f[None] + (np.arange(count) * n * m)[:, None, None]).reshape(-1, 4)

def tubes(name, X, r, mat, sides=5, uv=None):
    """Many thin tubes at once. X: (count, points, 3), r: (count, points). uv: (offsets (count, 2), length of one repeat)."""
    X, r = np.asarray(X, float), np.asarray(r, float); c, n = X.shape[:2]; T = unit(np.gradient(X, axis=1)); ref = np.eye(3)[np.abs(T).max(1).argmin(-1)][:, None]
    U = unit(np.cross(T, ref)); W = np.cross(T, U); th = np.linspace(0, 2 * math.pi, sides + (uv is not None))[:sides + (uv is not None)] if uv is not None else np.linspace(0, 2 * math.pi, sides, endpoint=False)
    m = len(th); V = X[:, :, None] + r[:, :, None, None] * (np.cos(th)[None, None, :, None] * U[:, :, None] + np.sin(th)[None, None, :, None] * W[:, :, None]); q = None
    if uv is not None:
        o, rep = uv; s = np.concatenate([np.zeros((c, 1)), np.cumsum(np.linalg.norm(np.diff(X, axis=1), axis=-1), 1)], 1) / rep
        q = np.stack(np.broadcast_arrays((s + o[:, :1])[:, :, None], (th / (2 * math.pi) / YARNS)[None, None] + o[:, 1:, None]), -1)
    return nmesh(name, V, quads(n, m, uv is None, c), mat, q)

# ---------------------------------------------------------------- sisal
def paint_rope():
    """Surface of one strand, unrolled: u along the rope (one tile), v around. Yarns lie along u; both axes repeat."""
    nu, nv = 2048, 256; g = np.random.default_rng(5); n = lambda feat, seed, beta=1.8, ax=1., cut=0.: gnoise(nv, nu, 800, feat, seed, beta, 1., ax, cut)
    def shear(a, turns): return np.take_along_axis(a, (np.arange(nv)[:, None] + np.round(np.arange(nu) * turns * nv / nu).astype(int)[None]) % nv, 0)      # fibres run at a slant to their yarn
    y = (np.arange(nv)[:, None] + .5) / nv * YARNS + .13 * n(.5, 11, 2.6); k = np.floor(y).astype(int) % YARNS; f = y - np.floor(y) - .5; prof = np.sqrt(np.clip(1 - (2 * f) ** 2 * .97, 0, 1))
    bund, hair, fine = shear(n(.10, 21, 1.6, 9.), 3), shear(n(.03, 22, 1.2, 16.), 3), shear(n(.02, 23, 1., 22.), -2); slow, spot = n(.9, 24, 2.4, 2.), n(.25, 25, 2.)
    tone = g.uniform(-.55, .55, YARNS)[k] + .42 * bund + .30 * slow + .22 * hair
    col = np.zeros((nv, nu, 3), np.float32) + np.array((.545, .385, .195), np.float32); mixc(col, (.735, .575, .335), sstep(.1, 1.5, tone) * .85); mixc(col, (.330, .205, .088), sstep(-.1, -1.5, tone) * .85)
    mixc(col, (.480, .420, .310), sstep(.35, .55, g.uniform(0, 1, YARNS)[k]) * .30)                                     # some yarns weathered grey
    mixc(col, (.860, .740, .500), sstep(1.5, 2.4, hair) * .65); mixc(col, (.170, .095, .038), sstep(1.4, 2.5, -hair) * .60); mixc(col, (.900, .800, .580), sstep(1.9, 2.8, fine) * .5)
    mixc(col, (.215, .135, .066), sstep(.7, 2.2, spot + .5 * slow) * .42)                                               # hands, floors, spilled drinks
    mixc(col, (.105, .058, .024), (1 - sstep(.10, .72, prof)) * .80)
    H = .0062 * (prof - .78) + .0010 * bund.clip(-2, 2); Hf = np.clip(.5 + .13 * hair + .10 * bund + .06 * fine - .20 * (1 - prof), 0, 1)
    write_png(os.path.join(TEX, 'rope_c.png'), u8(to_srgb(col))); write_png(os.path.join(TEX, 'rope_f.png'), u8(Hf)); return H

def u8(a): return (np.clip(a, 0, 1) * 255 + .5).astype(np.uint8)

def m_rope(name='rope', cav=.9):
    s = PM(name); uv = s.n('UVMap').outputs[0]; c = image(s, os.path.join(TEX, 'rope_c.png'), uv, ext='REPEAT').outputs[0]; h = image(s, os.path.join(TEX, 'rope_f.png'), uv, True, 'REPEAT').outputs[0]
    k = s.mul(s.cavity(.070, .26, .86), cav); col = s.mix(k, s.mix(1., c, (1.10, 1.04, .93), 'MULTIPLY'), (.060, .030, .012)); return s.fin(col, s.sat(s.add(.70, s.mul(h, .16), s.mul(k, .10))), 0., s.bump(h, .42, .010), sheen=.10)

def m_fibre(name='fibre', col=(.700, .540, .310), dark=(.40, .27, .125)):
    s = PM(name); v = s.n('ObjectInfo'); q = s.n('TexCoord').outputs['Object']; n = s.noise(q, 37, 2, .5); c = s.mix(s.ramp(n, [(.36, 0.), (.62, 1.)]), dark, col); return s.fin(c, .62, 0., None, sheen=.1)

# ---------------------------------------------------------------- the rope along a curve
def frames(C, up=(0, 0, 1)):
    """Tangent and a normal that never twists (double reflection)."""
    T = unit(np.gradient(C, axis=0)); N = np.zeros_like(C); n = np.array(up, float); n = n - T[0] * (n @ T[0]); N[0] = n / np.linalg.norm(n)
    for i in range(len(C) - 1):
        v = C[i + 1] - C[i]; c = v @ v; a = N[i] - 2 / c * (v @ N[i]) * v; t = T[i] - 2 / c * (v @ T[i]) * v; w = T[i + 1] - t; d = w @ w; N[i + 1] = a - (2 / d * (w @ a) * w if d > 1e-14 else 0)
    N = unit(N - T * (N * T).sum(-1, keepdims=True)); return T, N, np.cross(T, N)

class Lay:
    """A rope laid along C (evenly spaced points); lay and texture start at arc length s0. Open tips: at each end in `tips` the strands part over the last `part` units."""
    def __init__(s, C, H, mats, s0=0., tips=(False, False), part=.26, gap=1., seed=1, m=52, flat=(.98, 1.07)):
        s.C = C = np.asarray(C, float); s.T, s.N, s.B = frames(C); s.S = np.r_[0, np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]; L = s.S[-1]; g = np.random.default_rng(seed); s.g, s.mats, s.H = g, mats, H
        to = np.minimum(s.S if tips[0] else 9., L - s.S if tips[1] else 9.) * np.ones(len(C)); s.strand = []; th = np.linspace(-math.pi, math.pi, m + 1); s.opened = o = 1 - sstep(0, part, to)
        lay = s.S - np.cumsum(np.r_[0, np.diff(s.S)] * o * .55 * np.where(s.S > L / 2, 1, 0)) + (np.cumsum((np.r_[np.diff(s.S), 0] * o * .55 * np.where(s.S > L / 2, 0, 1))[::-1])[::-1])          # the lay relaxes where it opens
        for k in range(3):
            ph = 2 * math.pi * (k / 3 + (lay - s0) / PITCH); cut = g.uniform(.02, .11) if any(tips) else 0.; a = SA * (1 + o ** 1.6 * gap * g.uniform(.5, 1.0)); b = SB * (1 - .30 * o); b = b * sstep(cut - .035, cut + .055, to) if any(tips) else b * np.ones(len(C))
            c = C + a[:, None] * (np.cos(ph)[:, None] * s.N + np.sin(ph)[:, None] * s.B); t = unit(np.gradient(c, axis=0)); e = np.cos(ph)[:, None] * s.N + np.sin(ph)[:, None] * s.B; e = unit(e - t * (e * t).sum(-1, keepdims=True)); p = np.cross(t, e)
            u = (s.S - s0) / TILE + k * .381; v = th[None] / (2 * math.pi) + 2 * ((s.S - s0) / PITCH)[:, None] + k * .27; h = s.sample(u[:, None], v) * (b / SB)[:, None]
            V = c[:, None] + (b[:, None] + h)[..., None] * (np.cos(th)[None, :, None] * flat[0] * e[:, None] + np.sin(th)[None, :, None] * flat[1] * p[:, None]); keep = b > .002
            i = np.nonzero(keep)[0]; i0, i1 = i[0], i[-1] + 1; nmesh('strand', V[i0:i1], quads(i1 - i0, m + 1), mats[0], np.stack(np.broadcast_arrays(u[i0:i1, None], v[i0:i1]), -1)); s.strand.append((c, t, e, p, b, cut, u))
        s.to, s.tips = to, tips
    def sample(s, u, v):
        h, w = s.H.shape; x, y = np.broadcast_arrays(u % 1 * w - .5, v % 1 * h - .5); i, j = np.floor(x).astype(int), np.floor(y).astype(int); a, b = x - i, y - j; q = lambda jj, ii: s.H[jj % h, ii % w]
        return (q(j, i) * (1 - a) + q(j, i + 1) * a) * (1 - b) + (q(j + 1, i) * (1 - a) + q(j + 1, i + 1) * a) * b
    def fuzz(s, per_unit=230, size=1., rad=.0021, lo=0., hi=None, seed=3, limit=None):
        """Loose fibres: they leave the surface along the yarn, then lift and curl."""
        g = np.random.default_rng(seed); hi = s.S[-1] if hi is None else hi; n = int((hi - lo) * per_unit); i = np.searchsorted(s.S, g.uniform(lo, hi, n)).clip(1, len(s.S) - 2); k = g.integers(0, 3, n); P = np.empty((n, 3)); D, O = P.copy(), P.copy()
        for q in range(3):
            c, t, e, p, b, *_ = s.strand[q]; m = k == q; a = g.uniform(-1.5, 1.5, m.sum())[:, None]; o = np.cos(a) * e[i[m]] + np.sin(a) * p[i[m]]; P[m] = c[i[m]] + o * (b[i[m]] * .97)[:, None]; O[m] = o
            D[m] = unit(s.T[i[m]] * g.choice((-1, 1), m.sum())[:, None] + .35 * g.normal(size=(m.sum(), 3)))
        L = size * np.exp(g.normal(-2.95, .48, n)).clip(.02, .20); t = np.linspace(0, 1, 8)[None, :, None]; W = np.cross(D, O); up = g.uniform(.10, .75, n) ** 1.3; sd = g.normal(0, .38, n); cr = g.normal(0, .30, (n, 3))
        X = P[:, None] + L[:, None, None] * (D[:, None] * t * (1 - .25 * up[:, None, None] * t) + O[:, None] * (up[:, None, None] * t ** 1.7) + W[:, None] * (sd[:, None, None] * t ** 2) + cr[:, None] * t ** 3 * .6)
        return tubes('fuzz', tame(X, limit, .11), (rad * g.uniform(.6, 1.25, n))[:, None] * (1 - t[..., 0] ** 2 * .75), s.mats[1], 4)
    def fray(s, end, length=.24, spread=1., seed=7, floor=None, fibres=16, droop=(0, 0, 0), limit=None):
        """Yarns and fibres of an open tip. end: 0 or 1."""
        g = np.random.default_rng(seed); sg = 1 if end else -1; YX, YR, FX, FR = [], [], [], []; t = np.linspace(0, 1, 26); axis = s.C[-1 if end else 0]
        for c, tt, e, p, b, cut, u in s.strand:
            d = (s.S[-1] - s.S) if end else s.S; i = int(np.argmin(np.abs(d - (cut + .075)))); T = tt[i] * sg; out = unit(c[i] - s.C[i])
            for j in range(YARNS):
                a = 2 * math.pi * (j + g.uniform(-.3, .3)) / YARNS; o = math.cos(a) * e[i] + math.sin(a) * p[i]; P = c[i] + o * b[i] * .62; L = length * g.uniform(.55, 1.20); w = np.cross(T, o)
                sp = spread * g.uniform(.15, .85); D = unit(T + .10 * g.normal(size=3)); X = P + L * (D * t[:, None] + (o * .55 + out * .45) * sp * (t ** 1.8)[:, None] + w * (g.normal(0, .32) * spread * t ** 2)[:, None] + (np.sin(t * g.uniform(4, 9) + g.uniform(0, 6)) * t)[:, None] * w * .045 + np.array(droop) * (t ** 2)[:, None])
                r0 = .0135 * g.uniform(.8, 1.12); r = r0 * (1 - .32 * t) * (1 - sstep(.80, 1., t) * .75)
                if floor is not None: X[:, 2] = np.where(X[:, 2] < floor + r, floor + r + (X[:, 2] - floor - r) * .04, X[:, 2])
                YX.append(X); YR.append(r); n = fibres + int(g.integers(0, 6)); q = g.integers(9, 25, n); Tq = unit(np.gradient(X, axis=0))[q]; l = L * g.uniform(.22, .62, n); z = np.linspace(0, 1, 8)[None, :, None]
                F = X[q][:, None] + l[:, None, None] * (unit(Tq + .22 * g.normal(size=(n, 3)))[:, None] * z + g.normal(0, .42 * spread, (n, 3))[:, None] * z ** 2)
                if floor is not None: F[..., 2] = np.maximum(F[..., 2], floor + .003)
                FX.append(F); FR.append((.0024 * g.uniform(.6, 1.3, n))[:, None] * (1 - z[..., 0] ** 2 * .7))
        n = len(YX); tubes('yarn', tame(np.array(YX), limit), np.array(YR), s.mats[0], 9, (np.stack([g.uniform(0, 1, n), np.floor(g.uniform(0, YARNS, n)) / YARNS], 1), TILE)); tubes('fray', tame(np.concatenate(FX), limit), np.concatenate(FR), s.mats[1], 4)

# ---------------------------------------------------------------- the red ribbon
def m_ribbon(name='ribbon', col=(.610, .024, .024), dark=(.150, .006, .010), worn=(.700, .110, .090), spec=.4, sheen=.12):
    """Old satin ribbon: u along it (units), v across 0..1. Rubbed pale on the ridges, dark in the folds, a woven edge."""
    s = PM(name); uv = s.n('UVMap').outputs[0]; q = s.n('SeparateXYZ', i_0=uv); u, v = q.outputs[0], q.outputs[1]; c = s.n('TexCoord').outputs['Object']; big = s.noise(c, 7, 5, .6, .4); mid = s.noise(c, 26, 5, .65)
    rib = s.noise(s.n('Mapping', i_Vector=uv, i_Scale=(150, 2.5, 1)).outputs[0], 1., 3, .6); lng = s.noise(s.n('Mapping', i_Vector=uv, i_Scale=(5, 26, 1)).outputs[0], 1., 3, .6); d = s.math('ABSOLUTE', s.math('SUBTRACT', v, .5))
    k = s.mix(s.mul(s.ramp(big, [(.40, 0.), (.68, 1.)]), .55), col, dark); k = s.mix(s.mul(s.ramp(lng, [(.42, 0.), (.66, 1.)]), .35), k, dark); k = s.mix(s.mul(s.convex(.012, .82, .985), s.ramp(mid, [(.38, 0.), (.60, 1.)]), .45), k, worn)
    k = s.mix(s.mul(s.ramp(d, [(.415, 0.), (.435, 1.), (.485, 1.), (.50, .3)]), .60), k, dark); k = s.mix(s.mul(s.cavity(.06, .22, .85), .7), k, (.045, .002, .004))
    return s.fin(k, s.sat(s.add(.52, s.mul(mid, .20), s.mul(rib, .08))), 0., s.bump(s.add(s.mul(rib, .5), s.mul(lng, .6), s.mul(mid, .3)), .22, .006), sheen=sheen, spec=spec)

class Ground:
    """What a piece of cloth lies on: the rope seen from above, with the gaps bridged the way cloth bridges them."""
    def __init__(s, C, R, lo, hi, px=110, reach=.05, soft=.026):
        s.lo, s.px = np.array(lo, float), px; nx, ny = [int((hi[i] - lo[i]) * px) + 1 for i in (0, 1)]; Z = np.zeros((ny, nx)); n = int(R * px) + 2
        for q in C:
            ix, iy = int((q[0] - lo[0]) * px), int((q[1] - lo[1]) * px); x0, x1, y0, y1 = max(ix - n, 0), min(ix + n + 1, nx), max(iy - n, 0), min(iy + n + 1, ny)
            if x1 <= x0 or y1 <= y0: continue
            gy, gx = np.mgrid[y0:y1, x0:x1]; d = R * R - (gx / px + lo[0] - q[0]) ** 2 - (gy / px + lo[1] - q[1]) ** 2; Z[y0:y1, x0:x1] = np.maximum(Z[y0:y1, x0:x1], np.where(d > 0, q[2] + np.sqrt(np.maximum(d, 0)), 0))
        k = int(reach * px); M = Z.copy()
        for a in np.linspace(0, 2 * math.pi, 12, endpoint=False): M = np.maximum(M, np.roll(Z, (round(k * math.sin(a)), round(k * math.cos(a))), (0, 1)))
        def blur(a, r):
            m = int(r * 3) + 1; w = np.exp(-.5 * (np.arange(-m, m + 1) / r) ** 2); w /= w.sum(); a = np.pad(a, m, 'edge'); a = np.apply_along_axis(np.convolve, 0, a, w, 'valid'); return np.apply_along_axis(np.convolve, 1, a, w, 'valid')
        s.raw, s.z = Z, np.maximum(blur(M, soft * px), blur(Z, .8))
    def at(s, x, y):
        a, b = np.clip((x - s.lo[0]) * s.px, 0, s.z.shape[1] - 1.01), np.clip((y - s.lo[1]) * s.px, 0, s.z.shape[0] - 1.01); i, j = a.astype(int), b.astype(int); a, b = a - i, b - j; z = s.z
        return (z[j, i] * (1 - a) + z[j, i + 1] * a) * (1 - b) + (z[j + 1, i] * (1 - a) + z[j + 1, i + 1] * a) * b

def tail(name, path, W, G, mat, seed=1, notch=.07, start=.40, waves=.016, turns=((0, 0), (1, 0)), z0=None, n=170, m=25, lift=.007):
    """A loose ribbon end laid over G: gathered at the tie, wavy, cut in a swallowtail. turns: (fraction of the length, degrees the ribbon leans), so it can roll over on its way."""
    g = np.random.default_rng(seed); P = spline([(x, y, 0) for x, y in path], 400)[:, :2]; z = G.at(P[:, 0], P[:, 1]); d = np.r_[0, np.cumsum(np.hypot(np.hypot(*np.diff(P, axis=0).T), np.diff(z)))]; L = d[-1]
    v = np.linspace(-.5, .5, m)[None]; s = np.linspace(0, 1, n)[:, None] * (L - notch * (1 - np.abs(2 * v)) ** .9 * np.linspace(0, 1, n)[:, None] ** 3); f = lambda q, a: np.interp(q, d, a); T = unit(np.gradient(P, axis=0)); x, y = f(s, P[:, 0]), f(s, P[:, 1]); tx, ty = f(s, T[:, 0]), f(s, T[:, 1])
    k = np.array(turns, float); lean = np.interp((s / L).ravel(), np.linspace(0, 1, 200), np.convolve(np.pad(np.interp(np.linspace(0, 1, 200), k[:, 0], k[:, 1]), 12, 'edge'), np.ones(25) / 25, 'valid')).reshape(s.shape); a = np.radians(lean)
    w = W * (start + (1 - start) * sstep(0, .17, s)); ph = g.uniform(0, 6, 4); cup = .30 * np.sin(2 * math.pi * s / .33 + ph[3]) * sstep(.05, .2, s); o = v * w * np.cos(a) * (1 - .10 * cup ** 2); X, Y = x - ty * o, y + tx * o
    Z = G.at(X, Y) + lift + v * w * np.sin(a) + np.abs(np.sin(a)) * w * .5
    Z += .012 * np.exp(-s / .10) * (1 + np.cos(2 * math.pi * 2.6 * v + ph[0])) + waves * sstep(.05, .22, s) * (1 + np.sin(2 * math.pi * s / .25 + ph[1] + 1.9 * v)) + w * .22 * np.abs(cup) * (1 - (2 * v) ** 2 if seed % 2 else (2 * v) ** 2)
    if z0 is not None: Z = z0 + (Z - z0) * sstep(-.02, .10, s)
    Z += .0022 * np.sin(s * 47 + 9 * v + ph[1]) * np.sin(31 * v + s * 13) + .0016 * np.sin(s * 88 + ph[2] + 6 * v)
    V = np.stack([X, Y, np.maximum(Z, .005)], -1); o_ = nmesh(name, V, quads(n, m), mat, np.stack(np.broadcast_arrays(s, v + .5), -1)); q = o_.modifiers.new('t', 'SOLIDIFY'); q.thickness = .0045; q.offset = 0
    threads(name + '_t', V[-1], np.stack([tx[-1], ty[-1], 0 * tx[-1]], -1).repeat(m, 0) if tx.shape[1] == 1 else np.stack([tx[-1], ty[-1], 0 * tx[-1]], -1), 26, mat, .035, .0013, seed); return V

def hull(p):
    p = p[np.lexsort((p[:, 1], p[:, 0]))]; h = []
    for q in (p, p[::-1]):
        k = len(h)
        for a in q:
            while len(h) - k >= 2 and (h[-1][0] - h[-2][0]) * (a[1] - h[-2][1]) - (h[-1][1] - h[-2][1]) * (a[0] - h[-2][0]) <= 0: h.pop()
            h.append(a)
        h.pop()
    return np.array(h)

def band(name, C, R, c, ang, W, mat, tie=90., gather=.5, off=.007, nu=17, M=220):
    """Ribbon pulled tight round the rope knot: every slice is the convex outline of the rope inside it. ang: turn of the ribbon's plane about z; tie: where it is knotted (0 = +t side, 90 = top).
    Returns the tie's position, outward and tangent directions."""
    a = math.radians(ang); n, t, zz = np.array((math.cos(a), math.sin(a), 0)), np.array((-math.sin(a), math.cos(a), 0)), np.array((0, 0, 1.)); T, N, B = frames(C); q = np.linspace(0, 2 * math.pi, 36, endpoint=False)
    S = (C[:, None] + R * (np.cos(q)[None, :, None] * N[:, None] + np.sin(q)[None, :, None] * B[:, None])).reshape(-1, 3) - c; S = S[np.hypot(S[:, 0], S[:, 1]) < .46]; u, w, z = S @ n, S @ t, S[:, 2]; cz = (z.max() + z.min()) / 2; ph = np.linspace(0, 2 * math.pi, M, endpoint=False); us = np.linspace(-W / 2, W / 2, nu); r = []
    for x in us:
        k = np.abs(u - x) < .014; h = hull(np.stack([w[k], z[k] - cz], 1)); e = np.roll(h, -1, 0) - h; D = np.stack([np.cos(ph), np.sin(ph)], 1); den = D[:, :1] * e[None, :, 1] - D[:, 1:] * e[None, :, 0]        # ray against every side of the outline
        with np.errstate(all='ignore'): tt = (h[None, :, 0] * e[None, :, 1] - h[None, :, 1] * e[None, :, 0]) / den; sd = (h[None, :, 0] * D[:, 1:] - h[None, :, 1] * D[:, :1]) / den
        r.append(np.where((tt > 0) & (sd >= -1e-6) & (sd <= 1 + 1e-6), tt, 0).max(1))
    r = np.array(r); r = np.where(r > .02, r, np.median(r))
    for _ in range(6): r = (np.roll(r, 1, 1) + 2 * r + np.roll(r, -1, 1)) / 4; r[1:-1] = (r[:-2] + 2 * r[1:-1] + r[2:]) / 4
    tw = math.radians(tie); near = np.exp(-((np.angle(np.exp(1j * (ph - tw)))) / .55) ** 2)[None]; x = us[:, None] * (1 - gather * near); r = r + off + .006 * (.35 + near) * (1 + np.cos(2 * math.pi * 2.6 * us[:, None] / W + .8 * np.sin(2 * ph)[None])) * .5
    V = c + zz * cz + x[..., None] * n + (r * np.cos(ph))[..., None] * t + (r * np.sin(ph))[..., None] * zz; V[..., 2] = np.maximum(V[..., 2], .004)
    o = nmesh(name, V, quads(nu, M, True), mat, np.stack(np.broadcast_arrays(ph[None] * .35, us[:, None] / W + .5), -1)); k = o.modifiers.new('t', 'SOLIDIFY'); k.thickness = .005; k.offset = 1; i = int(round(tw / (2 * math.pi) * M)) % M; rt = r[nu // 2, i]
    return c + zz * cz + t * rt * math.cos(tw) + zz * rt * math.sin(tw), t * math.cos(tw) + zz * math.sin(tw), -t * math.sin(tw) + zz * math.cos(tw), n

def tie(name, at, out, tan, n, mat, a=.058, b=.034, w=.092, seed=2, M=90, m=19):
    """The ribbon's own small knot: a puffed loop over the band."""
    ps = np.linspace(0, 2 * math.pi, M, endpoint=False)[:, None]; y = np.linspace(-1, 1, m)[None]; g = np.random.default_rng(seed); h = g.uniform(0, 6, 4); puff = np.sqrt(np.clip(1 - y ** 2 * .86, 0, 1)); k = 1 + .07 * np.cos(2 * math.pi * 1.7 * y + h[0] + np.sin(ps + h[1])) + .05 * np.sin(2 * ps + h[2] + 2.5 * y)
    skew = .22 * np.cos(ps) * 1.; Y = (y + skew) * w / 2 * (1 - .16 * np.cos(ps) ** 2); V = at + out * .012 + (a * np.cos(ps) * puff * k)[..., None] * n + (b * np.sin(ps) * puff * k)[..., None] * out + (Y * np.ones_like(ps))[..., None] * tan
    return nmesh(name, V.transpose(1, 0, 2), quads(m, M, True), mat, np.stack(np.broadcast_arrays(ps * .06, y / 2 + .5), -1).transpose(1, 0, 2))

def threads(name, at, d, n, mat, L=.05, r=.0016, seed=5):
    """Loose red threads around a few points: at (k, 3), d (k, 3) main directions."""
    g = np.random.default_rng(seed); i = g.integers(0, len(at), n); t = np.linspace(0, 1, 7)[None, :, None]; D = unit(d[i] + g.normal(0, .55, (n, 3)) * (1, 1, .5)); l = L * g.uniform(.35, 1.2, n)[:, None, None]
    X = at[i][:, None] + l * (D[:, None] * t + g.normal(0, .55, (n, 3))[:, None] * t ** 2); X[..., 2] = np.maximum(X[..., 2], .004); return tubes(name, X, np.full((n, 7), r) * (1 - t[..., 0] * .5), mat, 4)

# ---------------------------------------------------------------- the pieces
def item_rope(H):
    C = even(np.load(os.path.join(TEX, 'rope_hank.npy')) * RR, .012); mats = (m_rope(), m_fibre()); r = Lay(C, H, mats, tips=(True, True), part=.20, seed=4); r.fuzz(190, .74, seed=5); r.fray(0, .20, .9, 11, 0.); r.fray(1, .20, .9, 12, 0.)
    red = m_ribbon(); c = np.array((-.02, -.01, 0)); K = C[(np.abs(C[:, 0] - c[0]) < .36) & (np.abs(C[:, 1] - c[1]) < .42)]; at, out, tan, n = band('band', K, RR, c, 6 + 14, .118, red, tie=132.); tie('tie', at, out, tan, n, red, .050, .031, .080)
    G = Ground(C, RR, (-1.3, -1.3), (1.3, 1.1), reach=.075, soft=.040); x, y = at[0], at[1]
    tail('ta', [(x - .01, y), (x - .10, y - .04), (x - .18, y - .14), (x - .27, y - .20), (x - .37, y - .20), (x - .45, y - .28)], .122, G, red, 3, z0=at[2], turns=((0, 0), (.30, -20), (.55, 34), (.80, 6), (1, -14)))
    tail('tb', [(x + .02, y), (x + .12, y - .01), (x + .25, y + .03), (x + .36, y + .13), (x + .48, y + .17), (x + .57, y + .28)], .122, G, red, 8, z0=at[2], turns=((0, 0), (.28, 14), (.52, -36), (.80, -6), (1, 18)))

def even(P, step): return rope_sim.resample(rope_sim.catmull(P, 6), step)

# ---------------------------------------------------------------- loose pieces: light without a side
def neutral(level=1.):
    """White dome and a very wide overhead light. These pieces turn and bend in the game, so nothing may be lit from one side."""
    sc = stage(tilt=0.); [bpy.data.objects.remove(o) for o in list(bpy.data.objects) if o.type == 'LIGHT']
    t = sc.world.node_tree; t.nodes.clear(); b = t.nodes.new('ShaderNodeBackground'); b.inputs[0].default_value = (1, .985, .96, 1); b.inputs[1].default_value = .27 * level; t.links.new(b.outputs[0], t.nodes.new('ShaderNodeOutputWorld').inputs[0])
    l = bpy.data.lights.new('top', 'SUN'); l.energy = 1.75 * level; l.angle = math.radians(55); o = bpy.data.objects.new('top', l); sc.collection.objects.link(o); return sc

def raws(name): return [(k, q) for k, q in (('_b', 1), ('_n', 1), ('_r', 1), ('_s', 4), ('_s0', 4)) if os.path.exists(os.path.join(OUT, name + k + '.npy'))]

def wrap(name, m):
    """Cuts the m extra pixels rendered on both sides and blends the right ones over the left edge: column 0 continues the last column exactly."""
    for k, q in raws(name)[:1 if FAST else 5]:
        f = os.path.join(OUT, name + k + '.npy'); a = np.load(f).astype(np.float32); n = m // q; w = a.shape[1] - 2 * n; c = a[:, n:n + w].copy(); t = sstep(-1, n, np.arange(n))[None, :, None]; c[:, :n] = a[:, n + w:] * (1 - t) + c[:, :n] * t; np.save(f, c.astype(np.float16))

def rope_strand(H):
    """512 x 64, 2.56 x .32 units. Tiles along x; lay and texture are at their origin on the left edge."""
    e = .16; mats = (m_rope(), m_fibre()); x = np.arange(-TILE / 2 - e - .4, TILE / 2 + e + .4, .0118); r = Lay(np.stack([x, 0 * x, 0 * x + RR], 1), H, mats, s0=-TILE / 2 - x[0]); a = -TILE / 2 - x[0]
    f = r.fuzz(150, .55, lo=a, hi=a + TILE, seed=9, limit=.150)
    for d in (-TILE, TILE): dup(f, (d, 0, 0))
    view(TILE + 2 * e, .32, 200, (0, 0), 0., 0.); passes('rope_strand', 400, flat=True); wrap('rope_strand', round(e * 200)); view(TILE, .32, 200, (0, 0), 0., 0.); note('rope_strand', repeat='x', ropeWidth=round(2 * RR, 3), axis='y centre')

def rope_end(H, name, L, kw, fr, seed):
    """160 x 96, .8 x .48 units. The rope comes in on the left at the vertical centre and continues the right edge of rope_strand."""
    mats = (m_rope(), m_fibre()); x = np.arange(-.9, L, .0118); C = np.stack([x, 0 * x, 0 * x + RR], 1); r = Lay(C, H, mats, s0=-.4 - x[0], tips=(False, True), seed=seed, **kw); r.fuzz(150, .55, lo=.62, seed=seed + 1); r.fray(1, seed=seed + 2, floor=0., limit=.222, **fr)
    view(.8, .48, 200, (0, 0), 0., 0.); passes(name, 400, flat=True); note(name, ropeWidth=round(2 * RR, 3), axis='rope enters on the left at the vertical centre', joins='left edge continues the right edge of rope_strand; turn it for the other half, never mirror it')

def rope_knot(H):
    """200 x 200, 1 x 1 unit, knot in the middle. The rope leaves on both sides and fades out, so it melts into the strands drawn underneath."""
    K = rope_sim.turn(np.load(os.path.join(TEX, 'rope_knot.npy')), rope_sim.VIEW); i = np.arange(len(K)); a, b = np.argmax(K[:, 0] > -1.4), len(K) - 1 - np.argmax(K[::-1, 0] < 1.4); K[:, 1] *= 1 - np.where((i < a) | (i > b), sstep(1.4, 2.9, np.abs(K[:, 0])), 0); K[:, 2] += 2.75; C = even(K * RR, .0118); mats = (m_rope(), m_fibre()); r = Lay(C, H, mats, seed=2); r.fuzz(150, .55, seed=6)
    red = m_ribbon(spec=.03, sheen=0.); B = C[np.abs(C[:, 0]) < .40]; at, out, tan, n = band('band', B, RR, np.zeros(3), 14, .125, red, tie=90.); tie('tie', at, out, tan, n, red, .054, .030, .086); G = Ground(C, RR, (-.8, -.8), (.8, .8), reach=.10, soft=.055); G.z = np.maximum(G.z, .24); x, y = at[:2]
    P = [(.02, .005), (.11, .035), (.20, .12), (.215, .24), (.30, .32), (.395, .40)]; tail('ta', [(x + a, y + b) for a, b in P], .130, G, red, 8, z0=at[2], turns=((0, 0), (.30, 14), (.55, -34), (.80, -6), (1, 14)))
    P = [(.02, .005), (.11, .030), (.19, .11), (.23, .22), (.29, .31), (.40, .37)]; tail('tb', [(x - a, y - b) for a, b in P], .130, G, red, 3, z0=at[2], turns=((0, 0), (.30, -16), (.55, 30), (.80, 8), (1, -14)))
    view(1., 1., 200, (0, 0), 0., 0.); passes('rope_knot', 400, flat=True)
    for k, q in raws('rope_knot')[:1 if FAST else 5]:                  # the two stubs fade out; the ribbon does not
        if k in ('_n', '_r', '_s0'): continue
        f = os.path.join(OUT, 'rope_knot' + k + '.npy'); a = np.load(f).astype(np.float32); m = a.shape[0]; c = (np.arange(m) + .5) / m - .5; w = 1 - sstep(.35, .47, np.abs(c))[None] * (1 - sstep(.135, .175, np.abs(c)))[:, None]; w = w[..., None]
        if k == '_s': o = np.load(os.path.join(OUT, 'rope_knot_s0.npy')).astype(np.float32); a = a * w + o * (1 - w)
        else: a = a * w
        np.save(f, a.astype(np.float16))
    note('rope_knot', ropeWidth=round(2 * RR, 3), anchor='knot centre = frame centre', axis='rope runs left to right')

VIEW = ((-.046, -.176), .12, 1.02)            # item_rope: centre, aim height, fit

if __name__ == '__main__':
    H = paint_rope(); print('PAINTED', flush=True)
    if want('item_rope'):
        c, z, f = VIEW; w = 2.3 * f; stage(); t0 = time.time(); item_rope(H); print('BUILT %.1f s' % (time.time() - t0), flush=True); view(w, w, 512 / w, c, 28., z); passes('item_rope', 320); note('item_rope', anchor='frame centre', fit=f)
    for n, f in (('rope_strand', rope_strand), ('rope_knot', rope_knot)):
        if want(n): neutral(); f(H)
    for n, a in (('rope_end_a', (.13, dict(part=.22, gap=.55), dict(length=.235, spread=.50), 31)), ('rope_end_b', (.09, dict(part=.30, gap=1.05), dict(length=.265, spread=.52), 47))):
        if want(n): neutral(); rope_end(H, n, *a)
    if ONLY and 'test' in ONLY:
        stage(tilt=0.); mats = (m_rope(), m_fibre()); x = np.arange(-1.7, 1.0, .012); r = Lay(np.stack([x, 0 * x, 0 * x + RR], 1), H, mats, tips=(False, True)); r.fuzz(); r.fray(1, floor=0.)
        view(2.56, .8, 400, (0, 0), 0., 0.); passes('test', 48)

"""Venda: the folded blindfold (item_blindfold) and the black cloth that covers a player's half of the table (blind_cloth).

    blender -b --factory-startup -t 4 -P tool/blender/props_blind.py -- only=item_blindfold,blind_cloth [draft|fast|spp=N]

Black on dark green velvet reads by its red lining, its gold hem and the closed eye sewn on the front. Needs build/props_tex/rope_knot.npy (rope_sim.py knot)
and blind_cloth.npy (drape.py). blind_cloth is live at spp=64; its default is 256."""
import sys, os, time; sys.path.insert(0, os.path.dirname(__file__))
from props_rope import *

# ---------------------------------------------------------------- cloth and thread
def m_cloth(name='cloth', out=(.0190, .0180, .0215), lining=(.640, .018, .026), rough=.43, sheen=.30, spec=.6, weave=.05):
    """Black satin outside, red lining inside (the back of the sheet). Lint and wear on the ridges."""
    s = PM(name); c = s.n('TexCoord').outputs['Object']; bf = s.n('NewGeometry').outputs['Backfacing']; big = s.noise(c, 5, 5, .6, .4); mid = s.noise(c, 24, 5, .66); fine = s.noise(c, 150, 3, .6)
    k = s.mix(s.mul(s.convex(.014, .82, .985), s.ramp(mid, [(.40, 0.), (.60, 1.)]), .55), out, tuple(v * 4 for v in out)); k = s.mix(s.mul(s.ramp(big, [(.46, 0.), (.74, 1.)]), .5), k, tuple(v * 1.9 for v in out)); k = s.mix(s.ramp(fine, [(.735, 0.), (.760, .55)]), k, (.12, .115, .11))
    r = s.mix(s.mul(s.ramp(big, [(.40, 0.), (.68, 1.)]), .6), lining, tuple(v * .55 for v in lining)); r = s.mix(s.mul(s.cavity(.12, .20, .85), .55), r, (.020, .001, .002))
    return s.fin(s.mix(bf, k, r), s.sat(s.add(rough - .03, s.mul(big, .12))), 0., s.bump(s.add(s.mul(fine, .9), s.mul(mid, .15)), weave, .006), sheen=sheen, spec=spec)

def m_gold(name='gold', col=(.930, .640, .205), dark=(.420, .215, .050)):
    s = PM(name); c = s.n('TexCoord').outputs['Object']; n = s.noise(c, 30, 4, .6); k = s.mix(s.mul(s.ramp(n, [(.40, 0.), (.70, 1.)]), .6), col, dark); k = s.mix(s.mul(s.cavity(.020, .25, .85), .7), k, (.070, .030, .008))
    return s.fin(k, s.add(.30, s.mul(n, .16)), .55, None, spec=.6)

class Sheet:
    """A cloth surface as a grid (n along, m across) with thread helpers. Side 'out' is where the normal points."""
    def __init__(s, name, V, mat, thick=.008, edge=None):
        s.V = V; n, m = V.shape[:2]; s.N = unit(np.cross(np.gradient(V, axis=1), np.gradient(V, axis=0))); s.L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(V[:, m // 2], axis=0), axis=1))]; s.W = np.linalg.norm(np.diff(V, axis=1), axis=-1).sum(1)
        s.o = nmesh(name, V, quads(n, m), mat, np.stack(np.broadcast_arrays(s.L[:, None], np.linspace(0, 1, m)[None]), -1))
        for j in ((0, m - 1) if edge is None else edge): tubes(name + '_e', (V[:, j] - s.N[:, j] * thick * .3)[None], np.full((1, n), thick * .62), mat, 8)     # rolled hem: gives the sheet its thickness
    def at(s, i, j):
        n, m = s.V.shape[:2]; i, j = np.clip(i, 0, n - 1.001), np.clip(j, 0, m - 1.001); a, b = i.astype(int), j.astype(int); u, v = (i - a)[..., None], (j - b)[..., None]
        f = lambda G: (G[a, b] * (1 - v) + G[a, b + 1] * v) * (1 - u) + (G[a + 1, b] * (1 - v) + G[a + 1, b + 1] * v) * u; return f(s.V), unit(f(s.N))
    def put(s, l, w, h, side=1):
        """Points at arc length l, distance w from the middle line, h above the cloth."""
        i = np.interp(l, s.L, np.arange(len(s.L))); W = np.interp(l, s.L, s.W); P, N = s.at(i, (w / W + .5) * (s.V.shape[1] - 1)); return P + N * (np.asarray(h) * side)[..., None]
    def running(s, name, mat, off=.034, dash=.040, gap=.016, r=.0052, lo=0., hi=None, sides=(-1, 1), side=1, seed=4):
        """Hem of running stitches at `off` from the edges."""
        g = np.random.default_rng(seed); hi = s.L[-1] if hi is None else hi; X = []; q = np.linspace(0, 1, 8)
        for e in sides:
            l = lo
            while l < hi: d = dash * g.uniform(.8, 1.15); t = l + d * q; W = np.interp(t, s.L, s.W); X.append(s.put(t, e * (W / 2 - np.minimum(off, W * .16)) + g.normal(0, .0012), .0025 + .0055 * np.sin(q * math.pi) ** .6, side)); l += d + gap * g.uniform(.7, 1.4)
        return tubes(name, np.array(X), np.tile(r * (1 - .35 * (2 * q - 1) ** 4), (len(X), 1)), mat, 6)
    def braid(s, name, mat, j, r=.0078, pitch=.056, lo=0., hi=None, out=.006):
        """Twisted two-ply cord sewn onto an edge (j: 0 or -1)."""
        hi = s.L[-1] if hi is None else hi; k = (s.L >= lo) & (s.L <= hi); d = unit(s.V[:, j] - s.V[:, 3 if j == 0 else -4]); C = even((s.V[:, j] + d * out)[k], pitch / 9); T, N, B = frames(C); ph = 2 * math.pi * np.arange(len(C)) / 9
        X = np.array([C + r * (np.cos(ph + a)[:, None] * N + np.sin(ph + a)[:, None] * B) for a in (0, math.pi)]); e = np.minimum(np.arange(len(C)), np.arange(len(C))[::-1]) / 6; return tubes(name, X, np.tile(r * 1.06 * np.clip(e, .15, 1), (2, 1)), mat, 7)
    def satin(s, name, mat, path, width, l0, w0, step=.0088, r=.0050, slant=18., lift=.013, seed=6):
        """Satin stitch: threads side by side across a stroke. path: points (along, across) around (l0, w0); width: full width at each point."""
        g = np.random.default_rng(seed); Q = spline([(a, b, 0, w) for (a, b), w in zip(path, width)], 400); d = np.r_[0, np.cumsum(np.hypot(*np.diff(Q[:, :2], axis=0).T))]; t = np.arange(0, d[-1], step); a, b, w = [np.interp(t, d, Q[:, k]) for k in (0, 1, 3)]
        T = unit(np.stack([np.interp(t, d, np.gradient(Q[:, k])) for k in (0, 1)], 1)); c, z = math.cos(math.radians(90 - slant)), math.sin(math.radians(90 - slant)); D = np.stack([T[:, 0] * c - T[:, 1] * z, T[:, 0] * z + T[:, 1] * c], 1); q = np.linspace(-1, 1, 9)
        w = np.maximum(w, .004) / 2 * g.uniform(.94, 1.05, len(t)); A, B = a[:, None] + D[:, :1] * w[:, None] * q, b[:, None] + D[:, 1:] * w[:, None] * q; h = .003 + np.minimum(lift, w * .8)[:, None] * np.sqrt(1 - q ** 2 * .97)
        return tubes(name, s.put(l0 + A, w0 + B, h), np.tile(r * (1 - .3 * q ** 6), (len(t), 1)) * g.uniform(.9, 1.08, len(t))[:, None], mat, 6)

def ridges(x, sharp=.75):
    """Rounded pleats with narrow valleys, -1..1."""
    return 2 * np.abs(np.cos(x / 2)) ** sharp - 1

def cord(name, C, R, mat, pleats=5, depth=.16, seed=3, m=72):
    """Cloth gathered into a thick pleated cord along C; R: radius at each point."""
    g = np.random.default_rng(seed); T, N, B = frames(C); S = np.r_[0, np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))][:, None]; th = np.linspace(0, 2 * math.pi, m, endpoint=False)[None]; p = g.uniform(0, 6, 5)
    f = depth * ridges(pleats * th + .9 * np.sin(S * 7 + p[0]) + p[1]) + depth * .5 * ridges((2 * pleats + 1) * th + 1.3 * np.sin(S * 11 + p[2]) + p[3]) + .05 * np.sin(2 * th + S * 9 + p[4]); r = R[:, None] * (1 + f)
    return nmesh(name, C[:, None] + (r * np.cos(th))[..., None] * N[:, None] + (r * np.sin(th))[..., None] * B[:, None], quads(len(C), m, True), mat, np.stack(np.broadcast_arrays(S, th / 7), -1))

def closed_eye(sh, mat, l0, w0, k=1.):
    """The house eye, asleep: heavy lid, seven lashes, a crease above."""
    lid = [(-.40, .045), (-.29, -.030), (-.15, -.078), (0, -.094), (.15, -.078), (.29, -.030), (.40, .045)]; W = [.010, .040, .061, .070, .061, .040, .010]; sh.satin('lid', mat, [(a * k, b * k) for a, b in lid], [w * k for w in W], l0, w0)
    for i, a in enumerate((-.315, -.215, -.110, 0., .110, .215, .315)):
        b = -.094 + .139 * (a / .40) ** 2 - .020; t = np.linspace(0, 1, 6); f = a / .315; L = .182 - .042 * abs(f); x = a + L * (.95 * f * t + .20 * f * t ** 2); y = b - L * (1 - .45 * abs(f)) * t + L * .42 * abs(f) * t ** 2
        sh.satin('lash%d' % i, mat, [(p * k, q * k) for p, q in zip(x, y)], [w * k for w in (.044, .042, .036, .028, .018, .006)], l0, w0, step=.0085, slant=38., lift=.010, seed=20 + i)
    for pts, w in (([(-.33, .125), (-.17, .062), (0, .042), (.17, .062), (.33, .125)], .024), ([(-.20, .170), (0, .125), (.20, .170)], .018)): sh.satin('crease', mat, [(a * k, b * k) for a, b in pts], [.004 * k] + [w * k] * (len(pts) - 2) + [.004 * k], l0, w0, slant=42., lift=.006, seed=9)

# ---------------------------------------------------------------- the blindfold
def item_blindfold():
    cloth, gold = m_cloth(), m_gold(); g = np.random.default_rng(8)
    # a loop standing on its lower edge and leaning back: the front shows its black outside, the back its red inside. Columns: x, y of the lower edge, height of the band, lean from the table, z of the lower edge
    K = np.array([(.650, .100, .110, 34, .115), (.590, -.030, .250, 34, .062), (.455, -.200, .475, 33, .026), (.200, -.385, .680, 32, .014), (-.120, -.465, .755, 31, .012), (-.450, -.420, .730, 32, .012), (-.735, -.250, .640, 37, .012), (-.905, -.010, .510, 47, .012), (-.930, .225, .405, 56, .012),
                  (-.790, .435, .335, 54, .012), (-.450, .565, .310, 50, .012), (-.050, .585, .295, 48, .014), (.300, .490, .255, 46, .026), (.530, .315, .180, 42, .076), (.655, .175, .100, 38, .120)])
    n, m = 640, 110; Q = spline(K[:, [0, 1, 4, 2, 3]], n); s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(Q[:, :3], axis=0), axis=1))]; s /= s[-1]; v = np.linspace(0, 1, m)[None]; S = s[:, None]; lean = np.radians(Q[:, 4])[:, None]; H = Q[:, 3][:, None]
    nz = lambda feat, seed, ax=1., ay=1., beta=2.2: gnoise(m, n + 80, 200, feat, seed, beta, ay, ax)[:, 40:40 + n].T                                      # cloth noise on the grid, stretched along the band by ax
    H = H * (1 + .035 * np.sin(17 * S + 1) + .030 * np.sin(29 * S + 4)) ; T = unit(np.gradient(Q[:, :3], axis=0)); up = np.concatenate([0 * lean, np.cos(lean), np.sin(lean)], 1); P = Q[:, None, :3] + (v * H)[..., None] * up[:, None]; N = unit(np.cross(up, T)); N = N * np.sign((N * np.array((0, -1, .5)))[60].sum())          # outwards
    end = np.exp(-np.minimum(S, 1 - S) / .055); near = np.exp(-np.minimum(S, 1 - S) / .165); bend = np.exp(-((S - .53) / .085) ** 2); eye = np.exp(-((S - .274) / .125) ** 4) * np.exp(-((v - .50) / .38) ** 4)
    D = (.020 * near + .030 * end) * ridges(2 * math.pi * (3.1 * v + .35 * np.sin(9 * S + 1))) * np.minimum(1, H / .16) + .013 * near * ridges(2 * math.pi * (5.7 * v + .5 * np.sin(13 * S)) + 1.)                                        # pleats run into the knot
    crease = lambda a: .55 - np.abs(a)                                 # sharp ridges, round valleys
    D += (1 - .85 * eye) * (.0130 * crease(nz(.60, 31, 5.5, beta=3.4)) + .0045 * crease(nz(.34, 32, 4., beta=3.4))) + .007 * bend * crease(nz(.34, 34, .8, 4., 3.2)) + .004 * near * nz(.20, 35, 7., beta=3.)                                       # wrinkles: along the band, across it at the turn
    D += .010 * bend * np.sin(2 * math.pi * (S * 11 + .55 * v)) * np.sin(v * math.pi) ** .5 + .012 * (1 - .8 * eye) * np.sin(2 * math.pi * (S * 5.3 + .75 * v)) + .009 * np.sin(2 * math.pi * (S * 2.7 - .8 * v) + 2)               # buckles and slow waves
    f1, f2 = .27 + .035 * np.sin(8 * S + 1) + .02 * np.sin(21 * S), .79 + .026 * np.sin(10 * S + 4) + .015 * np.sin(26 * S); w1, w2 = .020 + .012 * np.sin(11 * S), .016 + .009 * np.sin(14 * S + 2)
    D += (1 - .6 * end) * (1 - .5 * bend) * (.013 * np.tanh((v - f1) / w1) * (.6 + .4 * np.sin(6 * S)) - .011 * np.tanh((v - f2) / w2)) + .045 * (1 - .85 * bend) * np.sin(v * math.pi) * H / .69                                                               # folded lengthwise: two creases, full belly
    D += sstep(.80, 1, v) * (.016 * np.sin(23 * S + 2) + .013 * np.sin(41 * S)) - sstep(.16, 0, v) * .010 * (1 + np.sin(19 * S))                       # the edges are never straight
    X = P + D[..., None] * N[:, None]; X[..., 2] = np.maximum(X[..., 2], .010 + .004 * np.sin(31 * S)); band = Sheet('band', X, cloth)
    ke = 1.10; e0 = float(np.interp(.274, s, band.L)); band.running('hem', gold, off=.054, r=.0056, lo=.12, hi=band.L[-1] * .475, seed=4); band.running('hem2', gold, off=.054, r=.0056, lo=band.L[-1] * .57, hi=band.L[-1] * .92, seed=5, side=-1, sides=(1,)); closed_eye(band, gold, e0, .020, ke)
    for j in (0, -1): band.braid('braid', gold, j)
    # the knot: the tight overhand of the rope, in gathered cloth
    R = .056; k = rope_sim.turn(np.load(os.path.join(TEX, 'rope_knot.npy')), 285); k = k[np.abs(k[:, 0]) < 4.6]; a = math.radians(-24); c, z = math.cos(a), math.sin(a); k = np.stack([k[:, 0] * c - k[:, 1] * z, k[:, 0] * z + k[:, 1] * c, k[:, 2]], 1) * R; k[:, 2] += .010 - (k[np.abs(k[:, 0]) < 3 * R, 2].min() - R); k += (.735, .075, 0); k[:, 2] = np.maximum(k[:, 2], R * .9)
    C = even(k, .006); q = np.linspace(0, 1, len(C)); cord('knot', C, R * (1.06 - .25 * sstep(.92, 1, q) - .15 * sstep(.08, 0, q)), cloth)
    G = Ground(C, R, (-1.2, -1.1), (1.3, .9), reach=.05, soft=.030); G.z = np.maximum(G.z, 0); x, y, z0 = C[-1]
    for nm, black, pts, w, sd, tn in (('t1', False, [(x - .03, y + .01), (x + .045, y - .035), (x + .125, y - .13), (x + .120, y - .26), (x + .165, y - .39)], .195, 5, ((0, 0), (.35, -16), (.62, 26), (1, 8))), ('t2', True, [(x - .03, y + .01), (x - .060, y - .08), (x - .125, y - .19), (x - .135, y - .32), (x - .215, y - .45)], .185, 12, ((0, 0), (.30, 18), (.60, -30), (1, -6)))):
        V = tail(nm, pts, w, G, cloth, sd, notch=-.03, start=.30, waves=.020, turns=tn, z0=z0); bpy.data.objects.remove(bpy.data.objects[nm]); up_ = np.cross(np.gradient(V, axis=1), np.gradient(V, axis=0))[..., 2].mean() > 0; t = Sheet(nm, V if up_ == black else V[:, ::-1], cloth); up = 1 if black else -1; t.running(nm + 'h', gold, off=.036, lo=.10, dash=.034, seed=sd, side=up); [t.braid(nm + 'b', gold, j, .0058, .044, lo=.02) for j in (0, -1)]
        e = t.V[-1]; j = np.linspace(4, len(e) - 5, 7).astype(int); q = np.linspace(-1, 1, 8)                       # hem across the end
        tubes(nm + 'x', np.array([t.put(np.full(8, t.L[-1] - .030), (i + .40 * q) * .026, .006 + .003 * (1 - q ** 2), up) for i in np.arange(-3, 4)]), np.full((7, 8), .0050), gold, 6); threads(nm + 'f', e, np.tile(unit(t.V[-1, m // 9] - t.V[-6, m // 9]), (len(e), 1)), 30, cloth, .040, .0016, sd)
    # one gold thread has come loose from the eye's corner
    on = lambda *q: [tuple(p) for p in band.put(np.array([e0 + a for a, _, _ in q]), np.array([b for _, b, _ in q]), np.array([c for _, _, c in q]))]
    q = .40 * ke; w = on((q - .010, .062, .006), (q + .016, .084, .030), (q + .034, .030, .016), (q - .002, -.055, .010), (q + .018, -.145, .012), (q - .012, -.235, .011), (q, -.320, .014)); x, y, _ = w[-1]
    W = spline(w + [(x - .012, y - .075, .030), (x - .050, y - .120, .009), (x - .120, y - .130, .008), (x - .165, y - .085, .008), (x - .225, y - .080, .008), (x - .262, y - .125, .008)], 220); tubes('loose', W[None], np.full((1, 220), .0050), gold, 7)

# ---------------------------------------------------------------- the cloth over half the table
import drape          # the folds, sculpted in numpy: python tool/blender/drape.py writes build/props_tex/blind_cloth.npy

def m_drape(name='drape', col=(.0020, .0018, .0024), hi=(.0034, .0032, .0041)):
    """Heavy matt black cloth: slow changes of tone, a grain you only feel, no lint in the middle (letters go there)."""
    s = PM(name); c = s.n('TexCoord').outputs['Object']; big = s.noise(c, .32, 4, .6, .4); mid = s.noise(c, 3.2, 5, .62); w = s.mul(s.noise(s.n('Mapping', i_Vector=c, i_Scale=(1, .12, 1)).outputs[0], 60, 2, .5), s.noise(s.n('Mapping', i_Vector=c, i_Scale=(.12, 1, 1)).outputs[0], 60, 2, .5))
    k = s.mix(s.sat(s.add(s.mul(s.ramp(big, [(.36, 0.), (.70, 1.)]), .55), s.mul(s.ramp(w, [(.16, 0.), (.36, 1.)]), .45))), col, hi); k = s.mix(s.mul(s.convex(.05, .80, .985), s.ramp(mid, [(.42, 0.), (.62, 1.)]), .5), k, tuple(v * 3.2 for v in hi)); return s.fin(k, s.sat(s.add(.40, s.mul(big, .08))), 0., None, spec=.12)

def lamp():
    """The house light for something as wide as half the table: one sun low over the top of the picture, weak dome."""
    sc = stage(tilt=0.); [bpy.data.objects.remove(o) for o in list(bpy.data.objects) if o.type == 'LIGHT']; t = sc.world.node_tree; t.nodes.clear(); b = t.nodes.new('ShaderNodeBackground'); b.inputs[0].default_value = (.80, .88, 1, 1); b.inputs[1].default_value = .13; t.links.new(b.outputs[0], t.nodes.new('ShaderNodeOutputWorld').inputs[0])
    for d, e, a, c in (((-.50, .86, .80), 4.7, 22, (1, .90, .76)), ((1., .30, .8), .8, 40, (.80, .88, 1))):
        l = bpy.data.lights.new('sun', 'SUN'); l.energy = e; l.angle = math.radians(a); l.color = c; o = bpy.data.objects.new('sun', l); o.rotation_euler = Vector(d).to_track_quat('Z', 'Y').to_euler(); sc.collection.objects.link(o)
    return sc

def upsample(G, ny, nx):
    """Catmull-Rom resampling of a grid (h, w, c)."""
    def one(A, n):
        h = len(A); t = np.linspace(0, h - 1, n); i = np.clip(np.floor(t).astype(int), 0, h - 2); u = (t - i).reshape(-1, *([1] * (A.ndim - 1))); p = [A[np.clip(i + k, 0, h - 1)] for k in (-1, 0, 1, 2)]
        return .5 * (2 * p[1] + (p[2] - p[0]) * u + (2 * p[0] - 5 * p[1] + 4 * p[2] - p[3]) * u ** 2 + (3 * p[1] - p[0] - 3 * p[2] + p[3]) * u ** 3)
    return one(one(G, ny).swapaxes(0, 1), nx).swapaxes(0, 1)

def twine(name, X, r, mat, turns=5.):
    """Short lengths of two-ply thread. X: (count, points, 3)."""
    X = np.asarray(X, float); T = unit(np.gradient(X, axis=1)); up = unit(np.array((0, 0, 1.)) - T * T[..., 2:]); sd = np.cross(T, up); q = np.linspace(0, 1, X.shape[1]); w = np.tile((1 - .55 * (2 * q - 1) ** 6) * r, (len(X), 1)); L = np.linalg.norm(np.diff(X, axis=1), axis=-1).sum(1)[:, None]
    ph = 2 * math.pi * turns * L / .20 * q[None] + np.arange(len(X))[:, None]; return tubes(name, np.concatenate([X + (w * np.cos(ph + a))[..., None] * up * .8 + (w * np.sin(ph + a))[..., None] * sd * .8 for a in (0, math.pi)]), np.concatenate([w * 1.02] * 2), mat, 7)

def blind_cloth(HEM=.43, SEAM=.335):
    """Black, almost without sheen: big letters go on top, and it must not light the face of someone with closed eyes."""
    x0, x1, y0, y1 = drape.SHEET; ny, nx = 900, 900; g = np.random.default_rng(12); H = upsample(np.load(os.path.join(TEX, 'blind_cloth.npy')).astype(float)[..., None], ny, nx)[..., 0]; H -= H.min() - .02; xs, d = np.linspace(x0, x1, nx)[None], np.linspace(0, y1 - y0, ny)[:, None]; V = np.stack(np.broadcast_arrays(xs, y0 + d, H), -1).copy(); nz = lambda f, sd, ax=1., ay=1., b=3.: gnoise(ny, nx, nx / (x1 - x0), f, sd, b, ay, ax)
    cloth = m_drape(); gold = m_gold('gold', (.560, .360, .110), (.200, .100, .026))
    # an uneven cut and a hem turned over by hand: a step, puckers where the thread pulls
    cut = .050 * nz(1.7, 21, b=5.)[:1] + .007 * nz(.30, 22)[:1]; V[..., 1] += cut * np.exp(-d / .8); step = 1 - sstep(HEM - .035, HEM + .03, d + .014 * nz(.8, 23, b=4.)); ridge = np.exp(-((d - HEM + .02) / .030) ** 2); pull = np.exp(-((d - SEAM) / .075) ** 2); near = np.exp(-(np.abs(d - SEAM) / .26) ** 1.6)
    V[..., 2] += .030 * step + .014 * ridge - .014 * pull + .0085 * near * nz(.24, 24, ax=1., ay=5., b=4.) + .0110 * near * nz(.60, 25, ax=1., ay=3.5, b=5.)          # puckers run across the seam
    S = Sheet('sheet', V.swapaxes(0, 1), cloth, thick=.030, edge=(0,)); at = lambda x, off: S.at((np.asarray(x) - x0) / (x1 - x0) * (nx - 1), np.asarray(off) / (y1 - y0) * (ny - 1))
    # running stitches by an unsteady hand; one is missing where the thread broke
    X, x, q = [], x0 + .3, np.linspace(0, 1, 26)
    while x < x1 - .3:
        l = .205 * g.uniform(.78, 1.25); o = SEAM + g.normal(0, .010) + np.array((-.5, .5)) * g.normal(0, .026)
        if not 2.52 < x < 2.80: P, N = at(x + l * q, o[0] + (o[1] - o[0]) * q); X.append(P - N * (-.006 + .026 * np.sin(q * math.pi) ** .5)[:, None])
        x += l + .118 * g.uniform(.7, 1.45)
    twine('seam', X, .0135, gold)
    P, N = at([2.50, 2.55, 2.63, 2.58], [SEAM, SEAM - .035, SEAM - .12, SEAM - .24]); e = at([2.62], [.0])[0][0]; W = spline([tuple(p - n * h) for p, n, h in zip(P, N, (-.004, .035, .020, .016))] + [(e[0] + .02, e[1] - .03, e[2] + .012), (e[0] + .10, e[1] - .11, .022), (e[0] + .06, e[1] - .19, .018), (e[0] + .15, e[1] - .26, .018), (e[0] + .27, e[1] - .235, .018)], 200); twine('loose', W[None], .0085, gold)
    # frayed edge
    k = np.sort(g.choice(nx, 620)); E = V[0, k] + (0, 0, .004); threads('fringe', E, np.tile((0., -1., -.12), (len(E), 1)), 420, cloth, .060, .0030, 14); threads('fringe2', E[::9], np.tile((0., -1., -.05), (len(E[::9]), 1)), 34, cloth, .15, .0028, 15)

VIEWB = ((.100, .130), .12, 1.08)             # item_blindfold: centre, aim height, fit

if __name__ == '__main__':
    if want('item_blindfold'):
        c, z, f = VIEWB; w = 2.3 * f; stage(); item_blindfold(); view(w, w, 512 / w, c, 28., z); passes('item_blindfold', 320); note('item_blindfold', anchor='frame centre', fit=f)
    if want('blind_cloth'):
        lamp(); blind_cloth(); view(10., 11.11, 100, (0, 0), 0.); passes('blind_cloth', 256, flat=True); note('blind_cloth', anchor='frame centre', alpha='lower edge only; the other three borders bleed')

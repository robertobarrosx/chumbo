"""Colete de couro, the drape: one tailor's pattern (two fronts worn open, their hem in two points, and a back; joined at the shoulders and the sides) settled by
Blender's cloth solver in the three ways the game shows it. Results are cached in build/props_tex/vest_<state>.npz: P positions, Q pattern coordinates, S sheet
(0 front, 1 back), F triangles.

    blender -b --factory-startup -t 4 -P tool/blender/vest_sim.py -- up flat limp [edge=.042]

    up      on an invisible tailor's dummy, an iron plate on its chest that pushes the two fronts apart from below
    flat    dropped on the table, the plate inside, some body left in it
    limp    the dummy half empty, the plate gone

Garment axes: x to the right as we look at it, y up, z towards us. One unit is a hundred units of the table. props_vest.py cuts the leather itself out of these
surfaces, so the mesh may stay coarse: a finer one crumples like paper."""
import bpy, math, os, sys, time
import numpy as np
from mathutils import Vector
from mathutils.geometry import delaunay_2d_cdt

ARGS = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
TEX = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', 'build', 'props_tex'))
opt = lambda n, d: next((type(d)(a.split('=')[1]) for a in ARGS if a.startswith(n + '=')), d)

# ---------------------------------------------------------------- the pattern, right half (x > 0)
def cat(P, n=16):
    P = np.array(P, float); g = lambda i: P[min(max(i, 0), len(P) - 1)]; o = []; t = np.linspace(0, 1, n, endpoint=False)[:, None]
    for i in range(len(P) - 1): a, b, c, d = g(i - 1), g(i), g(i + 1), g(i + 2); o.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.vstack(o + [P[-1:]])
NP, SP, UA, HS, PT, FE = (.205, .800), (.500, .710), (.618, .128), (.630, -.600), (.186, -.816), (.012, -.648)      # neck point, shoulder point, underarm, hem at the side, point of the hem, foot of the front edge
PLATE, PR = (0., .115), .363                                                                                    # where the iron plate sits, and its radius
SHO = np.array([NP, SP]); ARM = cat([SP, (.440, .580), (.418, .430), (.466, .250), UA]); ARMB = cat([SP, (.488, .572), (.479, .425), (.519, .268), UA]); SIDE = cat([UA, (.600, -.100), (.582, -.280), (.600, -.450), HS])
HEM1, HEM2 = cat([HS, (.503, -.650), (.341, -.735), PT]), cat([PT, (.090, -.737), FE])                            # from the side to the point, from the point to the front edge
EDGE = cat([FE, (.066, -.460), (.120, -.225), (.156, .020), (.168, .215), (.184, .470), NP]); NECKB = cat([(0, .704), (.108, .715), (.174, .750), NP]); HEMB = cat([HS, (.440, -.690), (.200, -.730), (0, -.738)])
mir = lambda P: np.asarray(P) * (-1, 1)
FRONT = np.vstack([p[:-1] for p in (SHO, ARM, SIDE, HEM1, HEM2, EDGE)])      # closed outline, clockwise from the neck point

def even(P, h):
    d = np.r_[0, np.cumsum(np.hypot(*np.diff(P, axis=0).T))]; n = max(2, round(d[-1] / h) + 1); u = np.linspace(0, d[-1], n); return np.stack([np.interp(u, d, P[:, k]) for k in (0, 1)], 1)

def inside(P, x, y):
    c = np.zeros(x.shape, bool)
    for (ax, ay), (bx, by) in zip(P, np.roll(P, -1, 0)):
        if ay != by: c ^= ((ay > y) != (by > y)) & (x < (bx - ax) * (y - ay) / (by - ay) + ax)
    return c

def sheet(poly, h, seed):
    """Triangles inside a closed outline whose points are already evenly spaced."""
    g = np.random.default_rng(seed); x0, y0, x1, y1 = *poly.min(0), *poly.max(0); ys = np.arange(y0, y1, h * .866); X = np.concatenate([np.stack([np.arange(x0 + (j % 2) * h / 2, x1, h), np.full(len(np.arange(x0 + (j % 2) * h / 2, x1, h)), y)], 1) for j, y in enumerate(ys)]); X += g.uniform(-.24, .24, X.shape) * h
    X = X[inside(poly, X[:, 0], X[:, 1])]; far = np.min(np.hypot(X[:, None, 0] - poly[None, :, 0], X[:, None, 1] - poly[None, :, 1]), 1); X = X[far > .72 * h]; n = len(poly); V = np.vstack([poly, X])
    v, _, f, *_ = delaunay_2d_cdt([Vector(p) for p in V], [(i, (i + 1) % n) for i in range(n)], [], 1, 1e-6); assert len(v) == len(V), (len(v), len(V)); return V, np.array([t for t in f], int)

def pattern(h):
    """All vertices with their pattern coordinates and sheet; seam vertices belong to both sheets (kept once, sheet 0)."""
    m = lambda P: P[::-1] * (-1, 1); cut = lambda *a: np.vstack([p[:-1] for p in a]); sho, arm, armb, side, hem1, hem2, edge, neckb, hemb = (even(p, h) for p in (SHO, ARM, ARMB, SIDE, HEM1, HEM2, EDGE, NECKB, HEMB))
    f = cut(sho, arm, side, hem1, hem2, edge); sheets = [(f, 0, 1), (f[::-1] * (-1, 1), 0, 2), (cut(neckb, sho, armb, side, hemb, m(hemb), m(side), m(armb), m(sho), m(neckb)), 1, 3)]; Q, S, F, key = [], [], [], {}
    seam = {tuple(np.round(p, 5)) for P in (sho, side) for q in (P, m(P)) for p in q}
    for poly, s, seed in sheets:
        V, f = sheet(poly, h, seed); idx = []
        for p in V:
            k = tuple(np.round(p, 5)); k = k if k in seam else None
            if k is not None and k in key: idx.append(key[k]); continue
            if k is not None: key[k] = len(Q)
            idx.append(len(Q)); Q.append(p); S.append(s)
        f = np.array(idx)[f]; F.append(f if s == 0 else f[:, ::-1])
    Q, S, F = np.array(Q), np.array(S), np.vstack(F); keep = (F[:, 0] != F[:, 1]) & (F[:, 1] != F[:, 2]) & (F[:, 0] != F[:, 2]); return Q, S, F[keep]

# ---------------------------------------------------------------- the solver
def scene(gravity):
    bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; sc.gravity = gravity; sc.render.fps = 25; return sc

def add(name, V, F):
    me = bpy.data.meshes.new(name); me.from_pydata([tuple(map(float, v)) for v in V], [], [tuple(map(int, f)) for f in F]); me.update(); o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); return o

def solid(o, outer=.012, friction=12.):
    c = o.modifiers.new('c', 'COLLISION'); s = o.collision; s.thickness_outer = outer; s.thickness_inner = .05; s.cloth_friction = friction; s.damping = .4; s.use_culling = False; return o

def loft(name, rows, n=64):
    """rows: (y, half width, half depth, z of the middle). Closed at both ends."""
    t = np.linspace(0, 2 * math.pi, n, endpoint=False); V = [(a * math.cos(k), y, z + b * math.sin(k)) for y, a, b, z in rows for k in t]; m = len(rows); F = [(j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i) for j in range(m - 1) for i in range(n)]; return add(name, V, F + [tuple(range(n))[::-1], tuple((m - 1) * n + i for i in range(n))])

def disc(name, r, t, loc):
    """A plate with a rounded rim, facing us."""
    p = [(.0, -t / 2), (r * .6, -t / 2), (r - t / 2, -t / 2), (r, 0), (r - t / 2, t / 2), (r * .6, t / 2), (.0, t / 2)][1:-1]; n = 56; a = np.linspace(0, 2 * math.pi, n, endpoint=False); V = [(loc[0] + q * math.cos(k), loc[1] + q * math.sin(k), loc[2] + z) for q, z in p for k in a]; m = len(p)
    return add(name, V, [(j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i) for j in range(m - 1) for i in range(n)] + [tuple(range(n))[::-1], tuple((m - 1) * n + i for i in range(n))])

def solve(sc, start, rest, F, frames, pins=None, tension=60., bend=6., shear=20., mass=.30, air=1.5, target=None, move=(1, 40), quality=10):
    """start, rest: positions. pins: weights 0..1 of points held in place, or led to `target` between the two frames of `move`. Returns the settled positions."""
    o = add('cloth', start, F); o.shape_key_add(name='start'); k = o.shape_key_add(name='rest'); k.data.foreach_set('co', np.asarray(rest, np.float32).ravel()); k.value = 0.
    if target is not None:
        w = o.shape_key_add(name='led'); w.data.foreach_set('co', np.asarray(target, np.float32).ravel())
        for f in range(move[0], move[1] + 1): t = (f - move[0]) / (move[1] - move[0]); w.value = t * t * (3 - 2 * t); w.keyframe_insert('value', frame=f)
    c = o.modifiers.new('c', 'CLOTH'); s, q = c.settings, c.collision_settings; s.quality = quality; s.mass = mass; s.air_damping = air; s.tension_stiffness = s.compression_stiffness = tension; s.shear_stiffness = shear; s.bending_stiffness = bend; s.tension_damping = s.compression_damping = 12.; s.shear_damping = 10.; s.bending_damping = 1.5
    s.rest_shape_key = k; q.collision_quality = 4; q.distance_min = .010; q.use_self_collision = True; q.self_distance_min = .012; q.self_friction = 8.
    if pins is not None:
        g = o.vertex_groups.new(name='pin')
        for i in np.nonzero(pins > 0)[0]: g.add([int(i)], float(pins[i]), 'REPLACE')
        s.vertex_group_mass = 'pin'; s.pin_stiffness = 1.
    c.point_cache.frame_start = 1; c.point_cache.frame_end = frames; t = time.time(); last = None
    for f in range(1, frames + 1):
        sc.frame_set(f)
        if f % 20 == 0 or f == frames:
            P = read(o); print('  frame %d  %.0f s  move %.4f' % (f, time.time() - t, 0 if last is None else np.abs(P - last).max()), flush=True); last = P
    return read(o)

def read(o): e = o.evaluated_get(bpy.context.evaluated_depsgraph_get()); a = np.empty(len(e.data.vertices) * 3, np.float32); e.data.vertices.foreach_get('co', a); return a.reshape(-1, 3).astype(float)

def flatrest(Q, S): return np.column_stack([Q, np.where(S == 0, .001, -.001)])

# A tailor's dummy: a chest, a waist, stubs that keep the armholes open, padding along the shoulders.
BODY = [(-1.0, .560, .186, .0), (-.72, .550, .188, .0), (-.45, .512, .180, .0), (-.26, .496, .180, .005), (-.05, .520, .186, .010), (.10, .545, .188, .010), (.25, .522, .184, .008), (.42, .455, .165, .0), (.54, .410, .130, -.01), (.62, .370, .085, -.02)]
PZ = .222                                              # how far in front of the middle of the body the middle of the plate sits

def tube(name, C, rs, n=40, up=(0, 0, 1)):
    """Closed tube along C; rs: (radius across, radius along `up`) per point."""
    C, rs = np.array(C, float), np.array(rs, float); T = np.gradient(C, axis=0); T /= np.linalg.norm(T, axis=1)[:, None]; U = np.array(up, float) - T * (T @ np.array(up, float))[:, None]; U /= np.linalg.norm(U, axis=1)[:, None]; W = np.cross(T, U); t = np.linspace(0, 2 * math.pi, n, endpoint=False)
    V = (C[:, None] + W[:, None] * (rs[:, :1] * np.cos(t))[..., None] + U[:, None] * (rs[:, 1:] * np.sin(t))[..., None]).reshape(-1, 3); m = len(C); F = [(j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i) for j in range(m - 1) for i in range(n)]; return add(name, V, F + [tuple(range(n))[::-1], tuple((m - 1) * n + i for i in range(n))])

def body(grow=45, thin=.05, wide=1., deep=1., drop=0., plate=True):
    """The dummy, flat between the two sheets at first; it swells to its depth in `grow` frames, so that it never starts inside the cloth. The plate rides on its chest."""
    o = [loft('body', [(y - drop, a * wide, b * deep, z) for y, a, b, z in BODY])]
    for k in (1, -1):
        x = np.linspace(.42, .78, 12); o.append(tube('arm', [(k * q, .428 - drop - .02 * (q - .40), -.005) for q in x], [(.200, .110 * deep) for q in x]))
        o.append(tube('pad', cat([(k * .08, .752 - drop, -.02), (k * .22, .738 - drop, -.02), (k * .36, .692 - drop, -.02), (k * .480, .652 - drop, -.02)], 8), [(.036, .062 * (.5 + .5 * deep))] * 25, 24))
    if plate: o.append(disc('plate', PR + .004, .050, (*PLATE, PZ)))
    for q in o:
        solid(q, .010, 6.)
        for f in range(1, grow + 1): t = f / grow; q.scale = (1, 1, thin + (1 - thin) * t * t * (3 - 2 * t)); q.keyframe_insert('scale', index=2, frame=f)
    return o

def flatpose(Q, S, gap=.022, seed=3):
    """Two sheets lying on one another, a little apart, closed at the seams."""
    e = np.full(len(Q), 9.)
    for P in (SHO, SIDE): c = even(P, .01); e = np.minimum(e, np.min(np.hypot(np.abs(Q[:, None, 0]) - c[None, :, 0], Q[:, None, 1] - c[None, :, 1]), 1))
    g = np.random.default_rng(seed); return np.column_stack([Q, np.where(S == 0, 1, -1) * gap * np.minimum(1, e / .05) ** .5]) + g.normal(0, .0008, (len(Q), 3))

def on_edge(Q, S):
    """Vertices of the two front edges."""
    c = even(EDGE, .004); return (S == 0) & (np.min(np.hypot(np.abs(Q[:, None, 0]) - c[None, :, 0], Q[:, None, 1] - c[None, :, 1]), 1) < .003)

def up(h):
    Q, S, F = pattern(h); sc = scene((0, -9.8, 0)); body(); X = flatpose(Q, S); T = X.copy(); m = on_edge(Q, S); y = Q[:, 1]
    z = np.interp(y, (-.85, -.66, -.46, -.18, .09, .37, .50, .64, .80), (.205, .214, .236, .262, .272, .268, .218, .122, .0)); T[m, 2] = z[m]; pins = np.where(m & (y < .60), .30, 0.); return solve(sc, X, flatrest(Q, S), F, opt('frames', 100), pins=pins, target=T, move=(1, 45), bend=opt('bend', 60.), tension=90.), Q, S, F

LENS = [(y, a, b, b - .020) for y, a, b in ((-.84, .46, .034), (-.66, .50, .056), (-.40, .51, .078), (-.10, .51, .092), (.10, .48, .092), (.28, .37, .078), (.45, .34, .050), (.60, .30, .028), (.68, .26, .014))]      # the air that stays in stiff leather, measured from the middle of the two sheets

FZ = .175                                              # and above the table, lying down
def flat(h):
    """Dropped on the table with the plate inside: one front lies a little further open, the hem slews round."""
    Q, S, F = pattern(h); sc = scene((0, 0, -9.8)); g = add('ground', [(-3, -3, 0), (3, -3, 0), (3, 3, 0), (-3, 3, 0)], [(0, 1, 2, 3)]); solid(g, .008, 3.); o = solid(loft('body', LENS), .008, 6.); d = solid(disc('plate', PR + .004, .050, (*PLATE, FZ - .050)), .010, 6.)
    for q in (o, d):
        q.location = (0, 0, .050)
        for f in range(1, 46): t = f / 45; q.scale = (1, 1, .03 + .97 * t * t * (3 - 2 * t)); q.keyframe_insert('scale', index=2, frame=f)
    X = flatpose(Q, S, .022); X[:, 2] += .050; x, y = Q[:, 0], Q[:, 1]; T = X.copy(); pins = np.zeros(len(Q)); k = opt('push', 1.); m = on_edge(Q, S); z = np.interp(y, (-.85, -.66, -.46, -.18, .09, .37, .50, .64, .80), (.075, .090, .160, .214, .226, .220, .160, .100, .060)); T[m, 2] = z[m]; pins[m & (y < .60)] = .45
    a = np.interp(y, (-.65, -.30, .10, .40, .62), (.030, .070, .090, .060, .0)) * k; T[m, 0] += np.where(x > 0, a, -.70 * a)[m]; r = np.hypot(x - SP[0], y - SP[1]) < .10; T[r] += (-.030 * k, -.030 * k, .010); pins[r] = .5; r = np.hypot(x + HS[0], y - HS[1]) < .09; T[r] += (.030 * k, .010 * k, .0); pins[r] = .4
    return solve(sc, X, flatrest(Q, S), F, opt('frames', 90), pins=pins, target=T, move=(1, 60), bend=opt('bend', 60.), tension=80., air=3.), Q, S, F

def limp(h):
    """The plate gone, the dummy half empty: shoulders drop, the fronts sag towards the middle."""
    Q, S, F = pattern(h); sc = scene((0, -9.8, 0)); body(wide=.93, deep=.62, drop=.035, plate=False); X = flatpose(Q, S); T = X.copy(); m = on_edge(Q, S); x, y = Q[:, 0], Q[:, 1]; sg = np.sign(x)
    z = np.interp(y, (-.85, -.66, -.40, -.10, .15, .42, .62, .80), (.200, .185, .150, .140, .140, .120, .080, .0)); T[m] += np.column_stack([sg * np.interp(y, (-.7, -.2, .3), (.030, -.045, .0)) + .020 * (y < .3), -.035 + 0 * y, z - X[:, 2]])[m]; pins = np.where(m & (y < .55), .30, 0.)
    return solve(sc, X, flatrest(Q, S), F, opt('frames', 110), pins=pins, target=T, move=(1, 45), bend=opt('bend', 26.), tension=70.), Q, S, F

if __name__ == '__main__':
    h = opt('edge', .042)
    for n in [a for a in ARGS if '=' not in a]:
        t = time.time(); P, Q, S, F = globals()[n](h); np.savez(os.path.join(TEX, 'vest_%s.npz' % n), P=P.astype(np.float32), Q=Q.astype(np.float32), S=S.astype(np.int8), F=F.astype(np.int32)); print('CLOTH %s %d points %d faces %.0f s  x %.2f..%.2f y %.2f..%.2f z %.2f..%.2f' % (n, len(P), len(F), time.time() - t, P[:, 0].min(), P[:, 0].max(), P[:, 1].min(), P[:, 1].max(), P[:, 2].min(), P[:, 2].max()), flush=True)

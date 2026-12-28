"""What people left on the stairs of tool/blender/well.py, one thing for each step: whoever comes close should be able to tell a story.

Every thing is built around the origin, lying on z = 0, ten times larger than it is in the well (so that the materials of the other props
fit), with +y towards the wall. `shrink` brings the materials down to size together with the mesh.
"""
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from props_lib import *
from props_rope import nmesh, quads
from props_shells import shell

F = np.float32
tau = 2 * math.pi
bump_ = lambda t: t * t * (3 - 2 * t)

def shrink(k, before):
    """Distances inside a shader are measured in the world, not in the object: AO, bevels, bumps, the depth light sinks into wax."""
    for m in bpy.data.materials:
        if m.name in before or not m.use_nodes: continue
        for n in m.node_tree.nodes:
            q = {'AMBIENT_OCCLUSION': 'Distance', 'BEVEL': 'Radius', 'BUMP': 'Distance', 'BSDF_PRINCIPLED': 'Subsurface Scale'}.get(n.type)
            if q: n.inputs[q].default_value *= k

def solid(o, t, offset=-1.):
    m = o.modifiers.new('t', 'SOLIDIFY'); m.thickness = t; m.offset = offset; m.use_even_offset = True; return o

def polar_sheet(name, fn, nr, na, mat):
    """Closed round sheet: fn(t 0..1 from the centre, angle) -> x, y, z arrays."""
    t, a = np.meshgrid(np.linspace(0, 1, nr), np.linspace(0, tau, na, endpoint=False), indexing='ij'); return nmesh(name, np.stack(fn(t, a), -1), quads(nr, na, True), mat)

# ---------------------------------------------------------------- 1, the door: its key, and the padlock somebody opened
def key():
    iron = m_iron('key', rust=.50, base=(.150, .142, .140), rough=.38, radius=.05, wear=1., bright=(.60, .57, .53), spot=1.3)
    bow = ring('bow', .46, .118, iron, (-1.04, 0, 0), seg=72, sec=18); bow.scale = (1., 1.24, 1.); o = [bow, sweep('shank', [(-.64, 0, 0), (0, 0, 0), (1.30, 0, 0)], [.112, .100, .094], iron, seg=24)]
    for x, r, w in ((-.56, .175, .09), (-.40, .145, .07), (.58, .140, .07)): o.append(lathe('collar', [(0, -w), (r * .75, -w), (r, -w * .3), (r, w * .3), (r * .75, w), (0, w)], iron, (x, 0, 0), XR, seg=32))
    bit = [(.72, 0), (.72, .72), (.86, .72), (.86, .47), (.95, .47), (.95, .72), (1.07, .72), (1.07, .36), (1.15, .36), (1.15, .72), (1.25, .72), (1.25, 0)]; o.append(slab('bit', bit, .15, iron, .025, smooth_pts=False))
    k = fuse(join('key', o), .024, 3); rough_up(k, .012, 3.2, 4, 2.); k.location.z = .115; return k

def padlock():
    iron = m_iron('lock', rust=.62, base=(.110, .104, .102), rough=.42, radius=.05, wear=.9, spot=1.2); brass = m_brass('lockbrass', tarnish=.85, rough=.32, wear=.8, radius=.02); black = m_flat('hole', (.004, .004, .004), .95, bump=0.)
    out = [(-.50, -.58), (0, -.66), (.50, -.58), (.62, -.05), (.52, .42), (0, .52), (-.52, .42), (-.62, -.05)]; b = slab('body', out, .46, iron, .10, (0, 0, .23)); b = fuse(b, .030, 2); rough_up(b, .014, 2.4, 4, 5.)
    U = [(0, 0), (0, .36), (.09, .60), (.34, .72), (.59, .60), (.68, .36), (.68, .10)]; a = math.radians(34); o = sweep('shackle', [(-.36 + x * math.cos(a) - y * math.sin(a), .44 + x * math.sin(a) + y * math.cos(a), .24) for x, y in U], .100, iron, seg=22, n=70); rough_up(bake(o), .006, 4, 3, 1.)
    slab('cover', [(-.12, .16), (0, .22), (.12, .16), (.13, 0), (.07, -.20), (0, -.27), (-.07, -.20), (-.13, 0)], .05, brass, .018, (0, -.04, .475)); lathe('hole', [(0, .006), (.050, .006), (.050, 0)], black, (0, .03, .500), seg=24); box('slot', (.050, .16, .012), (0, -.06, .500), black, 0)
    for x, y in ((-.40, -.44), (.40, -.44), (-.40, .30), (.40, .30)): lathe('rivet', [(0, .050), (.035, .044), (.060, .022), (.066, -.01)], iron, (x, y, .455), seg=20)

# ---------------------------------------------------------------- 3, the lean table: a clean plate
def m_enamelware():
    s = PM('enamelware'); o = s.n('TexCoord').outputs['Object']; q = s.n('SeparateXYZ', i_0=o); r = s.n('VectorMath', operation='LENGTH', i_0=s.n('CombineXYZ', i_0=q.outputs[0], i_1=q.outputs[1]).outputs[0]).outputs['Value']
    big, fine = s.noise(o, 1.9, 6, .66, .5), s.noise(o, 14, 5, .7); rim = s.ramp(s.add(r, s.mul(s.math('SUBTRACT', fine, .5), .05)), [(1.155, 0.), (1.175, 1.)]); col = s.mix(s.mul(s.ramp(big, [(.4, 0.), (.7, 1.)]), .35), (.66, .64, .57), (.42, .37, .28)); col = s.mix(rim, col, (.018, .040, .135))
    m = s.add(big, s.mul(s.ramp(r, [(.95, 0.), (1.27, 1.)]), .10), s.mul(s.math('SUBTRACT', fine, .5), .10)); chip, halo = s.ramp(m, [(.660, 0.), (.672, 1.)]), s.ramp(m, [(.615, 0.), (.66, .8)]); col = s.mix(halo, col, (.26, .135, .065)); col = s.mix(chip, col, s.mix(fine, (.010, .008, .008), (.085, .036, .018)))
    col = s.mix(s.mul(s.scratches(6, .02, .55, .5, 14., False), .5), col, (.20, .19, .18)); col = s.mix(s.mul(s.cavity(.30, .3, .9), .6), col, (.05, .036, .024))
    return s.fin(col, s.sat(s.add(.13, s.mul(chip, .6), s.mul(fine, .12))), 0., s.bump(s.add(s.mul(chip, -1.), s.mul(fine, .06)), .5, .03), coat=s.math('SUBTRACT', 1., chip), coat_rough=.10)

def plate():
    p = [(0, .070), (.70, .070), (.80, .082), (.90, .135), (.99, .200), (1.10, .232), (1.21, .250), (1.255, .262), (1.285, .244), (1.265, .220), (1.11, .194), (1.00, .160), (.91, .088), (.80, .030), (.68, .015), (.66, 0), (.60, 0), (.58, .015), (0, .015)]; lathe('plate', p, m_enamelware(), seg=180)

def spoon():
    st = m_steel('spoon', rough=.26, tarnish=.75, rust=.12, radius=.02); sweep('stem', [(-1.42, 0, .10), (-1.20, 0, .11), (-.40, 0, .19), (.10, 0, .20), (.34, 0, .13)], [(.115, .030), (.125, .034), (.052, .042), (.050, .040), (.09, .034)], st, seg=24, power=2.6, n=60)
    def bowl(t, a): x, y = t * np.cos(a), t * np.sin(a); return .68 + .40 * x, .275 * y * (1 - .13 * x), .155 - .135 * (1 - t ** 2.2)
    solid(polar_sheet('bowl', bowl, 40, 96, st), .030)

# ---------------------------------------------------------------- 4, the mirror: broken, every piece looks somewhere else
def mirror():
    brass = m_brass('mirrorframe', tarnish=.80, rough=.30, verd=.5, radius=.03, wear=.9, bump=.16); s = PM('silvering'); o = s.n('TexCoord').outputs['Object']; q = s.noise(o, 2.6, 7, .72, .6); spot = s.ramp(s.add(q, s.mul(s.noise(o, 13, 5, .7), .12)), [(.645, 0.), (.70, 1.)]); glass_ = s.fin(s.mix(spot, (.86, .88, .87), (.035, .030, .026)), s.sat(s.add(.03, s.mul(spot, .5))), s.math('SUBTRACT', 1., s.mul(spot, .9)))
    black = m_flat('back', (.010, .008, .007), .9, bump=.2); f = ring('frame', 1.00, .135, brass, (0, 0, .15), seg=160, sec=24, rz=.13); f.scale = (1., 1.22, 1.); f2 = ring('lip', .885, .045, brass, (0, 0, .235), seg=160, sec=16); f2.scale = (1., 1.245, 1.)
    for i in range(44): a = tau * i / 44; ball('bead', .050, brass, (1.06 * math.cos(a), 1.285 * math.sin(a), .225), seg=16)
    b = lathe('back', [(0, .13), (.98, .13)], black, seg=120); b.scale = (.96, 1.2, 1.); turned('handle', [(0, .10), (.05, .16), (.13, .19), (.21, .12), (.33, .11), (.55, .165), (.85, .185), (1.12, .135), (1.22, .12), (1.30, .17), (1.40, .165), (1.50, .0)], brass, 90, loc=(0, -1.24, .15), rot=(math.pi / 2, 0, 0), seg=48)
    g = np.random.default_rng(8); n = 340; A, B = .925, 1.150; X, Y = np.meshgrid(np.linspace(-A, A, n), np.linspace(-B, B, n)); hx, hy = .20, .30; ang = np.arctan2(Y - hy, X - hx); rr = np.hypot(X - hx, Y - hy); K = 9; rays = (np.arange(K) + g.uniform(-.30, .30, K)) * tau / K; ang = (ang + .05 * np.sin(rr * 5 + 1.) - rays[0]) % tau; rays = rays - rays[0]
    sec = np.searchsorted(rays, ang, 'right') - 1; nxt = np.r_[rays[1:], tau]; away = np.minimum(ang - rays[sec], nxt[sec] - ang) * rr; mid = (rays[sec] + nxt[sec]) / 2; run = rr * np.cos(ang - mid); R1, R2 = g.uniform(.20, .46, K), g.uniform(.72, 1.15, K); band = (run > R1[sec]).astype(int) + (run > R2[sec]); d = np.minimum.reduce([away, np.abs(run - R1[sec]), np.abs(run - R2[sec])]); idn = sec * 3 + band; Z = np.zeros_like(X)
    for i in range(K * 3):
        q = idn == i
        if q.any(): tx, ty = g.normal(0, .050, 2); Z[q] = tx * (X[q] - X[q].mean()) + ty * (Y[q] - Y[q].mean()) + g.uniform(0, .02)
    ok = ((X / A) ** 2 + (Y / B) ** 2 < 1) & (d > .0105) & (idn != 4 * 3 + 1); c = ok[:-1, :-1] & ok[1:, :-1] & ok[:-1, 1:] & ok[1:, 1:] & (idn[:-1, :-1] == idn[1:, 1:]) & (idn[1:, :-1] == idn[:-1, 1:]); j, i = np.nonzero(c); f = np.stack([j * n + i, j * n + i + 1, (j + 1) * n + i + 1, (j + 1) * n + i], 1); u, inv = np.unique(f, return_inverse=True)
    o = nmesh('shards', np.stack([X, Y, Z + .205], -1).reshape(-1, 3)[u], inv.reshape(-1, 4), glass_); o.data.polygons.foreach_set('use_smooth', np.zeros(len(o.data.polygons), bool))

# ---------------------------------------------------------------- 5, the silent count: a stub of chalk (what it wrote is painted on the stone)
def chalk():
    c = m_flat('chalk', (.74, .73, .68), .95, bump=.5, scale=14, var=.25); o = turned('chalk', [(-.42, 0), (-.41, .09), (-.36, .118), (0, .124), (.30, .118), (.36, .100), (.42, .055), (.44, 0)], c, 60, rot=XR, loc=(0, 0, .118), seg=36); rough_up(bake(o), .022, 4, 4, 3.)

# ---------------------------------------------------------------- 6, the hurry: one shoe
SOLE = [(-1.36, 0), (-1.30, .28), (-1.02, .40), (-.55, .38), (-.10, .40), (.36, .50), (.80, .54), (1.16, .42), (1.36, .08), (1.30, -.24), (1.02, -.44), (.55, -.50), (.10, -.42), (-.50, -.35), (-1.00, -.38), (-1.30, -.26)]
def shoe():
    """A good leather shoe with its laces undone. Somebody took these stairs too fast, and did not come back for it."""
    hide, dark, cord = m_flat('hide', (.270, .128, .058), .42, bump=.55, scale=5, var=1.0), m_flat('lining', (.034, .022, .015), .9, bump=.3, scale=9), m_flat('lace', (.660, .600, .470), .85, bump=.7, scale=26); br = m_brass('eyelet', tarnish=.35, radius=.01)
    q = np.array(SOLE + SOLE[:1], float); n = len(SOLE); th = np.linspace(0, n, 721); i = np.minimum(th.astype(int), n - 1); f = (th - i)[:, None]; g = lambda j: q[np.asarray(j) % n]; ring_ = ((-f + 2 * f ** 2 - f ** 3) * g(i - 1) + (2 - 5 * f ** 2 + 3 * f ** 3) * g(i) + (f + 4 * f ** 2 - 3 * f ** 3) * g(i + 1) + (f ** 3 - f ** 2) * g(i + 2)) / 2
    up_, lo = ring_[ring_[:, 1] >= 0], ring_[ring_[:, 1] < 0]; up_, lo = up_[np.argsort(up_[:, 0])], lo[np.argsort(lo[:, 0])]; U, V = np.meshgrid(np.cos(np.linspace(math.pi, 0, 260)), np.sin(np.linspace(-math.pi / 2, math.pi / 2, 150))); X = U * 1.355; hi, low = np.interp(X, *up_.T), np.interp(X, *lo.T); c, w = (hi + low) / 2, (hi - low) / 2; Y = c + V * w
    tall = np.interp(X, [-1.36, -1.10, -.60, .00, .22, .62, .90, 1.36], [.86, .92, .84, .86, .84, .56, .46, .40]); Z = .16 + tall * np.clip(1 - np.abs(V) ** 3.4, 0, 1) ** .45 * np.clip(1 - np.abs(U) ** 7, 0, 1) ** .5; mid = Y - c * .6
    hole = np.hypot((X + .52) / .64, mid / (.265 + .03 * (X + .5))); gap = np.interp(X, [.02, .66], [.125, .040]); tongue = (X > -.16) * (X < .66) * sm(.16, .13, np.abs(mid))
    Z += .055 * np.exp(-((hole - 1.05) / .055) ** 2) - .050 * sm(gap + .012, gap - .006, np.abs(mid)) * sm(.70, .64, X) * sm(-.06, .02, X) - .022 * np.exp(-((X - .86 - .30 * mid ** 2) / .020) ** 2) + .010 * np.exp(-((X - .90 - .30 * mid ** 2) / .030) ** 2)
    Z -= sum(.022 * np.exp(-((X - x0 - .16 * mid) / .022) ** 2) * np.exp(-(mid / .42) ** 4) for x0 in (.66, .745)) * (np.abs(mid) > .05); inside = sm(1.0, .93, hole); Z = Z * (1 - inside) + (.30 + .03 * mid) * inside; Z = np.maximum(Z, tongue * sm(-.16, -.02, X) * (.93 + .10 * (.2 - X)) * (X < .16))
    o = nmesh('shoe', np.stack([X, Y, Z], -1), quads(150, 260), hide); o.data.materials.append(dark); k = len(o.data.polygons); s = np.empty(k, np.int32); o.data.polygons.foreach_get('loop_start', s); v = np.empty(k * 4, np.int32); o.data.loops.foreach_get('vertex_index', v); h, r = hole.ravel()[v].reshape(-1, 4).mean(1), tongue.ravel()[v].reshape(-1, 4).mean(1); o.data.polygons.foreach_set('material_index', ((h < .97) & (r < .5)).astype(np.int32)); o.data.update()
    slab('welt', [(x * 1.045, y * 1.13) for x, y in SOLE], .17, m_flat('welt', (.360, .225, .120), .62, bump=.5, scale=8), .045, (0, 0, .10)); top = lambda x, y: float(Z[np.unravel_index(np.argmin(np.hypot(X - x, Y - y)), Z.shape)]); xs = (.08, .22, .36, .50); eye = lambda x, sd: (x, float(np.interp(x, *up_.T) + np.interp(x, *lo.T)) * .3 + sd * (float(np.interp(x, [.02, .66], [.125, .040])) + .085))
    for x in xs:
        for sd in (-1, 1): ex, ey = eye(x, sd); lathe('eyelet', [(.030, .012), (.046, .016), (.054, .004), (.054, -.02)], br, (ex, ey, top(ex, ey)), seg=20)
    for j in range(3):
        for sd in (-1, 1): (x0, y0), (x1, y1) = eye(xs[j], sd), eye(xs[j + 1], -sd); m = max(top(x0, y0), top(x1, y1)) + .045 + .040 * (sd > 0); sweep('lace', [(x0, y0, top(x0, y0) + .015), ((x0 + x1) / 2, (y0 + y1) / 2, m + .02), (x1, y1, top(x1, y1) + .015)], [.036] * 3, cord, seg=12)
    x0, y0 = eye(xs[0], 1); sweep('loose', [(x0, y0, top(x0, y0) + .02), (x0 - .04, .33, .98), (.02, .56, .52), (.22, .70, .06), (.56, .80, .04), (.80, .70, .04), (1.02, .84, .04), (1.24, .74, .04)], [.036] * 7 + [.026], cord, seg=12, n=90); x0, y0 = eye(xs[0], -1); sweep('loose', [(x0, y0, top(x0, y0) + .02), (x0 - .10, -.32, .98), (-.16, -.60, .46), (-.34, -.82, .05), (-.06, -1.04, .04), (.26, -.92, .04), (.50, -1.10, .04), (.80, -.98, .04), (.98, -1.12, .04)], [.036] * 8 + [.026], cord, seg=12, n=100)

# ---------------------------------------------------------------- 7, the greed: shells it has already swallowed
def shells():
    """Kinds: live and spent, live, blank and spent. Built once each; the copies share their meshes."""
    out = []
    for live, spent in ((True, True), (False, True), (True, False)):
        with Group(name='shell') as g: shell(live, spent)
        out.append(g)
    return out

# ---------------------------------------------------------------- 8, the bottom: two hats, for the two who got this far
def hat():
    s = PM('felt'); o = s.n('TexCoord').outputs['Object']; big, mid, fine = s.noise(o, 1.1, 6, .62, .4), s.noise(o, 5, 6, .66), s.noise(o, 60, 4, .72); col = s.mix(s.ramp(big, [(.36, 0.), (.66, 1.)]), (.170, .140, .108), (.088, .070, .054)); col = s.mix(s.mul(s.ramp(mid, [(.50, 0.), (.72, 1.)]), .5), col, (.27, .235, .19)); col = s.mix(s.mul(s.convex(.07, .86, .99), .6), col, (.33, .285, .225)); col = s.mix(s.mul(s.cavity(.25, .25, .9), .75), col, (.020, .015, .012))
    felt = s.fin(col, s.sat(s.add(.80, s.mul(fine, .2))), 0., s.bump(s.add(s.mul(fine, .5), s.mul(mid, .5)), .35, .02), sheen=.35, spec=.25); rib = m_flat('hatband', (.030, .020, .022), .55, bump=.5, scale=30, var=.4); H, RX, RY = .98, 1.02, .82
    def top(x, y): c = .40 * np.exp(-(y / .20) ** 2) * sm(-1.00, -.50, x) * sm(1.10, .60, x); p = sum(.30 * np.exp(-(((x - .58) / .30) ** 2 + ((y - q) / .22) ** 2)) for q in (-.42, .42)); return H + .10 * np.cos(x * 1.5) - c - p
    def body(t, a):
        cx, cy = np.cos(a), np.sin(a); k = np.where(t < .34, t / .34 * .84, np.where(t < .60, .84 + (t - .34) / .26 * .16, 1.)); z0 = top(k * RX * .92 * cx, k * RY * .92 * cy); q = np.clip((t - .30) / .32, 0, 1); z = z0 * (1 - bump_(q)) + .10 * bump_(q); shrink_ = .92 + .10 * bump_(q); r = np.clip((t - .62) / .38, 0, 1); edge_ = 1 + r * (1.02 + .05 * np.cos(2 * a) + .02 * np.sin(3 * a + 1)); wx, wy = RX * k * shrink_ * cx, RY * k * shrink_ * cy; o_ = np.maximum(edge_ - 1, 0)
        wx, wy = wx + o_ * .92 * cx, wy + o_ * .86 * cy; z = z - .06 * np.sin(math.pi * np.clip(r * 3, 0, 1)) + (.62 * np.abs(np.sin(a)) ** 2.2 - .16 * np.maximum(np.cos(a), 0) ** 2) * r ** 1.8 + .02 * np.sin(5 * a + 2) * r ** 2; return wx, wy, z
    solid(polar_sheet('hat', body, 200, 360, felt), .060)
    def band(t, a): q = t; return (RX * 1.02 + .035 * np.sin(math.pi * q)) * np.cos(a), (RY * 1.02 + .035 * np.sin(math.pi * q)) * np.sin(a), .10 + .27 * q
    solid(polar_sheet('band', band, 14, 240, rib), .03, 1.); box('knot', (.26, .10, .20), (.05, -RY * 1.02 - .045, .24), rib, .035)

def boater():
    """The other hat: straw, sewn in rings, with its ribbon."""
    s = PM('straw'); o = s.n('TexCoord').outputs['Object']; q = s.n('SeparateXYZ', i_0=o); x, y = q.outputs[0], s.mul(q.outputs[1], 1.10); r = s.n('VectorMath', operation='LENGTH', i_0=s.n('CombineXYZ', i_0=x, i_1=y).outputs[0]).outputs['Value']; a = s.math('ARCTAN2', y, x); big, fine = s.noise(o, 1.6, 6, .62, .4), s.noise(o, 44, 4, .7)
    ring_ = s.math('ABSOLUTE', s.math('SINE', s.mul(r, math.pi / .098))); weave = s.math('SINE', s.add(s.mul(a, 74.), s.mul(s.math('FLOOR', s.mul(r, 1 / .098)), 2.1))); h = s.add(s.math('POWER', ring_, .5), s.mul(weave, .16), s.mul(fine, .2)); col = s.mix(s.ramp(big, [(.36, 0.), (.66, 1.)]), (.600, .455, .235), (.400, .285, .135)); col = s.mix(s.mul(s.ramp(weave, [(.2, 0.), (.9, 1.)]), .35), col, (.300, .200, .090))
    col = s.mix(s.mul(s.ramp(ring_, [(.10, 1.), (.42, 0.)]), .80), col, (.090, .055, .025)); col = s.mix(s.mul(s.cavity(.25, .25, .9), .7), col, (.050, .032, .018)); straw = s.fin(col, .62, 0., s.bump(h, .55, .035), spec=.35); rib = m_flat('boaterband', (.060, .010, .014), .5, bump=.5, scale=30, var=.4); prof = spline([(0, .70, 0), (.60, .70, 0), (.80, .69, 0), (.875, .62, 0), (.890, .40, 0), (.900, .12, 0), (.925, .035, 0), (1.02, .02, 0), (1.25, .02, 0), (1.44, .035, 0)], 150)
    def body(t, a): rr, zz = np.interp(t, np.linspace(0, 1, 150), prof[:, 0]), np.interp(t, np.linspace(0, 1, 150), prof[:, 1]); out = np.clip((rr - .92) / .5, 0, 1); return rr * np.cos(a), rr * np.sin(a) / 1.10, zz + out * (.040 * np.sin(2 * a + .6) + .025 * np.sin(3 * a)) - .05 * np.exp(-(((rr * np.cos(a) - .15) / .34) ** 2 + ((rr * np.sin(a) + .1) / .28) ** 2)) * (rr < .8)
    solid(polar_sheet('boater', body, 150, 300, straw), .055)
    def band(t, a): q = .895 + .030 * np.sin(math.pi * np.clip(t, .02, .98)) ** .5; return q * np.cos(a), q * np.sin(a) / 1.10, .10 + .34 * t
    solid(polar_sheet('boaterband', band, 14, 240, rib), .03, 1.); box('bow', (.30, .10, .24), (.0, -.86, .28), rib, .035)

# ---------------------------------------------------------------- what comes off the walls
def flakes(P, size, seed, mat, thick=.24):
    """Broken bits lying about: flat shards with sharp edges. P: points on the ground, size: one for each."""
    g = np.random.default_rng(seed); vs, fs = [], []
    for p, s in zip(P, size):
        n = int(g.integers(4, 8)); a = np.sort(g.uniform(0, tau, n)); r = s * g.uniform(.55, 1., n); ti = g.normal(0, .16, 2); b = len(vs); h = s * thick * g.uniform(.6, 1.4)
        for up in (0, 1): vs += [(p[0] + q * math.cos(t) * (1 - .10 * up), p[1] + q * math.sin(t) * (1 - .10 * up), p[2] + up * h + ti[0] * q * math.cos(t) + ti[1] * q * math.sin(t)) for t, q in zip(a, r)]
        fs += [tuple(range(b + n, b + 2 * n))] + [(b + i, b + (i + 1) % n, b + n + (i + 1) % n, b + n + i) for i in range(n)]
    return mesh('flakes', vs, fs, mat, smooth=False)

def cobweb(A, B, C_, seed, mat, rings=11, spokes=10, r=.0008):
    """An old web across the corner A (its middle) between the rays to B and C_: threads that sag under their dust, some broken, no two alike."""
    from props_rope import tubes
    g = np.random.default_rng(seed); A, B, C_ = (np.array(q, float) for q in (A, B, C_)); t = np.linspace(0, 1, 18); hang = np.array((0, 0, -1.)); f = np.clip(np.linspace(0, 1, spokes) + np.r_[0, g.normal(0, .032, spokes - 2), 0], 0, 1); X, R = [], []
    ends = [A + ((B - A) * (1 - q) ** .85 + (C_ - A) * q ** .85) * g.uniform(.72, 1.04) for q in f]; bow = [g.normal(0, .030, 3) for _ in ends]; way = lambda i, u: A + (ends[i] - A) * u + bow[i] * (4 * u * (1 - u)) + hang * .018 * (4 * u * (1 - u))
    for i in range(spokes): X.append(np.stack([way(i, u) for u in t])); R.append(g.uniform(.9, 1.5))
    for k in range(rings):
        for i in range(spokes - 1):
            u0 = ((k + 1.2) / (rings + 1.2)) ** .85 + g.normal(0, .012); u1 = u0 + g.normal(0, .016)
            if g.random() < .16 + .28 * u0 * (i % 4 == 2) or u0 > .97: continue
            p0, p1 = way(i, u0), way(i + 1, u1); L = np.linalg.norm(p1 - p0); sag = L * g.uniform(.10, .30); X.append(p0 + (p1 - p0) * t[:, None] + ((A - (p0 + p1) / 2) / max(np.linalg.norm(A - (p0 + p1) / 2), 1e-6) * .7 + hang * .5) * (4 * t * (1 - t))[:, None] * sag); R.append(g.uniform(.5, 1.1))
    for _ in range(9): i, u = int(g.integers(0, spokes)), g.uniform(.3, .95); p = way(i, u); L = g.uniform(.02, .07); d = g.normal(0, .3, 3); X.append(p + (hang + d) * L * t[:, None] + d[::-1] * L * (t ** 2)[:, None]); R.append(.6)        # loose ends, with dust on them
    X = np.array(X); clump = 1 + 1.4 * np.clip(g.normal(-.6, .8, (len(X), 18)), 0, 2); return tubes('web', X, r * np.array(R)[:, None] * clump, mat, 5)

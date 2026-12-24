"""The shotgun. Barrel along +X, sight rib up (+Y), seen from +Z; frame 8.4 x 2.4 units centred at (0, -0.2).

    blender -b --factory-startup -P tool/blender/gun.py -- [draft] [flat] [aim] [flash] [only=gun,pump] [px=60] [frames=0,8,15]

flat  -> gun, gun_sawed, pump (beauty, normal, roughness, contact shadow)
aim   -> 16 frame roll + pitch sequence, barrel down in the image, perspective growing from orthographic
flash -> last pose lit by the muzzle flash alone
"""
import sys, os; sys.path.insert(0, os.path.dirname(__file__))
from lib import *
F = np.float32
GP = 260 if DRAFT else 420        # painted map density
VERSION = source_version(__file__, map=GP, px=arg('px'))
MUZZLE = {False: 3.90, True: 2.95}  # barrel end (x) of the full and of the sawn-off gun; the saw cut sits just past the magazine cap

# ================================================================ painted maps
STOCK_TOP = [(-1.02, .36), (-1.18, .335), (-1.45, .235), (-1.80, .075), (-2.25, .022), (-3.0, .004), (-3.60, -.018), (-3.90, -.035)]
STOCK_BOT = [(-1.02, -.20), (-1.20, -.255), (-1.42, -.395), (-1.62, -.490), (-1.95, -.565), (-2.4, -.690), (-3.1, -.905), (-3.72, -1.085), (-3.90, -1.130)]
def curve(pts):
    """Smooth monotone interpolation x -> y through a few control points."""
    p = np.array(sorted(pts)); x, y = p[:, 0], p[:, 1]; h = np.diff(x); d = np.diff(y) / h; m = np.r_[d[0], (d[:-1] * h[1:] + d[1:] * h[:-1]) / (h[1:] + h[:-1]), d[-1]]
    def f(q):
        q = np.clip(q, x[0], x[-1]); i = np.clip(np.searchsorted(x, q) - 1, 0, len(h) - 1); t = (q - x[i]) / h[i]
        return y[i] * (1 + 2 * t) * (1 - t) ** 2 + h[i] * m[i] * t * (1 - t) ** 2 + y[i + 1] * t * t * (3 - 2 * t) + h[i] * m[i + 1] * t * t * (t - 1)
    return f
top, bot = curve(STOCK_TOP), curve(STOCK_BOT)

WX0, WY0, WW, WH = -4.1, -1.25, 6.8, 1.85
def walnut_maps():
    """Figured walnut for stock and fore-end: dark pigment streaks, fiddleback shimmer, checkering, wear and notches."""
    P = GP; nx, ny = int(WW * P), int(WH * P); x = ((np.arange(nx) + .5) / P + WX0).astype(F); y = ((np.arange(ny) + .5) / P + WY0).astype(F); X, Y = np.meshgrid(x, y)
    V = (Y - .21 * (X + 1.3) * (X < -.5)).astype(F)                                  # straight grain that runs through the wrist, like a good blank
    N = lambda feat, seed, beta=1.7, **k: gnoise(ny, nx, P, feat, 3300 + seed, beta, **k)
    warp = .055 * N(1.5, 1, 2.2, ax=4) + .010 * N(.25, 2, 1.8, ax=7); q = (V + warp) * 13.; lut = np.random.default_rng(4).standard_normal(4096).astype(F); lut = np.convolve(np.r_[lut, lut[:5]], np.ones(5) / 5, 'valid')[:4096] * 2.
    ip = lambda z: np.interp(z, np.arange(4096), lut).astype(F); q = q + 1.3 * ip(300 + q * .4); n = np.floor(q); t = q - n; amp = np.random.default_rng(6).random(4096).astype(F)[n.astype(np.int32) % 4096] ** 1.6
    late = t ** 2.2 * sm(1., .88, t) * (.2 + .9 * amp); streak = sm(.3, 1.7, ip(1500 + (V + warp * 1.6) * 5.2) + .35 * N(1.2, 3, 1.6, ax=9)); fib = N(.06, 4, 1.15, ax=34)
    pore = gblur(np.random.default_rng(77).standard_normal((ny, nx), F), .0032 * P, .045 * P); pore = sm(1.4, 2.4, pore / pore.std())
    flame = N(.16, 5, 2.2, ay=3.4) * sm(-.2, 1.2, N(1.4, 6, 1.8))
    k = .60 + .10 * N(1.0, 7, 1.7, ax=6) - .40 * late - .46 * streak + .05 * fib + .055 * flame
    stops = np.array([(.014, .0046, .0024), (.052, .0165, .0066), (.142, .0480, .0165), (.255, .0960, .0325), (.370, .1650, .0600)], F); c = np.stack([np.interp(k, [0, .26, .50, .76, 1.], stops[:, i]) for i in range(3)], -1).astype(F)
    c *= (1 - .50 * pore)[..., None]; h = .0010 * late - .0018 * pore + .0004 * fib; r = .30 + .06 * pore + .05 * np.abs(N(.5, 8, 1.5))
    # checkering: a pointed panel on the wrist, cut diamonds inside a double border
    T, B = top(X).astype(F), bot(X).astype(F); mid = (T + B) / 2; hw = (T - B) / 2 - .075; cx = -1.83; e = np.abs(X - cx) / .52
    d = np.maximum(np.abs(Y - mid) - hw * np.clip(1.18 - e ** 2.2 * 1.02, -.2, 1), np.abs(X - cx) - .52); ins = sm(.0, -.012, d)
    s1, s2 = [np.abs(np.modf(((X - cx) * math.cos(b) + (Y - mid) * math.sin(b)) / .046 + 50)[0] - .5) * 2 for b in (1.07, -1.07)]; dia = np.minimum(s1, s2)
    h += ins * (.014 * np.clip(dia * 1.25, 0, 1) - .012); c *= (1 - ins * (.72 - .66 * np.clip(dia * 1.2, 0, 1)))[..., None]; r = r + ins * .14
    for o, w in ((.004, .0075), (.030, .0055)): g = np.exp(-((d - o) / w) ** 2); h -= .010 * g; c *= (1 - .80 * g)[..., None]
    flat = ins * sm(.75, 1.3, N(.35, 9, 1.6)); h += flat * .003; mixc(c, (.115, .048, .021), flat * .55)                                                              # worn smooth by hands
    # rubbed edges, dirt in the hollows, dings
    edge = np.minimum(T - Y, Y - B); w = np.exp(-np.maximum(edge, 0) / .045) * (X < -1.) * sm(-.6, 1.1, N(.5, 10, 1.4)); mixc(c, (.285, .140, .062), w * .55); r += .12 * w
    grime = sm(.1, 1.8, N(1.1, 11, 1.6)); c *= (1 - .34 * grime)[..., None]; g = np.random.default_rng(12)
    for i in range(46):
        x0, y0 = g.uniform(-3.7, 2.4), 0; x0 = x0 if x0 < -2.2 or x0 > 1.1 else g.uniform(-3.7, -2.3); y0 = g.uniform(float(bot(x0)) + .08, float(top(x0)) - .06) if x0 < 0 else g.uniform(-.3, .28); an = g.normal(0, .8); L = g.uniform(.04, .34)
        a_, b_ = (X - x0) * math.cos(an) + (Y - y0) * math.sin(an), -(X - x0) * math.sin(an) + (Y - y0) * math.cos(an); m = sm(1.1, .4, np.abs(b_ - .03 * a_ * a_) / g.uniform(.003, .008)) * sm(L / 2, L / 2 - .03, np.abs(a_)); mixc(c, c * 1.9 + .012, m * g.uniform(.25, .6)); h -= .004 * m
    # seven notches under the heel, one for each one who did not get up
    for i in range(7):
        x0 = -3.50 + i * .082 + g.normal(0, .006); y0 = -.775 + (x0 + 3.5) * .30 + g.normal(0, .008); an = 1.25 + g.normal(0, .07); L = g.uniform(.115, .15)
        a_, b_ = (X - x0) * math.cos(an) + (Y - y0) * math.sin(an), -(X - x0) * math.sin(an) + (Y - y0) * math.cos(an); w = .0145 * np.clip(1 - (a_ / L * 1.9) ** 2, 0, 1) ** .6; x_ = np.abs(b_) / np.maximum(w, 1e-4); m = sm(1.1, .85, x_) * (w > .002)
        h -= .022 * np.clip(1 - x_, 0, 1) * m; mixc(c, (.0085, .0040, .0026), m * .88); lip = np.exp(-((x_ - 1.4) / .35) ** 2) * (w > .004); mixc(c, (.24, .115, .050), lip * .5)
    return c, h.astype(F), r.astype(F)

EX0, EY0, EW, EH = -1.55, -.40, 2.15, 1.10
REC = [(-1.42, .30), (-1.30, .52), (-.95, .605), (.42, .605), (.46, .56), (.46, -.24), (.40, -.30), (-1.0, -.30), (-1.36, -.16)]
PORT, PLATE = [(-.66, .435), (.16, .435), (.16, .165), (-.66, .165)], [(-1.20, -.045), (-1.10, .095), (.29, .095), (.375, .01), (.375, -.115), (.29, -.205), (-1.02, -.205), (-1.16, -.125)]
def poly_sdf(X, Y, pts):
    d = np.full(X.shape, 1e9, F); s = np.zeros(X.shape, bool); n = len(pts)
    for i in range(n):
        (ax, ay), (bx, by) = pts[i], pts[(i + 1) % n]; ex, ey = bx - ax, by - ay; wx, wy = X - ax, Y - ay; t = np.clip((wx * ex + wy * ey) / (ex * ex + ey * ey), 0, 1); d = np.minimum(d, np.hypot(wx - ex * t, wy - ey * t))
        c = ((ay <= Y) & (by > Y)) | ((by <= Y) & (ay > Y)); s ^= c & (X < ax + (Y - ay) * ex / (ey if abs(ey) > 1e-9 else 1e-9))
    return np.where(s, -d, d).astype(F)

def engraving_maps():
    """Relief scroll on a stippled ground. col.r = relief mask, col.g = cut lines, col.b = ground."""
    P = GP * 2; nx, ny = int(EW * P), int(EH * P); X, Y = np.meshgrid(((np.arange(nx) + .5) / P + EX0).astype(F), ((np.arange(ny) + .5) / P + EY0).astype(F))
    d_rec, d_port, d_plate = poly_sdf(X, Y, REC), poly_sdf(X, Y, PORT), poly_sdf(X, Y, PLATE); free = np.minimum(np.minimum(-d_rec - .062, d_port - .058), d_plate - .040)
    rel = np.zeros((ny, nx), F); cut = rel.copy(); g = np.random.default_rng(21); done = []; q = 4; fs = free[::q, ::q].copy(); xs, ys = X[0, ::q], Y[::q, 0]; hand = 1
    for R in (.165, .125, .098, .076, .058, .044, .033, .025):
        for _ in range(90):
            j, i = np.nonzero(fs > R * .80)
            if not len(j): break
            m = g.integers(len(j)); cx, cy = float(xs[i[m]]), float(ys[j[m]]); hand = -hand; th0 = g.uniform(0, 6.28); fs = np.minimum(fs, (np.hypot(xs[None] - cx, ys[:, None] - cy) - R * .93).astype(F))
            sl = (slice(max(0, int((cy - R * 1.2 - EY0) * P)), int((cy + R * 1.2 - EY0) * P)), slice(max(0, int((cx - R * 1.2 - EX0) * P)), int((cx + R * 1.2 - EX0) * P))); x, y = X[sl] - cx, Y[sl] - cy
            rho, phi = np.hypot(x, y) / R, (hand * np.arctan2(y, x) + th0) % (2 * np.pi) / (2 * np.pi); step = .40; arm = .93 - step * phi; best = np.full(x.shape, 9., F); wid = best.copy()
            for k_ in range(-1, 3):                                                                                   # two and a half turns, tapering inwards, leaf lobes on the outside
                a_ = arm - step * k_; ok = (a_ > .10) & (a_ < .95); w = (.055 + .105 * np.clip(a_, 0, 1)) * (1 + .30 * np.abs(np.sin((phi + k_) * 2 * np.pi * 2.5)) * (rho > a_)); e = np.where(ok, np.abs(rho - a_), 9); use = e < best; best = np.where(use, e, best); wid = np.where(use, w, wid)
            eye = sm(.17, .11, rho); body = np.maximum(sm(1.0, .82, best / wid), eye); vein = sm(.22, .06, best / wid) * (rho > .2); rel[sl] = np.maximum(rel[sl], body); cut[sl] = np.maximum(cut[sl], vein * body * .8)
    for d, o, w in ((-d_rec, .034, .0065), (-d_rec, .052, .0035), (d_port, .030, .0055), (d_plate, .020, .0045)): cut = np.maximum(cut, np.exp(-((d - o) / w) ** 2))
    f1, f2, _ = cells(X + 9, Y + 9, .0125, 5); dots = sm(.42, .22, f1); ground = sm(.0, .012, free) * (1 - rel); h = .0105 * rel ** .6 - .0060 * cut - ground * (.0065 + .0045 * dots)
    return np.stack([rel, cut, ground * (.55 + .45 * dots)], -1), h.astype(F), np.full((ny, nx), .5, F)

# ================================================================ materials
def side_map(s, name, x0, y0, w, h, flip=False):
    """Samples a painted side-view map on the flanks; returns (rgb, height, rough, flank mask). The top gets an x-z projection."""
    P = s.n('SeparateXYZ', i_0=s.n('TexCoord').outputs['Object']); nz = s.math('ABSOLUTE', s.n('SeparateXYZ', i_0=s.n('NewGeometry').outputs['Normal']).outputs[2])
    f = s.ramp(nz, [(.30, 0.), (.55, 1.)])
    def uv(b): return s.n('CombineXYZ', i_0=s.math('MULTIPLY', s.math('SUBTRACT', P.outputs[0], x0), 1 / w), i_1=s.math('MULTIPLY', s.math('SUBTRACT', b, y0), 1 / h)).outputs[0]
    A, B = uv(P.outputs[1]), uv(s.math('ADD', P.outputs[2], s.math('ADD', s.math('MULTIPLY', P.outputs[0], .21), .10)))
    def im(suf, data, v):
        i = bpy.data.images.load(os.path.join(CACHE, name + suf), check_existing=True); i.colorspace_settings.name = 'Non-Color' if data else 'sRGB'; t = s.n('TexImage', i_Vector=v); t.image = i; t.extension = 'EXTEND'; return t.outputs[0]
    return lambda suf, data: (im(suf, data, A), im(suf, data, B)), f

def walnut_mat():
    s = NT('stock'); get, f = side_map(s, 'walnut', WX0, WY0, WW, WH); (a, b), (ha, hb), (ra, rb) = get('_c.png', False), get('_h.png', True), get('_r.png', True)
    # the gun never moves (the aim sequence moves camera and lights), so world normals are the gun's own axes
    H = s.math('ADD', s.math('MULTIPLY', s.mix(f, hb, ha), HHI - HLO), HLO); c = s.mix(f, b, a); e = s.math('MULTIPLY', s.edge(.03), .35); c = s.mix(e, c, (.27, .13, .055))
    return s.done(c, s.mix(f, rb, ra), 0., s.bump(H, 1., 1.), coat=.24)

def receiver_mat():
    """Colour case hardening under relief engraving."""
    s = NT('recv'); get, f = side_map(s, 'engrave', EX0, EY0, EW, EH); m, _ = get('_c.png', False); h, _ = get('_h.png', True); sep = s.n('SeparateColor', i_0=m); rel, cut, gnd = (s.math('MULTIPLY', o, f) for o in sep.outputs[:3])
    c = s.coord(); n = s.noise(c, 2.0, 5, .62, 2.4); n2 = s.noise(c, 5.5, 5, .6, 1.4); fine = s.noise(c, 34, 4, .7)
    case = s.ramp(s.math('ADD', s.math('MULTIPLY', n, .72), s.math('MULTIPLY', n2, .28)), [(.34, (.055, .085, .160)), (.44, (.130, .115, .140)), (.52, (.300, .215, .130)), (.60, (.185, .110, .100)), (.70, (.070, .078, .115))])
    case = s.mix(.42, case, (.150, .135, .130)); col = s.mix(s.math('MULTIPLY', rel, .55), case, (.52, .435, .315)); col = s.mix(s.math('MULTIPLY', gnd, .88), col, (.0130, .0110, .0115)); col = s.mix(s.math('MULTIPLY', cut, .85), col, (.0100, .0085, .0085))
    e = s.math('MULTIPLY', s.edge(.030), s.ramp(fine, [(.34, .15), (.56, 1.)])); col = s.mix(e, col, (.60, .53, .43))
    r = s.math('ADD', s.math('ADD', .235, s.math('MULTIPLY', fine, .16)), s.math('MULTIPLY', gnd, .28)); H = s.math('ADD', s.math('MULTIPLY', h, HHI - HLO), HLO)
    return s.done(col, r, 1., s.bump(H, s.math('MULTIPLY', f, 1.), 1., s.bump(fine, .10, .01)))

def bolt_steel():
    """Polished bolt body: fine turned lines, thin oil film, a few long scratches from cycling."""
    s = NT('bolt'); c = s.coord(); big = s.noise(c, 3.0, 5, .6); ln = s.noise(s.coord((.012, 1, 1)), 60, 2, .5); scr = s.ramp(s.noise(s.coord((.05, 1, 1), rot=(0, 0, .03)), 30, 2, .5), [(.70, 0.), (.76, .5)])
    col = s.mix(s.ramp(big, [(.40, 0.), (.68, .8)]), (.40, .385, .360), (.235, .215, .195)); col = s.mix(scr, col, (.62, .60, .56)); ao = s.n('AmbientOcclusion', samples=8, i_Distance=.06).outputs['AO']; col = s.mix(s.ramp(ao, [(.35, .92), (.85, 0.)]), col, (.030, .024, .020))
    return s.done(col, s.math('ADD', .20, s.math('MULTIPLY', ln, .12)), 1., s.bump(ln, .025, .01))

def blued(name='steel', edge_wear=.8):
    """Deep blue-black steel: long brushing, silvered edges, a plum cast where the blueing went thin."""
    s = NT(name); c = s.coord(); big = s.noise(c, 1.7, 6, .62); fine = s.noise(c, 40, 4, .7); br = s.noise(s.coord((.045, 1, 1)), 34, 3, .6)
    col = s.mix(s.ramp(big, [(.40, 0.), (.66, 1.)]), (.060, .070, .095), (.088, .072, .072)); thin = s.math('MULTIPLY', s.ramp(s.math('ADD', s.math('MULTIPLY', big, .55), s.math('MULTIPLY', br, .45)), [(.58, 0.), (.70, 1.)]), .45); col = s.mix(thin, col, (.24, .225, .215))
    scr = s.ramp(s.noise(s.coord((1, 13, 13), rot=(0, 0, .22)), 8, 2, .5), [(.71, 0.), (.735, .40)]); e = s.math('MULTIPLY', s.math('MULTIPLY', s.edge(.022), s.ramp(fine, [(.32, .1), (.55, 1.)])), edge_wear)
    col = s.mix(s.math('MAXIMUM', e, scr), col, (.56, .53, .49)); r = s.math('ADD', .175, s.math('ADD', s.math('MULTIPLY', br, .20), s.math('MULTIPLY', thin, .12)))
    return s.done(col, r, 1., s.bump(s.math('ADD', br, s.math('MULTIPLY', fine, .4)), .07, .015))

# ================================================================ geometry
def section(x, grow=0., n=56):
    """Superellipse cross-section of the stock at x: [(y, z)]."""
    t, b = float(top(x)) + grow, float(bot(x)) - grow; u = np.clip((-x - 1.06) / 2.77, 0, 1); hz = .235 - .045 * math.exp(-((x + 1.75) / .38) ** 2) + .045 * u + grow; p = 2.0 / (2.35 + .55 * u)
    return [((t + b) / 2 + (t - b) / 2 * math.copysign(abs(math.cos(a)) ** p, math.cos(a)), hz * math.copysign(abs(math.sin(a)) ** p, math.sin(a))) for a in (2 * math.pi * i / n for i in range(n))]
def skin(name, loops, mat, split=50):
    """loops: [(x or function of y, [(y, z)])] along the bore axis, capped at both ends."""
    n = len(loops[0][1]); vs = [(x(y) if callable(x) else x, y, z) for x, q in loops for y, z in q]; m = len(loops)
    fs = [(j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i) for j in range(m - 1) for i in range(n)] + [tuple(range(n)), tuple((m - 1) * n + i for i in range(n))]
    me = bpy.data.meshes.new(name); me.from_pydata(vs, [], fs); me.update(); bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    ob = bpy.data.objects.new(name, me); _add_(ob, mat); es = ob.modifiers.new('es', 'EDGE_SPLIT'); es.split_angle = math.radians(split); return ob
def stock_body(mat):
    xs = np.r_[np.linspace(-1.06, -1.5, 14), np.linspace(-1.55, -3.70, 48), np.linspace(-3.73, -3.80, 4)]; return skin('stockb', [(float(x), section(float(x))) for x in xs], mat)
def _add_(ob, mat):
    bpy.context.scene.collection.objects.link(ob); ob.data.materials.append(mat)
    for p in ob.data.polygons: p.use_smooth = True

def butt_pad(rub, spacer, brass):
    """Cream spacer and a slightly hollowed rubber pad that carry on the section of the stock."""
    y0 = (float(top(-3.8)) + float(bot(-3.8))) / 2; bow = lambda x, k: (lambda y: x + k * (1 - ((y - y0) / .56) ** 2)); sec = lambda g: section(-3.80, g)
    skin('sp1', [(-3.796, sec(.004)), (-3.800, sec(.009)), (-3.822, sec(.009)), (-3.826, sec(.004))], spacer)
    skin('pad', [(-3.824, sec(.002)), (-3.830, sec(.012)), (bow(-3.900, .004), sec(.012)), (bow(-3.930, .012), sec(-.004)), (bow(-3.946, .020), sec(-.034)), (bow(-3.950, .024), sec(-.09))], rub, 60)

def build(sawed=False, parts=('body', 'pump')):
    maps('walnut', 'g4 %d' % GP, walnut_maps); maps('engrave', 'g4 %d' % GP, engraving_maps)
    steel = blued(); recv = receiver_mat(); brass = aged_brass('gbrass', (.52, .315, .105), .26, patina=.62, green=.12, cav=.05, radius=.022); black = plain('black', (.010, .010, .012), .6, 0.); wd = walnut_mat()
    if 'body' in parts:
        end = MUZZLE[sawed]; mag = 2.76 if sawed else 3.12
        lathe('barrel', [(.125, -.2), (.185, -.2), (.185, end - (.075 if sawed else .030)), *([(.1835, end - .072), (.1835, end - .030)] if sawed else []), (.185 - .0015 * sawed, end - .014), (.182, end - .005), (.175, end), (.134, end), (.128, end - .004), (.125, end - .012), (.125, end - .030), (.125, -.2)], steel, (0, .36, .02), XR, seg=96); tube('bore', -.2, end - 1.1, .36, .02, .1249, black)
        lathe('boreskin', [(.1249, end - 1.2), (.1249, end - .012)], metal('boremet', (.055, .052, .050), .38, grime=.6, wear_amt=.2), (0, .36, .02), XR, seg=64)
        if sawed:
            raw_ = metal('raw', (.300, .280, .260), .44, grime=.55, brushed=(1, 9, 9), wear=(.46, .43, .40), wear_amt=.6, bump=.16); lathe('cut', [(.126, end - .001), (.126, end + .004), (.183, end + .004), (.1868, end - .010), (.1862, end - .030), (.1866, end - .058), (.1850, end - .070)], raw_, (0, .36, .02), XR, seg=72)
            for i in range(9): a = i * .698 + .3; lathe('burr', [(0, -.012), (.007, 0), (0, .016)], raw_, (end + .004, .36 + .182 * math.sin(a), .02 + .182 * math.cos(a)), (a, 1.2, 0), seg=8)
        else:
            lathe('collar', [(.186, 3.60), (.205, 3.60), (.2115, 3.604), (.214, 3.612), (.214, 3.628), (.214, 3.870), (.214, 3.886), (.2115, 3.895), (.205, 3.9), (.136, 3.9), (.129, 3.896), (.1255, 3.888), (.1249, 3.870), (.1249, 3.7)], steel, (0, .36, .02), XR, seg=96)
            for x in (3.665, 3.70): lathe('cg', [(.2142, x - .006), (.2150, x), (.2142, x + .006)], black, (0, .36, .02), XR, seg=64)
            lathe('bead', [(.055 * math.sin(a), -.055 * math.cos(a)) for a in np.linspace(0, math.pi, 13)], brass, (3.74, .605, .02), seg=40); box('beadpost', (.05, .09, .05), (3.74, .56, .02), steel, .01)
            tube('clamp1', 2.86, 3.02, .36, .02, .225, steel, ch=.02); tube('clamp2', 2.86, 3.02, -.02, 0, .225, steel, ch=.02); box('clampb', (.16, .3, .2), (2.94, .17, .02), steel, .03)
            lathe('cscrew', [(0, .025), (.045, .022), (.052, .008), (.052, 0)], brass, (2.94, .17, .122), seg=28); box('cslot', (.085, .013, .01), (2.94, .17, .146), black, 0, (0, 0, .7))
        x = .55
        while x < end - .3: box('ribp', (.075, .085, .06), (x, .562, .02), steel, .012); x += .36
        box('rib', (end - .5, .050, .125), ((end + .3) / 2 - .05, .615, .02), steel, .012)
        for i in range(int((end - .75) / .075)): box('ribg', (.018, .004, .115), (.50 + i * .075, .6405, .02), black, 0)      # anti-glare serrations, seen when it stands up
        tube('mag', .2, mag, -.02, 0, .17, steel); lathe('magcap', [(0, mag + .02), (.05, mag + .02), (.06, mag + .035), (.09, mag + .035), (.10, mag + .02), (.165, mag + .02), (.2, mag - .01), (.2, mag - .20), (.19, mag - .22), (.17, mag - .22)], brass, (0, -.02, 0), XR, seg=80)
        for i in range(6): lathe('kn', [(.1995, mag - .195 + i * .030), (.2030, mag - .189 + i * .030), (.1995, mag - .183 + i * .030)], black, (0, -.02, 0), XR, seg=64)
        text('addr', 'CAL. 12  ·  INDÚSTRIA BRASILEIRA', .072, metal('addrm', (.50, .46, .40), .3, grime=.2), (1.42, .355, .2052), extrude=.0004, bevel=0, spacing=1.12)
        slab('receiver', REC, .56, recv, .055, smooth_pts=False)
        box('rrib', (1.36, .038, .125), (-.265, .622, .0), steel, .008); box('rribh', (.10, .06, .20), (-.86, .632, .0), steel, .016); box('rnotch', (.12, .045, .036), (-.86, .655, .0), black, 0)
        for i in range(17): box('ribg', (.018, .004, .115), (-.76 + i * .075, .6415, .0), black, 0)
        for sz in (1, -1): box('rline', (1.30, .004, .010), (-.265, .6058, sz * .150), brass, 0); box('rline2', (1.30, .003, .005), (-.265, .6055, sz * .172), black, 0)
        slab('port', PORT, .1, black, .02, (0, 0, .2445), smooth_pts=False); boltm = bolt_steel()
        lathe('bolt', [(0, -.62), (.096, -.62), (.0965, -.052), (.0945, -.048), (.0945, -.034), (.0965, -.030), (.0965, -.012), (.0945, -.008), (.0945, .006), (.0965, .010), (.0965, .088), (.093, .104), (.086, .110), (0, .110)], boltm, (0, .300, .206), XR, seg=96)
        box('extr', (.215, .040, .020), (-.005, .322, .2995), steel, .006); box('boltslot', (.235, .024, .012), (-.395, .300, .2985), black, .004); lathe('boltpin', [(0, .0030), (.013, .0030), (.016, 0)], black, (-.155, .285, .3015), seg=20)
        slab('plate', PLATE, .06, brass, .012, (0, 0, .272), smooth_pts=False)
        for k, o in ((.028, .0030), (.040, .0018)): plate_line(k, o, black)
        text('eng', 'CHUMBO', .268, black, (-.40, -.060, .3022), extrude=.003, bevel=0, spacing=1.30)
        for sx, sy, r in ((-1.255, .335, .050), (.355, .500, .050), (.300, .255, .036), (-.985, .490, .036), (-1.115, -.055, .026), (.318, -.055, .026)):
            lathe('screw', [(0, .026), (r * .75, .026), (r, .012), (r, 0)], steel if r > .03 else brass, (sx, sy, .279 if r > .03 else .300), seg=28); box('slot', (r * 1.7, r * .27, .006), (sx, sy, (.279 if r > .03 else .300) + .0245), black, 0, (0, 0, sx * 5 + sy))
        lathe('safety', [(0, .05), (.040, .05), (.052, .040), (.052, 0)], steel, (-1.03, -.262, .245), seg=28); lathe('safred', [(.053, .010), (.0545, .015), (.053, .020)], plain('safr', (.30, .012, .010), .4), (-1.03, -.262, .245), seg=28)
        wire('guard', [(-1.02, -.27, 0), (-1.08, -.50, 0), (-.95, -.74, 0), (-.62, -.80, 0), (-.28, -.76, 0), (-.12, -.55, 0), (-.08, -.27, 0)], .055, steel).scale.z = 1.7
        tr = wire('trigger', [(-.60, -.26, 0), (-.565, -.38, 0), (-.625, -.50, 0), (-.600, -.605, 0), (-.525, -.655, 0), (-.500, -.662, 0)], .050, brass); tr.scale.z = 1.5
        for q, w in zip(tr.data.splines[0].points, (1.25, 1.08, .92, .78, .60, .22)): q.radius = w
        stock_body(wd); butt_pad(plain('rub', (.030, .014, .011), .66, scale=40), plain('spacer', (.46, .37, .24), .5), brass)
        lathe('medal', [(0, .012), (.055, .012), (.060, .006), (.066, .006), (.072, .014), (.128, .014), (.134, .004), (.142, .004), (.150, .022), (.168, .022), (.176, .010), (.178, 0)], brass, (-3.02, -.43, .262), seg=80); lathe('medalp', [(0, .0135), (.014, .0135), (.017, .0125)], black, (-3.02, -.43, .262), seg=24)
    if 'pump' in parts:
        prof = [(.17, 1.02), (.24, 1.03), (.292, 1.09), (.322, 1.14)]; x = 1.19
        while x < 2.27: prof += [(.326, x), (.326, x + .050), (.300, x + .066), (.300, x + .082)]; x += .098
        prof += [(.324, x + .010), (.318, 2.36), (.296, 2.43), (.24, 2.50), (.17, 2.51)]
        lathe('pump', prof, wd, (0, -.03, .02), XR, seg=96).scale = (1.1, 1., 1.)
        for a, b in ((.995, 1.045), (2.475, 2.535)): tube('pumpring', a, b, -.03, .02, .272, steel, ch=.012)
        box('slide', (.75, .07, .07), (.72, -.16, .2), steel, .015)

def plate_line(inset, r, mat):
    """Engraved line that follows the name plate at a constant inset."""
    p = np.array(PLATE); n = len(p); q = []
    for i in range(n):
        a, b, c = p[i - 1], p[i], p[(i + 1) % n]; u, v = (b - a) / np.hypot(*(b - a)), (c - b) / np.hypot(*(c - b)); n1, n2 = np.array([-u[1], u[0]]), np.array([-v[1], v[0]]); m = n1 + n2; q.append(b - m / (m @ m) * 2 * inset * (1 if area2(p) < 0 else -1))
    for i in range(n):
        a, b = q[i], q[(i + 1) % n]; box('pl', (float(np.hypot(*(b - a))) + r, r * 2, .002), (*((a + b) / 2), .3025), mat, 0, (0, 0, math.atan2(b[1] - a[1], b[0] - a[0])))
def area2(p): return float(sum(p[i][0] * p[(i + 1) % len(p)][1] - p[(i + 1) % len(p)][0] * p[i][1] for i in range(len(p))))

def lights():
    """Key from the top of the image (the lamp hangs beyond the gun as its owner sees it), weak cool fill from below."""
    area((0, 5.5, 7), 11, 1250, (1, .95, .88), size_y=1.7); area((0, 6, 3), 11, 230, (1, .93, .84), size_y=.6)
    area((0, 2.2, 10), 9, 620, (1, .95, .89), size_y=2.6); area((0, -7, 3.5), 11, 130, (.75, .87, 1), size_y=1.2); world((.9, .95, 1), .07)

def contact_shadow(name, px):
    """Occlusion of an even sky on the table under the gun; red channel = shadow amount."""
    m = NT('floor').done((1, 1, 1), 1.); z = -.34; me = bpy.data.meshes.new('fl'); me.from_pydata([(-9, -6, z), (9, -6, z), (9, 6, z), (-9, 6, z)], [], [(0, 1, 2, 3)]); fl = bpy.data.objects.new('fl', me); me.materials.append(m)
    for o in bpy.context.scene.collection.objects:
        if o.type in ('MESH', 'CURVE', 'FONT'): o.visible_camera = False
    bpy.context.scene.collection.objects.link(fl); no_lights(); world((1, 1, 1), 1.); render(name + '_sh', spp=256, alpha=False); a = np.load(os.path.join(OUT, name + '_sh.npy')).astype(F)
    v = a[..., :3].mean(-1); ref = float(np.median(np.r_[v[:2].ravel(), v[-2:].ravel()])); a[..., :3] = np.clip(1 - v / max(ref, 1e-6), 0, 1)[..., None]; np.save(os.path.join(OUT, name + '_sh.npy'), a.astype(np.float16))

FAM = (('gun', dict(parts=('body',))), ('gun_sawed', dict(sawed=True, parts=('body',))), ('pump', dict(parts=('pump',))))
def flat():
    PX = int(arg('px', 60 if DRAFT else 180)); only = arg('only'); cr = arg('crop')
    for name, kw in FAM:
        if only and name not in only.split(','): continue
        reset(); build(**kw); lights(); ortho(8.4, 2.4, PX, (0, -.2))
        if cr: x0, y0, x1, y1 = (float(v) for v in cr.split(',')); crop((x0 + 4.2) / 8.4, (y0 + 1.4) / 2.4, (x1 + 4.2) / 8.4, (y1 + 1.4) / 2.4); render(name + '_crop', spp=128); continue
        render(name + '_b', spp=192); render(name + '_n', 'NORMAL', 32); render(name + '_r', 'ROUGH', 32)
        bpy.context.scene.render.resolution_x = round(8.4 * PX / 4); bpy.context.scene.render.resolution_y = round(2.4 * PX / 4); contact_shadow(name, PX / 4); stamp(VERSION, *[name + q for q in ('_b', '_n', '_r', '_sh')])

# ================================================================ aim sequence
# Everything is described on the table ("W": x right, y up in the image, z towards the eye), origin = roulette axis = centre of
# the 440 x 990 frame. The gun itself never moves: camera and lights get the inverse transform, so frame 0 is the flat sprite.
AIM_W, AIM_H, AIM_PX, AIM_N = 4.0, 9.0, 110, 16
AIM = dict(pitch=float(arg('pitch', 37)), dist=float(arg('dist', 7.4)), foot=float(arg('foot', -3.3)), lift=float(arg('lift', 2.45)), slide=float(arg('slide', .48)))
AIM_SAWED = dict(AIM, lift=float(arg('lift', 3.05)), slide=float(arg('slide', 1.10)))                                  # shorter gun, so it is pushed further over the table
def aim_pose(t, sawed=False):
    A = AIM_SAWED if sawed else AIM; e = lambda a, b: float(sm(a, b, np.float64(t))); q = e(.10, 1.)
    return dict(roll=90 * e(0, .66), pitch=A['pitch'] * e(.20, 1.), dist=A['dist'] / max(q, .004), foot=A['foot'] * q, lift=A['lift'] * q, slide=A['slide'] * e(.45, 1.), side=.02 * e(0, .66), sym=e(0, .5))

def aim_lights():
    """Two rigs in W: the flat sprite's own key (now on the right, where the rib is) and a mirror-symmetric one."""
    from mathutils import Matrix
    no_lights(); M0 = Matrix(((0, 1, 0, 0), (-1, 0, 0, 0), (0, 0, 1, 0), (0, 0, 0, 1))); lights(); A = [o for o in bpy.data.objects if o.type == 'LIGHT']; bpy.context.view_layer.update()
    A = [(o, M0 @ o.matrix_world, o.data.energy, 0) for o in A]; n = len(A)
    for sx in (1, -1): area((sx * 5.2, .5, 5.0), 1.3, 420, (1, .93, .84), size_y=11, target=(0, -.5, 0)); area((sx * 7, -5, 1.2), 1., 120, (.86, .92, 1), size_y=8, target=(0, -1.5, .5))
    for sx in (1, -1): area((sx * 4.0, 7.0, 1.6), 1.1, 420, (1, .93, .84), size_y=5, target=(0, -1, 2.2)); area((sx * 1.5, 8.5, 5.0), .8, 240, (1, .95, .90), size_y=3.5, target=(0, -1, 2.2))
    area((0, 6.5, 8), 5, 560, (1, .95, .88), size_y=2.2); area((0, -8.5, 4.6), 5.5, 520, (1, .94, .87), size_y=1.6, target=(0, -3.4, 3.)); area((0, 0, 11), 2.4, 260, (1, .96, .91), size_y=9)
    bpy.context.view_layer.update(); B = [o for o in bpy.data.objects if o.type == 'LIGHT' and o not in [a[0] for a in A]]
    return A + [(o, o.matrix_world.copy(), o.data.energy, 1) for o in B], M0

def aim_place(cam, rig, M0, p, sawed):
    from mathutils import Matrix
    r = math.radians; G = Matrix.Translation((p['side'], -p['slide'], p['lift'])) @ Matrix.Rotation(-r(p['pitch']), 4, 'X') @ Matrix.Rotation(-r(p['roll']), 4, 'Y') @ M0; I = G.inverted(); D = p['dist']
    cam.data.type = 'PERSP'; cam.data.sensor_fit = 'VERTICAL'; cam.data.sensor_height = 36; cam.data.lens = 36 * D / AIM_H; cam.data.shift_y = -p['foot'] / AIM_H; cam.data.clip_start = .05; cam.data.clip_end = D + 50
    cam.matrix_world = I @ Matrix.Translation((0, p['foot'], D))
    for o, m, e, k in rig: o.matrix_world = I @ m; o.data.energy = e * (p['sym'] if k else 1 - p['sym']); o.hide_render = o.data.energy <= 0
    return G

def aim_project(G, p, pt):
    """Gun-space point -> pixel of the 440 x 990 frame."""
    w = G @ Vector(pt); k = p['dist'] / (p['dist'] - w.z); return ((AIM_W / 2 + w.x * k) * AIM_PX, (AIM_H / 2 - (p['foot'] + (w.y - p['foot']) * k)) * AIM_PX)

def aim(flash=False):
    import json
    px = int(arg('px', 55 if DRAFT else AIM_PX)); only = arg('only'); fr = [int(v) for v in arg('frames', ','.join(map(str, range(AIM_N)))).split(',')]; info = {}
    for name, sawed in (('gun', False), ('gun_sawed', True)):
        if only and name not in only.split(','): continue
        reset(); build(sawed=sawed); sc = bpy.context.scene; sc.render.use_persistent_data = True; world((.9, .95, 1), .07); rig, M0 = aim_lights()
        cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera = cam; sc.render.resolution_x, sc.render.resolution_y = int(AIM_W * px), int(AIM_H * px); end = MUZZLE[sawed]; info[name] = []
        for i in range(AIM_N):
            p = aim_pose(i / (AIM_N - 1), sawed); G = aim_place(cam, rig, M0, p, sawed); m = aim_project(G, p, (end, .36, .02)); info[name].append([round(m[0], 1), round(m[1], 1)])
            if i in fr and not flash: render('aim_%s_%02d' % (name, i), spp=160); stamp(VERSION, 'aim_%s_%02d' % (name, i))
        w = G @ Vector((end, .36, .02)); info[name + '_muzzle_scale'] = round(p['dist'] / (p['dist'] - w.z), 3); print('MUZZLE', name, info[name][0], info[name][-1], info[name + '_muzzle_scale'], flush=True)
        if flash:
            for o, *_ in rig: bpy.data.objects.remove(o)
            world((0, 0, 0), 0); hot, warm = (1, .70, .36), (1, .52, .20)
            point((end + .34, .36, .02), 150, .16, hot); point((end + 1.05, .36, .02), 420, .42, warm)
            for a in (0, 1.571, 3.142, 4.712): point((end + .10, .36 + .62 * math.sin(a), .02 + .62 * math.cos(a)), 26, .22, warm)
            render('aim_%s_flash' % name, spp=256); stamp(VERSION, 'aim_%s_flash' % name)
    path = os.path.join(OUT, 'aim.json'); old = json.load(open(path)) if os.path.exists(path) else {}; old.update(info); old['pose'] = AIM; json.dump(old, open(path, 'w'))

if __name__ == '__main__':
    if 'flat' in ARGS or not any(a in ARGS for a in ('aim', 'flash')): flat()
    if 'aim' in ARGS: aim()
    if 'flash' in ARGS: aim(True)

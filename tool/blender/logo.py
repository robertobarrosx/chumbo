"""Logo and launcher icon.

    blender -b --factory-startup -P tool/blender/logo.py -- [draft] [logo] [icon] [px=..]

CHUMBO cast in lead (New Rocker, OFL, from assets/fonts), hit by a few pellets; the O is the brass head of a fired 12 gauge shell.
"""
import sys, os; sys.path.insert(0, os.path.dirname(__file__))
from lib import *
import random
F = np.float32
FONT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', 'assets', 'fonts', 'NewRocker-Regular.ttf')); STAMP = 'C:/Windows/Fonts/georgiab.ttf'      # same face as the legend on the table ring; static outlines, so the boolean stays clean

def as_mesh(ob):
    """Evaluated copy of an object as a plain mesh object (modifiers and text applied)."""
    bpy.context.view_layer.update(); me = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get())); me.transform(ob.matrix_world); n = ob.name
    bpy.data.objects.remove(ob); o = bpy.data.objects.new(n, me); bpy.context.scene.collection.objects.link(o); return o

def lead_mat():
    """Cast lead: dull blue-grey oxide, sandy casting skin, bright rubbed arrises, soot in the hollows."""
    s = NT('lead'); c = s.coord(); big = s.noise(c, 1.6, 6, .62); mid = s.noise(c, 7, 6, .66); fine = s.noise(c, 38, 5, .72)
    pit = s.n('TexVoronoi', feature='F1', i_Vector=c, i_Scale=30.).outputs[0]; pits = s.math('MULTIPLY', s.ramp(pit, [(.10, 1.), (.22, 0.)]), s.ramp(mid, [(.50, 0.), (.60, 1.)]))
    col = s.mix(s.ramp(s.math('ADD', s.math('MULTIPLY', big, .55), s.math('MULTIPLY', mid, .45)), [(.40, 0.), (.62, 1.)]), (.245, .255, .280), (.092, .097, .110))
    ao = s.n('AmbientOcclusion', samples=8, i_Distance=.10).outputs['AO']; col = s.mix(s.math('MULTIPLY', s.ramp(ao, [(.40, 1.), (.92, 0.)]), .85), col, (.022, .020, .021)); col = s.mix(s.math('MULTIPLY', pits, .75), col, (.045, .045, .050))
    col = s.mix(s.math('MULTIPLY', s.ramp(s.noise(c, 3.1, 7, .72), [(.54, 0.), (.70, 1.)]), .55), col, (.40, .41, .42))                          # chalky white oxide
    e = s.math('MULTIPLY', s.edge(.040), s.ramp(fine, [(.36, .05), (.58, 1.)])); scr = s.ramp(s.noise(s.coord((1, 15, 1), rot=(0, 0, .7)), 5, 2, .5), [(.70, 0.), (.73, .40)]); w = s.math('MAXIMUM', e, scr); col = s.mix(w, col, (.62, .63, .66))
    r = s.math('SUBTRACT', s.math('ADD', .46, s.math('MULTIPLY', fine, .22)), s.math('MULTIPLY', w, .20)); h = s.math('SUBTRACT', s.math('ADD', s.math('MULTIPLY', fine, .5), s.math('MULTIPLY', mid, .9)), s.math('MULTIPLY', pits, .9))
    return s.done(col, r, 1., s.bump(h, .42, .030))

def head_brass():
    s = NT('hbrass'); c = s.coord(); P = s.n('SeparateXYZ', i_0=c); rad = s.math('SQRT', s.math('ADD', s.math('MULTIPLY', P.outputs[0], P.outputs[0]), s.math('MULTIPLY', P.outputs[1], P.outputs[1])))
    big = s.noise(c, 2.2, 6, .62); fine = s.noise(c, 44, 4, .7); turn = s.n('TexNoise', noise_dimensions='1D', i_W=rad, i_Scale=95., i_Detail=3.).outputs[0]                       # lathe rings
    ao = s.n('AmbientOcclusion', samples=8, i_Distance=.09).outputs['AO']; hole = s.ramp(ao, [(.45, 1.), (.93, 0.)]); base = (.60, .375, .135)
    ox = s.math('MAXIMUM', s.math('MULTIPLY', s.ramp(s.math('ADD', s.math('MULTIPLY', big, .7), s.math('MULTIPLY', fine, .3)), [(.42, 0.), (.62, 1.)]), .74), hole); col = s.mix(ox, base, (.130, .062, .020))
    e = s.math('MULTIPLY', s.edge(.014), s.ramp(fine, [(.30, .2), (.55, 1.)])); scr = s.ramp(s.noise(s.coord((1, 17, 1), rot=(0, 0, 1.1)), 4, 2, .5), [(.70, 0.), (.735, .5)]); col = s.mix(s.math('MAXIMUM', e, scr), col, (.95, .76, .42))
    m = s.done(col, s.math('ADD', s.math('ADD', .20, s.math('MULTIPLY', turn, .16)), s.math('MULTIPLY', ox, .22)), 1., s.bump(s.math('ADD', turn, s.math('MULTIPLY', fine, .5)), .085, .012))
    b = s.t.nodes['BEAUTY']; b.inputs['Anisotropic'].default_value = .72; tg = s.n('Tangent', direction_type='RADIAL', axis='Z'); s.t.links.new(tg.outputs[0], b.inputs['Tangent']); return m      # turned metal: bow-tie highlight

def nickel():
    s = NT('nickel'); c = s.coord(); big = s.noise(c, 5, 5, .62); fine = s.noise(c, 60, 4, .7); P = s.n('SeparateXYZ', i_0=c); q = s.math('SQRT', s.math('ADD', s.math('POWER', s.math('ADD', P.outputs[0], .022), 2.), s.math('POWER', s.math('SUBTRACT', P.outputs[1], .018), 2.)))
    soot = s.math('MULTIPLY', s.ramp(q, [(.05, 1.), (.17, .55), (.27, 0.)]), s.ramp(big, [(.30, .55), (.62, 1.)])); ao = s.n('AmbientOcclusion', samples=8, i_Distance=.08).outputs['AO']; col = s.mix(s.ramp(big, [(.40, 0.), (.66, .7)]), (.56, .52, .45), (.27, .235, .19)); col = s.mix(s.math('MAXIMUM', soot, s.ramp(ao, [(.45, .95), (.92, 0.)])), col, (.030, .024, .020))
    return s.done(col, s.math('ADD', .26, s.math('ADD', s.math('MULTIPLY', fine, .12), s.math('MULTIPLY', soot, .30))), 1., s.bump(fine, .08, .01))

def shell_head(loc=(0, 0, 0), R=1., rot=0.):
    """Head of a 12 gauge shell seen from behind: rolled rim, stamped face, primer struck slightly off centre."""
    br = head_brass(); dk = plain('hdark', (.010, .008, .007), .6); e = bpy.data.objects.new('head', None); bpy.context.scene.collection.objects.link(e)
    face = lathe('face', [(0, -.10), (.355, -.10), (.355, .030), (.365, .042), (.385, .046), (.80, .046), (.83, .040), (.845, .028), (.862, .028), (.878, .046), (.900, .060), (.955, .062), (.985, .050), (.998, .025), (1., -.02), (.995, -.085), (.970, -.115), (.90, -.13), (.88, -.20), (.88, -.62), (0, -.62)], br, seg=220)
    face.modifiers.remove(face.modifiers['es']); cut = []
    def stamp(msg, mid, size, r, up):
        w = [size * {' ': .36, '·': .40, '1': .60, '2': .70, 'M': 1.06, 'L': .74, 'A': .84, 'O': .88, 'U': .88, 'H': .95, 'B': .82}.get(ch, .78) * 1.04 / r for ch in msg]; a = mid + (sum(w) / 2 if up else -sum(w) / 2)
        for ch, k in zip(msg, w):
            a += (-k / 2 if up else k / 2)
            if ch not in ' ': t = text('st', ch, size, dk, (r * math.cos(a), r * math.sin(a), .046), (0, 0, a + (-math.pi / 2 if up else math.pi / 2)), extrude=.017, bevel=0, font=STAMP); t.data.offset = 0; cut.append(as_mesh(t))
            a += (-k / 2 if up else k / 2)
    stamp('CHUMBO', math.pi / 2, .235, .590, True); stamp('· CAL 12 ·', -math.pi / 2, .235, .590, False)
    bm = bmesh.new()
    for o in cut: bm.from_mesh(o.data); bpy.data.objects.remove(o)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); me = bpy.data.meshes.new('cuts'); bm.to_mesh(me); bm.free(); co = bpy.data.objects.new('cuts', me); me.materials.clear(); me.materials.append(dk); bpy.context.scene.collection.objects.link(co)
    b = face.modifiers.new('eng', 'BOOLEAN'); b.object = co; b.operation = 'DIFFERENCE'; b.solver = 'EXACT'; b.use_self = True; b.use_hole_tolerant = True; b.material_mode = 'TRANSFER'; co.hide_render = True; es = face.modifiers.new('es', 'EDGE_SPLIT'); es.split_angle = math.radians(34)
    lathe('ann', [(.352, -.02), (.330, -.02), (.322, .010), (.300, .014)], dk, seg=120)
    pr = [(r, .046 + .006 * (1 - (r / .3) ** 2)) for r in np.linspace(0, .285, 90)] + [(.298, .046), (.310, .034), (.316, .010), (.318, -.04)]; cup = lathe('primer', pr, nickel(), seg=260)
    for v in cup.data.vertices:                                                                                            # the firing pin
        d = math.hypot(v.co.x + .022, v.co.y - .018); k = d / .142
        if k < 1.7: v.co.z += -.130 * max(0, 1 - k * k) ** .72 + .015 * math.exp(-((k - 1.14) / .15) ** 2)
    for o in (face, co, cup, *[o for o in bpy.data.objects if o.name.startswith('ann')]): o.parent = e
    e.location = loc; e.scale = (R, R, R); e.rotation_euler = (0, 0, rot); return e

SY = 1.17                                                       # the font is a little squat for a title: stretch it
def outline(ch, size):
    """Glyph outline as (n, 2, 2) line segments."""
    t = text('o', ch, size, bpy.data.materials.new('tmp'), (0, 0, 0), extrude=0, bevel=0, font=FONT); t.data.fill_mode = 'NONE'; t.data.align_x = 'LEFT'; t.data.align_y = 'BOTTOM'; t.scale = (1, SY, 1); o = as_mesh(t)
    v = np.empty(len(o.data.vertices) * 3, F); o.data.vertices.foreach_get('co', v); e = np.empty(len(o.data.edges) * 2, np.int32); o.data.edges.foreach_get('vertices', e); bpy.data.objects.remove(o); return v.reshape(-1, 3)[e.reshape(-1, 2)][..., :2]

def inside(p, seg, chunk=4000):
    """Signed distance (positive inside) of points p to a glyph outline."""
    out = np.empty(len(p), F); a, b = seg[:, 0], seg[:, 1]; ab = b - a; L2 = np.maximum((ab * ab).sum(1), 1e-12)
    for i in range(0, len(p), chunk):
        q = p[i:i + chunk, None]; t = np.clip(((q - a) * ab).sum(2) / L2, 0, 1); d = np.sqrt((((a + ab * t[..., None]) - q) ** 2).sum(2)).min(1)
        x, y = q[..., 0], q[..., 1]; hit = ((a[:, 1] > y) != (b[:, 1] > y)) & (x < ab[:, 0] * (y - a[:, 1]) / np.where(np.abs(ab[:, 1]) < 1e-9, 1e-9, ab[:, 1]) + a[:, 0]); out[i:i + chunk] = np.where(hit.sum(1) % 2 == 1, d, -d)
    return out

def lead_letter(ch, x, size, mat, dents, seed, seg):
    """One cast letter: thick extrusion with a chiselled face, voxel skin, casting noise, pellets pressed in for real."""
    t = text('L' + ch, ch, size, mat, (0, 0, 0), extrude=.15, bevel=.050, font=FONT); t.data.offset = .010; t.data.bevel_resolution = 4; t.data.align_x = 'LEFT'; t.data.align_y = 'BOTTOM'; t.scale = (1, SY, 1); o = as_mesh(t)
    r = o.modifiers.new('r', 'REMESH'); r.mode = 'VOXEL'; r.voxel_size = .014 if DRAFT else .0070; r.use_smooth_shade = True; o = as_mesh(o)
    me = o.data; n = len(me.vertices); co = np.empty(n * 3, F); me.vertices.foreach_get('co', co); co = co.reshape(-1, 3); no = np.empty(n * 3, F); me.vertices.foreach_get('normal', no); no = no.reshape(-1, 3)
    f = np.nonzero((co[:, 2] > .13) & (no[:, 2] > .2))[0]; d = inside(co[f, :2], seg); g = np.random.default_rng(seed); w = np.zeros(n, F)
    for k in range(26): q = g.normal(0, 1, 3); q *= g.uniform(2.2, 13) / np.linalg.norm(q); w += np.sin(co @ q.astype(F) + g.uniform(0, 6.28)) * .9 / (1 + np.linalg.norm(q) * .33)
    ridge = .165 * (1 + .10 * w[f]); d = np.maximum(d, 0); co[f, 2] += .74 * (d - .5 * np.maximum(d - ridge, 0) ** 1.0 * 2 * .82)                              # 36 degree chisel, worn flat along the ridge
    co += no * (w * .0085)[:, None]; co[:, 0] += x; balls = []
    bx0, by0, bx1, by1 = seg[..., 0].min(), seg[..., 1].min(), seg[..., 0].max(), seg[..., 1].max()
    for u_, v_, dr, ball in dents:
        k = f[d > min(dr * .95, float(d.max()) * .72)]; q = co[k, :2] - np.array([x + bx0 + (bx1 - bx0) * u_, by0 + (by1 - by0) * v_], F); c = co[k[np.argmin((q * q).sum(1))], :2].copy(); top = co[:, 2] > .05; q = np.hypot(*(co[:, :2] - c).T); near = top & (q < dr * .5); zc = float(np.median(co[near, 2])) if near.any() else .25; an = np.arctan2(co[:, 1] - c[1], co[:, 0] - c[0])
        wob = 1 + .10 * np.sin(3 * an + seed) + .07 * np.sin(5 * an + 2 * seed); R = dr * wob; m = top & (q < R); bowl = zc + .10 * dr - np.sqrt(np.maximum(R * R - q * q, 0)) * .95; co[m, 2] = np.minimum(co[m, 2], bowl[m])
        lip = np.exp(-((q - R * 1.13) / (dr * .19)) ** 2) * (q >= R) * top * (1 + .45 * np.sin(7 * an + seed)); co[:, 2] += lip * dr * .24
        if ball: balls.append((c[0], c[1], zc - dr * .22, dr * .74))
    me.vertices.foreach_set('co', co.ravel()); me.update(); sm_ = o.modifiers.new('s', 'SMOOTH'); sm_.factor = .5; sm_.iterations = 2 if DRAFT else 3; o = as_mesh(o)
    for p in o.data.polygons: p.use_smooth = True
    o.data.materials.clear(); o.data.materials.append(mat)
    for bx, by, bz, br in balls: lathe('ball', [(br * math.cos(t), br * math.sin(t)) for t in np.linspace(-math.pi / 2, math.pi / 2, 33)], mat, (bx, by, bz), seg=48)
    return o

def logo():
    sc = reset(); mat = lead_mat(); S = 1.62; seg = {ch: outline(ch, S) for ch in 'CHUMB'}
    dents = dict(C=[(.12, .36, .088, 0)], H=[(.80, .66, .074, 1)], U=[(.30, .14, .060, 0)], M=[(.74, .72, .080, 0), (.90, .34, .066, 1)], B=[(.16, .74, .084, 0), (.80, .33, .092, 1), (.40, .12, .056, 0)])
    # optical spacing: the closest approach of two neighbouring outlines is always the same
    def side(q, fn, init): P = np.concatenate([q[:, 0] + (q[:, 1] - q[:, 0]) * k for k in np.linspace(0, 1, 9)]); o = np.full(60, init, F); fn.at(o, np.clip((P[:, 1] / .04).astype(int), 0, 59), P[:, 0]); return o
    x, prev = 0., None; xs = []
    for ch in 'CHUMB':
        l = side(seg[ch], np.minimum, 9.); l = np.minimum.reduce([np.roll(l, k) for k in (-2, -1, 0, 1, 2)]); x = -float(l.min()) + .06 if prev is None else float((prev - l).max()) + .165
        xs.append(x); prev = side(seg[ch], np.maximum, -9.) + x
    for i, (ch, x) in enumerate(zip('CHUMB', xs)): lead_letter(ch, x, S, mat, dents[ch], 5 + i, seg[ch])
    y = np.concatenate([seg['B'][..., 1].ravel()]); y0, y1 = np.percentile(y, 6), np.percentile(y, 94); cy = (y0 + y1) / 2 + .01; R = (y1 - y0) / 2 * 1.20; edge = float(prev.max()); cx = edge + R + .10
    head = shell_head((cx, cy, .13), R, rot=-.09); W = cx + R + .06; print('LOGO', W, y0, y1, R, xs, flush=True); c = (W / 2, cy)
    hc = bpy.data.collections.new('head'); lc = bpy.data.collections.new('letters'); sc.collection.children.link(hc); sc.collection.children.link(lc)
    for o in list(sc.collection.objects):
        if o.type == 'MESH': (hc if o.parent == head else lc).objects.link(o)
    # lamp from above (matched to the upper facets), candles from below (lower facets), cold room on the left
    area((c[0] - 1.2, c[1] + 6.2, 2.7), 8.5, 620, (1, .94, .85), target=(*c, .1), size_y=1.5); area((c[0] + 1., c[1] - 4.7, 3.1), 8, 300, (1, .45, .16), target=(*c, .1), size_y=.9); area((c[0] - 6.8, c[1] + .8, 2.2), 2.2, 92, (.58, .76, 1), target=(*c, .1))
    a = area((c[0], c[1] + 2.4, 8), 6.5, 70, (.92, .96, 1), target=(*c, 0), size_y=1.4); a.light_linking.receiver_collection = lc
    a = area((cx - 1.1, cy + 2.6, 5.5), 1.7, 105, (1, .94, .84), target=(cx, cy, 0), size_y=.8); a.light_linking.receiver_collection = hc; world((.6, .75, 1), .03)
    m = .16; w = W + 2 * m; h = (y1 - y0) * 1.75; px = int(arg('px', 640 if DRAFT else 1600)); cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera = cam; D = 16.; t = math.radians(-11)
    cam.location = (c[0], c[1] + math.sin(t) * D, math.cos(t) * D); cam.rotation_euler = (-t, 0, 0); cam.data.sensor_width = 36; cam.data.lens = 36 * D / w; sc.render.resolution_x = px; sc.render.resolution_y = round(px * h / w); render('logo_b', spp=320)

def icon():
    """Shell head on oxblood leather. icon_b = full scene, icon_fg = head alone, icon_bg = leather alone."""
    px = int(arg('px', 384 if DRAFT else 1024))
    for name, what in (('icon_b', 'all'), ('icon_fg', 'head'), ('icon_bg', 'bg')):
        if arg('only', name) != name: continue
        reset(); K = 2.62 if what == 'all' else 3.70                                                                                # frame height in head radii (radius 1); fg: head = 54 % of the frame, well inside the 66 % safe zone
        if what != 'head':
            lea = leather('ico', (.175, .0135, .0110), .50, 19.); lathe('bgd', [(0, -.62), (4, -.62)], lea, seg=64); th = plain('th', (.46, .30, .13), .8, var=.5); r0 = 1.215 if what == 'all' else 1.135                      # adaptive icon: the stitches stay inside a round launcher mask
            for k in range(44): a = 2 * math.pi * k / 44; wire('st', [(-.062, 0, 0), (-.046, 0, .018), (0, 0, .026), (.046, 0, .018), (.062, 0, 0)], .0195, th, (r0 * math.cos(a), r0 * math.sin(a), -.612), rot=(0, 0, a + math.pi / 2 + .16))
            lathe('groove', [(r0 - .05, -.618), (r0, -.616), (r0 + .05, -.618)], plain('gr', (.030, .004, .004), .6), seg=120)
        if what != 'bg': shell_head((0, 0, 0), 1., rot=0.)
        area((-1.6, 5.2, 4.6), 3.6, 700, (1, .94, .84), size_y=1.3); area((.4, 1.2, 8), 3.2, 230, (1, .97, .92), size_y=1.6); area((1.5, -5.2, 1.6), 5, 260, (1, .46, .17), size_y=.8); area((-6, -.5, 2.0), 2, 90, (.5, .72, 1)); world((.8, .85, 1), .05)
        ortho(K, K, px / K, (0, 0)); bpy.context.scene.render.resolution_x = bpy.context.scene.render.resolution_y = px; render(name, spp=256, alpha=what == 'head')

if __name__ == '__main__':
    if 'logo' in ARGS or 'icon' not in ARGS: logo()
    if 'icon' in ARGS or 'logo' not in ARGS: icon()

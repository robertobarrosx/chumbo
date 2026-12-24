"""Palitinho: the bar's matchbox (item_sticks) and the single matches the players draw (stick, stick_burnt).
A match is modelled 1.9 units long, head towards +X, and scaled down for the box. Label and striker come from props_art.py.

    blender -b --factory-startup -t 4 -P tool/blender/props_sticks.py -- only=item_sticks,stick,stick_burnt [draft|fast|spp=N]"""
import sys, os, time; sys.path.insert(0, os.path.dirname(__file__))
from props_lib import *

ML, MT = 1.90, .066                   # length and half thickness of the big match
XR = (0, math.pi / 2, 0)              # local Z (lathes) onto +X
rad = math.radians
sm = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(min(1., max(0., (x - a) / (b - a))))

def m_match(burnt=False, pale=0.):
    """Split aspen: straight grain, torn fibres, finger grime. Burnt: brown, then cracked char with ash on the ridges, by position along X. pale: more ash, so that a small burnt match still lifts off dark velvet."""
    s = PM('match'); o = s.n('TexCoord').outputs['Object']; x = s.n('SeparateXYZ', i_0=o).outputs[0]
    g = s.noise(s.co((.045, 1, 1)), 34, 4, .66, .3); f = s.noise(s.co((.09, 1, 1)), 95, 3, .6); big = s.noise(s.co((.35, 1, 1)), 5, 5, .6, .4)
    col = s.ramp(g, [(.30, (.330, .190, .080)), (.46, (.590, .400, .205)), (.66, (.740, .560, .330))]); col = s.mix(s.mul(s.ramp(f, [(.30, 1.), (.46, 0.)]), .55), col, (.250, .130, .050))
    col = s.mix(s.mul(s.ramp(big, [(.50, 0.), (.72, 1.)]), .45), col, (.330, .195, .090)); col = s.mix(s.mul(s.cavity(.10, .25, .9), .65), col, (.060, .030, .013))
    r = s.add(.52, s.mul(f, .22)); h = s.add(s.mul(g, .55), s.mul(f, .45)); met = 0.
    if burnt:
        n = s.noise(s.co((.6, 1, 1)), 9, 5, .62, .5); t = s.add(x, s.mul(s.math('SUBTRACT', n, .5), .42))
        col = s.mix(s.ramp(t, [(-.10, 0.), (.16, .75), (.24, 1.)]), col, (.170, .070, .022)); col = s.mix(s.ramp(t, [(.16, 0.), (.30, 1.)]), col, lerp3((.016, .012, .011), (.092, .080, .072), pale))
        v = s.n('TexVoronoi', feature='DISTANCE_TO_EDGE', i_Vector=s.co((.75, 1, 1)), i_Scale=15.).outputs['Distance']; k = s.ramp(t, [(.22, 0.), (.36, 1.)]); ck = s.mul(s.ramp(v, [(0., 1.), (.10, 0.)]), k)
        ash = s.mul(k, s.ramp(s.noise(s.co(), 26, 5, .7), [(.50 - .10 * pale, 0.), (.66 - .10 * pale, 1.)]), s.convex(.030, .80, .985)); col = s.mix(s.mul(ash, .85), col, (.340, .315, .290))
        col = s.mix(ck, col, (.004, .003, .003)); r = s.add(r, s.mul(k, .22)); h = s.add(h, s.mul(ck, -2.2), s.mul(ash, .5))
    return s.fin(col, s.sat(r), 0., s.bump(h, .30 if not burnt else .50, .02))

def m_head(burnt=False, pale=0.):
    """Striking compound: gritty, matt, with the odd chip. Burnt: a blistered black cinder."""
    s = PM('mhead'); c = s.co(); a, b, d = s.noise(c, 6, 5, .62, .4), s.noise(c, 60, 4, .72), s.noise(c, 22, 5, .66)
    if burnt:
        v = s.n('TexVoronoi', feature='DISTANCE_TO_EDGE', i_Vector=c, i_Scale=17.).outputs['Distance']; ck = s.ramp(v, [(0., 1.), (.09, 0.)])
        ash = s.mul(s.ramp(d, [(.46, 0.), (.62, 1.)]), s.convex(.040, .80, .985)); col = s.mix(s.mul(ash, .8), lerp3((.018, .015, .014), (.105, .092, .084), pale), (.400, .370, .340)); col = s.mix(ck, col, (.003, .002, .002))
        return s.fin(col, .84, 0., s.bump(s.add(s.mul(d, .8), s.mul(b, .3), s.mul(ck, -1.4)), .70, .03))
    col = s.mix(s.ramp(a, [(.34, 0.), (.66, 1.)]), (.470, .034, .020), (.300, .018, .014)); col = s.mix(s.mul(s.ramp(b, [(.56, 0.), (.72, 1.)]), .55), col, (.640, .150, .100))
    col = s.mix(s.mul(s.ramp(d, [(.66, 0.), (.72, 1.)]), .8), col, (.560, .300, .180)); col = s.mix(s.mul(s.cavity(.07, .3, .9), .6), col, (.070, .010, .008))
    return s.fin(col, s.add(.42, s.mul(b, .24)), 0., s.bump(s.add(s.mul(b, .6), s.mul(d, .5)), .42, .02), coat=.18, coat_rough=.35)

def match(seed=1, burnt=False, mats=None, flat=False):
    """Returns the two objects (wood, head) centred on the origin, head towards +X. flat: bend only inside the picture plane."""
    rnd = random.Random(seed); n = 110; x1 = ML / 2 - .055; b1, b2 = rnd.uniform(-.014, .014), rnd.uniform(-.010, .010); pts, rad = [], []; ph = rnd.uniform(0, 9)
    for i in range(n):
        q = i / (n - 1); x = -ML / 2 + (x1 + ML / 2) * q; y = b1 * math.sin(q * math.pi); z = b2 * math.sin(q * math.pi); w = MT * (1 + .045 * math.sin(q * 5 + ph)); h = MT * (1 + .045 * math.cos(q * 4 + ph))
        if burnt: k = sm(.50, 1., q); y += (.050 if flat else .075) * k ** 1.8; z += (.03 if flat else .20) * k ** 2; f = 1 - .30 * sm(.56, .74, q) - .05 * sm(.8, 1, q); w *= f; h *= f
        pts.append((x, y, z)); rad.append((w, h))
    body = sweep('match', pts, np.array(rad), mats[0] if mats else m_match(burnt), seg=28, power=6.5); rough_up(bake(body), .0065 if not burnt else .010, 6, 4, seed)
    p, q = Vector(pts[-10]), Vector(pts[-1]); d = (q - p).normalized(); k = .84 if burnt else 1.
    prof = [(-.150, .055), (-.138, .080), (-.085, .096), (-.020, .101), (.040, .088), (.078, .058), (.094, .024), (.098, 0)]
    head = turned('mhead', [(a * k, r * k) for a, r in prof], mats[1] if mats else m_head(burnt), n=70, seg=64); rough_up(bake(head), .011 if not burnt else .024, 8 if not burnt else 11, 4, seed + 3.)
    head.matrix_basis = (Matrix.Translation(q) @ d.to_track_quat('Z', 'Y').to_matrix().to_4x4()); return body, head

def m_board(name='board', kind='kraft', L=1., W=1., H=1.):
    """Matchbox card. kind 'sleeve': label on top, striker on both long sides, chosen by the object-space normal."""
    s = PM(name); c = s.co(); fine = s.noise(c, 70, 4, .7); mid = s.noise(c, 9, 6, .64, .3); big = s.noise(c, 3., 5, .6, .4)
    kraft = s.mix(mid, (.400, .285, .165), (.560, .430, .270)); kraft = s.mix(s.mul(s.ramp(fine, [(.36, 1.), (.50, 0.)]), .4), kraft, (.240, .150, .075)); kraft = s.mix(s.mul(s.ramp(big, [(.50, 0.), (.70, 1.)]), .45), kraft, (.260, .155, .075))
    if kind == 'sleeve':
        o = s.n('SeparateXYZ', i_0=s.n('TexCoord').outputs['Object']); ng = s.n('VectorTransform', vector_type='NORMAL', convert_from='WORLD', convert_to='OBJECT'); s.link(s.n('NewGeometry').outputs['True Normal'], ng.inputs[0]); nz = s.n('SeparateXYZ', i_0=ng.outputs[0]).outputs[2]
        u = s.add(s.mul(o.outputs[0], 1 / L), .5); a = image(s, os.path.join(TEX, 'matchbox.png'), s.n('CombineXYZ', i_0=u, i_1=s.add(s.mul(o.outputs[1], 1 / W), .5)).outputs[0], ext='EXTEND'); b = image(s, os.path.join(TEX, 'striker.png'), s.n('CombineXYZ', i_0=u, i_1=s.add(s.mul(o.outputs[2], 1 / H), .5)).outputs[0], ext='EXTEND')
        top = s.ramp(nz, [(.62, 0.), (.80, 1.)]); inside = s.n('Attribute', attribute_name='inside').outputs['Fac']; art = s.mix(top, b.outputs[0], a.outputs[0])
        e = s.mul(s.convex(.022, .80, .985), s.ramp(s.add(s.mul(mid, .6), s.mul(fine, .4)), [(.40, 0.), (.52, 1.)])); col = s.mix(s.math('MAXIMUM', s.mul(e, .9), inside), art, kraft); col = s.mix(s.mul(s.cavity(.09, .25, .85), .6), col, (.050, .028, .014))
        return s.fin(col, s.add(.50, s.mul(fine, .20)), 0., s.bump(s.add(s.mul(fine, .5), s.mul(mid, .7), s.mul(e, -.7)), .28, .02), coat=s.mul(top, .10), coat_rough=.4)
    col = s.mix(s.mul(s.cavity(.12, .25, .9), .75), kraft, (.060, .034, .016)); col = s.mix(s.mul(s.convex(.018, .80, .985), .6), col, (.640, .520, .350))
    return s.fin(col, s.add(.62, s.mul(fine, .2)), 0., s.bump(s.add(s.mul(fine, .5), s.mul(mid, .6)), .28, .02))

def sleeve(L, W, H, th=.017, r=.020, nx=90, seed=4.):
    """Card tube along X with rounded, slightly crushed edges."""
    def loop(w, h, r, m=30):
        p = []
        for cx, cy, a0 in ((w / 2 - r, h / 2 - r, 0), (-w / 2 + r, h / 2 - r, 90), (-w / 2 + r, -h / 2 + r, 180), (w / 2 - r, -h / 2 + r, 270)): p += [(cx + r * math.cos(rad(a0 + t)), cy + r * math.sin(rad(a0 + t))) for t in np.linspace(0, 90, 7)]
        q = [];                                                                        # long flats need points of their own to bend
        for i in range(len(p)):
            a, b = np.array(p[i]), np.array(p[(i + 1) % len(p)]); d = np.linalg.norm(b - a); k = max(1, int(d / .03)); q += [tuple(a + (b - a) * j / k) for j in range(k)]
        return q
    out = loop(W, H, r); inn = [(y * (W - 2 * th) / W, z * (H - 2 * th) / H) for y, z in out]; m = len(out); vs, ins = [], []
    for i in range(nx):
        x = -L / 2 + L * i / (nx - 1); q = x / L * 2
        for lp, f in ((out, 0.), (inn, 1.)):
            for y, z in lp:
                sag = -.014 * (1 - q * q) * max(0., 1 - (2 * y / W) ** 2) * (z > 0); dent = .010 * mnoise.fractal(Vector((x * 2.6 + seed, y * 2.6, z * 3)), 1., 2., 3) + .020 * math.exp(-((x + L * .5) / .10) ** 2 - ((y + W * .5) / .13) ** 2) * (-1 if z > 0 else 0)
                vs.append((x, y * (1 + .010 * (1 - q * q)), z + sag + dent)); ins.append(f)
    fs = []
    for i in range(nx - 1):
        a, b = i * 2 * m, (i + 1) * 2 * m
        fs += [(a + k, a + (k + 1) % m, b + (k + 1) % m, b + k) for k in range(m)] + [(a + m + k, b + m + k, b + m + (k + 1) % m, a + m + (k + 1) % m) for k in range(m)]
    e = (nx - 1) * 2 * m; fs += [(k, m + k, m + (k + 1) % m, (k + 1) % m) for k in range(m)] + [(e + k, e + (k + 1) % m, e + m + (k + 1) % m, e + m + k) for k in range(m)]
    o = mesh('sleeve', vs, fs, m_board('sleeve', 'sleeve', L, W, H)); at = o.data.attributes.new('inside', 'FLOAT', 'POINT'); at.data.foreach_set('value', np.array(ins, np.float32)); return o

def place(objs, loc, ang, sc, tilt=0., roll=0.):
    M = Matrix.Translation(loc) @ Matrix.Rotation(rad(ang), 4, 'Z') @ Matrix.Rotation(rad(tilt), 4, 'Y') @ Matrix.Rotation(rad(roll), 4, 'X') @ Matrix.Scale(sc, 4)
    for o in objs: o.matrix_basis = M @ o.matrix_basis

def copies(pair):
    r = []
    for o in pair: c = o.copy(); bpy.context.scene.collection.objects.link(c); r.append(c)
    return r

def item_sticks():
    L, W, H = 1.10, .72, .27; sc = 1.0 / ML; t = MT * sc; rnd = random.Random(5); mats = (m_match(), m_head()); proto = [match(s, False, mats) for s in (1, 2, 3, 4)]
    with Group(loc=(-.24, .24, H / 2 + .006), rot=(0, 0, rad(-13))):
        sleeve(L, W, H); bd = m_board('tray'); out = .50; iw, ih, th = W - .050, H - .055, .016; x0, x1 = -L / 2 + out, L / 2 + out - .012
        for nm, sz, lc in (('bottom', (x1 - x0, iw, th), ((x0 + x1) / 2, 0, -ih / 2)), ('wa', (x1 - x0, th, ih), ((x0 + x1) / 2, iw / 2, 0)), ('wb', (x1 - x0, th, ih), ((x0 + x1) / 2, -iw / 2, 0)), ('we', (th, iw, ih), (x1, 0, 0)), ('wf', (th, iw, ih), (x0, 0, 0))):
            b = box(nm, sz, lc, bd, .005); rough_up(dense(bake(b), 4), .006, 5, 3, len(nm) + lc[1] * 9)
        for layer in range(3):                                        # the box is half empty: three loose layers, heads to the open end
            k = 9 if layer < 2 else 6
            for i in range(k):
                y = (i - (k - 1) / 2) * (iw - .10) / 8 + rnd.uniform(-.010, .010); place(copies(proto[(i + layer) % 4]), (x1 - .040 - .5 + rnd.uniform(-.060, .0), y, -ih / 2 + th + t + layer * t * 1.86), rnd.uniform(-2.2, 2.2), sc, rnd.uniform(-.6, .6), rnd.choice((0, 90, 180, 270)) + rnd.uniform(-6, 6))
        place(copies(proto[1]), (x1 - .16, .02, ih / 2 + t * .9), -46, sc, 5., 8)      # one already half out, resting on the wall
    # on the velvet
    for i, (x, y, a, z, tl) in enumerate(((-.58, -.36, 187, 0, 0), (-.02, -.50, -10, 0, 0), (.37, -.63, 21, 2 * t, 2.2))): place(copies(proto[i]), (x, y, t + z), a, sc, tl, (9, -14, 24)[i])
    place(match(9, True, (m_match(True, 1.), m_head(True, 1.))), (-.47, -.68, t), 5, sc, 0, 12)
    for p in proto:
        for o in p: bpy.data.objects.remove(o)

VIEW = ((-.094, -.028), .12, 1.)            # centre, aim height, fit

if __name__ == '__main__':
    if want('item_sticks'):
        c, z, f = VIEW; w = 2.3 * f; stage(); t0 = time.time(); item_sticks(); print('BUILT %.1f s' % (time.time() - t0), flush=True); view(w, w, 512 / w, c, 28., z); passes('item_sticks', 320); note('item_sticks', anchor='frame centre', units=[2.3, 2.3], pxPerUnit=222.61, fit=f)
    for n, b in (('stick', False), ('stick_burnt', True)):
        if want(n):
            stage(tilt=0.); place(match(21, b, flat=True), (0, 0, MT), 0, 1., 0, 13); view(2.1, .32, 200, (0, 0), 0., .0); passes(n, 320); note(n, axis='head right', length=round(ML + .04, 2), anchor='frame centre')

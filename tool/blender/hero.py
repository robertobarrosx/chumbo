"""Menu hero shot: the same table seen from one seat, in the back room of a boteco.

    blender -b --factory-startup -P tool/blender/hero.py -- [draft] [px=360] [spp=..] [only=lamp,near,far,red,sun,depth] [crop=x0,y0,x1,y1]

Writes one linear, full-colour render per light group (build/raw/hero_*.npy), a planar depth pass and hero.json (camera and
light positions) so tool/pack_cenario.py can add analytic haze and glare per layer before encoding.
"""
import sys, os, json; sys.path.insert(0, os.path.dirname(__file__))
from lib import *
import table, gun, morning
VERSION = source_version(__file__, table.__file__, gun.__file__, morning.__file__, px=arg('px'))
from mathutils import Matrix
import random
F = np.float32
CW, CH = 1440, 3040
CAM = dict(loc=(0, -24.0, 7.6), pitch=-13.0, lens=43.0, shift=-.132, focus=(-.2, -.4, .8), fstop=.13)
NEAR = [(-3.05, 1.95, .36), (-1.83, 1.25, .33), (-.61, .72, .35), (.61, .86, .34), (1.83, 1.10, .36), (3.05, 1.72, .34)]     # x, height, radius: a valley that frames the gun
FAR = [(-3.05, 1.55, .35), (-1.83, 1.95, .33), (-.61, 1.30, .36), (.61, 1.80, .34), (1.83, 1.15, .35), (3.05, 1.70, .34)]

# ================================================================ small props
def track(fn, *a, **k):
    """Runs a builder and returns the objects it created."""
    old = set(bpy.data.objects); fn(*a, **k); return [o for o in bpy.data.objects if o not in old]
def group(obs, M):
    e = bpy.data.objects.new('grp', None); bpy.context.scene.collection.objects.link(e)
    for o in obs:
        if o.parent is None: o.parent = e
    e.matrix_world = M; return e

def shell(loc, yaw, live, roll=0., up=False, S=1.):
    """12 gauge shell, .95 x .30; red = loaded, bone with two bands = empty. Lying on its side unless up."""
    k = 'live' if live else 'blank'; m = MATS; r = .150 * S; L = .95 * S; e = bpy.data.objects.new('sh', None); bpy.context.scene.collection.objects.link(e)
    lathe('hd', [(0, .012), (.030 * S, .012), (.034 * S, .004), (.058 * S, .004), (.062 * S, 0), (.150 * S, 0), (.166 * S, .008), (.166 * S, .030), (.152 * S, .040), (.1525 * S, .24 * S), (.150 * S, .25 * S)], m['shb'], seg=48, parent=e)
    lathe('hl', [(r * .985, .24 * S), (r * .985, L * .93), (r * .95, L * .965), (r * .80, L * .985), (r * .50, L * .955), (0, L * .945)], m[k], seg=48, parent=e)
    for i in range(6): a = i * math.pi / 3; box('cr', (r * .75, .006, .012), (r * .42 * math.cos(a), r * .42 * math.sin(a), L * .966), m['dark'], 0, (0, -.12, a), parent=e)
    if not live:
        for z in (.56, .66): lathe('bd', [(r * .986, z * L), (r * .992, z * L + .004), (r * .992, z * L + .045), (r * .986, z * L + .049)], m['band'], seg=48, parent=e)
    e.matrix_world = Matrix.Translation(loc) @ (Matrix() if up else Matrix.Rotation(yaw, 4, 'Z') @ Matrix.Rotation(math.pi / 2, 4, 'Y') @ Matrix.Rotation(roll, 4, 'Z')); return e

def fuse(objs, mat, voxel, name='fused', smooth=3):
    """Welds overlapping solids into one skin, so subsurface light can travel from one into the next."""
    bpy.context.view_layer.update(); dg = bpy.context.evaluated_depsgraph_get(); bm = bmesh.new()
    for o in objs:
        me = bpy.data.meshes.new_from_object(o.evaluated_get(dg)); me.transform(o.matrix_world); bm.from_mesh(me); bpy.data.meshes.remove(me)
    for o in objs: bpy.data.objects.remove(o)
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free(); me.materials.clear(); me.materials.append(mat); o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o)
    r = o.modifiers.new('r', 'REMESH'); r.mode = 'VOXEL'; r.voxel_size = voxel; r.use_smooth_shade = True; q = o.modifiers.new('s', 'SMOOTH'); q.factor = .5; q.iterations = smooth; return o

def candle(x, y, h, r, seed, near):
    """Half-melted candle: pooled crater, drips, wick; returns the flame base."""
    g = random.Random(seed); n = 72; parts = []; prof = [(0, .0), (r * 1.16, .0), (r * 1.10, .05), (r * 1.02, .12)] + [(r, .12 + (h - .22) * t) for t in np.linspace(.05, 1, 14)] + [(r * .97, h - .03), (r * .90, h), (r * .80, h - .01), (r * .66, h - .075), (r * .30, h - .115), (0, h - .12)]
    o = lathe('cdl', prof, None, (x, y, .02), seg=n); me = o.data; me.materials.clear(); me.materials.append(MATS['wax']); ph = [g.uniform(0, 6.28) for _ in range(6)]
    for v in me.vertices:
        a = math.atan2(v.co.y, v.co.x); q = math.hypot(v.co.x, v.co.y); z = v.co.z
        if q < 1e-4: continue
        lump = .035 * math.sin(2 * a + ph[0]) + .025 * math.sin(3 * a + ph[1] + z * 1.7) + .012 * math.sin(7 * a + ph[2] - z * 3)
        k = 1 + lump; v.co.x *= k; v.co.y *= k; v.co.z += (.055 * math.sin(a + ph[3]) + .030 * math.sin(2 * a + ph[4])) * sm(h * .75, h, z)
    for i in range(g.randint(5, 8)):                                                                                       # drips: a thick bead that ran down and froze
        a = g.uniform(0, 6.28); L = g.uniform(.25, .95) * (h - .1); w = g.uniform(.035, .062); q = r * 1.00
        pts = [(x + (q + w * .10) * math.cos(a + .05 * math.sin(3 * t + i)), y + (q + w * .10) * math.sin(a + .05 * math.sin(3 * t + i)), .02 + h - .02 - L * t) for t in np.linspace(0, 1, 7)]
        d = wire('drip', pts, w, MATS['wax']); d.data.bevel_resolution = 6; parts.append(d)
        parts.append(lathe('dropend', [(w * 1.25 * math.sin(b), -w * 1.5 * math.cos(b)) for b in np.linspace(0, math.pi, 9)], MATS['wax'], pts[-1], seg=20))
    pd = [(x + (r * 1.25 + .22 * g.random()) * math.cos(b), y + (r * 1.2 + .14 * g.random()) * math.sin(b)) for b in np.linspace(0, 6.283, 11, endpoint=False)]; parts.append(slab('pool', pd, .075, MATS['wax'], .034, (0, 0, .035))); fuse([o, *parts], MATS['wax'], .034 if DRAFT else (.017 if near else .022))
    top_ = .02 + h - .11; wire('wick', [(x, y, top_), (x + .004, y, top_ + .07), (x + .022, y + .01, top_ + .125), (x + .045, y + .012, top_ + .15)], .013, MATS['wick'])
    return (x + .02, y + .01, top_ + .10)

def flame(p, seed, coll):
    """Teardrop with a soft edge, white-gold core and blue root. Only visible in its own light layer."""
    g = random.Random(seed); H = g.uniform(.50, .62); R = .092; pr = [(R * w, H * z) for z, w in ((-.10, 0), (-.06, .42), (.02, .80), (.14, 1.), (.27, .97), (.42, .78), (.58, .52), (.74, .29), (.88, .12), (1., 0))]
    o = lathe('flame', pr, MATS['flame'], p, seg=32); b = g.uniform(-.05, .05)
    for v in o.data.vertices: v.co.x += b * (max(v.co.z, 0) / H) ** 2 * H * 1.6
    s = o.modifiers.new('s', 'SUBSURF'); s.levels = s.render_levels = 1; o.visible_shadow = False; o.visible_diffuse = False; coll.append(o); return (p[0], p[1], p[2] + H * .42)

def flame_mat():
    s = NT('flame'); m = s.m; t = s.t; co = s.n('SeparateXYZ', i_0=s.n('TexCoord').outputs['Object']).outputs[2]; f = s.n('LayerWeight'); f.inputs[0].default_value = .35; face = s.math('SUBTRACT', 1., f.outputs['Facing'])
    c = s.ramp(s.math('MULTIPLY', s.math('ADD', co, .05), 1.6), [(.0, (.04, .10, .55)), (.13, (.45, .20, .10)), (.26, (1., .52, .15)), (.60, (1., .66, .26)), (1., (1., .42, .10))]); k = s.ramp(s.math('MULTIPLY', s.math('ADD', co, .05), 1.6), [(.0, .10), (.16, .35), (.38, 1.), (.75, .85), (1., .35)])
    e = s.n('Emission', i_0=c); s.link(s.math('MULTIPLY', s.math('MULTIPLY', s.math('POWER', face, 1.7), k), 13.), e.inputs[1]); a = s.n('AddShader', i_0=e, i_1=s.n('BsdfTransparent')); o = s.n('OutputMaterial'); t.links.new(a.outputs[0], o.inputs[0]); return m

def sss_wax():
    s = NT('hwax'); c = s.coord(); n = s.noise(c, 3.5, 5, .6); col = s.mix(s.ramp(n, [(.35, 0.), (.75, 1.)]), (.84, .67, .47), (.73, .51, .31)); s.done(col, .36, 0., s.bump(n, .15, .03), coat=.2)
    p = s.t.nodes['BEAUTY']; p.inputs['Subsurface Weight'].default_value = 1.; p.inputs['Subsurface Radius'].default_value = (1., .42, .16); p.inputs['Subsurface Scale'].default_value = .30; return s.m

def copo(loc):
    """Ribbed bar glass, two fingers of cachaca."""
    n = 14 * 8; f = lambda a, z: 1 + .035 * abs(math.cos(7 * a)) ** 1.5 * (1 if .10 < z < .86 else 0)
    o = lathe('copo', [(0, .0), (.27, .0), (.30, .03), (.315, .10), (.385, .86), (.40, .95), (.405, 1.05), (.390, 1.055), (.378, 1.05), (.366, .95), (.350, .86), (.275, .16), (.24, .12), (0, .11)], MATS['glass'], loc, seg=n)
    for v in o.data.vertices:
        q = math.hypot(v.co.x, v.co.y)
        if q > .30: k = f(math.atan2(v.co.y, v.co.x), v.co.z); v.co.x *= k; v.co.y *= k
    lathe('pinga', [(0, .112), (.236, .122), (.272, .165), (.318, .50), (.314, .505), (0, .500)], MATS['pinga'], loc, seg=64)

def bottle(loc, kind, m, S=1., rot=0.):
    P = {0: [(0, 0), (.36, 0), (.40, .05), (.40, 1.55), (.36, 1.75), (.20, 2.02), (.14, 2.20), (.135, 2.75), (.16, 2.78), (.16, 2.88), (0, 2.88)], 1: [(0, 0), (.30, 0), (.33, .04), (.33, 1.75), (.28, 2.05), (.15, 2.45), (.125, 2.95), (.15, 2.98), (.15, 3.08), (0, 3.08)],
         2: [(0, 0), (.44, 0), (.50, .06), (.52, .55), (.46, 1.05), (.24, 1.35), (.15, 1.50), (.14, 1.95), (.17, 1.98), (.17, 2.10), (0, 2.10)], 3: [(0, 0), (.38, 0), (.42, .05), (.42, 1.15), (.40, 1.30), (.16, 1.52), (.15, 1.72), (.19, 1.75), (.19, 1.92), (0, 1.92)]}[kind]
    lathe('btl', [(r * S, z * S) for r, z in P], m, loc, (0, 0, rot), seg=40); r = P[3][0] * S * 1.006; z0, z1 = (.45 * S, 1.25 * S) if kind < 2 else (.30 * S, .85 * S)
    if kind != 2: lathe('lbl', [(r, z0), (r + .003, z0 + .01), (r + .003, z1), (r, z1 + .01)], MATS['label%d' % (int(loc[0] * 7) % 3)], loc, seg=40)
    lathe('rolha', [(0, 0), (.115 * S, 0), (.12 * S, .16 * S), (0, .17 * S)], MATS['cork'], (loc[0], loc[1], loc[2] + P[-1][1] * S - .02), seg=20)

# ================================================================ the room
def chair(y):
    w = MATS['chair']; X = 1.55
    for sx in (1, -1): box('post', (.24, .22, 9.2), (sx * X, y + .10, -1.9), w, .06, (.07, 0, sx * .012))
    for z, h in ((2.10, .62), (1.05, .44), (.10, .44), (-.85, .44)):
        pts = [(-X, 0), (-X * .5, -.12), (0, -.16), (X * .5, -.12), (X, 0), (X, .16), (X * .5, .04), (0, 0), (-X * .5, .04), (-X, .16)]; o = slab('slat', pts, h, w, .05, (0, y + .10 - (z - 1) * .07, z)); o.rotation_euler = (.07, 0, 0)
    box('seat', (3.5, 3.2, .22), (0, y - 1.7, -2.2), w, .08)

def lamp(p):
    """Enamel pendant: dark green outside, white inside, one bare bulb."""
    x, y, z = p; en = MATS['enamel']; lathe('shade', [(1.95, 0), (1.99, .03), (1.96, .07), (1.55, .42), (.95, .78), (.46, .98), (.40, 1.10), (.40, 1.42), (.30, 1.52), (.10, 1.56), (0, 1.56)], en, (x, y, z), seg=96)
    lathe('shin', [(1.94, .005), (1.50, .40), (.92, .74), (.44, .93), (0, .97)], MATS['enamelin'], (x, y, z), seg=96); lathe('bulb', [(.30 * math.sin(a), -.34 * math.cos(a) + .36) for a in np.linspace(0, math.pi, 16)], MATS['bulb'], (x, y, z - .02), seg=32)
    wire('cord', [(x, y, z + 1.5), (x + .02, y, z + 4), (x, y, z + 9)], .045, MATS['dark'])

def room():
    Y = 33.; st = random.Random(5); m = MATS
    def wall(x0, x1, z0, z1, mat, y=Y): return box('wall', (x1 - x0, .4, z1 - z0), ((x0 + x1) / 2, y + .2, (z0 + z1) / 2), mat, 0)
    D = 3.9; Zt = 11.0
    for a, b in ((-24, -D), (D, 24)): wall(a, b, -8, 3.6, m['tile']); wall(a, b, 3.6, 22, m['plaster']); box('frieze', (b - a, .12, .34), ((a + b) / 2, Y - .04, 3.75), m['frieze'], .02)
    wall(-D, D, Zt, 22, m['plaster']); box('lint', (2 * D + 1.3, .5, .65), (0, Y - .1, Zt + .3), m['door'], .05)
    for s in (1, -1): box('jamb', (.62, .5, Zt + 8), (s * (D + .30), Y - .1, (Zt - 8) / 2), m['door'], .05)
    wall(-10, 10, -8, 22, m['void'], Y + 9)                                                                             # the darker room behind
    n = 34
    for i in range(n):                                                                                                 # plastic strip curtain, some strips pushed aside
        x = -D + (i + .5) * 2 * D / n; k = st.gauss(0, .10) + (.35 * math.exp(-((x - 1.0) / .5) ** 2)); pts = [(x + k * t * t + .03 * math.sin(5 * t + i), Y + .15 + st.uniform(-.06, .06) + .10 * math.sin(3 * t + i * 2), Zt - .05 - 14 * t) for t in np.linspace(0, 1, 9)]
        cu = bpy.data.curves.new('strip', 'CURVE'); cu.dimensions = '3D'; cu.extrude = .098; cu.bevel_depth = .006; sp = cu.splines.new('NURBS'); sp.points.add(8); sp.use_endpoint_u = True; sp.order_u = 3
        for q, p in zip(sp.points, pts): q.co = (*p, 1); q.tilt = math.pi / 2 + st.gauss(0, .5)
        o = bpy.data.objects.new('strip', cu); bpy.context.scene.collection.objects.link(o); cu.materials.append(m['strip%d' % (i % 3)])
    for s in (1, -1):                                                                                                  # shelves full of bottles on both sides of the door
        for z in (4.6, 8.3):
            box('shelf', (8.6, 1.6, .22), (s * (D + 1.1 + 4.4), Y - .85, z), m['door'], .04)
            for j in range(3): box('brk', (.16, 1.2, .7), (s * (D + 1.6 + j * 3.6), Y - .7, z - .42), m['iron'], .03)
            x = D + 1.55
            while x < D + 9.4:
                kd = st.choice((0, 0, 1, 1, 2, 3)); S = st.uniform(.88, 1.05)
                if st.random() < .90: bottle((s * x, Y - .95 + st.uniform(-.25, .2), z + .11), kd, m[st.choice(('ga', 'gb', 'gc', 'gd', 'ga'))], S, st.uniform(0, 6))
                x += st.uniform(.86, 1.15)
    box('quadro', (1.9, .10, 2.4), (-6.7, Y - .02, 12.6), m['door'], .05); box('quadro2', (1.6, .06, 2.1), (-6.7, Y - .08, 12.6), m['paper'], .02)

def table_edge():
    """Front and side aprons so the top reads as a thick slab from the seat."""
    w = MATS['chair']; X, Y_ = table.TX, table.TY
    for s in (1, -1): box('apy', (2 * X, .34, .85), (0, s * (Y_ + .10), -.44), w, .10); box('apx', (.34, 2 * Y_, .85), (s * (X + .10), 0, -.44), w, .10)

def materials():
    m = {}; m['dark'] = plain('hdark', (.010, .008, .007), .6); m['shb'] = metal('shb', (.70, .44, .16), .24, wear=(.95, .78, .45), grime=.55); m['wick'] = plain('wick', (.012, .010, .009), .9)
    m['live'] = plain('live', (.42, .016, .012), .32, 0., .05, 30, .5, coat=.3); m['blank'] = plain('blank', (.52, .47, .36), .38, 0., .05, 30, .3, coat=.2); m['band'] = plain('band', (.020, .040, .055), .4)
    m['wax'] = sss_wax(); m['flame'] = flame_mat(); m['glass'] = glass('hglass', (.97, .99, .98), .015, 1.50); m['pinga'] = glass('pinga', (.98, .90, .66), .0, 1.36)
    for k, c in dict(ga=(.36, .16, .035), gb=(.08, .22, .10), gc=(.70, .72, .66), gd=(.55, .34, .12)).items():
        s = NT(k); s.done(c, .09, 0., None, coat=.3); s.t.nodes['BEAUTY'].inputs['Transmission Weight'].default_value = .55; m[k] = s.m
    for i, c in enumerate(((.42, .33, .19), (.30, .06, .035), (.10, .15, .17))): m['label%d' % i] = plain('label%d' % i, c, .7, scale=9, var=.6)
    m['cork'] = plain('cork', (.20, .12, .06), .8); m['chair'] = wood('chairw', (.010, .0040, .0022), (.040, .0150, .0070), (.095, .0400, .0180), axis='X', rough=.34, coat=.3, wear=.6)
    m['enamel'] = plain('enamel', (.010, .034, .024), .22, 0., .03, 8, .4, coat=.5); m['enamelin'] = plain('enamelin', (.62, .58, .48), .45, var=.4)
    s = NT('bulb'); e = s.n('Emission', i_0=(1., .62, .28)); e.inputs[1].default_value = 42.; o = s.n('OutputMaterial'); s.t.links.new(e.outputs[0], o.inputs[0]); m['bulb'] = s.m
    m['iron'] = metal('iron', (.05, .05, .055), .5); m['door'] = wood('doorw', (.012, .010, .008), (.035, .045, .038), (.080, .100, .080), axis='X', rough=.5, coat=.05, wear=.5); m['void'] = plain('void', (.05, .06, .07), .9)
    s = NT('tile'); c = s.coord((1, 1, 1)); b = s.n('TexBrick', i_Vector=s.coord((1, 1, 1), rot=(math.pi / 2, 0, 0)), offset=0., i_Scale=1., i_Mortar_Size=.018, i_Brick_Width=1.25, i_Row_Height=1.25, i_Mortar_Smooth=.2, i_Bias=0.); b.inputs['Color1'].default_value = (.36, .37, .31, 1); b.inputs['Color2'].default_value = (.27, .30, .26, 1); b.inputs['Mortar'].default_value = (.035, .030, .024, 1)
    g = s.noise(c, .55, 6, .65); col = s.mix(s.math('MULTIPLY', s.ramp(g, [(.35, 0.), (.70, 1.)]), .75), b.outputs[0], (.055, .045, .030)); m['tile'] = s.done(col, .22, 0., s.bump(b.outputs[1], -.5, .03), coat=.2)
    s = NT('plaster'); c = s.coord(); g = s.noise(c, .32, 8, .68); f = s.noise(c, 2.6, 7, .7); col = s.mix(s.ramp(g, [(.36, 0.), (.66, 1.)]), (.23, .165, .085), (.085, .058, .032)); col = s.mix(s.ramp(f, [(.60, 0.), (.68, .7)]), col, (.050, .070, .060)); m['plaster'] = s.done(col, .85, 0., s.bump(f, .5, .08)); m['frieze'] = plain('frieze', (.045, .085, .075), .3)
    m['paper'] = plain('paper', (.30, .22, .12), .8, var=.8)
    for i, c in enumerate(((.10, .17, .16), (.16, .15, .10), (.06, .12, .13))):
        s = NT('strip%d' % i); s.done(c, .28, 0., None, coat=.3); s.t.nodes['BEAUTY'].inputs['Transmission Weight'].default_value = .35; m['strip%d' % i] = s.m
    return m

LAMP = (0., 1.4, 8.15); COLL = {}
def build():
    global MATS
    MATS = materials(); near_f, far_f, near_p, far_p = [], [], [], []
    table.build(props=False); table_edge()
    # the shotgun lies on its right flank, rib side propped on a live shell, muzzle to the viewer's right
    G = Matrix.Translation((-.15, -.10, .70)) @ Matrix.Rotation(math.radians(-13), 4, 'Z') @ Matrix.Rotation(math.radians(27), 4, 'X'); group(track(gun.build), G)
    for loc, yaw, live, roll in (((1.75, .62, .165), 1.9, True, .4), ((-1.30, .55, .165), 1.35, True, 1.), ((-2.05, -2.55, .165), .55, True, .3), ((-1.05, -3.05, .165), -.35, False, .9), ((.75, -2.85, .165), .15, True, 1.6), ((2.35, -2.15, .165), -.75, False, 2.2), ((3.05, -1.55, .165), 1.05, True, .2),
                                 ((3.55, 3.95, .165), .5, False, 0), ((-2.45, 2.55, .165), 2.6, False, 1.2)): shell(loc, yaw, live, roll)
    shell((2.35, 3.05, .01), 0, True, up=True); shell((2.74, 3.30, .01), .5, False, up=True); shell((2.78, 2.88, .01), .9, True, up=True)
    for i, (x, h, r) in enumerate(NEAR): near_p.append(flame(candle(x, -9 + .05 * math.sin(i * 2.3), h, r, 31 + i, True), 51 + i, near_f))
    for i, (x, h, r) in enumerate(FAR): far_p.append(flame(candle(x, 9 + .05 * math.sin(i * 1.7), h, r, 71 + i, False), 91 + i, far_f))
    copo((-3.72, 3.62, .012)); bottle((-4.95, 9.6, .01), 1, MATS['gc'], .95, 1.); bottle((5.25, 8.7, .01), 0, MATS['ga'], .92, 2.)
    chair(17.2); lamp(LAMP); room()
    for n in ('wax', 'rest', 'nowax'): COLL[n] = bpy.data.collections.new(n)                                  # light groups: candles, everything else, everything but any wax
    for o in bpy.data.objects:
        if o.type not in ('MESH', 'CURVE', 'FONT'): continue
        names = {m.name for m in o.data.materials if m}; COLL['wax' if 'hwax' in names else 'rest'].objects.link(o)
        if not names & {'hwax', 'wax'}: COLL['nowax'].objects.link(o)
    return near_f, far_f, near_p, far_p

# ================================================================ light layers
def light_layer(k, near_p, far_p):
    no_lights(); world((0, 0, 0), 0); morning.away()
    if k == 'sun': day()
    if k == 'lamp':
        x, y, z = LAMP
        for e, col, grp in ((1150, (1., .66, .36), 'rest'), (430, (1., .56, .27), 'wax')):                          # less lamp on the candles: they should look lit from inside
            o = area((x, y, z - .05), 3.2, e, col, target=(x, y, 0)); o.data.shape = 'DISK'; o.data.spread = math.radians(140); o.light_linking.receiver_collection = COLL[grp]
        point((x, y, z + .45), 60, .25, (1., .68, .38))
        cool = [area((0, 39.5, 1.5), 8, 900, (.32, .60, .80), size_y=5, target=(0, 0, 1)), area((9, 25, 12), 4, 120, (.42, .62, .80), target=(0, 15, 1)), area((-11, -4, 12), 6, 34, (.45, .60, .78), target=(0, 0, 0))]
        for o in cool: o.light_linking.receiver_collection = COLL['nowax']                                      # blue on yellow wax turns green
        for s in (1, -1): area((s * 13.5, 27, 11), 2.2, 150, (.95, .62, .34), target=(s * 7.5, 33, 5), size_y=1.)
    if k in ('near', 'far'):
        for x, y, z in (near_p if k == 'near' else far_p):
            o = point((x, y, z), 95, .10, (1., .52, .20)); o.light_linking.receiver_collection = COLL['rest']
            o = point((x, y, z - .10), 7.0 if k == 'near' else 9.5, .06, (1., .43, .165)); o.light_linking.receiver_collection = COLL['wax']
        y = -13.6 if k == 'near' else 4.6; o = area((0, y, 1.0), 10, 46 if k == 'near' else 40, (1., .42, .16), size_y=1.2, target=(0, -9 if k == 'near' else 9, .9)); o.light_linking.receiver_collection = COLL['wax']      # bounce from the boards
    if k == 'red':
        area((0, 39.5, 1.5), 8, 1700, (1., .035, .020), size_y=5, target=(0, 0, 1)); area((-13, 10, 9), 3.0, 1300, (1., .030, .018), size_y=5, target=(0, 1, 0)); area((12.5, 20, 9), 3, 420, (1., .035, .020), target=(0, 6, 0)); area((0, -20, 13), 5, 90, (1., .04, .02), target=(0, -4, 0))

# The morning after (docs/FOLHINHA.md, 2). The window is out of the picture, far back on the left, and turned so that the sheets of light stand on
# edge along the diagonal that goes from the left of the shelves, over the gun, to the right hand of who looks: anywhere else they would only be fog.
WINDOW = dict(way=106.5, off=11., u0=-24, u1=34, z0=-3., z1=24., pitch=1.68, deep=.76, thick=.05, tapes=(-19, -11, -3, 5, 13, 21, 29), tape=.34, slipped={9: (4., -1, 1.1)}, seed=5)
SUN = (-47., 25.)
def clear(names):
    """Glass lets the sun through with a little of its own colour, instead of throwing the shadow of a stone."""
    for n, c in names.items():
        t = MATS[n].node_tree; p = t.nodes['BEAUTY']; p.name = 'GLASS'; mx = t.nodes.new('ShaderNodeMixShader'); mx.name = 'BEAUTY'; tr = t.nodes.new('ShaderNodeBsdfTransparent'); tr.inputs[0].default_value = (*c, 1)
        t.links.new(t.nodes.new('ShaderNodeLightPath').outputs['Is Shadow Ray'], mx.inputs[0]); t.links.new(p.outputs[0], mx.inputs[1]); t.links.new(tr.outputs[0], mx.inputs[2])
def day():
    old = bpy.data.collections.new('room'); [old.objects.link(o) for o in bpy.data.objects if o.type in ('MESH', 'CURVE', 'FONT')]
    morning.hang(morning.Window(**WINDOW))
    for e, c, grp in ((46., (1., .70, .40), 'rest'), (15., (1., .80, .56), 'wax')):                              # wax lets so much of it in that a candle in full sun would look lit
        o = morning.sun(SUN, e); o.data.color = c; o.light_linking.receiver_collection = COLL[grp]
    p = MATS['wax'].node_tree.nodes['BEAUTY'].inputs; p['Subsurface Weight'].default_value *= .45; p['Subsurface Radius'].default_value = (1., .74, .52); p['Subsurface Scale'].default_value = .11; mx = MATS['wax'].node_tree; c = p['Base Color'].links[0].from_socket; q = mx.nodes.new('ShaderNodeMix'); q.data_type = 'RGBA'; q.inputs[0].default_value = .75; mx.links.new(c, q.inputs[6]); q.inputs[7].default_value = (.85, .765, .68, 1); mx.links.new(q.outputs[2], p['Base Color'])          # out: cold ivory. Red that travels far inside the wax is what makes a candle look lit
    clear(dict(glass=(.96, .97, .95), pinga=(.98, .90, .62), ga=(.62, .30, .07), gb=(.20, .50, .25), gc=(.86, .88, .80), gd=(.80, .52, .20)))
    sky = [area((-17, 6, 9), 22, 1500, (.46, .66, 1.), size_y=10, target=(0, 4, 0)), area((0, 39.5, 5.), 9, 3600, (1., .87, .68), size_y=9, target=(0, 20, 1)), area((15, -3, 7), 9, 300, (1., .66, .38), size_y=6, target=(0, 2, 0)), area((0, 14, 20), 16, 420, (.60, .74, 1.), target=(0, 14, 0)),
           area((-13, 21, 13), 7, 1500, (1., .80, .55), target=(1, 34, 4)), area((-9, 2, 6), 6, 90, (1., .86, .66), target=(0, 0, 1))]          # the sky, the open door, what the boards throw back, the ceiling, and the wall with the bottles
    for o in sky: o.light_linking.blocker_collection = old                                   # the blind stands in the way of the sun only
    for o in (sky[0], sky[3]): o.light_linking.receiver_collection = COLL['nowax']           # blue on yellow wax turns green

def camera(scale):
    sc = bpy.context.scene; c = bpy.data.cameras.new('hc'); o = bpy.data.objects.new('hc', c); sc.collection.objects.link(o); sc.camera = o
    c.sensor_fit = 'VERTICAL'; c.sensor_height = 36; c.lens = CAM['lens']; c.shift_y = CAM['shift']; c.clip_end = 200; o.location = CAM['loc']; o.rotation_euler = (math.radians(90 + CAM['pitch']), 0, 0); bpy.context.view_layer.update()
    c.dof.use_dof = True; c.dof.focus_distance = -(o.matrix_world.inverted() @ Vector(CAM['focus'])).z; c.dof.aperture_fstop = CAM['fstop']; c.dof.aperture_blades = 0
    sc.render.resolution_x, sc.render.resolution_y = round(CW * scale), round(CH * scale); return o

def depth_material():
    s = NT('zz_depth'); z = s.n('CameraData').outputs['View Z Depth']; e = s.n('Emission'); s.link(z, e.inputs[0]); o = s.n('OutputMaterial'); s.t.links.new(e.outputs[0], o.inputs[0]); return s.m

if __name__ == '__main__':
    scale = float(arg('px', 360 if DRAFT else CW)) / CW; only = (arg('only') or 'lamp,near,far,red,sun,depth').split(',')
    sc = reset(); sc.cycles.max_bounces = 10; sc.cycles.transparent_max_bounces = 16; sc.cycles.caustics_reflective = sc.cycles.caustics_refractive = False; sc.cycles.sample_clamp_indirect = 6.; sc.render.use_persistent_data = True; sc.cycles.use_adaptive_sampling = True; sc.cycles.adaptive_threshold = .018
    nf, ff, np_, fp = build(); cam = camera(scale); cr = arg('crop')
    if cr: crop(*(float(v) for v in cr.split(',')))
    json.dump(dict(cam=[list(r) for r in cam.matrix_world], lens=CAM['lens'], shift=CAM['shift'], near=np_, far=fp, lamp=LAMP, door=(0, 33.5, 6), window=WINDOW, sun=SUN), open(os.path.join(OUT, 'hero.json'), 'w'))
    for k in ('lamp', 'near', 'far', 'red', 'sun'):
        if k not in only: continue
        light_layer(k, np_, fp)
        for obs, n in ((nf, 'near'), (ff, 'far')):
            for o in obs: o.hide_render = n != k
        MATS['bulb'].node_tree.nodes['Emission'].inputs[1].default_value = 42. if k == 'lamp' else 0.
        n = 'hero_' + k + arg('tag', ''); render(n, spp=int(arg('spp', 420)), alpha=False); stamp(VERSION, n)
    if 'depth' in only:
        for o in nf + ff: o.hide_render = False                                              # flames count as solid, so parallax carries them with their candles
        no_lights(); world((0, 0, 0), 0); cam.data.dof.use_dof = False; bpy.context.view_layer.material_override = depth_material(); sc.cycles.samples = 16; render('hero_depth', spp=64 if DRAFT else 16, alpha=False, denoise=False); stamp(VERSION, 'hero_depth')

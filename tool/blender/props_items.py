"""The nine table items. Frame 2.3 x 2.3 units, 512 px, camera tilted 28 degrees towards the owner, light from the top."""
import sys, os; sys.path.insert(0, os.path.dirname(__file__))
from props_lib import *
rad = math.radians

def pellet(loc, r=.075, seed=0):
    o = ball('pellet', r, m_flat('lead', (.155, .150, .150), .46, 1., bump=.5, scale=14, var=.55), loc, seg=48); rough_up(o, r * .10, 9, 3, seed); return o

# ---------------------------------------------------------------- lupa
def m_lens(R, tint=(.975, .992, .985), ior=1.62):
    """Refracts cleanly in the middle; reflections are art-directed towards the rim so they never veil what is being examined."""
    s = PM('glass_lens'); x, y, z = s.n('SeparateXYZ', i_0=s.n('TexCoord').outputs['Object']).outputs; r = s.mul(s.math('SQRT', s.add(s.mul(x, x), s.mul(y, y))), 1 / R)
    rim = s.ramp(r, [(.50, 0.), (.96, 1.)]); f = s.n('LayerWeight'); f.inputs[0].default_value = .35; front = s.math('SUBTRACT', 1., s.n('NewGeometry').outputs['Backfacing'])
    k = s.mul(f.outputs['Fresnel'], s.add(.10, s.mul(rim, 2.4)), front); g = s.n('BsdfGlossy', i_0=s.n('CombineColor', i_0=k, i_1=k, i_2=k).outputs[0], i_Roughness=.012)
    b = s.n('AddShader', i_0=s.n('BsdfRefraction', i_0=tint, i_Roughness=0., i_IOR=ior), i_1=g); fine = s.noise(s.co(), 30, 5, .7)
    d = s.add(s.mul(s.scratches(10, .010, .30, .7), .10, front), s.mul(rim, s.ramp(fine, [(.45, 0.), (.75, .16)]))); m = s.n('MixShader', i_0=s.sat(d), i_1=b, i_2=s.n('BsdfDiffuse', i_0=(.55, .52, .45)))
    o = s.n('MixShader', i_0=s.n('LightPath').outputs['Is Shadow Ray'], i_1=m, i_2=s.n('BsdfTransparent', i_0=(.97, .98, .97))); o.name = 'BEAUTY'; helper(s, tint, .05, 0.); return s.m

def magnifier():
    brass = m_brass('brass', tarnish=.55, rough=.20, radius=.014); wd = m_wood('rosewood', (.020, .006, .004), (.105, .026, .012), (.270, .085, .032), scale=2.2, rough=.24, coat=.7, wear=.4, radius=.02)
    gl = m_lens(.503)
    with Group(loc=(-.42, .30, .12), rot=(rad(3), rad(-3), rad(-36)), scale=.97):
        r0, r1 = .505, .600
        # rim: rolled inner lip, waist, knurled outer band
        lathe('rim', [(r0, .055), (r0 + .012, .035), (r0 + .035, .030), (r1 - .030, .040), (r1 - .008, .058), (r1 - .004, .075), (r1 - .020, .084), (r1 - .020, .176), (r1 - .004, .185), (r1 - .008, .202), (r1 - .030, .220), (r0 + .040, .232), (r0 + .016, .228), (r0, .205), (r0, .055)], brass, seg=200)
        n = 110
        for i in range(n): a = 2 * math.pi * i / n; box('kn', (.022, .0165, .086), ((r1 - .016) * math.cos(a), (r1 - .016) * math.sin(a), .130), brass, .005, (0, 0, a), 2)
        sg = .098; R = (.503 ** 2 + sg ** 2) / (2 * sg); th = math.asin(.503 / R); arc = [(R * math.sin(t), R * (1 - math.cos(t))) for t in np.linspace(0, th, 28)]
        lathe('lens', [(r, .118 - sg + z) for r, z in arc] + [(r, .142 + sg - z) for r, z in arc[::-1]], gl, seg=160)
        turned('neck', [(.560, .050), (.590, .066), (.615, .090), (.640, .094), (.660, .070), (.690, .052), (.750, .048), (.800, .056), (.822, .088), (.848, .094), (.870, .078), (.888, .082), (.960, .106), (.985, .112), (1.0, .104), (1.005, .080)], brass, loc=(0, 0, .13), rot=XR, seg=72)
        for i in range(3): lathe('gr', [(.108 + .001 * i, .930 + i * .018), (.113 + .001 * i, .936 + i * .018), (.108 + .001 * i, .942 + i * .018)], brass, (0, 0, .13), XR, seg=72)
        turned('grip', [(.985, .088), (1.02, .098), (1.09, .112), (1.22, .134), (1.40, .146), (1.56, .134), (1.68, .108), (1.76, .090), (1.80, .086)], wd, loc=(0, 0, .13), rot=XR, seg=96)
        turned('cap', [(1.785, .080), (1.792, .098), (1.81, .106), (1.835, .104), (1.85, .088), (1.875, .080), (1.91, .072), (1.94, .050), (1.955, .020), (1.957, 0)], brass, loc=(0, 0, .13), rot=XR, seg=72)
        for x, a in ((.955, .7),): pass
    # what is being examined: a torn plate of a cartridge, pressed flat under the glass
    s = PM('scrap'); im = image(s, os.path.join(TEX, 'scrap.png'), s.n('UVMap').outputs[0]); fine = s.noise(s.co(), 60, 4, .7)
    m = s.fin(im.outputs[0], .78, 0., s.bump(fine, .10, .02), alpha=im.outputs[1], sheen=.05)
    o = grid('scrap', 1.28, 1.60, 60, 70, m, lambda x, y: (x, y, .012 + .040 * max(0, (x * x + y * y) - .22) ** 1.2 + .010 * math.sin(x * 5 + y * 3))); o.location = (-.372, .228, 0); o.rotation_euler = (0, 0, rad(9))
    pellet((.50, .52, .066), .066, 2); pellet((.70, .36, .058), .058, 5); pellet((.72, .60, .050), .050, 9)

# ---------------------------------------------------------------- cachaca
def drink():
    gl = m_glass('glass_cup', (.965, .99, .975), ior=1.48, dirt=.20, scratch=.35, shine=1.9)
    n, rb, rt, h, tb, w = 14, .375, .515, 1.05, .15, .034
    def outer(a, z):
        r = rb + (rt - rb) * (z / h) ** .92; q = smooth(z, .05, .13) * (1 - smooth(z, .66, .76)); f = abs(math.cos(a * n / 2)); return r * (1 - .060 * q * (1 - f ** .55)) - .014 * (1 - smooth(z, 0, .035)) + .010 * math.exp(-((z - h) / .03) ** 2)
    nt = 280; rows = [[(0.0008, .018)] * nt, [(rb * .55, .014)] * nt] + [[(outer(2 * math.pi * k / nt, z), z) for k in range(nt)] for z in np.r_[.0, .004, .012, np.linspace(.024, h - .012, 60), h - .004, h]]
    inn = lambda z: rb + (rt - rb) * (z / h) ** .92 - w - .030 * (1 - smooth(z, tb, tb + .12))
    rows += [[(inn(z) + d, z)] * nt for z, d in ((h + .004, .014), (h - .004, .003))] + [[(inn(z), z)] * nt for z in np.linspace(h - .02, tb + .02, 40)] + [[(inn(tb) * q, tb + .012 * (q ** 4))] * nt for q in np.linspace(.97, .002, 14)]
    revolve('cup', rows, gl); lv = .76
    # Aged cachaca. Walls and floor of the liquid glow the way backlit spirit does (light enters from behind and focuses on the
    # owner's side); the open surface stays clear, so one looks down into it.
    s = PM('glass_liquid'); o = s.n('SeparateXYZ', i_0=s.n('TexCoord').outputs['Object']); x, y, z = o.outputs
    zz = s.mul(z, 1 / lv); front = s.ramp(s.add(s.mul(y, -.95), .5), [(.02, 0.), (.95, 1.)]); ang = s.math('ARCTAN2', y, x)
    fl = s.math('POWER', s.math('ABSOLUTE', s.n('Math', operation='COSINE', i_0=s.mul(ang, n / 2)).outputs[0]), 5.)
    lum = s.add(s.mul(front, s.ramp(zz, [(.10, 1.), (.55, .55), (1., .22)])), s.mul(fl, s.ramp(zz, [(.18, .75), (.60, 0.)]), front), .06, s.mul(s.noise(s.co(), 6, 4, .6, 1.5), .10))
    col = s.ramp(lum, [(.04, (.060, .008, .001)), (.34, (.330, .070, .004)), (.66, (.860, .290, .020)), (.98, (1., .640, .160))])
    em = s.n('Emission', i_0=col); em.inputs[1].default_value = .74; g = s.n('BsdfGlass', i_0=(.98, .72, .30), i_Roughness=.0, i_IOR=1.22)
    nz = s.n('SeparateXYZ', i_0=s.n('NewGeometry').outputs['True Normal']).outputs[2]; top = s.ramp(s.math('ABSOLUTE', nz), [(.60, 0.), (.80, 1.)]); top = s.mul(top, s.math('GREATER_THAN', z, lv - .05))
    clear = gloss(s, s.n('BsdfTransparent', i_0=(.93, .66, .30)), .55, .02); ad = s.n('MixShader', i_0=top, i_1=s.n('MixShader', i_0=.80, i_1=g, i_2=em), i_2=clear)
    t = s.n('BsdfTransparent', i_0=(1., .72, .32)); b = s.n('MixShader', i_0=s.n('LightPath').outputs['Is Shadow Ray'], i_1=ad, i_2=t); b.name = 'BEAUTY'; helper(s, (.8, .4, .08), .05, 0.)
    lrow = [[(.001, tb + .006)] * nt, [(inn(tb) * .6, tb + .006)] * nt] + [[(inn(zz) + .003, zz)] * nt for zz in np.linspace(tb + .012, lv, 40)] + [[(inn(lv) + .003 - .035 * q, lv + .018 * (1 - q) ** 2)] * nt for q in np.linspace(0, 1, 8)] + [[(inn(lv) * q, lv - .001)] * nt for q in np.linspace(.9, .002, 12)]
    cx, cy = -.26, .02; revolve('liquid', lrow, s.m)
    for o in ('cup', 'liquid'): bpy.data.objects[o].location = (cx, cy, 0); bpy.data.objects[o].rotation_euler = (0, 0, .13)
    bub = m_glass('glass_bub', (1, .93, .78), ior=1.2, dirt=0, scratch=0, shine=4.); rnd = random.Random(4)
    for i in range(15): a, q = rnd.uniform(2.6, 5.2), rnd.uniform(.33, .415) if i < 10 else rnd.uniform(.0, .25); ball('bub', rnd.uniform(.009, .019), bub, (cx + q * math.cos(a), cy + q * math.sin(a), lv + .002), seg=16)
    lime_half((.68, -.26, 0), .335, 0); lime_slice((.66, .50, 0), .27)

def smooth(x, a, b): t = min(1, max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t)

def revolve(name, rows, mat):
    """rows[i][k] = (radius, height) at angle k: allows fluted or uneven bodies of revolution. Closed at both ends."""
    nt = len(rows[0]); vs = [(r * math.cos(2 * math.pi * k / nt), r * math.sin(2 * math.pi * k / nt), z) for row in rows for k, (r, z) in enumerate(row)]
    fs = [(i * nt + k, i * nt + (k + 1) % nt, (i + 1) * nt + (k + 1) % nt, (i + 1) * nt + k) for i in range(len(rows) - 1) for k in range(nt)]; L = (len(rows) - 1) * nt
    fs += [tuple(range(nt))[::-1], tuple(L + k for k in range(nt))]; o = mesh(name, vs, fs, mat); bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(o.data); bm.free(); return o

def m_lime(cut_=True):
    s = PM('limecut' if cut_ else 'limepeel'); c = s.co(); n = s.noise(c, 26, 5, .7)
    if cut_:
        im = image(s, os.path.join(TEX, 'lime.png'), s.n('UVMap').outputs[0]); return s.fin(im.outputs[0], .22, 0., s.bump(s.add(im.outputs[0], s.mul(n, .3)), .35, .02), coat=.9, coat_rough=.10, sss=.5, sss_r=(.6, 1., .2), sss_scale=.05)
    v = s.n('TexVoronoi', feature='F1', i_Vector=c, i_Scale=34.).outputs[0]; big = s.noise(c, 3, 4, .6); col = s.ramp(big, [(.34, (.050, .150, .018)), (.55, (.110, .270, .030)), (.75, (.270, .400, .060))])
    return s.fin(s.mix(s.ramp(v, [(.0, .5), (.35, 0.)]), col, (.03, .09, .01)), .32, 0., s.bump(s.math('SUBTRACT', 1., v), .30, .02), coat=.4, coat_rough=.2)

def lime_face(r, z0, mat):
    """Cut face as a polar sheet, planar UV, membranes and pulp from the height map."""
    H = np.load(os.path.join(TEX, 'lime_h.npy')); nr, nt = 70, 160; vs, uv = [(0, 0, z0 + .018)], [(.5, .5)]
    for i in range(1, nr):
        q = i / (nr - 1)
        for k in range(nt):
            t = 2 * math.pi * k / nt; u, v = q * math.cos(t), q * math.sin(t); hh = float(H[min(699, int((1 - (v * .99 + 1) / 2) * 699)), min(699, int((u * .99 + 1) / 2 * 699))]); vs.append((u * r, v * r, z0 + (.030 * hh + .006) * (1 - smooth(q, .93, 1.)))); uv.append(((u * .99 + 1) / 2, (v * .99 + 1) / 2))
    fs = [(0, 1 + k, 1 + (k + 1) % nt) for k in range(nt)] + [(1 + (i - 1) * nt + k, 1 + i * nt + k, 1 + i * nt + (k + 1) % nt, 1 + (i - 1) * nt + (k + 1) % nt) for i in range(1, nr - 1) for k in range(nt)]
    o = mesh('limef', vs, fs, mat); add_uv(o, uv); return o

def lime_half(loc, r, seed):
    with Group(loc=(loc[0], loc[1], r * .78), rot=(rad(30), rad(7), rad(-24))):
        lathe('limeb', [(r * math.cos(t) * (1 + .02 * math.sin(t * 3)), r * .92 * math.sin(t)) for t in np.linspace(-math.pi / 2, 0, 24)] + [(r * .995, .006)], m_lime(False), seg=96)
        lime_face(r * .995, .004, m_lime(True))

def lime_slice(loc, r):
    with Group(loc=(loc[0], loc[1], .034), rot=(rad(2), rad(-3), rad(40))):
        lathe('limer', [(r * .99, -.030), (r * 1.005, -.018), (r * 1.005, .012), (r * .99, .022)], m_lime(False), seg=96); lime_face(r * .992, .018, m_lime(True))

# ---------------------------------------------------------------- alicate
def pliers():
    iron = m_iron('iron', rust=.62, point=True, pit=.5); grip = m_paint('dip', (.135, .011, .008), .80, .46, .03, .15, (.17, .155, .145), .9, .5)
    def half(sg):
        # one forged lever: jaw, boss, bowed handle (lies in the XY plane, pivot at origin, jaws towards +X)
        jaw = slab('jaw', [(-.10, sg * -.02), (.10, sg * .035), (.60, sg * .030), (.665, sg * .045), (.690, sg * .110), (.640, sg * .185), (.44, sg * .235), (.22, sg * .262), (.05, sg * .255), (-.12, sg * .16)], .20, iron, .035, (0, 0, .13), smooth_pts=False)
        boss = cyl('boss', .235, .03, .23, iron, ch=.03)
        h = sweep('lever', [(.02, sg * .02, .13), (-.16, sg * -.13, .13), (-.34, sg * -.240, .13), (-.62, sg * -.315, .13), (-.90, sg * -.300, .13), (-1.14, sg * -.230, .13), (-1.21, sg * -.218, .13)], [(.12, .085), (.115, .085), (.090, .080), (.078, .080), (.080, .084), (.074, .078), (.050, .055)], iron, n=70, power=2.7)
        o = join('half%d' % sg, [jaw, boss, h]); fuse(o, .011, 5, .5); rough_up(o, .011, 5.5, 4, 3 + sg); return o
    with Group(loc=(-.02, .07, 0), rot=(0, 0, rad(148)), scale=.885):
        a = half(1); b = half(-1); a.rotation_euler.z = rad(7.5); b.rotation_euler.z = rad(-7.5); b.location.z = .004
        # serrated jaw faces and cutter notch
        for sg, o in ((1, a), (-1, b)):
            for i in range(9): t = box('tooth', (.022, .030, .17), (.30 + i * .036, sg * .034, .13), iron, .004, (0, 0, rad(0)), 2); t.parent = o
            g = sweep('sleeve', [(-.48, sg * -.288, .13), (-.64, sg * -.317, .13), (-.90, sg * -.300, .13), (-1.14, sg * -.230, .13), (-1.24, sg * -.214, .13)], [(.088, .090), (.096, .098), (.098, .102), (.092, .096), (.060, .066)], grip, n=60, power=2.5); rough_up(bake(g), .006, 7, 3, 7 + sg); g.parent = o
        steel = m_steel('pin', rust=.45, tarnish=.8)
        lathe('rivet', [(0, .315), (.05, .312), (.100, .296), (.128, .268), (.132, .235), (.120, .225)], steel, seg=48); box('slot', (.19, .026, .03), (0, 0, .312), m_flat('blk', (.01, .009, .008), .8), .004, (0, 0, rad(31)))
        lathe('washer', [(.11, .232), (.165, .232), (.172, .240), (.165, .250), (.11, .250)], iron, seg=48)
        # the hull, caught by its rim and crushed
        br = m_brass('brass', tarnish=.40, rough=.18, dents=.5, radius=.012, wear=1.); blk = m_flat('blk', (.008, .007, .006), .95, spec=.1)
        with Group(loc=(.50, .0, .165), rot=(0, rad(-4), rad(-11))):    # an all-brass hull, pinched above the rim, mouth split by the shot
            q = lathe('brasshead', [(0, -.012), (.055, -.012), (.058, -.028), (.172, -.028), (.181, -.018), (.181, .006), (.170, .020), (.154, .026), (.154, .052), (.163, .064)] + [(.163, z) for z in np.linspace(.09, .17, 6)] + [(.157, .180), (.157, .192), (.163, .202)] + [(.163, z) for z in np.linspace(.23, .56, 18)] + [(.158, .572), (.158, .586), (.164, .598)] + [(.164, z) for z in np.linspace(.62, .78, 12)] + [(.150, .78), (.150, .60), (.150, .30)], br, rot=XR, seg=160); bake(q)
            for v in q.data.vertices:
                k = math.exp(-((v.co.z - .125) / .075) ** 2); a = math.atan2(v.co.y, v.co.x); m = smooth(v.co.z, .60, .78); f = 1 - .24 * k * abs(math.sin(a)) ** 1.4 + .10 * k * abs(math.cos(a)) ** 1.4 + m * (.14 + .16 * max(0, math.sin(a * 5 + .8)) - .05 * math.sin(a * 2))
                v.co = Vector((v.co.x * f, v.co.y * f, v.co.z - m * .115 * max(0., math.cos(a * 5 + .8 + 1.57)) ** 5))
            cyl('bore', .148, .30, .34, blk, rot=XR, ch=.004); lathe('soot', [(.1485, .34), (.1485, .70), (.158, .765)], blk, rot=XR, seg=80)

# ---------------------------------------------------------------- serra
def saw():
    red = m_paint('red', (.255, .012, .009), .66, .34, .034, .45, bump=.5); steel = m_steel('steel', rust=.35, brush=(.06, 1, 1)); blade = m_steel('blade', (.36, .355, .35), rust=.30, rough=.26, brush=(.05, 1, 1), tarnish=.5); brass = m_brass('brass', tarnish=.6)
    raw = m_flat('raw', (.80, .775, .73), .42, .55, bump=.35, scale=60, var=.15)
    with Group(loc=(.0, .06, .13), rot=(0, 0, rad(17))):
        # blade with real teeth
        n = 74; x0, x1 = -.86, .56; top, bot = -.170, -.262; pts = [(x0, top), (x1, top), (x1, bot + .02)]
        for i in range(n): x = x1 - .03 - (x1 - x0 - .06) * i / n; pts += [(x, bot + .020), (x - (x1 - x0 - .06) / n * .82, bot - .014)]
        pts += [(x0, bot + .02)]; slab('blade', pts, .020, blade, .003, smooth_pts=False, res=1)
        # painted frame: a square bar bent into a bow
        fr = sweep('bow', [(-.86, -.215, 0), (-.90, -.10, 0), (-.905, .10, 0), (-.87, .225, 0), (-.76, .275, 0), (-.40, .285, 0), (.10, .285, 0), (.40, .280, 0), (.56, .255, 0), (.625, .16, 0)], [(.040, .052)] * 10, red, n=110, power=5, seg=28); bake(fr); rough_up(fr, .003, 9, 3)
        slab('lug', [(-.97, -.16), (-.82, -.13), (-.80, -.27), (-.95, -.28)], .11, red, .02, smooth_pts=False); slab('lug2', [(.50, -.13), (.72, -.10), (.72, -.27), (.50, -.27)], .11, red, .02, smooth_pts=False)
        for x in (-.865, .545): lathe('pin', [(0, .085), (.026, .083), (.040, .070), (.043, .050), (.043, 0)], brass, (x, -.212, 0), seg=32)
        # wing nut at the nose
        cyl('screw', .024, -.24, 0, steel, (-.93, -.215, 0), XR);
        for sg in (1, -1): slab('wing', [(-1.11, -.215), (-1.06, -.215 + sg * .02), (-1.055, -.215 + sg * .10), (-1.10, -.215 + sg * .145), (-1.145, -.215 + sg * .10), (-1.14, -.215 + sg * .02)], .05, brass, .02)
        cyl('hub', .045, -1.145, -1.045, brass, (0, -.215, 0), XR)
        # handle: painted wood, worn to the grain where the palm sits
        wd = m_wood('beech', (.105, .044, .018), (.230, .105, .042), (.360, .190, .082), axis='Y', scale=1.7, rough=.42, coat=.15, wear=.25, bump=.3, grime=.9)
        out = [(.600, .235), (.735, .300), (.870, .250), (.965, .120), (1.010, -.060), (1.020, -.250), (.985, -.420), (.880, -.520), (.740, -.520), (.640, -.430), (.600, -.310), (.560, -.200), (.575, .0)]
        hole = [(.735, .110), (.800, .095), (.852, .010), (.868, -.130), (.850, -.280), (.795, -.360), (.730, -.345), (.700, -.260), (.690, -.10), (.695, .05)]
        hd = slab('handle', out, .20, wd, .055, holes=(hole,), res=8)
        for x, y in ((.665, .165), (.655, -.36)): lathe('stud', [(0, .125), (.030, .122), (.046, .110), (.050, .095)], brass, (x, y, 0), seg=32); box('sl', (.075, .011, .02), (x, y, .118), m_flat('blk', (.01, .009, .008), .8), .002, (0, 0, x * 40))
    # the piece of barrel it has just taken off, and the filings
    st = m_steel('gunblue', (.115, .12, .135), (.03, .03, .034), rough=.26, rust=.15, wear=.8)
    with Group(loc=(-.36, -.47, .135), rot=(0, 0, rad(-38))):
        cyl('stub', .135, -.17, .17, st, rot=XR, inner=.098, ch=.010);
        for x in (.168, -.168): lathe('cutf', [(.097, x - .003 * (1 if x > 0 else -1)), (.099, x + .004 * (1 if x > 0 else -1)), (.133, x + .004 * (1 if x > 0 else -1)), (.1365, x - .004 * (1 if x > 0 else -1))], raw, rot=XR, seg=64)
    filings((.02, -.40), 210, 6)

def filings(c, n, seed, spread=(.42, .16), ang=rad(17)):
    m = m_flat('chips', (.74, .71, .66), .38, .6, bump=.2, scale=30, var=.5); g = m_brass('gchips', tarnish=.1); rnd = random.Random(seed); vs, fs = [], []
    for i in range(n):
        u, v = rnd.gauss(0, .5) * spread[0], rnd.gauss(0, .5) * spread[1]; x, y = c[0] + u * math.cos(ang) - v * math.sin(ang), c[1] + u * math.sin(ang) + v * math.cos(ang); a = rnd.random() * 6.28; L = rnd.uniform(.014, .052); w = rnd.uniform(.004, .010); b = len(vs); cu = rnd.uniform(-2, 2)
        for k in range(5): t = k / 4; aa = a + cu * t; vs += [(x + L * (t - .5) * math.cos(aa) - w * math.sin(aa), y + L * (t - .5) * math.sin(aa) + w * math.cos(aa), .004 + .014 * math.sin(t * 3.1)), (x + L * (t - .5) * math.cos(aa) + w * math.sin(aa), y + L * (t - .5) * math.sin(aa) - w * math.cos(aa), .010 + .014 * math.sin(t * 3.1))]
        fs += [(b + 2 * k, b + 2 * k + 1, b + 2 * k + 3, b + 2 * k + 2) for k in range(4)]
    o = mesh('filings', vs, fs, m, smooth=False); so = o.modifiers.new('s', 'SOLIDIFY'); so.thickness = .003

# ---------------------------------------------------------------- algemas
def cuff(iron, steel, sg=1, open_=0., R=.365):
    """Forged wrist iron: two hinged half bands, barrel lock with key slot, eye for the chain. Lies in XY."""
    band = (.058, .098)
    a = ring('jawA', R, band[0], iron, power=4.5, arc=(-92, 92), rz=band[1], seg=72, sec=28); b = ring('jawB', R, band[0], iron, power=4.5, arc=(88, 272), rz=band[1], seg=72, sec=28)
    for o in (a, b): bake(o); rough_up(o, .006, 6, 4, sg + (o is b) * 3); o.scale = (1.04, .96, 1)
    for i in range(5): t = rad(270 - 4 - i * 7.5); q = box('ratchet', (.030, .040, .150), ((R + band[0]) * 1.04 * math.cos(t), (R + band[0]) * .96 * math.sin(t), 0), iron, .006, (0, 0, t)); q.parent = b; q.matrix_parent_inverse = Matrix.Diagonal((1 / 1.04, 1 / .96, 1, 1))
    piv = Vector((0, R * .96, 0)); b.location = Matrix.Rotation(open_, 4, 'Z') @ -piv + piv; b.rotation_euler.z = open_
    for z0, z1 in ((-.112, -.040), (-.034, .034), (.040, .112)): cyl('hinge', .082, z0, z1, iron, (0, R * .96, 0), ch=.010, seg=40)
    lathe('hpin', [(0, .150), (.030, .146), (.048, .130), (.052, .108)], steel, (0, R * .96, 0), seg=28)
    with Group(loc=(0, -R * .97, 0)):                            # lock barrel lies along the band
        o = cyl('lock', .122, -.190, .190, iron, rot=XR, ch=.024, seg=64); rough_up(dense(o, 1), .004, 8, 3, 2)
        for x in (-.135, .135): lathe('lring', [(.122, x - .022), (.136, x - .013), (.136, x + .013), (.122, x + .022)], steel, rot=XR, seg=64)
        cyl('plate', .060, .100, .132, steel, ch=.008, seg=36); blk = m_flat('blk', (.006, .005, .005), .9)
        cyl('kh', .021, .120, .1345, blk, (0, .013, 0), ch=.002, seg=20); box('kh2', (.018, .050, .012), (0, -.016, .1285), blk, .002)
    ring('eye', .066, .027, iron, (sg * (R * 1.04 + .085), 0, 0), (rad(90), 0, 0), seg=40, sec=14); return a, b

def chain(pts, iron, L=.110, W=.066, r=.0280):
    P = spline(pts, 200); d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; pitch = L * 2 - r * 2.2; n = max(1, int(round(d[-1] / pitch)))
    for i in range(n):
        s = (i + .5) / n * d[-1]; p = Vector([np.interp(s, d, P[:, k]) for k in range(3)]); q = Vector([np.interp(min(s + .02, d[-1]), d, P[:, k]) for k in range(3)]) - Vector([np.interp(max(s - .02, 0), d, P[:, k]) for k in range(3)])
        th = np.linspace(0, 2 * math.pi, 44, endpoint=False); f = L - W; o = sweep('link', [(W * math.cos(t) + math.copysign(f, math.cos(t)) * min(1, abs(math.cos(t)) * 5), W * math.sin(t), 0) for t in th], (r, r), iron, closed=True, seg=16)
        o.location = p; o.rotation_euler = (rad(78) if i % 2 else rad(12), 0, math.atan2(q.y, q.x)); o.rotation_mode = 'XYZ'

def cuffs():
    iron = m_iron('iron', rust=.44, pit=.34, radius=.026, base=(.150, .142, .140), wear=1.); steel = m_steel('steel', rust=.35, tarnish=.8)
    with Group(loc=(-.565, .20, .098), rot=(rad(3), 0, rad(24))): cuff(iron, steel, 1, 0.)
    with Group(loc=(.560, -.10, .098), rot=(rad(-2), 0, rad(198))): cuff(iron, steel, 1, rad(-26))
    chain([(-.565 + .50 * math.cos(rad(24)), .20 + .50 * math.sin(rad(24)), .11), (.03, .50, .05), (.13, .30, .05), (.02, .10, .05), (.560 - .50 * math.cos(rad(18)), -.10 - .50 * math.sin(rad(18)), .11)], iron)

# ---------------------------------------------------------------- moeda
def coin_item():
    import props_coin; o = props_coin.coin(); o.scale = (1.02,) * 3
    o.rotation_euler = (rad(184), rad(6), rad(-11)); o.location = (0, .02, .13)     # tilted so the key panel fades across the face

# ---------------------------------------------------------------- cartas
def m_card(front, back='card_back'):
    s = PM('card'); uv = s.n('UVMap').outputs[0]; f = image(s, os.path.join(TEX, front + '.png'), uv); b = image(s, os.path.join(TEX, back + '.png'), uv); g = s.n('NewGeometry').outputs['Backfacing']
    n = s.noise(s.co(), 80, 4, .7); col = s.mix(g, f.outputs[0], b.outputs[0]); k = s.n('RGBToBW', i_0=f.outputs[0]).outputs[0]
    return s.fin(col, s.sat(s.add(.46, s.mul(n, .22))), 0., s.bump(s.add(s.mul(n, .5), s.mul(k, .5)), .10, .012), coat=.14, coat_rough=.32)

def card(front, w=.86, curl=.05, loc=(0, 0, 0), rot=(0, 0, 0), seed=0, th=.010):
    h = w * 1.6; rc = .055; nx, ny = 60, 96
    def f(x, y):
        # pull the corners in to round them
        ax, ay = w / 2 - rc, h / 2 - rc; dx, dy = max(0, abs(x) - ax), max(0, abs(y) - ay)
        if dx > 0 and dy > 0:
            m = max(dx, dy); d = math.hypot(dx, dy); q = m / d; x, y = math.copysign(ax + dx * q, x), math.copysign(ay + dy * q, y)
        return (x, y, curl * ((x / (w / 2)) ** 2 * .35 + (y / (h / 2)) ** 2) + .012 * mnoise.noise(Vector((x * 2.2, y * 2.2, seed))))
    o = grid('card', w, h, nx, ny, m_card(front), f);
    for v, l in zip(o.data.vertices, range(len(o.data.vertices))): pass
    e = m_flat('edge', (.42, .33, .20), .8); o.data.materials.append(e); so = o.modifiers.new('s', 'SOLIDIFY'); so.thickness = th; so.offset = -1; so.material_offset_rim = 1; o.location = loc; o.rotation_euler = rot; return o

def cards():
    card('tarot_moon', .84, .030, (-.40, -.02, .030), (0, rad(-1), rad(23)), 1); card('tarot_skull', .84, .030, (.38, .02, .085), (0, rad(1), rad(-21)), 5); card('tarot_eye', .88, .050, (.0, -.045, .155), (rad(1), 0, rad(2)), 9)

# ---------------------------------------------------------------- seringa
def serum(s, core, edge, k, mix, shine=1.6):
    """Faintly glowing liquid: bright where one looks through all of it, dark and saturated at the rim, so a cylinder reads as a volume."""
    f = s.n('LayerWeight'); f.inputs[0].default_value = .5; e = s.n('Emission', i_0=s.mix(s.math('POWER', f.outputs['Facing'], 1.25), core, edge)); e.inputs[1].default_value = k
    b = s.n('MixShader', i_0=mix, i_1=gloss(s, s.n('BsdfGlass', i_0=(.80, .86, .22), i_IOR=1.33), shine), i_2=e); b.name = 'BEAUTY'; helper(s, (.6, .8, .1), .1, 0.)

def syringe():
    st = m_steel('steel', (.58, .57, .555), rust=.10, tarnish=.55, rough=.20, brush=(1, 1, .06)); br = m_brass('brass', tarnish=.6); gl = m_glass('glass_barrel', (.965, .99, .97), ior=1.47, dirt=.18, scratch=.4, shine=3.4); blk = m_flat('ink', (.012, .012, .012), .6)
    with Group(loc=(-.02, .0, .21), rot=(0, 0, rad(38))):
        L0, L1, r = -.42, .48, .195
        lathe('glass', [(r - .022, L0), (r, L0), (r, L1), (r - .022, L1), (r - .022, L0)], gl, rot=XR, seg=128)
        # fluid, plunger head
        s = PM('glass_fluid'); n = s.noise(s.co((1, 1, 1)), 6.5, 5, .62, 1.8)
        serum(s, s.ramp(n, [(.36, (.170, .300, .012)), (.50, (.470, .470, .022)), (.62, (.980, .560, .060))]), (.030, .060, .004), .95, .60)
        lathe('fluid', [(0, -.06), (r - .024, -.06), (r - .024, L1 - .01), (0, L1 - .01)], s.m, rot=XR, seg=96)
        air = PM('glass_air'); serum(air, (.90, .86, .30), (.050, .070, .008), .55, .35); rnd = random.Random(4)      # bubbles gather along the top of the barrel
        for i in range(13): t = rnd.uniform(.9, 2.0); q = r - .024; a = rnd.uniform(-.02, L1 - .08); ball('bubble', rnd.uniform(.007, .019), air.m, (a, q * math.cos(t), q * math.sin(t)), (1, 1, 1), 16)
        rub_ = m_brass('piston', tarnish=.45, rough=.20); turned('piston', [(-.215, 0), (-.215, .145), (-.200, .172), (-.170, .172), (-.155, .150), (-.140, .172), (-.105, .172), (-.090, .150), (-.078, .172), (-.062, .170), (-.060, 0)], rub_, rot=XR, seg=64, n=120)
        cyl('rod', .040, -.98, -.20, st, rot=XR, ch=.004)
        # collars
        for a, b_ in ((L0 - .075, L0 + .055), (L1 - .055, L1 + .055)): cyl('collar', r + .030, a, b_, st, rot=XR, ch=.014, seg=96)
        for a in (L0 - .055, L1 - .035):
            for i in range(44): t = 2 * math.pi * i / 44; box('kn', (.060, .014, .010), (a + .045, (r + .030) * math.cos(t), (r + .030) * math.sin(t)), st, .003, (t - math.pi / 2, 0, 0), 1)
        turned('nose', [(L1 + .05, r + .012), (L1 + .075, r - .014), (L1 + .10, .118), (L1 + .15, .066), (L1 + .185, .052), (L1 + .20, .062), (L1 + .235, .064), (L1 + .25, .050), (L1 + .29, .034), (L1 + .33, .022)], br, rot=XR, seg=72)
        nd = lathe('needle', [(0, L1 + .30), (.0135, L1 + .30), (.0135, L1 + .70), (.0100, L1 + .745), (.004, L1 + .775), (0, L1 + .777)], st, rot=XR, seg=24)
        # finger rings on the rear collar and thumb ring on the rod
        for sg in (1, -1): ring('finger', .118, .029, st, (L0 - .012, sg * (r + .150), 0), (0, 0, 0), seg=64, sec=18, power=2.4)
        ring('thumb', .138, .031, st, (-1.105, 0, 0), (0, 0, 0), seg=64, sec=18, power=2.4); cyl('tcol', .052, -1.005, -.955, st, rot=XR, ch=.012)
        # graduations etched on the glass, no digits
        for i in range(15): a = -.36 + i * .058; w = .34 if i % 5 == 0 else .20; tk = .0075 if i % 5 == 0 else .005; ts = np.linspace(math.pi / 2 - .15 - w * 1.6, math.pi / 2 - .15, 10); sweep('tick', [(a, (r + .0015) * math.cos(t), (r + .0015) * math.sin(t)) for t in ts], (tk, .0018), blk, seg=8, up=(0, 0, 1))
        m = PM('glass_drop'); serum(m, (.520, .480, .040), (.090, .130, .008), .60, .55, 3.2); ball('drop', .030, m.m, (L1 + .786, 0, -.012), (1.25, 1, 1.05), 28)

# ---------------------------------------------------------------- frasco
def pill():
    gl = m_glass('glass_amber', (.86, .60, .30), ior=1.48, dirt=.30, scratch=.35, shadow=(.80, .55, .28), shine=1.6); white = m_flat('tablet', (.74, .71, .64), .5, bump=.35, scale=40, var=.3); red = m_flat('capr', (.36, .030, .022), .28, coat=.8); bone = m_flat('capb', (.70, .62, .46), .30, coat=.8); cap = m_flat('bakelite', (.020, .014, .012), .30, coat=.6, bump=.1)
    with Group(loc=(-.36, .16, .385), rot=(0, rad(90), rad(-27))):                        # lies on its side; local Z runs towards the mouth
        prof = [(-.62, .0), (-.60, .22), (-.622, .315), (-.612, .358), (-.575, .380), (-.50, .383), (.16, .383), (.235, .372), (.300, .322), (.345, .245), (.375, .205), (.41, .195), (.52, .195), (.535, .215), (.560, .226), (.590, .226), (.610, .212)]
        q = spline([(h, r, 0) for h, r in prof], 120); outer = [(max(r, 0), h) for h, r, _ in q]; inner = [(max(0, r - .030), min(h, .612) if h > -.5 else h + .045) for h, r, _ in q][::-1]; lathe('bottle', outer + inner, gl, seg=128)
        for i in range(2): a = 0; sweep('thread', [(.200 * math.cos(t), .200 * math.sin(t), .425 + .045 * i + t * .004) for t in np.linspace(0, 6.1, 80)], (.010, .010), gl, seg=10)
        label_patch(.386, -.47, .12)
        rnd = random.Random(12)
        for i in range(26): a = rnd.uniform(2.3, 4.0); d = rnd.uniform(.12, .30); z = rnd.uniform(-.50, .22); tablet(white if i % 3 else red, (d * math.cos(a) * -1 * -1, d * math.sin(a), z), (rnd.random() * 3, rnd.random() * 3, 0), .082) if False else None
    rnd = random.Random(3)
    with Group(loc=(-.36, .16, .385), rot=(0, rad(90), rad(-27))):
        for i in range(30):
            y, z = rnd.uniform(-.24, .24), rnd.uniform(-.48, .40); lim = .33 if z < .22 else .15; x = math.sqrt(max(0, lim ** 2 - (y * (lim / .33)) ** 2)) - rnd.uniform(.03, .12); tablet(white, (x, y * (lim / .33), z), (rnd.uniform(0, 3), rad(90) + rnd.uniform(-.6, .6), 0), .078)
    for x, y, rz, tl in ((.36, -.22, .4, 0), (.56, -.10, 1.2, 0), (.50, -.38, 2.2, .35), (.74, -.30, .9, 0), (.30, -.46, 1.9, 0), (.83, -.05, 2.6, 0)): tablet(white, (x, y, .034 + tl * .12), (tl, 0, rz), .100)
    capsule(red, bone, (.66, -.55, .062), rad(28)); capsule(red, bone, (.10, -.60, .062), rad(-52)); capsule(red, bone, (.93, -.44, .062), rad(100))
    with Group(loc=(.52, .47, .0), rot=(rad(0), 0, .4)):
        cyl('cap', .225, .0, .20, cap, ch=.03, seg=96); lathe('capin', [(0, .206), (.12, .206), (.17, .203), (.185, .198)], cap, seg=64)
        for i in range(40): t = 2 * math.pi * i / 40; box('rib', (.014, .016, .14), (.226 * math.cos(t), .226 * math.sin(t), .095), cap, .005, (0, 0, t), 2)

def tablet(mat, loc, rot, r):
    h = r * .30; o = lathe('tab', [(0, h * 1.25), (r * .5, h * 1.18), (r * .88, h * .85), (r * .97, h * .72), (r, h * .4), (r, -h * .4), (r * .97, -h * .72), (r * .88, -h * .85), (r * .5, -h * 1.18), (0, -h * 1.25)], mat, loc, rot, seg=40)
    g = box('score', (r * 1.7, r * .10, h * .5), (0, 0, h * 1.18), m_flat('scoreg', (.30, .25, .18), .8), .002); g.parent = o; return o

def capsule(a, b, loc, rz, r=.060, L=.075):
    with Group(loc=loc, rot=(0, 0, rz)):
        lathe('ca', [(r * 1.05 * math.sin(t), -L - r * 1.05 * math.cos(t)) for t in np.linspace(0, math.pi / 2, 12)] + [(r * 1.05, .012), (r * 1.0, .016)], a, rot=XR, seg=40); lathe('cb', [(r * .99, -.02), (r * .99, L)] + [(r * .99 * math.cos(t), L + r * .99 * math.sin(t)) for t in np.linspace(.1, math.pi / 2, 12)], b, rot=XR, seg=40)

def label_patch(r, z0, z1):
    """Curved paper label facing the camera, one corner peeling away."""
    s = PM('label'); im = image(s, os.path.join(TEX, 'label.png'), s.n('UVMap').outputs[0]); n = s.noise(s.co(), 60, 4, .7); m = s.fin(s.mix(s.n('NewGeometry').outputs['Backfacing'], im.outputs[0], (.45, .36, .22)), .72, 0., s.bump(n, .12, .02))
    w = (z1 - z0); h = w * 700 / 900 * 1.02
    def f(x, y):
        p = max(0., (x / w * .8 + y / h) - .56); a = math.pi + .40 - y / r; q = r + .003 + .85 * p ** 1.6; return (q * math.cos(a), q * math.sin(a), (z0 + z1) / 2 + x - p * .10)
    o = grid('label', w, h, 90, 70, m, f); so = o.modifiers.new('s', 'SOLIDIFY'); so.thickness = .005

ITEMS = dict(magnifier=(magnifier, (0.022, 0.105), .12), drink=(drink, (0.113, 0.091), .40), pliers=(pliers, (0.029, 0.069), .12), saw=(saw, (0.005, -0.073), .1), cuffs=(cuffs, (0.075, 0.053), .08), coin=(coin_item, (-0.002, -0.008), .2),
             card=(cards, (-0.016, 0.005), .08), syringe=(syringe, (-0.018, -0.01), .2), pill=(pill, (-0.032, 0.046), .22))

# The velvet of a tray cell is about 214 logical px wide and the 512 px frame is drawn 230 wide, so nothing may span more than
# ~448 px of the frame. FIT > 1 shows a wider piece of the world in the same frame: the object gets that much smaller.
FIT = dict(magnifier=1.092, pliers=1.065, saw=1.06, cuffs=1.075, syringe=1.036, pill=1.034)

if __name__ == '__main__':
    for n, (fn, c, z) in ITEMS.items():
        name = 'item_' + n; w = 2.3 * FIT.get(n, 1.)
        if want(name): stage(); fn(); view(w, w, 512 / w, c, 28., z); passes(name, 320); note(name, anchor='frame centre', units=[2.3, 2.3], pxPerUnit=222.61, fit=FIT.get(n, 1.))

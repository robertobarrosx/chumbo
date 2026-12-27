"""The table items, one function each, and the single tablet that jumps out of the bottle (pill). Frame 2.3 x 2.3 units, 512 px, camera tilted 28 degrees
towards the owner, light from the top. The vest has a script of its own (props_vest.py), and so do the rope, the matchsticks and the blindfold (props_rope.py)."""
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

# ---------------------------------------------------------------- alicate
def smooth(x, a, b): t = min(1, max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t)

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

# ---------------------------------------------------------------- aspirina
TR = .145                               # radius of a tablet
BOTTLE = dict(loc=(-.33, .17, .418), rot=(0, rad(90), rad(-21)), scale=1.085)      # lies on its side; local Z runs towards the mouth
PROF = [(-.62, .0), (-.60, .22), (-.622, .315), (-.612, .358), (-.575, .380), (-.50, .383), (.16, .383), (.235, .372), (.300, .322), (.345, .245), (.375, .205), (.41, .195), (.52, .195), (.535, .215), (.560, .226), (.590, .226), (.610, .212)]

def glass_wall():
    q = spline([(h, r, 0) for h, r in PROF], 120); outer = [(max(r, 0), h) for h, r, _ in q]; return outer + [(max(0, r - .030), min(h, .612) if h > -.5 else h + .045) for h, r, _ in q][::-1]

def m_chalk(name='tablet'):
    """Pressed powder: matt, a little translucent, specked, dirty where fingers cannot reach."""
    s = PM(name); c = s.co(); big = s.noise(c, 6, 5, .6); mid = s.noise(c, 34, 4, .65); fine = s.noise(c, 120, 3, .7); pit = s.ramp(s.noise(c, 62, 2, .5), [(.24, 1.), (.33, 0.)])
    k = s.mix(s.mul(s.ramp(big, [(.40, 0.), (.70, 1.)]), .55), (.810, .790, .725), (.700, .655, .550)); k = s.mix(s.mul(s.ramp(mid, [(.56, 0.), (.72, 1.)]), .35), k, (.560, .490, .370)); k = s.mix(s.mul(pit, .5), k, (.420, .350, .250)); k = s.mix(s.mul(s.cavity(.045, .35, .92), .75), k, (.270, .205, .125))
    return s.fin(k, .82, 0., s.bump(s.add(s.mul(mid, .5), s.mul(fine, .5), s.mul(pit, -1.6)), .30, .006), sss=.12, sss_r=(1, .8, .55), sss_scale=.02, spec=.3)

def tablet(mat, loc, rot, r=TR, seed=1, wear=1.):
    """Bevelled tablet with a carved score line; the edge is chipped the way they arrive from the bottom of the jar."""
    h = r * .36; nt = 200; t = np.linspace(0, 2 * math.pi, nt, endpoint=False); g = np.random.default_rng(seed); w = lambda n, k: sum(g.normal() * np.cos(i * t + g.uniform(0, 6.3)) for i in range(n, n + k)) / k ** .5
    edge = 1 - wear * (.0022 * w(3, 6) + .0022 * w(14, 14)); nick = np.zeros(nt)
    for _ in range(3): a, d, z = g.uniform(0, 6.3), g.uniform(.015, .060), g.uniform(.05, .13); nick = np.maximum(nick, d * wear * np.exp(-((np.angle(np.exp(1j * (t - a)))) / z) ** 4))
    P = [(q, h * (1 - .10 * q ** 2.4), 1) for q in np.r_[1e-3, np.linspace(.02, .84, 52)]] + [(.84 + .16 * u, h * (.934 - .33 * u ** 1.25), 1) for u in np.linspace(.08, 1, 14)]; P += [(1 + .010 * math.sin(math.pi * u), h * (.60 - 1.20 * u), 0) for u in np.linspace(.08, .92, 10)]; P += [(q, -z, 0) for q, z, top in P[::-1] if top]
    V = np.empty((len(P), nt, 3))
    for j, (q, z, top) in enumerate(P):
        k = q * edge * (1 - nick * sm(.80, 1., q) * (.55 if top else .8 if z > 0 else .35)); x, y = r * k * np.cos(t), r * k * np.sin(t); zz = np.full(nt, z)
        if top: zz = zz - nick * h * 1.1 * sm(.78, 1., q); v = np.abs(y) / (r * .105); zz = zz - h * .36 * np.clip(1 - v, 0, 1) ** .8 * (1 + .06 * np.sin(x / r * 5 + seed)); zz = zz + h * .035 * np.exp(-((v - 1.12) / .16) ** 2)
        V[j] = np.stack([x, y, zz], -1)
    i, j = np.meshgrid(np.arange(nt), np.arange(len(P) - 1)); k = (i + 1) % nt; F = np.stack([(j + 1) * nt + i, (j + 1) * nt + k, j * nt + k, j * nt + i], -1).reshape(-1, 4); o = mesh('tab', V.reshape(-1, 3), F.tolist(), mat); o.location = loc; o.rotation_euler = rot; return o

def broken(mat, loc, rz, gap, r=TR, seed=5):
    """A tablet snapped along its score: two halves with rough faces, and crumbs."""
    for sg in (1, -1):
        o = tablet(mat, (0, 0, 0), (0, 0, 0), r, seed); n = 40; xs = np.linspace(-r * 1.3, r * 1.3, n); zs = np.linspace(-r, r, n); f = lambda x, z: .010 * mnoise.fractal(Vector((x * 26, z * 26, seed * 1.7)), 1., 2., 4) + .010 * math.sin(x * 21 + 1) - .004
        vs = [(x, f(x, z), z) for z in zs for x in xs] + [(x, -sg * r * 2, z) for z in zs for x in xs]; m = n * n; q = [(b * n + a, b * n + a + 1, (b + 1) * n + a + 1, (b + 1) * n + a) for b in range(n - 1) for a in range(n - 1)]; fs = q + [tuple(m + i for i in p[::-1]) for p in q]
        rim = [i for i in range(n)] + [n * (b + 1) - 1 for b in range(1, n)] + [n * (n - 1) + i for i in range(n - 2, -1, -1)] + [n * b for b in range(n - 2, 0, -1)]; fs += [(a, m + a, m + b, b) for a, b in zip(rim, rim[1:] + rim[:1])]
        c = mesh('cut', vs, fs, mat, smooth=False); bm = bmesh.new(); bm.from_mesh(c.data); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(c.data); bm.free(); cut(o, c); es = o.modifiers.new('es', 'EDGE_SPLIT'); es.split_angle = rad(32)
        u = np.array((-math.sin(rz), math.cos(rz))) * sg * gap; o.location = (loc[0] + u[0], loc[1] + u[1], loc[2] + (.012 if sg > 0 else 0)); o.rotation_euler = (rad(5 * sg), 0, rz + (.20 if sg > 0 else -.13))
    g = random.Random(seed)
    for i in range(26): a, d = g.uniform(0, 6.3), min(abs(g.gauss(0, 1)), 1.25) * r * .75; q = r * g.uniform(.025, .095) * (.6 if i > 8 else 1); o = ball('crumb', q, mat, (loc[0] + d * math.cos(a) * 1.3, loc[1] + d * math.sin(a), q * .55), (1, g.uniform(.6, 1), g.uniform(.5, .9)), 14); rough_up(o, q * .5, 2.2 / q * .5, 2, i)

def pour(n=17, frames=110):
    """Rigid bodies, once: tablets settle inside the lying bottle. Kept in build/props_tex; returns their matrices in the bottle's own axes."""
    path = os.path.join(TEX, 'aspirin_pour.npy')
    if os.path.exists(path): return np.load(path)
    from mathutils import Euler; sc = reset(); Z = 10.; bpy.ops.rigidbody.world_add(); w = sc.rigidbody_world; w.substeps_per_frame = 12; w.solver_iterations = 20; w.point_cache.frame_end = frames; sc.gravity = (0, 0, -9.8 * 3); g = random.Random(4)
    def body(o, kind, shape):
        bpy.context.view_layer.objects.active = o; o.select_set(True); bpy.ops.rigidbody.object_add(type=kind); b = o.rigid_body; b.collision_shape = shape; b.use_margin = True; b.collision_margin = .012; b.friction = .5; b.restitution = .05; b.linear_damping = .08; b.angular_damping = .25; o.select_set(False)
    G = Matrix.LocRotScale(Vector(BOTTLE['loc']) * Z, Euler((0, BOTTLE['rot'][1] + rad(1.2), BOTTLE['rot'][2])), Vector((1, 1, 1)))
    wall = lathe('wall', [(max(r, 0) * Z * 1.085, h * Z * 1.085) for r, h in [(0, -.555), (.20, -.555), (.33, -.53), (.353, -.48), (.353, .16), (.341, .235), (.292, .30), (.215, .345), (.175, .375), (.165, .41), (.165, .612)]], None, seg=40); bake(wall); wall.matrix_world = G; body(wall, 'PASSIVE', 'MESH'); T = []
    for i in range(n): o = cyl('t', TR * Z, -TR * .36 * Z, TR * .36 * Z, None, ch=TR * .1 * Z, seg=28); bake(o); z = -.42 + .60 * (i % 6) / 5; o.matrix_world = G @ Matrix.LocRotScale(Vector((-.17 + .17 * (i // 6), g.uniform(-.10, .10), z)) * Z, Euler((g.uniform(0, 6), g.uniform(0, 6), 0)), Vector((.98, .98, .98))); body(o, 'ACTIVE', 'CONVEX_HULL'); T.append(o)
    for f in range(1, frames + 1): sc.frame_set(f)
    d = bpy.context.evaluated_depsgraph_get(); M = np.array([np.array(o.evaluated_get(d).matrix_world) for o in T]); M[:, :3, 3] /= Z; M[:, :3, :3] /= np.linalg.norm(M[:, :3, :3], axis=1, keepdims=True); np.save(path, M); print('POUR', M[:, :3, 3].round(2).tolist()); return M

def m_bakelite():
    """Marbled phenolic: dark brown with red swirls, polished by thumbs."""
    s = PM('bakelite'); c = s.co(); sw = s.noise(c, 2.6, 3, .45, 1.5); big = s.noise(c, 5, 5, .6); fine = s.noise(c, 60, 4, .7); k = s.ramp(sw, [(.34, (.050, .010, .006)), (.47, (.105, .018, .009)), (.55, (.165, .036, .013)), (.63, (.095, .016, .008)), (.76, (.046, .009, .006))]); k = s.mix(s.mul(s.cavity(.05, .30, .88), .8), k, (.012, .006, .004)); k = s.mix(s.mul(s.convex(.010), s.ramp(fine, [(.36, .1), (.60, 1.)]), .35), k, (.420, .190, .085))
    sun = image(s, os.path.join(TEX, 'stamp_live.png'), s.n('Mapping', i_Vector=s.n('TexCoord').outputs['Object'], i_Location=(.5, .5, 0), i_Scale=(1 / .30, 1 / .30, 1)).outputs[0], True); up = s.ramp(s.n('SeparateXYZ', i_0=s.n('TexCoord').outputs['Object']).outputs[2], [(.190, 0.), (.196, 1.)]); e = s.mul(sun.outputs[0], up); k = s.mix(s.mul(e, .55), k, (.330, .125, .045))
    return s.fin(k, s.sat(s.add(.22, s.mul(big, .14), s.mul(s.scratches(12, .014, .4, .5), .16))), 0., s.bump(s.add(s.mul(e, 1.), s.mul(fine, .05)), .8, .010), coat=.55, coat_rough=.12)

def aspirin():
    M = pour(); sc = stage()
    gl = m_glass('glass_amber', (.918, .706, .430), ior=1.45, dirt=.26, scratch=.35, shadow=(.970, .893, .775), shine=1.7); white = m_chalk(); cap = m_bakelite()
    with Group(**BOTTLE): lathe('bottle', glass_wall(), gl, seg=160); label_patch(.387, -.475, .145); [sweep('thread', [(.200 * math.cos(t), .200 * math.sin(t), .425 + .045 * i + t * .004) for t in np.linspace(0, 6.1, 80)], (.010, .010), gl, seg=10) for i in range(2)]
    for i, m in enumerate(M): o = tablet(white, (0, 0, 0), (0, 0, 0), TR, 30 + i); o.matrix_world = Matrix(m.tolist())
    with Group(**BOTTLE): tablet(white, (.062, .03, .535), (0, rad(-84), rad(12)), TR / 1.085, 51)      # the next one is already in the neck
    h = TR * .36
    for i, (x, y, z, rx, ry, rz) in enumerate(((.555, -.215, h, 0, 0, .5), (.150, -.520, h, 0, 0, 2.0), (.455, -.525, h, 0, 0, 2.75), (.790, -.060, h, 0, 0, 1.15))): tablet(white, (x, y, z), (rx, ry, rz), TR, 60 + i)
    broken(white, (.780, -.440, h), rad(28), .040)
    with Group(loc=(.52, .46, .0), rot=(0, 0, .4)):
        n = 36; nt = n * 10; t = np.linspace(0, 2 * math.pi, nt, endpoint=False); fl = np.clip(np.cos(t * n) * .9 + .45, 0, 1); P = [(.0005, .200, 0), (.150, .200, 0), (.168, .197, 0), (.176, .190, 0), (.186, .190, 0), (.196, .201, 0), (.214, .200, 0), (.228, .188, 0), (.234, .172, .4), (.236, .155, 1), (.238, .030, 1), (.236, .014, .5), (.228, .0, 0), (.200, .0, 0)]
        V = [[((r - .013 * k * fl[i]) * math.cos(t[i]), (r - .013 * k * fl[i]) * math.sin(t[i]), z) for i in range(nt)] for r, z, k in P]; mesh('cap', [v for q in V for v in q], [(j * nt + i, j * nt + (i + 1) % nt, (j + 1) * nt + (i + 1) % nt, (j + 1) * nt + i)[::-1] for j in range(len(P) - 1) for i in range(nt)], cap).modifiers.new('es', 'EDGE_SPLIT').split_angle = rad(50)

def mouth():
    """Centre of the bottle's mouth in the picture."""
    b = BOTTLE; k = .612 * b['scale']; a = b['rot'][2]; return project((b['loc'][0] + k * math.cos(a), b['loc'][1] + k * math.sin(a), b['loc'][2]))

def label_patch(r, z0, z1):
    """Curved paper label, rolled a little to the far side so that the tablets show through the glass below it; one corner peeling away."""
    s = PM('label'); im = image(s, os.path.join(TEX, 'label.png'), s.n('UVMap').outputs[0]); n = s.noise(s.co(), 60, 4, .7); m = s.fin(s.mix(s.n('NewGeometry').outputs['Backfacing'], im.outputs[0], (.45, .36, .22)), .72, 0., s.bump(n, .12, .02))
    w = (z1 - z0); h = w * 800 / 1200
    def f(x, y):
        p = max(0., (x / w * .8 + y / h) - .60); a = math.pi + .22 - y / r; q = r + .003 + .85 * p ** 1.6; return (q * math.cos(a), q * math.sin(a), (z0 + z1) / 2 + x - p * .10)
    o = grid('label', w, h, 90, 70, m, f); so = o.modifiers.new('s', 'SOLIDIFY'); so.thickness = .005

ITEMS = dict(magnifier=(magnifier, (0.022, 0.105), .12), pliers=(pliers, (0.029, 0.069), .12), saw=(saw, (0.005, -0.073), .1), cuffs=(cuffs, (0.075, 0.053), .08), coin=(coin_item, (-0.002, -0.008), .2),
             card=(cards, (-0.016, 0.005), .08), syringe=(syringe, (-0.018, -0.01), .2), aspirin=(aspirin, (-.063, .095), .20))

# The velvet of a tray cell is about 214 logical px wide and the 512 px frame is drawn 230 wide, so nothing may span more than
# ~448 px of the frame. FIT > 1 shows a wider piece of the world in the same frame: the object gets that much smaller.
FIT = dict(magnifier=1.092, pliers=1.065, saw=1.06, cuffs=1.075, syringe=1.036, aspirin=1.032)

if __name__ == '__main__':
    for n, (fn, c, z) in ITEMS.items():
        name = 'item_' + n; w = 2.3 * FIT.get(n, 1.)
        if want(name): stage(); fn(); view(w, w, 512 / w, c, 28., z); passes(name, 320); note(name, anchor='frame centre', units=[2.3, 2.3], pxPerUnit=222.61, fit=FIT.get(n, 1.), **(dict(mouth=mouth()) if n == 'aspirin' else {}))
    if want('pill'): stage(); tablet(m_chalk(), (0, 0, .24 * .36), (0, 0, rad(24)), .24, 71); view(.64, .64, 250, (0, 0), 28., .24 * .36); passes('pill', 320); note('pill', anchor='frame centre')

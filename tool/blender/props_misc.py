"""Flat cards, the big manacles that close over a cuffed player's tray, and buckshot holes."""
import sys, os; sys.path.insert(0, os.path.dirname(__file__))
from props_lib import *
import props_items as I
rad = math.radians

# ---------------------------------------------------------------- manacles
CX, RR = 2.66, 1.25                 # shackle centres and radius, table units
def manacle(iron, steel, sg, open_):
    """One shackle. Fixed half faces the chain, the outer half swings on the top hinge. sg = -1 left, +1 right."""
    sec = (.185, .30); m = lambda a, b: (a, b) if sg < 0 else (180 - b, 180 - a)
    with Group(loc=(sg * CX, 0, .33)):
        fix = ring('fixed', RR, sec[0], iron, power=5, arc=m(-90, 90), rz=sec[1], seg=110, sec=40); jaw = ring('jaw', RR, sec[0], iron, power=5, arc=m(90, 270), rz=sec[1], seg=110, sec=40)
        for i, o in enumerate((fix, jaw)): bake(o); rough_up(o, .022, 1.7, 5, sg * 3 + i)
        parts = [jaw]; piv = Vector((0, RR, 0))
        for k in range(4):                                       # rivets along both bands
            for o, a in ((fix, -52 + k * 35), (jaw, 128 + k * 35)):
                a = rad(a if sg < 0 else 180 - a); lathe('rivet', [(0, .062), (.035, .058), (.062, .040), (.074, .012), (.078, 0)], steel, (RR * math.cos(a), RR * math.sin(a), sec[1] - .008), seg=28); r = bpy.context.scene.collection.objects[-1]
                if o is jaw: parts.append(r)
        # jaw tongue with ratchet teeth, enters the lock when shut
        t = box('tongue', (.42, .13, .34), (sg * -.02, -RR, 0), steel, .02); parts.append(t)
        for k in range(4): parts.append(box('ratch', (.030, .145, .36), (sg * (.02 - .055 * k) , -RR - .004, 0), iron, .006))
        for z0, z1 in ((-.36, -.13), (-.115, .115), (.13, .36)): h = cyl('hinge', .225, z0, z1, iron, (0, RR + .015, 0), ch=.035, seg=56); rough_up(dense(h, 1), .008, 4, 3, z0)
        lathe('hpin', [(0, .455), (.07, .450), (.115, .420), (.130, .375), (.132, .34)], steel, (0, RR + .015, 0), seg=44)
        # lock body on the fixed half
        lk = box('lock', (.74, .50, .70), (-sg * .30, -RR - .01, 0), iron, .075, seg=5); rough_up(dense(bake(lk), 3), .012, 3, 4, 5)
        for dx in (-.27, .27): b = box('strap', (.085, .535, .735), (-sg * .30 + dx, -RR - .01, 0), steel, .02, seg=3)
        cyl('scut', .150, .33, .375, steel, (-sg * .30, -RR - .01, 0), ch=.016, seg=56); blk = m_flat('blk', (.004, .004, .004), .9)
        cyl('kh', .046, .36, .3785, blk, (-sg * .30, -RR + .035, 0), ch=.002, seg=28); box('kh2', (.042, .125, .02), (-sg * .30, -RR - .045, .3685), blk, .004)
        # eye for the chain
        ring('eye', .165, .062, iron, (-sg * (RR + .245), 0, 0), (rad(90), 0, 0), seg=56, sec=18); lathe('eyeb', [(.0, .11), (.10, .10), (.15, .04), (.16, 0)], iron, (-sg * (RR + .10), 0, 0), (0, -sg * math.pi / 2, 0), seg=36)
        for o in parts:                                          # swing around the hinge
            M = Matrix.Translation(piv) @ Matrix.Rotation(sg * open_, 4, 'Z') @ Matrix.Translation(-piv); o.matrix_basis = M @ o.matrix_basis

def manacles(open_):
    iron = m_iron('iron', rust=.50, pit=.42, radius=.05, spot=.45, base=(.125, .118, .118), wear=1.); steel = m_iron('iron2', rust=.30, pit=.3, radius=.035, spot=.8, base=(.24, .232, .225), rough=.34)
    manacle(iron, steel, -1, open_); manacle(iron, steel, 1, open_); x = CX - RR - .33
    I.chain([(-x, 0, .30), (-x * .62, -.10, .16), (0, -.24, .12), (x * .62, -.10, .16), (x, 0, .30)], iron, L=.28, W=.170, r=.072)

# ---------------------------------------------------------------- buckshot holes
def hole(seed, pel=False, oval=1.25, size=.15):
    """Crater punched in dark planks (grain along Y): raw torn fibres, lifted splinters, powder burn fading to nothing."""
    rnd = random.Random(seed); N = 220
    def rr(x, y):
        n = mnoise.fractal(Vector((x * 9 + seed, y * 2.6, seed * .7)), 1., 2., 5); n2 = mnoise.noise(Vector((x * 34, y * 3.2, seed + 3.)))
        return math.hypot(x * oval, y) * (1 + .34 * n + .20 * n2)
    def z(x, y): r = rr(x, y); return -.20 * (1 - I.smooth(r, size * .30, size * 1.05)) + .030 * math.exp(-((r - size * 1.25) / (size * .30)) ** 2) + .006 * mnoise.noise(Vector((x * 60, y * 5, seed)))
    s = PM('torn'); at = s.n('Attribute', attribute_name='rr').outputs['Fac']; fib = s.noise(s.co((1, .06, 1)), 70, 4, .7); big = s.noise(s.co(), 9, 5, .6)
    raw = s.mix(s.ramp(fib, [(.30, 0.), (.62, 1.)]), (.060, .024, .010), (.360, .190, .085)); q = s.math('DIVIDE', at, size)
    col = s.mix(s.ramp(q, [(.30, 1.), (.62, 0.)]), raw, (.004, .003, .003))
    col = s.mix(s.ramp(s.add(s.mul(q, .5), s.mul(s.sub(big, .5), .30)), [(.52, 0.), (.70, 1.)]), col, (.012, .007, .005))
    al = s.ramp(s.add(s.mul(q, .30), s.mul(s.sub(big, .5), .22), s.mul(s.sub(fib, .5), .10)), [(.36, 1.), (.46, .62), (.78, 0.)])
    m = s.fin(col, .74, 0., s.bump(fib, .5, .02), alpha=al); m.blend_method = 'BLEND' if hasattr(m, 'blend_method') else None
    o = grid('crater', 1., 1., N, N, m, lambda x, y: (x, y, z(x, y))); a = o.data.attributes.new('rr', 'FLOAT', 'POINT'); a.data.foreach_set('value', np.array([rr(v.co.x, v.co.y) for v in o.data.vertices], np.float32))
    spl = NTsplinter()
    for i in range(46):                                          # splinters, mostly along the grain
        up = rnd.random() < .5; an = (math.pi / 2 if up else -math.pi / 2) + rnd.gauss(0, .42); r0 = size * rnd.uniform(.50, .95); x0, y0 = r0 * math.cos(an) / oval * 1.25, r0 * math.sin(an)
        L = rnd.uniform(.05, .17) * (1.35 if i < 9 else 1.); w = rnd.uniform(.007, .022); pitch = rnd.uniform(.10, .75); yaw = an + rnd.gauss(0, .22); shard((x0, y0, -.015), L, w, pitch, yaw, spl, rnd)
    if pel: I.pellet((.02, -.02, -.12), size * .62, seed)

PM.sub = lambda s, a, b: s.math('SUBTRACT', a, b)
def NTsplinter():
    s = PM('splinter'); f = s.noise(s.co((.10, 1, 1)), 60, 4, .7); big = s.noise(s.co(), 5, 4, .6); t = s.n('SeparateXYZ', i_0=s.n('TexCoord').outputs['Object']).outputs[0]
    c = s.mix(s.ramp(f, [(.30, 0.), (.66, 1.)]), (.090, .038, .016), (.470, .270, .125)); c = s.mix(s.ramp(big, [(.45, 0.), (.70, .8)]), c, (.050, .020, .010)); return s.fin(c, .62, 0., s.bump(f, .4, .02))

def shard(p, L, w, pitch, yaw, mat, rnd):
    n = 7; vs = []; b = rnd.uniform(-.25, .5)
    for i in range(n):
        t = i / (n - 1); ww = w * (1 - t) ** .8 * (1 + .3 * rnd.uniform(-1, 1)); th = w * .55 * (1 - t * .9); zz = b * L * t * t
        vs += [(L * t, -ww, zz), (L * t, ww * .8, zz), (L * t, ww * .2, zz + th), (L * t, -ww * .3, zz + th * .8)]
    fs = [(i * 4 + k, i * 4 + (k + 1) % 4, i * 4 + 4 + (k + 1) % 4, i * 4 + 4 + k) for i in range(n - 1) for k in range(4)] + [(3, 2, 1, 0)]
    o = mesh('shard', vs, fs, mat, smooth=False); o.location = p; o.rotation_euler = (0, -pitch, yaw); return o

if __name__ == '__main__':
    for c in ('card_back', 'card_live', 'card_blank'):
        if want(c): stage(); o = I.card(c, 1., .020, (0, 0, .02), seed=4, th=.012); view(1.04, 1.664, 400 / 1.04, tilt=0); passes(c, 256); note(c, corner='alpha', art='props_art.py')
    for n, op in (('cuffs_open', 46), ('cuffs_shut', 0)):
        if want(n): stage(); manacles(rad(op)); view(10.24, 4., 100, tilt=0); passes(n, 320); note(n, state='open' if op else 'shut', hinges=[project((-CX, RR, 0)), project((CX, RR, 0))])
    if want('cuffs_snap'):
        stage(); note_op = [46, 49, 36, 16, 0, 3]
        for i, op in enumerate(note_op):
            for o in list(bpy.data.objects):
                if o.type in ('MESH', 'EMPTY', 'CURVE'): bpy.data.objects.remove(o)
            manacles(rad(op)); view(10.24, 4., 100, tilt=0); render('cuffs_snap_%02d_b' % i, spp=spp(192))
        note('cuffs_snap', frames=6, cols=1, rows=6, size=[1024, 400], openDegrees=note_op, order='0 open, 4 shut, 5 rebound; hold frame 4 or cuffs_shut')
    for i, (sd, pel, ov, sz) in enumerate(((3, True, 1.30, .150), (8, False, 1.15, .175), (15, True, 1.45, .125), (23, False, 1.25, .160))):
        n = 'decal_hole_%d' % (i + 1)
        if want(n): stage(); hole(sd, pel, ov, sz); view(1., 1., 256, tilt=0); passes(n, 256, nr=False, shadow=False); note(n, grain='vertical', blend='normal')

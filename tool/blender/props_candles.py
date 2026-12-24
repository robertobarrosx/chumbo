"""Three stubby wax candles (tall, middle, stub), unlit, plus the additive translucency layer of the lit wax.
Frame 1.2 x 2.0 units, camera at 38 degrees. props.json gets the wick tip and the base centre in pixels."""
import sys, os; sys.path.insert(0, os.path.dirname(__file__))
from props_lib import *

W, H, PPU, TILT = 1.2, 2., 220, 38.
#        height, radius, pool radius, lean (x, y), seed, drips
KIND = {'candle_a': (1.30, .285, .215, (.030, -.012), 3, 11), 'candle_b': (.86, .315, .245, (-.034, -.006), 8, 12), 'candle_c': (.44, .345, .275, (.018, -.02), 15, 13)}

def m_wax(thin=False):
    """thin: beads and flakes. Deep red scattering escapes through thin wax (rim, drips, foot) and leaves it green or grey, so the
    cold candle scatters shallow and nearly evenly; only the lit layer below lets the light travel."""
    s = PM('wax'); c = s.co(); big = s.noise(c, 3.4, 6, .6, .4); fine = s.noise(c, 34, 4, .66)
    o = s.n('TexCoord').outputs['Object']; z = s.n('SeparateXYZ', i_0=o).outputs[2]
    col = s.mix(s.ramp(big, [(.36, 0.), (.68, 1.)]), (.850, .655, .370), (.720, .500, .245))
    dust = s.mul(s.cavity(.10, .30, .92), s.ramp(s.add(s.mul(big, .5), s.mul(fine, .5)), [(.34, .25), (.60, .9)]))
    foot = s.ramp(z, [(.02, 1.), (.30, 0.)]) if not thin else 1.
    col = s.mix(s.mul(foot, .55), col, (.640, .430, .200)); col = s.mix(s.mul(dust, .8), col, (.130, .070, .030)); deep = .12 if thin else s.ramp(z, [(.03, .10), (.34, 1.)])
    cold = s.n('Value'); cold.name = 'COLD'; cold.outputs[0].default_value = 1.     # the lit layer sets this to 0
    thick = s.ramp(s.ao(.15, 8, True), [(.36, .34), (.90, .92)]); deep = s.mul(deep, s.math('SUBTRACT', 1., s.mul(cold.outputs[0], s.math('SUBTRACT', 1., thick))))
    soot = s.mul(s.ramp(s.n('Attribute', attribute_name='soot').outputs['Fac'], [(.0, 0.), (1., 1.)]), s.ramp(fine, [(.30, .55), (.62, 1.)])); col = s.mix(soot, col, (.030, .020, .014))
    r = s.sat(s.add(.34, s.mul(fine, .22), s.mul(dust, .22), s.mul(soot, .2), -.06))
    return s.fin(col, r, 0., s.bump(s.add(s.mul(big, .6), s.mul(fine, .35)), .16, .02), coat=.22, coat_rough=.25, sss=deep, sss_r=(1., .80, .58), sss_scale=.055, ior=1.44)

def wax_body(name, h, R, rp, lean, seed, nd):
    """Height-field-like shell: angle x profile. The rim is uneven, melted down on one side, with a wet pool inside."""
    rnd = random.Random(seed); nt, tau = 320, 2 * math.pi
    lobes = [(rnd.uniform(0, tau), rnd.uniform(.10, .19), rnd.uniform(.30, 1.05) ** .9, rnd.uniform(.036, .070)) for _ in range(nd)]
    lip = rnd.uniform(-2.2, -1.2)                                # lowest point of the rim faces the owner
    rim = lambda a: h * (1 - .09 * (.5 + .5 * math.cos(a - lip)) ** 3 * min(1., .7 / h)) + .020 * mnoise.noise(Vector((math.cos(a) * 1.7, math.sin(a) * 1.7, seed)))
    da = lambda a, b: abs((a - b + math.pi) % tau - math.pi)
    def side(a, t):                                              # t: 0 base .. 1 rim
        z = t * rim(a); r = R * (1 + .035 * (1 - t) ** 3) + .010 * mnoise.fractal(Vector((math.cos(a) * 1.4, math.sin(a) * 1.4, z * 2.2 + seed)), 1., 2., 3)
        for (c, w, L, d) in lobes:                               # drips: ridges that end in a bead
            k = max(0., 1 - (da(a, c) / w) ** 2); depth = rim(a) - z; end = L * h
            if depth < end: r += d * k ** .75 * (.45 + .55 * min(1., depth / (.16 + .2 * end))) * (1 if t < .97 else (1 - t) / .03 * .6 + .4)
            b = max(0., 1 - ((depth - end) / .072) ** 2 - (da(a, c) * R / .052) ** 2); r += d * .95 * b ** .5
        foot = max(0., 1 - z / .085); r += (.060 + .040 * mnoise.noise(Vector((math.cos(a) * 2.1, math.sin(a) * 2.1, seed + 4.)))) * foot ** 2.2
        return r, z
    rows = []; n1 = 130
    for i in range(n1): t = i / (n1 - 1); rows.append([side(a, t) for a in np.linspace(0, tau, nt, endpoint=False)])
    for q in np.linspace(.12, 1, 9):                             # rounded rim into the pool wall
        row = []
        for a in np.linspace(0, tau, nt, endpoint=False):
            r0, z0 = side(a, 1.); th = q * math.pi * .5; row.append((r0 - (r0 - rp) * .62 * math.sin(th) - (r0 - rp) * .10 * q, z0 + .020 * math.sin(q * math.pi) - .012 * (1 - math.cos(th))))
        rows.append(row)
    pool = h * .905 if h > .6 else h - .085
    for q in np.linspace(0, 1, 26):
        row = []
        for a in np.linspace(0, tau, nt, endpoint=False):
            r1, z1 = rows[n1 + 8][0]; r1, z1 = side(a, 1.); r1 = r1 - (r1 - rp) * .72; wall = min(1, q / .28); f = wall * wall * (3 - 2 * wall)
            r = (r1 * (1 - .16 * wall)) * (1 - max(0, (q - .28) / .72) * .985); z = z1 * (1 - f) + pool * f + .030 * max(0., 1 - r / .060) ** 2 + .004 * mnoise.noise(Vector((r * 9 * math.cos(a), r * 9 * math.sin(a), seed)))
            row.append((r, z))
        rows.append(row)
    vs, soot = [], []
    for row in rows:
        for k, (r, z) in enumerate(row):
            a = tau * k / nt; f = z / h; vs.append((r * math.cos(a) + lean[0] * f * f, r * math.sin(a) + lean[1] * f * f, z)); soot.append(0.)
    for i in range(n1 + 9, len(rows)):
        for k in range(nt):
            r = rows[i][k][0]; soot[i * nt + k] = max(0., 1 - r / .115) ** .8 * .95 + .16 * max(0., mnoise.noise(Vector((vs[i * nt + k][0] * 7, vs[i * nt + k][1] * 7, seed + 9.))))
    fs = [(i * nt + k, i * nt + (k + 1) % nt, (i + 1) * nt + (k + 1) % nt, (i + 1) * nt + k) for i in range(len(rows) - 1) for k in range(nt)]
    fs.append(tuple((len(rows) - 1) * nt + k for k in range(nt))); fs.append(tuple(range(nt))[::-1])
    o = mesh(name, vs, fs, m_wax()); at = o.data.attributes.new('soot', 'FLOAT', 'POINT'); at.data.foreach_set('value', np.clip(soot, 0, 1).astype(np.float32)); return o, pool

def build(name):
    h, R, rp, lean, seed, nd = KIND[name]; rnd = random.Random(seed + 100)
    o, pool = wax_body(name, h, R, rp, lean, seed, nd)
    for i in range(3):                                           # beads and flakes shed around the foot
        a = rnd.uniform(3.4, 6.0); d = R + rnd.uniform(.11, .17); ball('bead', rnd.uniform(.016, .030), m_wax(True), (d * math.cos(a), d * math.sin(a), .008), (1, 1, .55))
    bx, by = lean; L = .165; cd = .060 * (1 if seed % 2 else -1)
    pts = [(bx, by, pool - .03), (bx + cd * .1, by, pool + .035), (bx + cd * .35, by - .004, pool + L * .62), (bx + cd * .95, by - .012, pool + L)]
    char = m_flat('char', (.012, .010, .009), .9, bump=.6, scale=60); rad = [.0235, .0215, .0205, .0150]
    sweep('wick', pts, rad, char, n=26, up=(0, 1, 0)); rough_up(bake(bpy.data.objects['wick']), .0060, 26, 3, 1.)
    ball('ember', .0205, m_flat('ash', (.10, .085, .075), .95, bump=.6, scale=70), pts[-1], (1, 1, .9), 16)
    return pts[-1], (bx, by, pool)

if __name__ == '__main__':
    for name in KIND:
        if want(name):
            stage(TILT, fill=.45, fill_col=HONEY); tip, pool = build(name); h = KIND[name][0]
            view(W, H, PPU, (0, .0), TILT, aim_z=.93); passes(name, 384)
            note(name, wick=project(tip), base=project((0, 0, 0)), pool=project(pool), height=h, radius=KIND[name][1], order='a tall, b middle, c stub')
        if want(name + '_glow'):
            stage(TILT, env=0.); tip, pool = build(name); view(W, H, PPU, (0, .0), TILT, aim_z=.93)
            for o in [o for o in bpy.data.objects if o.type == 'LIGHT']: bpy.data.objects.remove(o)
            for m in bpy.data.materials:                        # hot wax carries light further than cold wax
                if m.name.startswith('wax'): m.node_tree.nodes['COLD'].outputs[0].default_value = 0; m.node_tree.nodes['BEAUTY'].inputs['Subsurface Scale'].default_value = .34; m.node_tree.nodes['BEAUTY'].inputs['Subsurface Radius'].default_value = (1., .62, .34); m.node_tree.nodes['BEAUTY'].inputs['Coat Weight'].default_value = 0; m.node_tree.nodes['BEAUTY'].inputs['Specular IOR Level'].default_value = .12
            bpy.context.scene.world.node_tree.nodes['Background'].inputs[1].default_value = 0 if 'Background' in bpy.context.scene.world.node_tree.nodes else 0
            fx, fy, fz = tip; point((fx, fy, fz + .085), 1.9, .045, (1, .50, .17)); point((fx, fy, fz + .20), 1.3, .06, (1, .58, .22))
            render(name + '_glow_b', spp=spp(512)); note(name + '_glow', blend='additive over ' + name)

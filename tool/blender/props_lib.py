"""Shared toolkit for the CHUMBO props: studio rig, aged materials, modelling helpers, pass rendering.

Every props_*.py script runs as
    blender.exe -b --factory-startup -P tool/blender/props_x.py -- [draft] [only=a,b] [spp=N]
and writes build/raw/<name>_{b,n,r,s}.npy (beauty, normal, roughness, shadow). tool/pack_props.py turns those into .webp.
"""
import os, sys
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
import lib
import json, random
from mathutils import Matrix, noise as mnoise

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
TEX = os.path.join(ROOT, 'build', 'props_tex')          # art drawn by props_art.py
META = os.path.join(OUT, 'props_meta'); os.makedirs(META, exist_ok=True)
ONLY = next((a[5:].split(',') for a in ARGS if a.startswith('only=')), None)
SPP = next((int(a[4:]) for a in ARGS if a.startswith('spp=')), None)
FAST = 'fast' in ARGS                                   # beauty pass only, for look development

def want(name): return ONLY is None or name in ONLY

# ---------------------------------------------------------------- scene and light
COLD, HONEY = (.62, .78, 1), (1, .84, .66)

def stage(tilt=28., env=1., key=1., fill=1., mirror=False, fill_col=COLD, lift=0.):
    """Fresh scene with the props rig. Light comes from the top of the image (+Y): warm key, weak cold fill.
    Reflections come from a painted room (soft panels and candle sparkles) instead of raw lamp rectangles,
    so metals get gradients rather than clipped stripes. fill_col=HONEY is for wax: blue light on honey-coloured wax adds up to grey.
    lift: degrees the painted room leans over the object; flat metal seen from straight above mirrors the empty zenith otherwise."""
    sc = reset(); lib_draft()
    sc.cycles.film_transparent_glass = True; sc.cycles.film_transparent_roughness = .25
    sc.cycles.max_bounces = 14; sc.cycles.transmission_bounces = 12; sc.cycles.transparent_max_bounces = 16
    sc.cycles.glossy_bounces = 5; sc.cycles.diffuse_bounces = 4
    sc.cycles.caustics_reflective = False; sc.cycles.caustics_refractive = False
    sc.cycles.sample_clamp_indirect = 6; sc.cycles.blur_glossy = .3
    sc.cycles.use_adaptive_sampling = True; sc.cycles.adaptive_threshold = .012
    sc.render.use_persistent_data = True
    for o in (area((.9, 5.2, 6.4), 4.2, 620 * key, (1, .925, .82), size_y=2.4),
              area((-4.5, 4.2, 5.5), 2.2, 120 * key, (1, .86, .70)),
              area((0, -6.5, 3.8), 7, 95 * fill, fill_col, size_y=1.6)):
        o.visible_glossy = False; o.visible_transmission = False
    sky(env, fill_col, lift)
    return sc

def lib_draft():
    lib.DRAFT = False   # sample counts are chosen here, not divided by the library

SOFT = [  # direction, half-size (u, v), softness, colour, strength
    ((.10, .60, .79), (.52, .20), .16, (1, .93, .83), 4.6),     # key panel, beyond the object
    ((-.10, .93, .36), (.95, .055), .06, (1, .87, .70), 3.4),   # low strip near the horizon
    ((-.86, .30, .42), (.10, .30), .10, (1, .80, .58), 1.7),    # side rim, left
    ((.88, .24, .40), (.08, .26), .10, (1, .84, .66), 1.3),     # side rim, right
    ((0, -.88, .47), (.75, .13), .18, (.45, .66, 1), .55),      # cold fill, owner side
]
SPARK = [((-.45, .78, .44), 5200, 9.), ((.52, .72, .46), 5200, 8.), ((.02, .34, .94), 1500, 1.6), ((-.70, -.30, .65), 5200, 3.5), ((.62, -.42, .66), 5200, 2.6)]

def sky(gain=1., fill_col=COLD, lift=0.):
    lean = lambda d: (d[0], d[1] * math.cos(math.radians(lift)) - d[2] * math.sin(math.radians(lift)), d[1] * math.sin(math.radians(lift)) + d[2] * math.cos(math.radians(lift)))
    w = bpy.context.scene.world; t = w.node_tree; t.nodes.clear(); w.cycles.sampling_method = 'NONE'
    s = NT.__new__(NT); s.t = t
    d = s.n('TexCoord').outputs['Generated']
    d = s.n('VectorMath', operation='NORMALIZE', i_0=d).outputs[0]
    sep = s.n('SeparateXYZ', i_0=d)
    up = sep.outputs[2]
    # Ceiling / wall gradient over a dark table
    base = s.ramp(s.math('ADD', s.math('MULTIPLY', up, .5), .5), [(.0, (.012, .010, .009)), (.49, (.020, .015, .012)), (.53, (.085, .058, .040)), (.75, (.050, .042, .038)), (1., (.075, .068, .062))])
    out = base
    for (dr, (hu, hv), soft, col, st) in SOFT:
        if dr[1] < -.5 and fill_col != COLD: col = tuple(c * .62 for c in fill_col)
        v = Vector(lean(dr)).normalized(); u = v.cross(Vector((0, 0, 1))).normalized(); q = u.cross(v)
        du = s.math('ABSOLUTE', s.n('VectorMath', operation='DOT_PRODUCT', i_0=d, i_1=tuple(u)).outputs['Value'])
        dv = s.math('ABSOLUTE', s.n('VectorMath', operation='DOT_PRODUCT', i_0=d, i_1=tuple(q)).outputs['Value'])
        fr = s.n('VectorMath', operation='DOT_PRODUCT', i_0=d, i_1=tuple(v)).outputs['Value']
        def fall(x, h):
            m = s.n('MapRange', interpolation_type='SMOOTHERSTEP', i_0=x); m.inputs[1].default_value = h - soft; m.inputs[2].default_value = h + soft
            m.inputs[3].default_value = 1.; m.inputs[4].default_value = 0.; return m.outputs[0]
        k = s.math('MULTIPLY', s.math('MULTIPLY', fall(du, hu), fall(dv, hv)), s.math('GREATER_THAN', fr, 0.))
        out = s.n('VectorMath', operation='MULTIPLY_ADD', i_0=s.n('CombineXYZ', i_0=k, i_1=k, i_2=k).outputs[0], i_1=tuple(c * st for c in col), i_2=out).outputs[0]
    for dr, p, st in SPARK:
        v = Vector(dr).normalized()
        k = s.math('POWER', s.math('MAXIMUM', s.n('VectorMath', operation='DOT_PRODUCT', i_0=d, i_1=tuple(v)).outputs['Value'], 0.), p)
        out = s.n('VectorMath', operation='MULTIPLY_ADD', i_0=s.n('CombineXYZ', i_0=k, i_1=k, i_2=k).outputs[0], i_1=(st, st * .62, st * .28), i_2=out).outputs[0]
    lp = s.n('LightPath')
    col = s.mix(lp.outputs['Is Diffuse Ray'], out, (.085, .088, .098))
    bg = s.n('Background', i_0=col); bg.inputs[1].default_value = gain
    s.link(bg, s.n('OutputWorld').inputs[0])

# ---------------------------------------------------------------- materials
class PM(NT):
    """Node builder with weathering masks. Object coordinates get a per-object offset so parts never share a pattern."""
    def co(s, scale=(1, 1, 1), rot=(0, 0, 0), rnd=True):
        v = s.n('TexCoord').outputs['Object']
        if rnd:
            o = s.n('VectorMath', operation='SCALE', i_0=(7.3, -4.1, 5.7)); s.link(s.n('ObjectInfo').outputs['Random'], o.inputs['Scale'])
            v = s.n('VectorMath', operation='ADD', i_0=v, i_1=o.outputs[0]).outputs[0]
        return s.n('Mapping', i_Vector=v, i_Scale=scale, i_Rotation=rot).outputs[0]
    def ao(s, dist=.12, samples=8, inside=False):
        n = s.n('AmbientOcclusion', samples=samples, inside=inside); n.inputs['Distance'].default_value = dist; return n.outputs['AO']
    def cavity(s, dist=.12, lo=.35, hi=.85):
        """1 deep in crevices, 0 on open surfaces."""
        return s.ramp(s.ao(dist), [(lo, 1.), (hi, 0.)])
    def convex(s, radius=.02, lo=.90, hi=.99):
        b = s.n('Bevel', samples=8, i_Radius=radius); g = s.n('NewGeometry')
        d = s.n('VectorMath', operation='DOT_PRODUCT', i_0=b.outputs[0], i_1=g.outputs['Normal'])
        return s.ramp(d.outputs['Value'], [(lo, 1.), (hi, 0.)])
    def point(s, lo=.52, hi=.60):
        """Pointiness: only useful on dense meshes."""
        return s.ramp(s.n('NewGeometry').outputs['Pointiness'], [(lo, 0.), (hi, 1.)])
    def scratches(s, scale=10., width=.02, density=.5, rot=.4, stretch=22., rnd=True):
        """Hairline scratches: iso-lines of a stretched noise, broken up by a second one. The Mapping node scales before it
        rotates, so the turn needs a node of its own: with a single one every scratch stays parallel to x."""
        a = s.noise(s.n('Mapping', i_Vector=s.co((1, 1, 1), (0, 0, rot), rnd), i_Scale=(1, stretch, 1)).outputs[0], scale / 8, 2, .5, .3)
        k = s.ramp(s.math('ABSOLUTE', s.math('SUBTRACT', a, .5)), [(0., 1.), (width, 0.)])
        return s.math('MULTIPLY', k, s.ramp(s.noise(s.co((1.7, 1.1, 1.3), (0, 0, rot), rnd), scale * .7, 3, .6), [(1 - density - .06, 0.), (1 - density + .06, 1.)]))
    def add(s, *v):
        r = v[0]
        for x in v[1:]: r = s.math('ADD', r, x)
        return r
    def mul(s, *v):
        r = v[0]
        for x in v[1:]: r = s.math('MULTIPLY', r, x)
        return r
    def sat(s, v): return s.math('MINIMUM', s.math('MAXIMUM', v, 0.), 1.)
    def fin(s, color, rough=.5, metal=0., normal=None, coat=0., coat_rough=.1, trans=0., ior=1.5, sss=0., sss_r=(1, .4, .15), sss_scale=.1,
            sheen=0., emit=None, emit_k=1., alpha=None, spec=.5, shadow_tint=None, aniso=0.):
        p = s.n('BsdfPrincipled'); I = p.inputs
        s.link(color, I['Base Color']); s.link(rough, I['Roughness']); s.link(metal, I['Metallic']); I['IOR'].default_value = ior
        s.link(spec, I['Specular IOR Level'])
        if normal is not None: s.link(normal, I['Normal'])
        s.link(coat, I['Coat Weight']); I['Coat Roughness'].default_value = coat_rough
        s.link(trans, I['Transmission Weight']); I['Sheen Weight'].default_value = sheen; I['Anisotropic'].default_value = aniso
        if sss: s.link(sss, I['Subsurface Weight']); I['Subsurface Radius'].default_value = sss_r; I['Subsurface Scale'].default_value = sss_scale
        if emit is not None: s.link(emit, I['Emission Color']); s.link(emit_k, I['Emission Strength'])
        if alpha is not None: s.link(alpha, I['Alpha'])
        out = s.n('OutputMaterial'); out.name = 'OUT'; last = p
        if shadow_tint is not None:   # light passes through the glass instead of leaving a solid shadow
            t = s.n('BsdfTransparent', i_0=shadow_tint); m = s.n('MixShader', i_0=s.n('LightPath').outputs['Is Shadow Ray'], i_1=p, i_2=t); last = m
        last.name = 'BEAUTY'
        ea = s.n('Emission'); ea.name = 'ALBEDO'; s.link(color, ea.inputs[0])
        vt = s.n('VectorTransform', vector_type='NORMAL', convert_from='WORLD', convert_to='CAMERA')
        s.link(normal if normal is not None else s.n('NewGeometry').outputs['Normal'], vt.inputs[0])
        ma = s.n('VectorMath', operation='MULTIPLY_ADD', i_0=vt.outputs[0], i_1=(.5, .5, -.5), i_2=(.5, .5, .5))
        en = s.n('Emission'); s.link(ma.outputs[0], en.inputs[0])
        cc = s.n('CombineColor'); s.link(rough, cc.inputs[0]); s.link(metal, cc.inputs[1])
        er = s.n('Emission'); s.link(cc.outputs[0], er.inputs[0])
        if alpha is not None:
            tr = s.n('BsdfTransparent')
            en = s.n('MixShader', i_0=alpha, i_1=tr, i_2=en); er = s.n('MixShader', i_0=alpha, i_1=tr, i_2=er)
        en.name = 'NORMAL'; er.name = 'ROUGH'
        s.t.links.new(last.outputs[0], out.inputs[0])
        return s.m

def lerp3(a, b, k): return tuple(x + (y - x) * k for x, y in zip(a, b))

def m_brass(name='brass', base=(.70, .455, .165), dark=(.105, .056, .024), bright=(.98, .80, .47), rough=.24, tarnish=.7, grime=.9, verd=.35, radius=.018, wear=.9, bump=.12, brush=None, dents=.0):
    s = PM(name); c = s.co()
    big = s.noise(c, 3.1, 7, .62, .4); mid = s.noise(c, 11, 6, .66); fine = s.noise(c, 60, 4, .7)
    t = s.mul(s.ramp(s.add(s.mul(big, .65), s.mul(mid, .35)), [(.42, 0.), (.62, 1.)]), tarnish)
    cav = s.cavity(.10, .30, .80)
    col = s.mix(t, base, lerp3(base, dark, .72))
    col = s.mix(s.mul(cav, grime), col, tuple(v * .55 for v in dark))
    if verd: col = s.mix(s.mul(cav, s.ramp(mid, [(.50, 0.), (.60, 1.)]), verd), col, (.075, .165, .125))
    e = s.mul(s.convex(radius), s.ramp(s.add(s.mul(fine, .5), s.mul(mid, .5)), [(.36, .15), (.54, 1.)]), wear)
    sc = s.math('MAXIMUM', s.scratches(9, .018, .42, .5), s.scratches(14, .014, .35, -1.1))
    col = s.mix(s.math('MAXIMUM', e, s.mul(sc, .55)), col, bright)
    r = s.add(rough, s.mul(t, .20), s.mul(cav, .3), s.mul(s.ramp(fine, [(.3, 0.), (.7, 1.)]), .10), s.mul(sc, .06))
    if brush: r = s.add(r, s.mul(s.noise(s.co(brush), 26, 3, .6), .12))
    h = s.add(s.mul(mid, .5), s.mul(fine, .25), s.mul(sc, -.35), s.mul(big, dents * 6))
    if brush: h = s.add(h, s.mul(s.noise(s.co(brush), 30, 2, .5), .5))
    return s.fin(col, s.sat(r), 1., s.bump(h, bump, .02))

def m_steel(name='steel', base=(.46, .455, .45), dark=(.085, .080, .078), rough=.30, tarnish=.6, grime=.9, rust=.25, radius=.014, wear=.8, bump=.12, brush=None, bright=(.88, .86, .82)):
    s = PM(name); c = s.co()
    big = s.noise(c, 2.7, 7, .62, .5); mid = s.noise(c, 12, 6, .66); fine = s.noise(c, 70, 4, .7)
    t = s.mul(s.ramp(s.add(s.mul(big, .6), s.mul(mid, .4)), [(.40, 0.), (.64, 1.)]), tarnish)
    cav = s.cavity(.09, .30, .82)
    col = s.mix(t, base, lerp3(base, dark, .75)); col = s.mix(s.mul(cav, grime), col, tuple(v * .5 for v in dark))
    rm = s.mul(s.ramp(s.add(s.mul(mid, .55), s.mul(fine, .2), s.mul(cav, .32)), [(.50, 0.), (.62, 1.)]), rust)
    col = s.mix(rm, col, s.mix(fine, (.055, .018, .008), (.30, .105, .035)))
    e = s.mul(s.convex(radius), s.ramp(s.add(s.mul(fine, .5), s.mul(mid, .5)), [(.36, .1), (.55, 1.)]), wear)
    sc = s.math('MAXIMUM', s.scratches(9, .018, .45, .35), s.scratches(15, .013, .38, -.9))
    col = s.mix(s.math('MAXIMUM', e, s.mul(sc, .5)), col, bright)
    r = s.add(rough, s.mul(t, .22), s.mul(cav, .25), s.mul(rm, .4), s.mul(s.ramp(fine, [(.3, 0.), (.7, 1.)]), .10))
    if brush: r = s.add(r, s.mul(s.noise(s.co(brush), 26, 3, .6), .14))
    h = s.add(s.mul(mid, .4), s.mul(fine, .3), s.mul(sc, -.35), s.mul(rm, .5))
    if brush: h = s.add(h, s.mul(s.noise(s.co(brush), 30, 2, .5), .5))
    return s.fin(col, s.sat(r), s.math('SUBTRACT', 1., s.mul(rm, .85)), s.bump(h, bump, .02))

def m_iron(name='iron', rust=.6, base=(.115, .108, .108), rough=.42, radius=.022, wear=.9, pit=.45, dust=.25, bright=(.52, .49, .46), point=False, spot=1.):
    """Forged iron: dark skin, layered rust that lives in the cavities, bright steel where hands rub it."""
    s = PM(name); c = s.co()
    big = s.noise(c, 1.9 * spot, 7, .64, .8); mid = s.noise(c, 8 * spot, 8, .70, .3); fine = s.noise(c, 48, 5, .74)
    cav = s.cavity(.13, .30, .88)
    m = s.add(s.mul(big, .50), s.mul(mid, .36), s.mul(fine, .10), s.mul(cav, .16))
    lo = .66 - .30 * rust
    rm = s.ramp(m, [(lo, 0.), (lo + .085, 1.)]); halo = s.ramp(m, [(lo - .07, 0.), (lo + .02, 1.)])
    rc = s.mix(s.ramp(fine, [(.30, 0.), (.70, 1.)]), (.040, .013, .007), (.235, .080, .026))
    rc = s.mix(s.ramp(mid, [(.48, 0.), (.70, .85)]), rc, (.360, .150, .048))
    col = s.mix(s.ramp(mid, [(.35, 0.), (.7, 1.)]), base, tuple(v * .42 for v in base))
    col = s.mix(s.mul(halo, .75), col, (.060, .024, .013)); col = s.mix(rm, col, rc)
    col = s.mix(s.mul(cav, .8), col, (.014, .009, .007))
    ed = s.point(.515, .575) if point else s.convex(radius)
    e = s.mul(ed, s.ramp(s.add(s.mul(fine, .45), s.mul(mid, .55)), [(.38, .0), (.55, 1.)]), wear)
    col = s.mix(e, col, bright)
    met = s.sat(s.math('SUBTRACT', 1., s.math('SUBTRACT', s.mul(rm, .95), e)))
    r = s.sat(s.add(rough, s.mul(rm, .36), s.mul(fine, .12), s.mul(e, -.16), -.05))
    pits = s.ramp(s.noise(c, 30, 4, .6), [(.30, 0.), (.44, 1.)])
    h = s.add(s.mul(mid, .7), s.mul(fine, .45), s.mul(rm, .55), s.mul(pits, .5))
    return s.fin(col, r, met, s.bump(h, pit, .025))

def m_paint(name='paint', col=(.34, .022, .018), chips=.5, rough=.36, radius=.03, coat=.35, under=(.30, .285, .27), rust=.7, bump=.35, fade=.4):
    """Enamel over steel: chips along edges and in random flakes, with a rusty halo and raised paint lip."""
    s = PM(name); c = s.co()
    big = s.noise(c, 2.6, 6, .62, .5); mid = s.noise(c, 9, 8, .72, .2); fine = s.noise(c, 55, 4, .7)
    ed = s.convex(radius, .80, .985); cav = s.cavity(.10, .3, .85)
    m = s.add(s.mul(ed, .42), s.mul(mid, .50), s.mul(big, .28), s.mul(fine, .08))
    lo = .84 - .30 * chips
    k = s.ramp(m, [(lo, 0.), (lo + .022, 1.)]); halo = s.ramp(m, [(lo - .055, 0.), (lo, 1.)])
    pc = s.mix(s.mul(s.ramp(big, [(.38, 0.), (.66, 1.)]), fade), col, lerp3(col, (.25, .10, .07), .5))
    pc = s.mix(s.mul(s.ramp(mid, [(.35, 0.), (.75, 1.)]), .45), pc, tuple(v * .45 for v in col))
    pc = s.mix(s.mul(halo, rust), pc, (.070, .022, .010)); pc = s.mix(s.mul(cav, .8), pc, (.018, .006, .005))
    metal_c = s.mix(s.ramp(s.add(s.mul(fine, .5), s.mul(mid, .5)), [(.44, 0.), (.56, rust)]), under, (.165, .055, .020))
    sc = s.mul(s.scratches(9, .02, .5, .3), .6)
    out = s.mix(s.math('MAXIMUM', k, sc), pc, metal_c)
    kk = s.math('MAXIMUM', k, sc)
    r = s.sat(s.add(rough, s.mul(kk, .08), s.mul(fine, .16), s.mul(halo, .15), -.06))
    h = s.add(s.mul(kk, -1.1), s.mul(fine, .12), s.mul(mid, .15))
    return s.fin(out, r, s.mul(kk, .9), s.bump(h, bump, .02), coat=s.mul(s.math('SUBTRACT', 1., kk), coat), coat_rough=.18)

def m_wood(name='wood', dark=(.030, .010, .005), mid_=(.155, .052, .019), light=(.36, .150, .058), axis='X', scale=1.6, rough=.34, coat=.35, wear=.5, bump=.22, radius=.03, grime=.8):
    s = PM(name); k = {'X': (.14, 1, 1), 'Y': (1, .14, 1), 'Z': (1, 1, .14)}[axis]
    c = s.co(tuple(v * scale for v in k)); iso = s.co()
    warp = s.noise(c, 1.6, 4, .55, .6)
    rings = s.n('TexWave', wave_type='BANDS', bands_direction={'X': 'Y', 'Y': 'X', 'Z': 'X'}[axis], i_Vector=c, i_Scale=2.2, i_Distortion=9., i_Detail=4., i_Detail_Scale=1.2).outputs[1]
    pores = s.noise(s.co(tuple(v * scale for v in {'X': (.05, 1, 1), 'Y': (1, .05, 1), 'Z': (1, 1, .05)}[axis])), 48, 3, .7)
    g = s.add(s.mul(warp, .55), s.mul(rings, .45))
    col = s.ramp(g, [(.26, dark), (.50, mid_), (.80, light)])
    col = s.mix(s.ramp(pores, [(.35, .8), (.50, 0.)]), col, tuple(v * .35 for v in dark))
    fine = s.noise(iso, 40, 4, .7); big = s.noise(iso, 3, 5, .6); cav = s.cavity(.10, .3, .85)
    col = s.mix(s.mul(s.ramp(big, [(.5, 0.), (.72, 1.)]), .5), col, tuple(v * .55 for v in mid_))
    col = s.mix(s.mul(cav, grime), col, (.010, .005, .003))
    e = s.mul(s.convex(radius, .84, .985), s.ramp(fine, [(.38, .1), (.58, 1.)]), wear)
    col = s.mix(e, col, tuple(min(1, v * 1.55) for v in light))
    r = s.sat(s.add(rough, s.mul(pores, .22), s.mul(s.ramp(big, [(.35, 0.), (.7, 1.)]), .16), s.mul(cav, .2), -.08))
    return s.fin(col, r, 0., s.bump(s.add(pores, s.mul(fine, .2)), bump, .02), coat=coat, coat_rough=.16)

def m_glass(name='glass', tint=(1, 1, 1), rough=.0, ior=1.47, dirt=.35, scratch=.3, shadow=None, shine=2.2):
    s = PM(name); c = s.co()
    big = s.noise(c, 3.2, 6, .62, .6); fine = s.noise(c, 34, 5, .72)
    sm = s.mul(s.ramp(s.add(s.mul(big, .7), s.mul(fine, .3)), [(.46, 0.), (.70, 1.)]), dirt)
    sc = s.mul(s.scratches(10, .012, .35, .7), scratch)
    p = s.n('BsdfGlass', i_0=tint, i_IOR=ior); s.link(s.sat(s.add(rough, s.mul(sm, .22), s.mul(sc, .25))), p.inputs['Roughness'])
    p = gloss(s, p, shine)
    dirtb = s.n('BsdfDiffuse', i_0=(.55, .50, .42)); f = s.sat(s.add(s.mul(sm, .16), s.mul(sc, .25), s.mul(s.cavity(.07, .3, .9), .22 * dirt)))
    m = s.n('MixShader', i_0=f, i_1=p, i_2=dirtb)
    t = s.n('BsdfTransparent', i_0=shadow or lerp3(tint, (1, 1, 1), .25))
    b = s.n('MixShader', i_0=s.n('LightPath').outputs['Is Shadow Ray'], i_1=m, i_2=t); b.name = 'BEAUTY'
    helper(s, tint, .06, 0.); return s.m

def gloss(s, sh, k=2.2, rough=.015):
    """Adds k extra Fresnel reflections: table-top glass reads by its highlights, and the painted room is dimmer than real lamps."""
    if not k: return sh
    f = s.n('LayerWeight'); f.inputs[0].default_value = .32; c = s.mul(f.outputs['Fresnel'], k); g = s.n('BsdfGlossy', i_0=s.n('CombineColor', i_0=c, i_1=c, i_2=c).outputs[0], i_Roughness=rough)
    return s.n('AddShader', i_0=sh, i_1=g)

def helper(s, color, rough, metal, normal=None):
    """ALBEDO / NORMAL / ROUGH outputs for materials that build their own beauty shader (node named BEAUTY)."""
    out = s.n('OutputMaterial'); out.name = 'OUT'
    ea = s.n('Emission'); ea.name = 'ALBEDO'; s.link(color, ea.inputs[0])
    vt = s.n('VectorTransform', vector_type='NORMAL', convert_from='WORLD', convert_to='CAMERA'); s.link(normal if normal is not None else s.n('NewGeometry').outputs['Normal'], vt.inputs[0])
    ma = s.n('VectorMath', operation='MULTIPLY_ADD', i_0=vt.outputs[0], i_1=(.5, .5, -.5), i_2=(.5, .5, .5))
    en = s.n('Emission'); en.name = 'NORMAL'; s.link(ma.outputs[0], en.inputs[0])
    cc = s.n('CombineColor'); s.link(rough, cc.inputs[0]); s.link(metal, cc.inputs[1])
    er = s.n('Emission'); er.name = 'ROUGH'; s.link(cc.outputs[0], er.inputs[0])
    s.t.links.new(s.t.nodes['BEAUTY'].outputs[0], out.inputs[0])

def m_flat(name, col, rough=.6, metal=0., bump=.1, scale=26., var=.35, **kw):
    s = PM(name); c = s.co(); n = s.noise(c, scale, 5, .6); big = s.noise(c, 3, 5, .6); cav = s.cavity(.08, .3, .85)
    k = s.mix(s.mul(s.ramp(big, [(.35, 0.), (.7, 1.)]), var), col, tuple(v * .4 for v in col)); k = s.mix(s.mul(cav, .7), k, tuple(v * .2 for v in col))
    return s.fin(k, s.sat(s.add(rough, s.mul(n, .16), -.08)), metal, s.bump(n, bump, .02), **kw)

def image(s, path, vec=None, raw=False, ext='CLIP', interp='Cubic'):
    im = bpy.data.images.load(path, check_existing=True)
    if raw: im.colorspace_settings.name = 'Non-Color'
    n = s.n('TexImage', image=im, interpolation=interp, extension=ext)
    if vec is not None: s.link(vec, n.inputs[0])
    return n

# ---------------------------------------------------------------- geometry
class Group:
    """Parents everything created inside the block to one empty."""
    def __init__(s, loc=(0, 0, 0), rot=(0, 0, 0), scale=1., name='g'): s.a = (loc, rot, scale, name)
    def __enter__(s):
        s.before = set(o.name for o in bpy.data.objects); return s
    def __exit__(s, *e):
        loc, rot, sc, name = s.a; g = bpy.data.objects.new(name, None); bpy.context.scene.collection.objects.link(g)
        g.location = loc; g.rotation_euler = rot; g.scale = (sc,) * 3 if not isinstance(sc, tuple) else sc; s.obj = g
        s.items = [o for o in bpy.data.objects if o.name not in s.before and o is not g]
        for o in s.items:
            if o.parent is None: o.parent = g

def mesh(name, vs, fs, mat=None, smooth=True, **kw):
    me = bpy.data.meshes.new(name); me.from_pydata([tuple(v) for v in vs], [], fs); me.update(); me.validate()
    return _add(bpy.data.objects.new(name, me), mat, smooth=smooth, **kw)

def spline(pts, n=60, closed=False):
    """Catmull-Rom through pts of any dimension, resampled evenly along its first three axes."""
    P = np.array(pts, float); L = len(P); segs = L if closed else L - 1; out = []
    g = lambda i: P[i % L] if closed else P[min(max(i, 0), L - 1)]
    for i in range(segs):
        p0, p1, p2, p3 = g(i - 1), g(i), g(i + 1), g(i + 2)
        for t in np.linspace(0, 1, 24, endpoint=False):
            out.append(.5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3))
    if not closed: out.append(P[-1])
    out = np.array(out); q = np.vstack([out, out[:1]]) if closed else out
    d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(q[:, :3], axis=0), axis=1))]
    u = np.linspace(0, d[-1], n, endpoint=not closed)
    return np.stack([np.interp(u, d, q[:, k]) for k in range(q.shape[1])], 1)

def sweep(name, pts, rad, mat, seg=20, power=2., up=(0, 0, 1), closed=False, n=None, flat=False, **kw):
    """Tube along pts. rad: scalar, (side, up) or one per point. power > 2 squares the section (superellipse)."""
    P = np.array(pts, float); R = np.array(rad, float)
    if R.ndim == 0: R = np.full((len(P), 2), float(rad))
    elif R.ndim == 1 and len(R) == 2 and len(P) != 2: R = np.tile(R, (len(P), 1))
    elif R.ndim == 1: R = np.stack([R, R], 1)
    if n:
        a = spline(np.hstack([P, R]), n, closed); P, R = a[:, :3], np.maximum(a[:, 3:], 1e-4)
    N = len(P); T = np.empty_like(P)
    for i in range(N):
        a, b = (P[(i - 1) % N], P[(i + 1) % N]) if closed else (P[max(i - 1, 0)], P[min(i + 1, N - 1)])
        T[i] = (b - a) / max(np.linalg.norm(b - a), 1e-9)
    U = np.array(up, float); vs = []; th = np.linspace(0, 2 * math.pi, seg, endpoint=False)
    cx = np.sign(np.cos(th)) * np.abs(np.cos(th)) ** (2 / power); cy = np.sign(np.sin(th)) * np.abs(np.sin(th)) ** (2 / power)
    for i in range(N):
        s_ = np.cross(U, T[i]); s_ /= max(np.linalg.norm(s_), 1e-6); u = np.cross(T[i], s_)
        vs += [P[i] + s_ * cx[k] * R[i, 0] + u * cy[k] * R[i, 1] for k in range(seg)]
    fs = []
    for i in range(N if closed else N - 1):
        j = (i + 1) % N
        fs += [(i * seg + k, i * seg + (k + 1) % seg, j * seg + (k + 1) % seg, j * seg + k) for k in range(seg)]
    if not closed: fs += [tuple(range(seg))[::-1], tuple((N - 1) * seg + k for k in range(seg))]
    o = mesh(name, vs, fs, mat, smooth=not flat, **kw)
    e = o.modifiers.new('es', 'EDGE_SPLIT'); e.split_angle = math.radians(40); return o

def ring(name, R, r, mat, loc=(0, 0, 0), rot=(0, 0, 0), power=2., seg=96, sec=20, arc=None, rz=None, **kw):
    """Torus, or an arc of one: arc=(start, end) in degrees."""
    a0, a1 = (0, 360) if arc is None else arc
    th = np.radians(np.linspace(a0, a1, seg, endpoint=arc is not None))
    o = sweep(name, [(R * math.cos(t), R * math.sin(t), 0) for t in th], (r, rz or r), mat, seg=sec, power=power, closed=arc is None, **kw)
    o.location = loc; o.rotation_euler = rot; return o

def bake(ob):
    """Applies all modifiers."""
    bpy.context.view_layer.update()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get())); ob.modifiers.clear(); ob.data = me; return ob

def join(name, obs):
    """Joins baked objects (keeps transforms and materials)."""
    bm = bmesh.new(); mats = []
    for o in obs:
        bake(o); me = o.data.copy(); me.transform(o.matrix_basis); idx = []
        for m in me.materials:
            if m not in mats: mats.append(m)
            idx.append(mats.index(m))
        b2 = len(bm.faces); bm.from_mesh(me); bm.faces.ensure_lookup_table()
        for f in bm.faces[b2:]: f.material_index = idx[f.material_index] if idx else 0
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    for m in mats: me.materials.append(m)
    for o in obs: bpy.data.objects.remove(o)
    o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); return o

def fuse(ob, voxel=.012, smooth=4, factor=.5):
    """Voxel remesh plus smoothing: welds parts into one forged/cast body."""
    m = ob.modifiers.new('r', 'REMESH'); m.mode = 'VOXEL'; m.voxel_size = voxel; m.use_smooth_shade = True
    if smooth: k = ob.modifiers.new('s', 'SMOOTH'); k.iterations = smooth; k.factor = factor
    mats = list(ob.data.materials); bake(ob)
    if not ob.data.materials:
        for x in mats[:1]: ob.data.materials.append(x)
    for p in ob.data.polygons: p.use_smooth = True
    return ob

def rough_up(ob, amp=.01, freq=4., octaves=4, seed=0., axis=None):
    """Fractal displacement along the vertex normals (needs a dense mesh)."""
    me = ob.data; off = Vector((seed * 3.1, seed * -1.7, seed * 2.3))
    for v in me.vertices:
        d = mnoise.fractal(v.co * freq + off, 1., 2., octaves) * amp
        v.co += (v.normal if axis is None else Vector(axis)) * d
    me.update(); return ob

def dense(ob, levels=2, simple=True):
    m = ob.modifiers.new('sd', 'SUBSURF'); m.subdivision_type = 'SIMPLE' if simple else 'CATMULL_CLARK'; m.levels = m.render_levels = levels; return bake(ob)

def cut(ob, *tools, op='DIFFERENCE', keep=False):
    for t in tools:
        m = ob.modifiers.new('c', 'BOOLEAN'); m.operation = op; m.object = t; m.solver = 'EXACT'
    bake(ob)
    if not keep:
        for t in tools: bpy.data.objects.remove(t)
    return ob

def cyl(name, r, z0, z1, mat, loc=(0, 0, 0), rot=(0, 0, 0), ch=.012, seg=64, inner=0., rnd=3, **kw):
    """Cylinder along local Z with rounded edges."""
    p = [(inner, z0)] if not inner else [(inner, z0 + ch * .4)]
    for a, (rr, zz) in enumerate(((r - ch, z0 + ch), (r - ch, z1 - ch))):
        for k in range(rnd + 1):
            t = (k / rnd - 1 + a) * math.pi / 2; p.append((rr + ch * math.cos(t), zz + ch * math.sin(t)))
    p.append((inner, z1) if not inner else (inner, z1 - ch * .4))
    if inner: p.append(p[0])
    return lathe(name, p, mat, loc, rot, seg=seg, **kw)

def turned(name, prof, mat, n=90, **kw):
    """Lathe with a smooth Catmull-Rom profile. prof: (height, radius)."""
    q = spline([(h, r, 0) for h, r in prof], n); return lathe(name, [(max(r, 0), h) for h, r, _ in q], mat, **kw)

def ball(name, r, mat, loc=(0, 0, 0), scale=(1, 1, 1), seg=40):
    o = lathe(name, [(r * math.sin(t), -r * math.cos(t)) for t in np.linspace(0, math.pi, seg // 2)], mat, loc, seg=seg); o.scale = scale; return o

def grid(name, w, h, nx, ny, mat, fn, uv=True, **kw):
    """Sheet: fn(x, y) -> (x, y, z), UV 0..1."""
    xs = np.linspace(-w / 2, w / 2, nx); ys = np.linspace(-h / 2, h / 2, ny)
    vs = [fn(x, y) for y in ys for x in xs]; fs = [(j * nx + i, j * nx + i + 1, (j + 1) * nx + i + 1, (j + 1) * nx + i) for j in range(ny - 1) for i in range(nx - 1)]
    o = mesh(name, vs, fs, mat, **kw); add_uv(o, [((i % nx) / (nx - 1), (i // nx) / (ny - 1)) for i in range(nx * ny)]); return o

def add_uv(o, uvs):
    l = o.data.uv_layers.new(name='uv')
    for lp in o.data.loops: l.data[lp.index].uv = uvs[lp.vertex_index]

# ---------------------------------------------------------------- passes
def view(w, h, ppu, center=(0, 0), tilt=28., aim_z=0.):
    sc = bpy.context.scene
    if sc.camera: bpy.data.objects.remove(sc.camera)
    ortho(w, h, ppu, center, tilt, 20, aim_z)
    sc['v'] = json.dumps(dict(w=w, h=h, ppu=ppu, center=center, tilt=tilt, aim_z=aim_z))

def project(p):
    """World point -> pixel in the current view."""
    v = json.loads(bpy.context.scene['v']); a = math.radians(v['tilt'])
    x = p[0] - v['center'][0]; y = (p[1] - v['center'][1]) * math.cos(a) + (p[2] - v['aim_z']) * math.sin(a)
    return [round((x + v['w'] / 2) * v['ppu'], 1), round((v['h'] / 2 - y) * v['ppu'], 1)]

def note(name, **kw):
    v = json.loads(bpy.context.scene['v'])
    d = dict(size=[round(v['w'] * v['ppu']), round(v['h'] * v['ppu'])], units=[v['w'], v['h']], pxPerUnit=round(v['ppu'], 2), tilt=v['tilt']); d.update(kw)
    json.dump(d, open(os.path.join(META, name + '.json'), 'w'))

def spp(n):
    if SPP: return SPP
    return max(16, n // 8) if DRAFT else n

def passes(name, n=256, nr=True, shadow=True, sh_soft=1., flat=False):
    """Beauty, normal, roughness and ground shadow for the current view. flat: shadow light straight overhead, for pieces that turn or tile."""
    sc = bpy.context.scene
    render(name + '_b', spp=spp(n))
    if FAST: return
    if nr:
        render(name + '_n', 'NORMAL', max(16, spp(n) // 8)); render(name + '_r', 'ROUGH', max(16, spp(n) // 8))
    if shadow: ground_shadow(name, sh_soft, flat)

def ground_shadow(name, soft=1., flat=False):
    """Occlusion the object leaves on the table: broad overhead light plus dome, object hidden from the camera."""
    sc = bpy.context.scene; set_mode('BEAUTY'); keep = (sc.render.resolution_x, sc.render.resolution_y)
    old = [o for o in sc.collection.all_objects if o.type == 'LIGHT']
    vis = [o for o in sc.collection.all_objects if o.type in ('MESH', 'CURVE', 'FONT')]
    for o in old: o.hide_render = True
    for o in vis: o.visible_camera = False
    g = box('ground', (30, 30, .02), (0, 0, -.0105), None, 0)
    s = PM('ground'); d = s.n('BsdfDiffuse', i_0=(1, 1, 1)); d.name = 'BEAUTY'; helper(s, (1, 1, 1), 1., 0.); g.data.materials.append(s.m)
    w = sc.world.node_tree; out = [n for n in w.nodes if n.type == 'OUTPUT_WORLD'][0]; prev = out.inputs[0].links[0].from_socket
    bg = w.nodes.new('ShaderNodeBackground'); bg.inputs[0].default_value = (1, 1, 1, 1); bg.inputs[1].default_value = .55; w.links.new(bg.outputs[0], out.inputs[0])
    if flat: l = bpy.data.lights.new('shkey', 'SUN'); l.energy = 2.; l.angle = math.radians(60 * soft); k = bpy.data.objects.new('shkey', l); sc.collection.objects.link(k)
    else: k = area((0, 3.4, 6.5), 3.2 * soft, 330); k.name = 'shkey'
    sc.render.resolution_x = keep[0] // 4; sc.render.resolution_y = keep[1] // 4
    bounces = sc.cycles.max_bounces; sc.cycles.max_bounces = 0 if not any(m.name.startswith('glass') for m in bpy.data.materials) else 2
    render(name + '_s', spp=128 if DRAFT else 512)
    for o in vis: o.hide_render = True
    render(name + '_s0', spp=64)
    for o in vis: o.hide_render = False; o.visible_camera = True
    for o in old: o.hide_render = False
    bpy.data.objects.remove(g); bpy.data.objects.remove(k); w.links.new(prev, out.inputs[0]); w.nodes.remove(bg)
    sc.cycles.max_bounces = bounces; sc.render.resolution_x, sc.render.resolution_y = keep

_add = lib._add

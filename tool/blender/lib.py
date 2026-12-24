"""Shared procedural materials, geometry helpers and pass rendering."""
import bpy, bmesh, math, os, sys
import numpy as np
from mathutils import Vector

OUT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', 'build', 'raw'))
os.makedirs(OUT, exist_ok=True)
ARGS = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
DRAFT = 'draft' in ARGS

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'
    try:
        pr = bpy.context.preferences.addons['cycles'].preferences
        pr.compute_device_type = 'HIP'
        pr.get_devices()
        gpu = False
        for d in pr.devices:
            d.use = d.type == 'HIP'
            gpu |= d.use
        if gpu: sc.cycles.device = 'GPU'
        print('DEVICE', 'GPU' if gpu else 'CPU')
    except Exception as e:
        print('CPU render', e)
    sc.cycles.use_denoising = True
    sc.cycles.max_bounces = 6
    sc.view_settings.view_transform = 'Raw'
    w = bpy.data.worlds.new('w'); sc.world = w
    w.use_nodes = True
    bg = w.node_tree.nodes.get('Background') or w.node_tree.nodes.new('ShaderNodeBackground')
    bg.inputs[0].default_value = (0, 0, 0, 1)
    return sc

def world(color, strength=1.0):
    bg = bpy.context.scene.world.node_tree.nodes['Background']
    bg.inputs[0].default_value = (*color, 1); bg.inputs[1].default_value = strength

# ---------------------------------------------------------------- materials
class NT:
    def __init__(s, name):
        s.m = bpy.data.materials.new(name); s.m.use_nodes = True
        s.t = s.m.node_tree; s.t.nodes.clear()
    def n(s, kind, **kw):
        node = s.t.nodes.new('ShaderNode' + kind)
        for k, v in kw.items():
            if k.startswith('i_'):
                key = k[2:]
                key = int(key) if key.isdigit() else key.replace('_', ' ')
                s.link(v, node.inputs[key])
            else: setattr(node, k, v)
        return node
    def link(s, v, sock):
        if isinstance(v, bpy.types.NodeSocket): s.t.links.new(v, sock)
        elif isinstance(v, bpy.types.Node): s.t.links.new(v.outputs[0], sock)
        elif isinstance(v, tuple) and len(v) == 3 and sock.type == 'RGBA': sock.default_value = (*v, 1)
        else: sock.default_value = v
    def coord(s, scale=(1, 1, 1), kind='Object', rot=(0, 0, 0), loc=(0, 0, 0)):
        return s.n('Mapping', i_Vector=s.n('TexCoord').outputs[kind], i_Scale=scale, i_Rotation=rot, i_Location=loc)
    def noise(s, vec, scale=5., detail=6., rough=.55, dist=0.):
        return s.n('TexNoise', i_Vector=vec, i_Scale=scale, i_Detail=detail, i_Roughness=rough, i_Distortion=dist).outputs[0]
    def ramp(s, fac, stops):
        r = s.n('ValToRGB', i_0=fac); e = r.color_ramp.elements
        while len(e) < len(stops): e.new(.5)
        for el, (p, c) in zip(e, stops):
            el.position = p; el.color = (*c, 1) if isinstance(c, tuple) else (c, c, c, 1)
        return r.outputs[0]
    def mix(s, f, a, b, mode='MIX'):
        n = s.n('Mix', data_type='RGBA', blend_type=mode)
        s.link(f, n.inputs[0]); s.link(a, n.inputs[6]); s.link(b, n.inputs[7])
        return n.outputs[2]
    def math(s, op, a, b=0.):
        n = s.n('Math', operation=op); s.link(a, n.inputs[0]); s.link(b, n.inputs[1]); return n.outputs[0]
    def bump(s, h, strength=.3, dist=.05, normal=None):
        n = s.n('Bump', i_Strength=strength, i_Distance=dist, i_Height=h)
        if normal is not None: s.link(normal, n.inputs['Normal'])
        return n.outputs[0]
    def edge(s, radius=.03):
        """1 on convex or concave edges, 0 on flats."""
        b = s.n('Bevel', samples=6, i_Radius=radius); g = s.n('NewGeometry')
        d = s.n('VectorMath', operation='DOT_PRODUCT', i_0=b.outputs[0], i_1=g.outputs['Normal'])
        return s.ramp(d.outputs['Value'], [(.82, 1.), (.985, 0.)])
    def done(s, color, rough=.5, metal=0., normal=None, coat=0., trans=0., emit=None, ior=1.45, sheen=0.):
        p = s.n('BsdfPrincipled')
        s.link(color, p.inputs['Base Color']); s.link(rough, p.inputs['Roughness']); s.link(metal, p.inputs['Metallic'])
        if normal is not None: s.link(normal, p.inputs['Normal'])
        p.inputs['Coat Weight'].default_value = coat; p.inputs['Coat Roughness'].default_value = .12
        p.inputs['Transmission Weight'].default_value = trans; p.inputs['IOR'].default_value = ior
        p.inputs['Sheen Weight'].default_value = sheen
        if emit:
            s.link(emit[0], p.inputs['Emission Color']); p.inputs['Emission Strength'].default_value = emit[1]
        out = s.n('OutputMaterial'); out.name = 'OUT'
        p.name = 'BEAUTY'
        ea = s.n('Emission'); ea.name = 'ALBEDO'; s.link(color, ea.inputs[0])
        vt = s.n('VectorTransform', vector_type='NORMAL', convert_from='WORLD', convert_to='CAMERA')
        s.link(normal if normal is not None else s.n('NewGeometry').outputs['Normal'], vt.inputs[0])
        ma = s.n('VectorMath', operation='MULTIPLY_ADD', i_0=vt.outputs[0], i_1=(.5, .5, -.5), i_2=(.5, .5, .5))
        en = s.n('Emission'); en.name = 'NORMAL'; s.link(ma.outputs[0], en.inputs[0])
        cc = s.n('CombineColor'); s.link(rough, cc.inputs[0]); s.link(metal, cc.inputs[1])
        er = s.n('Emission'); er.name = 'ROUGH'; s.link(cc.outputs[0], er.inputs[0])
        s.t.links.new(p.outputs[0], out.inputs[0])
        return s.m

def set_mode(mode):
    for m in bpy.data.materials:
        if m.node_tree and 'OUT' in m.node_tree.nodes:
            t = m.node_tree; t.links.new(t.nodes[mode].outputs[0], t.nodes['OUT'].inputs[0])

def metal(name, base, rough=.32, wear=(.62, .58, .52), wear_amt=.8, grime=.5, radius=.03, brushed=None, bump=.08):
    s = NT(name); c = s.coord()
    n = s.noise(c, 3.5, 8, .65); fine = s.noise(c, 28, 4, .7)
    vec = s.coord(brushed) if brushed else c
    br = s.noise(vec, 22, 3, .6)
    dark = tuple(x * .35 for x in base)
    col = s.mix(s.math('MULTIPLY', s.ramp(n, [(.42, 0.), (.68, 1.)]), grime), base, dark)
    e = s.math('MULTIPLY', s.edge(radius), s.ramp(fine, [(.38, 0.), (.56, 1.)]))
    scr = s.ramp(s.noise(s.coord((1, 14, 1), rot=(0, 0, .35)), 9, 2, .5), [(.70, 0.), (.735, .55)])
    w = s.math('MULTIPLY', s.math('MAXIMUM', e, scr), wear_amt)
    col = s.mix(w, col, wear)
    r = s.math('ADD', rough - .1, s.math('MULTIPLY', br, .22))
    return s.done(col, r, 1., s.bump(s.math('ADD', br, s.math('MULTIPLY', fine, .4)), bump, .02))

def wood(name, dark, mid, light, scale=1., axis='X', rough=.38, coat=.35, wear=.4, bump=.25):
    s = NT(name)
    st = (.16, 1, 1) if axis == 'X' else (1, .16, 1)
    c = s.coord(tuple(v * scale for v in st))
    big = s.noise(c, 2.2, 5, .55, 1.4)
    rings = s.n('TexWave', wave_type='BANDS', bands_direction='Y' if axis == 'X' else 'X', i_Vector=c, i_Scale=1.7,
                i_Distortion=7., i_Detail=4., i_Detail_Scale=1.3).outputs[1]
    pores = s.noise(s.coord(tuple(v * scale for v in ((.05, 1, 1) if axis == 'X' else (1, .05, 1)))), 42, 3, .7)
    g = s.math('ADD', s.math('MULTIPLY', big, .6), s.math('MULTIPLY', rings, .4))
    col = s.ramp(g, [(.28, dark), (.52, mid), (.78, light)])
    col = s.mix(s.ramp(pores, [(.36, .75), (.52, 0.)]), col, tuple(x * .3 for x in dark))
    e = s.math('MULTIPLY', s.edge(.05), s.ramp(s.noise(s.coord(), 14, 4, .7), [(.4, 0.), (.6, wear)]))
    col = s.mix(e, col, tuple(min(1, x * 1.7) for x in light))
    r = s.math('ADD', rough - .1, s.math('MULTIPLY', pores, .3))
    return s.done(col, r, 0., s.bump(pores, bump, .02), coat=coat)

def plain(name, col, rough=.5, metal_=0., bump=.1, scale=20., var=.35, **kw):
    s = NT(name); c = s.coord()
    n = s.noise(c, scale, 5, .6); big = s.noise(c, 2.5, 5, .6)
    k = s.mix(s.math('MULTIPLY', s.ramp(big, [(.35, 0.), (.7, 1.)]), var), col, tuple(x * .35 for x in col))
    return s.done(k, s.math('ADD', rough - .08, s.math('MULTIPLY', n, .16)), metal_, s.bump(n, bump, .02), **kw)

def leather(name, col, rough=.55, scale=26.):
    s = NT(name); c = s.coord()
    v = s.n('TexVoronoi', feature='DISTANCE_TO_EDGE', i_Vector=c, i_Scale=scale).outputs[0]
    big = s.noise(c, .8, 7, .62); fine = s.noise(c, 60, 3)
    h = s.ramp(v, [(0., 0.), (.16, 1.)])
    k = s.mix(s.ramp(big, [(.36, .0), (.66, .85)]), col, tuple(x * .28 for x in col))
    k = s.mix(s.math('MULTIPLY', s.math('SUBTRACT', 1., h), .55), k, tuple(x * .25 for x in col))
    scuff = s.ramp(s.noise(s.coord((1, 5, 1), rot=(0, 0, .6)), 2.3, 6, .75), [(.60, 0.), (.72, .45)])
    k = s.mix(scuff, k, tuple(min(1, x * 2.2 + .03) for x in col))
    return s.done(k, s.math('ADD', rough - .12, s.math('MULTIPLY', big, .3)), 0., s.bump(s.math('ADD', h, s.math('MULTIPLY', fine, .3)), .35, .03))

def glass(name, col=(1, 1, 1), rough=.02, ior=1.45):
    return NT(name).done(col, rough, 0., None, trans=1., ior=ior)

# ---------------------------------------------------------------- geometry
def _add(ob, mat=None, bevel=0, seg=3, smooth=True, parent=None):
    if ob.name not in bpy.context.scene.collection.all_objects: bpy.context.scene.collection.objects.link(ob)
    if mat: ob.data.materials.append(mat)
    if smooth and ob.type == 'MESH':
        for p in ob.data.polygons: p.use_smooth = True
    if bevel:
        b = ob.modifiers.new('b', 'BEVEL'); b.width = bevel; b.segments = seg; b.limit_method = 'ANGLE'; b.harden_normals = True
    if parent: ob.parent = parent
    return ob

def box(name, size, loc, mat, bevel=.03, rot=(0, 0, 0), seg=3, **kw):
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
    bmesh.ops.scale(bm, vec=size, verts=bm.verts)
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    ob = bpy.data.objects.new(name, me); ob.location = loc; ob.rotation_euler = rot
    return _add(ob, mat, bevel, seg, **kw)

def lathe(name, prof, mat, loc=(0, 0, 0), rot=(0, 0, 0), seg=64, bevel=0, **kw):
    """prof: list of (radius, height) spun around local Z."""
    vs, fs = [], []
    for r, h in prof:
        for i in range(seg):
            a = 2 * math.pi * i / seg; vs.append((max(r, 1e-4) * math.cos(a), max(r, 1e-4) * math.sin(a), h))
    for j in range(len(prof) - 1):
        for i in range(seg):
            k = (i + 1) % seg; fs.append((j * seg + i, j * seg + k, (j + 1) * seg + k, (j + 1) * seg + i))
    me = bpy.data.meshes.new(name); me.from_pydata(vs, [], fs); me.update()
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=3e-4)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    ob = bpy.data.objects.new(name, me); ob.location = loc; ob.rotation_euler = rot
    _add(ob, mat, bevel, **kw)
    es = ob.modifiers.new('es', 'EDGE_SPLIT'); es.split_angle = math.radians(38)
    return ob

XR = (0, math.pi / 2, 0)  # lathe axis along +X
def tube(name, x0, x1, y, z, r, mat, inner=0, ch=.015, **kw):
    p = [(inner, x0), (r - ch, x0), (r, x0 + ch), (r, x1 - ch), (r - ch, x1), (inner, x1)]
    if inner: p.append((inner, x0))
    return lathe(name, p, mat, (0, y, z), XR, **kw)

def catmull(pts, n=8):
    out = []; L = len(pts)
    for i in range(L):
        p0, p1, p2, p3 = (np.array(pts[(i + k - 1) % L], float) for k in range(4))
        for t in np.linspace(0, 1, n, endpoint=False):
            out.append(tuple(.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (-p0 + 3 * p1 - 3 * p2 + p3) * t ** 3)))
    return out

def slab(name, pts, thick, mat, round_=.1, loc=(0, 0, 0), holes=(), smooth_pts=True, res=6, **kw):
    """2D outline extruded along Z with rounded rims."""
    cu = bpy.data.curves.new(name, 'CURVE'); cu.dimensions = '2D'; cu.fill_mode = 'BOTH'
    for ring in (pts, *holes):
        ps = catmull(ring) if smooth_pts else ring
        sp = cu.splines.new('POLY'); sp.points.add(len(ps) - 1); sp.use_cyclic_u = True
        for q, (x, y) in zip(sp.points, ps): q.co = (x, y, 0, 1)
    cu.extrude = max(0, thick / 2 - round_); cu.bevel_depth = round_; cu.bevel_resolution = res; cu.offset = -round_
    ob = bpy.data.objects.new(name, cu); bpy.context.scene.collection.objects.link(ob)
    bpy.context.view_layer.update()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(ob)
    o2 = bpy.data.objects.new(name, me); o2.location = loc; me.materials.clear()
    _add(o2, mat, **kw)
    es = o2.modifiers.new('es', 'EDGE_SPLIT'); es.split_angle = math.radians(35)
    return o2

def wire(name, pts, r, mat, loc=(0, 0, 0), cyclic=False, rot=(0, 0, 0)):
    cu = bpy.data.curves.new(name, 'CURVE'); cu.dimensions = '3D'; cu.bevel_depth = r; cu.bevel_resolution = 5; cu.use_fill_caps = True
    sp = cu.splines.new('NURBS'); sp.points.add(len(pts) - 1)
    for q, p in zip(sp.points, pts): q.co = (*p, 1)
    sp.use_endpoint_u = not cyclic; sp.use_cyclic_u = cyclic; sp.order_u = 3
    ob = bpy.data.objects.new(name, cu); ob.location = loc; ob.rotation_euler = rot
    bpy.context.scene.collection.objects.link(ob); cu.materials.append(mat); return ob

def text(name, body, size, mat, loc, rot=(0, 0, 0), extrude=.01, bevel=.004, font='C:/Windows/Fonts/georgiab.ttf', spacing=1.):
    cu = bpy.data.curves.new(name, 'FONT'); cu.body = body; cu.size = size; cu.extrude = extrude; cu.bevel_depth = bevel
    cu.align_x = 'CENTER'; cu.align_y = 'CENTER'; cu.space_character = spacing
    if os.path.exists(font): cu.font = bpy.data.fonts.load(font)
    ob = bpy.data.objects.new(name, cu); ob.location = loc; ob.rotation_euler = rot
    bpy.context.scene.collection.objects.link(ob); cu.materials.append(mat); return ob

# ---------------------------------------------------------------- lights and camera
def area(loc, size, power, color=(1, 1, 1), target=(0, 0, 0), size_y=None):
    l = bpy.data.lights.new('a', 'AREA'); l.energy = power; l.color = color; l.size = size
    if size_y: l.shape = 'RECTANGLE'; l.size_y = size_y
    o = bpy.data.objects.new('a', l); o.location = loc
    o.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
    bpy.context.scene.collection.objects.link(o); return o

def point(loc, power, radius=.2, color=(1, 1, 1)):
    l = bpy.data.lights.new('p', 'POINT'); l.energy = power; l.shadow_soft_size = radius; l.color = color
    o = bpy.data.objects.new('p', l); o.location = loc; bpy.context.scene.collection.objects.link(o); return o

def ortho(w, h, px_per_unit, center=(0, 0), tilt=0., dist=20, aim_z=0.):
    sc = bpy.context.scene; cam = bpy.data.cameras.new('c'); cam.type = 'ORTHO'; cam.ortho_scale = max(w, h)
    o = bpy.data.objects.new('c', cam); a = math.radians(tilt)
    o.location = (center[0], center[1] - math.sin(a) * dist, aim_z + math.cos(a) * dist); o.rotation_euler = (a, 0, 0)
    cam.clip_end = 100
    sc.collection.objects.link(o); sc.camera = o
    sc.render.resolution_x = round(w * px_per_unit); sc.render.resolution_y = round(h * px_per_unit); return o

def render(name, mode='BEAUTY', spp=96, alpha=True, denoise=True):
    sc = bpy.context.scene; set_mode(mode)
    sc.cycles.samples = max(8, spp // 4) if DRAFT else spp
    sc.cycles.use_denoising = denoise and mode == 'BEAUTY'
    sc.render.film_transparent = alpha
    sc.render.image_settings.file_format = 'OPEN_EXR'; sc.render.image_settings.color_mode = 'RGBA'
    path = os.path.join(OUT, name + '.exr'); sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
    im = bpy.data.images.load(path, check_existing=False); im.colorspace_settings.name = 'Non-Color'
    a = np.empty(im.size[0] * im.size[1] * 4, np.float32); im.pixels.foreach_get(a)
    np.save(os.path.join(OUT, name + '.npy'), a.reshape(im.size[1], im.size[0], 4)[::-1].astype(np.float16))
    bpy.data.images.remove(im); os.remove(path); print('RENDERED', name, flush=True)

# ================================================================ additions (cenario): painted maps, lofts, crops
# Nothing above this line changed; everything below is new and optional.
import struct, zlib
CACHE = os.path.join(OUT, 'maps'); os.makedirs(CACHE, exist_ok=True)

def arg(name, default=None):
    """`-- draft px=80 crop=-2,-2,2,2` style options."""
    for a in ARGS:
        if a.startswith(name + '='): return a.split('=', 1)[1]
    return default

def sm(a, b, x):
    """smoothstep; works with a > b too."""
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)

def gnoise(ny, nx, px, feat, seed, beta=1.8, ay=1., ax=1., cut=0.):
    """Fractal noise by spectral synthesis, mean 0 and variance 1. feat: largest feature (units), ay/ax: stretch
    along y/x, cut: gaussian low-pass (units)."""
    w = np.random.default_rng(seed).standard_normal((ny, nx), np.float32)
    fy = (np.fft.fftfreq(ny, 1 / px)[:, None] * ay).astype(np.float32); fx = (np.fft.rfftfreq(nx, 1 / px)[None] * ax).astype(np.float32)
    f2 = fy * fy + fx * fx; g = (1 + f2 * feat * feat) ** (-beta / 2)
    if cut: g = g * np.exp(-2 * (np.pi * cut) ** 2 * f2)
    F = np.fft.rfft2(w) * g; F[0, 0] = 0
    o = np.fft.irfft2(F, (ny, nx)).astype(np.float32); return o / max(float(o.std()), 1e-9)

def gblur(x, sy, sx=None):
    """Periodic gaussian blur, sigmas in pixels."""
    sx = sy if sx is None else sx; ny, nx = x.shape
    g = np.exp(-2 * np.pi ** 2 * ((np.fft.fftfreq(ny)[:, None] * sy) ** 2 + (np.fft.rfftfreq(nx)[None] * sx) ** 2)).astype(np.float32)
    return np.fft.irfft2(np.fft.rfft2(x) * g, (ny, nx)).astype(np.float32)

def cells(X, Y, size, seed, jitter=.9):
    """Worley noise: distance to the two nearest feature points (in cells) and a random id per cell."""
    u, v = X / size, Y / size; iu, iv = np.floor(u).astype(np.int32), np.floor(v).astype(np.int32); fu, fv = u - iu, v - iv
    n = 512; g = np.random.default_rng(seed); px_, py_, pid = (g.random((n, n), np.float32) for _ in range(3))
    f1 = np.full(X.shape, 9., np.float32); f2 = f1.copy(); idd = np.zeros(X.shape, np.float32)
    for dj in (-1, 0, 1):
        for di in (-1, 0, 1):
            a, b = (iv + dj) % n, (iu + di) % n
            d = np.hypot(di + .5 + (px_[a, b] - .5) * jitter - fu, dj + .5 + (py_[a, b] - .5) * jitter - fv).astype(np.float32)
            near = d < f1; f2 = np.where(near, f1, np.minimum(f2, d)); idd = np.where(near, pid[a, b], idd); f1 = np.where(near, d, f1)
    return f1, f2, idd

def mixc(c, col, f):
    """In-place blend of an (h, w, 3) image towards a colour (or image) with mask f."""
    c += (np.asarray(col, np.float32) - c) * np.clip(f, 0, 1)[..., None]

def to_srgb(x):
    x = np.clip(x, 0, 1); return np.where(x <= .0031308, x * 12.92, 1.055 * np.maximum(x, 1e-9) ** (1 / 2.4) - .055)

def write_png(path, a):
    """uint8/uint16 grey or RGB array with row 0 at the bottom (Blender order)."""
    a = np.ascontiguousarray(a[::-1]); h, w = a.shape[:2]; ch = 1 if a.ndim == 2 else a.shape[2]; bits = 16 if a.dtype == np.uint16 else 8
    if bits == 16: a = a.astype('>u2')
    rows = np.zeros((h, 1 + w * ch * bits // 8), np.uint8); rows[:, 1:] = np.frombuffer(a.tobytes(), np.uint8).reshape(h, -1)
    ck = lambda t, d: struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t + d))
    with open(path + '.tmp', 'wb') as f:
        f.write(b'\x89PNG\r\n\x1a\n' + ck(b'IHDR', struct.pack('>IIBBBBB', w, h, bits, {1: 0, 3: 2}[ch], 0, 0, 0)) + ck(b'IDAT', zlib.compress(rows, 1)) + ck(b'IEND', b''))
    os.replace(path + '.tmp', path)

HLO, HHI = -.16, .10          # height maps store world units in this range as 16 bit
def save_maps(name, col, hgt, rough):
    write_png(os.path.join(CACHE, name + '_c.png'), (to_srgb(col) * 255 + .5).astype(np.uint8))
    write_png(os.path.join(CACHE, name + '_h.png'), (np.clip((hgt - HLO) / (HHI - HLO), 0, 1) * 65535 + .5).astype(np.uint16))
    write_png(os.path.join(CACHE, name + '_r.png'), (np.clip(rough, 0, 1) * 255 + .5).astype(np.uint8))

def maps(name, version, fn):
    """Runs fn() -> (col, hgt, rough) once per version string and caches the PNGs."""
    tag = os.path.join(CACHE, name + '.txt'); ok = os.path.exists(tag) and open(tag).read() == version
    if not ok or 'remap' in ARGS:
        import time; t = time.time(); save_maps(name, *fn()); open(tag, 'w').write(version); print('MAPS %s %.1fs' % (name, time.time() - t), flush=True)
    return name

def painted(mname, name, x0, y0, w, h, coat=.0, bump=1., metal_=0., sheen=0., extra=None, tint=None, spec=.5):
    """Material from maps painted in plan view: object XY of the box (x0, y0, w, h) -> UV."""
    s = NT(mname); uv = s.n('Mapping', i_Vector=s.n('TexCoord').outputs['Object'], i_Location=(-x0 / w, -y0 / h, 0), i_Scale=(1 / w, 1 / h, 0))
    def im(suf, data):
        i = bpy.data.images.load(os.path.join(CACHE, name + suf), check_existing=True); i.colorspace_settings.name = 'Non-Color' if data else 'sRGB'
        t = s.n('TexImage', i_Vector=uv); t.image = i; t.extension = 'EXTEND'; return t.outputs[0]
    c = im('_c.png', False); H = s.math('ADD', s.math('MULTIPLY', im('_h.png', True), HHI - HLO), HLO)
    if extra: H = s.math('ADD', H, extra(s))
    if tint: c = s.mix(1., c, tint, 'MULTIPLY')
    m = s.done(c, im('_r.png', True), metal_, s.bump(H, bump, 1.), coat=coat, sheen=sheen); s.t.nodes['BEAUTY'].inputs['Specular IOR Level'].default_value = spec; return m

def aged_brass(name, base=(.42, .245, .078), rough=.30, patina=.85, green=.30, wear=.9, radius=.03, cav=.10, bump=.07):
    """Old brass: brown oxide in the recesses, a hint of verdigris, rubbed bright on the edges."""
    s = NT(name); c = s.coord(); big = s.noise(c, 1.3, 6, .62); mid = s.noise(c, 7., 6, .65); fine = s.noise(c, 42, 4, .7)
    ao = s.n('AmbientOcclusion', samples=8, i_Distance=cav).outputs['AO']
    hole = s.ramp(ao, [(.45, 1.), (.93, 0.)])
    ox = s.math('MAXIMUM', s.math('MULTIPLY', s.ramp(s.math('ADD', s.math('MULTIPLY', big, .6), s.math('MULTIPLY', mid, .4)), [(.42, 0.), (.60, 1.)]), patina), hole)
    col = s.mix(ox, base, tuple(v * k for v, k in zip(base, (.20, .17, .16))))
    vg = s.math('MULTIPLY', s.math('MULTIPLY', hole, s.ramp(mid, [(.46, 0.), (.62, 1.)])), green); col = s.mix(vg, col, (.045, .115, .085))
    e = s.math('MULTIPLY', s.math('MULTIPLY', s.edge(radius), s.ramp(fine, [(.30, .15), (.55, 1.)])), wear)
    scr = s.ramp(s.noise(s.coord((1, 16, 1), rot=(0, 0, .5)), 11, 2, .5), [(.70, 0.), (.74, .35)])
    col = s.mix(s.math('MAXIMUM', e, scr), col, tuple(min(1, v * k) for v, k in zip(base, (1.85, 2.2, 3.2))))
    r = s.math('ADD', s.math('ADD', rough - .06, s.math('MULTIPLY', fine, .14)), s.math('MULTIPLY', ox, .22))
    return s.done(col, r, 1., s.bump(s.math('ADD', fine, mid), bump, .02))

def rrect(cx, cy, w, h, r, n=8):
    """Rounded rectangle outline, 4 (n + 1) points, counter-clockwise from the right side."""
    r = min(r, w / 2 - 1e-4, h / 2 - 1e-4); out = []
    for k, (sx, sy) in enumerate(((1, 1), (-1, 1), (-1, -1), (1, -1))):
        for i in range(n + 1):
            a = math.pi / 2 * (k + i / n); out.append((cx + sx * (w / 2 - r) + r * math.cos(a), cy + sy * (h / 2 - r) + r * math.sin(a)))
    return out

def loft(name, loops, mats, cap=True, loc=(0, 0, 0), split=40, parent=None):
    """Skin over closed loops [(points2d, z, material index), ...]; the index is the one of the band that ENDS at that loop."""
    n = len(loops[0][0]); vs = []; fs = []; mi = []
    for pts, z, _ in loops: vs += [(x, y, z) for x, y in pts]
    for j in range(len(loops) - 1):
        for i in range(n):
            k = (i + 1) % n; fs.append((j * n + i, j * n + k, (j + 1) * n + k, (j + 1) * n + i)); mi.append(loops[j + 1][2])
    if cap: fs.append(tuple((len(loops) - 1) * n + i for i in range(n))); mi.append(loops[-1][2])
    me = bpy.data.meshes.new(name); me.from_pydata(vs, [], fs); me.update()
    for m in mats: me.materials.append(m)
    me.polygons.foreach_set('material_index', mi)
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if bm.faces and sum(f.normal.z * f.calc_area() for f in bm.faces) < 0: bmesh.ops.reverse_faces(bm, faces=bm.faces)
    bm.to_mesh(me); bm.free()
    ob = bpy.data.objects.new(name, me); ob.location = loc; _add(ob, None, parent=parent)
    es = ob.modifiers.new('es', 'EDGE_SPLIT'); es.split_angle = math.radians(split); return ob

def heightfield(name, z, x0, y0, px, mat, floor=.0008):
    """Mesh from a height image (row 0 = y0) keeping only quads that rise above `floor`; for wax, liquids, splinters."""
    ny, nx = z.shape; ok = z > floor; q = ok[:-1, :-1] | ok[1:, :-1] | ok[:-1, 1:] | ok[1:, 1:]; j, i = np.nonzero(q)
    ids = np.full(z.shape, -1, np.int64); quad = np.stack([j * nx + i, j * nx + i + 1, (j + 1) * nx + i + 1, (j + 1) * nx + i], 1)
    u, inv = np.unique(quad, return_inverse=True); vy, vx = np.divmod(u, nx)
    co = np.stack([x0 + vx / px, y0 + vy / px, z.ravel()[u]], 1).astype(np.float32)
    me = bpy.data.meshes.new(name); me.vertices.add(len(co)); me.vertices.foreach_set('co', co.ravel())
    f = inv.reshape(-1, 4); me.loops.add(f.size); me.loops.foreach_set('vertex_index', f.ravel().astype(np.int32))
    me.polygons.add(len(f)); me.polygons.foreach_set('loop_start', np.arange(0, f.size, 4, dtype=np.int32)); me.update(calc_edges=True); me.validate()
    return _add(bpy.data.objects.new(name, me), mat)

def dup(ob, loc, rot=None, scale=None):
    """Linked duplicate (shares mesh and materials)."""
    o = ob.copy(); o.location = loc
    if rot is not None: o.rotation_euler = rot
    if scale is not None: o.scale = scale
    bpy.context.scene.collection.objects.link(o); return o

def no_lights():
    for o in [o for o in bpy.data.objects if o.type == 'LIGHT']: bpy.data.objects.remove(o)

def crop(x0, y0, x1, y1):
    """Render only part of the frame (fractions, origin bottom-left) for quick close-ups."""
    r = bpy.context.scene.render; r.use_border = True; r.use_crop_to_border = True
    r.border_min_x, r.border_min_y, r.border_max_x, r.border_max_y = x0, y0, x1, y1

def source_version(*files, **opts):
    """Fingerprint of the scripts and options behind a render. Take it when the script starts, before anybody edits it."""
    h = 0
    for f in (*files, __file__):
        with open(f, 'rb') as fh: h = zlib.crc32(fh.read(), h)
    return '%08x' % zlib.crc32(repr(sorted(opts.items())).encode(), h)

def stamp(version, *names):
    """Notes which version made these raw images; tool/pack_cenario.py refuses to pack a mixture."""
    import json
    path = os.path.join(OUT, 'versions.json'); v = json.load(open(path)) if os.path.exists(path) else {}
    v.update({n: version for n in names}); tmp = path + '.tmp'
    with open(tmp, 'w') as f: json.dump(v, f, indent=1)
    os.replace(tmp, path)

"""The morning: a wooden blind in a window, and the sun behind it. table.py lights the table with it for the three channels of table_sun, and hero.py
the back room of the title screen. The blind itself is never in the picture: only what it lets through.

A window is a frame of its own: u runs along it, y points out of it, to the sun, and z is up. `way` is the angle, seen from above, of the slats
over the table (0 = along x), and `off` how far the plane of the window is from the origin. What a point of the table sees of the blind is
`through()`: the shader of the scene, the haze of the title screen and the tests of this file all go by that same sum.
"""
from lib import *
from mathutils import Matrix
F = np.float32

class Window:
    def __init__(s, way, off, u0, u1, z0, z1, pitch=.80, deep=.74, thick=.05, tilt=0., tapes=(), tape=.30, slipped=(), seed=3):
        a = math.radians(way); s.t = Vector((math.cos(a), math.sin(a), 0)); s.out = Vector((-math.sin(a), math.cos(a), 0)); s.off = off
        s.u0, s.u1, s.z0, s.z1, s.pitch, s.deep, s.thick, s.tilt, s.tapes, s.tape, s.slipped, s.seed = u0, u1, z0, z1, pitch, deep, thick, math.radians(tilt), tapes, tape, dict(slipped), seed
        o = s.out * off; s.M = Matrix(((s.t.x, s.out.x, 0, o.x), (s.t.y, s.out.y, 0, o.y), (0, 0, 1, 0), (0, 0, 0, 1)))
    def through(s, x, y, z, sun):
        """Where the light that reaches (x, y, z) comes through the window: u and height."""
        d = travel(*sun); far = (s.off - (x * s.out.x + y * s.out.y)) / -(d.x * s.out.x + d.y * s.out.y)
        return (x - d.x * far) * s.t.x + (y - d.y * far) * s.t.y, z - d.z * far

def travel(turn, high):
    """The way the light goes: `turn` seen from above (0 = to +x, counter-clockwise), `high` over the horizon. Degrees."""
    a, e = math.radians(turn), math.radians(high); return Vector((math.cos(a) * math.cos(e), math.sin(a) * math.cos(e), -math.sin(e)))

def slats(w, mat):
    """One mesh for all of them. They sag between the tapes, no two hang quite alike, and some have slipped out of a rung."""
    g = np.random.default_rng(w.seed); nu, nv = 90, 5; U = np.linspace(w.u0, w.u1, nu); v = np.linspace(-.5, .5, nv); crown = .055 * (1 - (2 * v) ** 2)
    prof = np.r_[np.stack([v * w.deep, crown + w.thick / 2], 1), np.stack([v[::-1] * w.deep, crown[::-1] - w.thick / 2], 1)]; np_ = len(prof); vs, fs = [], []
    n = int((w.z1 - w.z0) / w.pitch); T = np.array(sorted([w.u0, *w.tapes, w.u1]))
    for k in range(n + 1):
        j = np.clip(np.searchsorted(T, U) - 1, 0, len(T) - 2); f = (U - T[j]) / (T[j + 1] - T[j]); knots = g.normal(0, .014, len(T)); roll = w.tilt + g.normal(0, .035) + np.interp(U, T, g.normal(0, .030, len(T)))
        z = w.z0 + k * w.pitch + np.interp(U, T, knots) - .030 * 4 * f * (1 - f) * g.uniform(.6, 1.3)
        if k in w.slipped: u_, side, fall = w.slipped[k]; d = np.maximum((U - u_) * side, 0); z = z - fall * np.minimum(d / 6., 1.6); roll = roll + .25 * np.clip(d / 4., 0, 1)
        c, s_ = np.cos(roll)[:, None], np.sin(roll)[:, None]; py = prof[None, :, 0] * c - prof[None, :, 1] * s_; pz = prof[None, :, 0] * s_ + prof[None, :, 1] * c + z[:, None]; b = sum(len(q) for q in vs)
        vs.append(np.stack([np.repeat(U[:, None], np_, 1), py, pz], -1).reshape(-1, 3)); i = np.arange(nu - 1)[:, None] * np_; q = np.arange(np_)[None]; r = (q + 1) % np_
        fs += (b + np.stack([i + q, i + r, i + np_ + r, i + np_ + q], -1).reshape(-1, 4)).tolist(); fs += [(b + np.arange(np_)).tolist(), (b + (nu - 1) * np_ + np.arange(np_)[::-1]).tolist()]
    me = bpy.data.meshes.new('slats'); me.from_pydata(np.concatenate(vs).tolist(), [], fs); me.update(); return _put(bpy.data.objects.new('slats', me), mat, w)

def pane():
    """The glass nobody washed, and past it a tree: all it does is keep one stripe from being as bright as the next, from end to end."""
    s = NT('vidraca'); c = s.coord(); leaf = s.noise(s.coord((1, 1, 1.25)), .23, 3, .55, .5); dirt = s.noise(c, .9, 6, .62); wiped = s.noise(s.coord((.5, 1, 2.2), rot=(0, .5, 0)), 1.6, 3, .6)
    k = s.math('MULTIPLY', s.ramp(leaf, [(.40, .66), (.56, 1.)]), s.math('MULTIPLY', s.ramp(dirt, [(.36, .84), (.62, 1.)]), s.ramp(wiped, [(.38, .90), (.60, 1.)])))
    t = s.n('BsdfTransparent'); s.link(k, t.inputs[0]); o = s.n('OutputMaterial'); s.t.links.new(t.outputs[0], o.inputs[0]); return s.m

def _put(o, mat, w):
    if o.name not in bpy.context.scene.collection.objects: bpy.context.scene.collection.objects.link(o)
    if mat: o.data.materials.append(mat)
    o.matrix_world = w.M @ o.matrix_basis; o['morning'] = 1; o.visible_camera = o.visible_diffuse = o.visible_glossy = o.visible_transmission = o.visible_volume_scatter = False; return o

def hang(w):
    """The blind, its ladders of tape, the frame it hangs in and the wall around it."""
    wd = wood('persiana', (.10, .050, .022), (.22, .115, .052), (.36, .21, .10), axis='X', rough=.45, coat=.15); tp = plain('cadarco', (.32, .26, .17), .9); wl = plain('cal', (.42, .38, .30), .9)
    slats(w, wd); h = w.z1 - w.z0; zc = (w.z0 + w.z1) / 2
    for u in w.tapes: _put(box('tape', (w.tape, .016, h), (u, -w.deep / 2 - .03, zc), None, 0), tp, w)          # the ones on the other side would only draw a second line beside each
    _put(box('pane', (w.u1 - w.u0 + 4, .01, h + 4), ((w.u0 + w.u1) / 2, 1.1, zc), None, 0), pane(), w)
    far = 40.; B = .30
    for a, b, c, d in ((w.u0 - far, w.u0, -8, w.z1 + far), (w.u1, w.u1 + far, -8, w.z1 + far), (w.u0, w.u1, w.z1, w.z1 + far), (w.u0, w.u1, -8, w.z0 - w.pitch * .5)):
        _put(box('wall', (b - a, B, d - c), ((a + b) / 2, .75, (c + d) / 2), None, 0), wl, w)

def away():
    for o in [o for o in bpy.data.objects if o.get('morning')]: bpy.data.objects.remove(o)

def sun(aim, power, wide=.53):
    """Parallel light. `wide` is the angle the sun takes in the sky: all the softness of the edges comes from it."""
    l = bpy.data.lights.new('sun', 'SUN'); l.energy = power; l.angle = math.radians(wide); o = bpy.data.objects.new('sun', l); o.rotation_euler = travel(*aim).to_track_quat('-Z', 'Y').to_euler()
    bpy.context.scene.collection.objects.link(o); return o

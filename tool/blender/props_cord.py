"""What hangs from the blind, on the morning the two of them open it: the turned wood at each end of the cord (cord_pull), the brass ring where the ends meet
(cord_ring) and the cord that goes from it to the window, over their heads (cord_rise); and the stub of carpenter's pencil one of them writes to the other
with (pencil_stub).

    blender -b --factory-startup -t 3 -P tool/blender/props_cord.py -- only=cord_pull,cord_ring,pencil_stub,cord_rise [draft|fast|spp=N]

The cord is the rope of props_rope.py, thinner: the game lays rope_strand over 23 table units instead of 40, and everything here ends or begins where that
strip does. Pull and ring turn with the hand that holds them, so their light has no side and the relief is in _n. cord_rise is colour alone: the game tints it
whole. Drafts go to build/raw/v7."""
import sys, os, time; sys.path.insert(0, os.path.dirname(__file__))
from props_house import *

THIN = 23 / 32.                         # size of the cord next to the rope: 23 table units over the .32 of the strand's frame

# ---------------------------------------------------------------- cord
def m_cord():
    """The rope's own hemp. The dark between the strands reaches as far as they do."""
    m = m_rope('cord')
    for n in m.node_tree.nodes:
        if n.type == 'AMBIENT_OCCLUSION': n.inputs['Distance'].default_value *= THIN
    return m

def cord(P, H, s0, loc=(0, 0, 0), rot=(0, 0, 0), fuzz=150, limit=None, seed=9, **kw):
    """A piece of it along P, in table units / 100. s0: distance along P where the strip of the game has its seam."""
    C = np.asarray(P, float) / THIN; C = even(C, .0118)
    with Group(loc=loc, rot=rot, scale=THIN):
        r = Lay(C, H, (m_cord(), m_fibre('cordf')), s0=s0 / THIN, seed=seed, **kw)
        if fuzz: r.fuzz(fuzz, .55, seed=seed, limit=limit)
    return r

# ---------------------------------------------------------------- the pull
PY = .80                                # height of its pivot: a tenth of the frame from the upper edge
WOOD = [(.470, .204), (.520, .209), (.600, .226), (.700, .256), (.820, .294), (.940, .320), (1.060, .330), (1.180, .324), (1.300, .296), (1.400, .252), (1.480, .198), (1.532, .150), (1.550, .128), (1.572, .137), (1.600, .134), (1.635, .112), (1.662, .076), (1.676, .032), (1.680, .0005)]      # distance from the pivot, radius
CUTS = ((.612, 1.), (.654, .8), (1.436, 1.))         # grooves burnt in with a wire while it was still on the lathe
WX, W0, W1, WP = .42, .40, 1.74, 460    # its skin as it is painted: half the width, from and to along the axis, pixels per unit

def wood_r(t):
    q = spline([(a, b, 0) for a, b in WOOD], 900); return np.interp(t, q[:, 0], q[:, 1])

def strokes(X, Y, n, seed, box, L=(.05, .22), w=(.0011, .0024), lean=None, spread=.5, bend=.10):
    """Scratches laid at random: 0..1, soft edges, each one fading at its ends."""
    g = np.random.default_rng(seed); out = np.zeros_like(X)
    for _ in range(n):
        a = g.uniform(0, math.pi) if lean is None else lean + g.normal(0, spread); l = g.uniform(*L); x0, y0 = g.uniform(box[0], box[2]), g.uniform(box[1], box[3]); u = (X - x0) * math.cos(a) + (Y - y0) * math.sin(a); t = 2 * u / l; m = np.abs(t) < 1
        if not m.any(): continue
        v = -(X[m] - x0) * math.sin(a) + (Y[m] - y0) * math.cos(a) - g.normal(0, bend) * l * t[m] ** 2; q = g.uniform(*w); out[m] = np.maximum(out[m], np.exp(-(v / q) ** 2) * (1 - t[m] ** 2) ** .7 * g.uniform(.35, 1.))
    return out

def pull_maps():
    """Ring-porous wood cut through by the lathe, under dark varnish that thumbs have taken off. Painted as seen from above; the rings are those of the solid piece, so they close into ovals on the belly."""
    X, T = field(-WX, W0, WX, W1, WP); sh = X.shape; R = np.maximum(wood_r(T), .02); z = np.sqrt(np.maximum(R * R - X * X, 0)); R0 = .336; col_x = R0 * np.arcsin(np.clip(X[0] / R0, -.995, .995))
    def n(feat, seed, beta=2., ay=1., ax=1., cut=0.):       # noise that closes up towards the edges, as whatever lies on something round does
        N = gnoise(sh[0], int(sh[1] * 1.4), WP, feat, seed, beta, ay, ax, cut); u = np.clip(col_x * WP + N.shape[1] / 2 - .5, 0, N.shape[1] - 1.01); i = u.astype(int); f = (u - i)[None]; return N[:, i] * (1 - f) + N[:, i + 1] * f
    q = np.broadcast_to(col_x[None], sh); a, b, c = n(.55, 1), n(.16, 2, 2., 1.6), n(.045, 3, 1.8, 1.4); streak = n(.030, 4, 1.4, 16.); hair = n(.012, 5, 1.2, 26.)
    # the tree
    D = np.hypot(X + .105 + .020 * n(.8, 6, 2.6, 2.4), z + .330 + .010 * n(.5, 7, 2.6, 3.)); f = D / .0385 + .10 * n(.35, 8, 2.4, 5.) + .10; f = f - np.floor(f); late = sstep(.34, .90, f) * (1 - sstep(.945, 1., f)); early = 1 - sstep(.0, .34, f)
    pore = sstep(.75, 1.55, hair) * (.22 + .78 * early); tone = np.clip(.50 + .16 * a + .10 * b + .12 * streak - .46 * late, 0, 1)
    bare = np.zeros((*sh, 3), np.float32) + np.array((.205, .080, .0235), np.float32); mixc(bare, (.445, .222, .0760), sstep(.05, .85, tone)); mixc(bare, (.085, .032, .0110), pore * .62)
    dark = np.zeros_like(bare) + np.array((.0175, .0050, .0025), np.float32); mixc(dark, (.110, .0280, .0092), sstep(.10, .95, tone)); mixc(dark, (.0070, .0026, .0016), pore * .55); mixc(dark, (.0110, .0038, .0022), sstep(-.2, 1.6, b + .5 * a) * .45)
    amber = np.zeros_like(bare) + np.array((.084, .0230, .0062), np.float32); mixc(amber, (.285, .0980, .0240), sstep(.05, .85, tone)); mixc(amber, (.034, .0115, .0050), pore * .60)
    # where it is held: the thumb on the belly, the finger round its side, and whatever stands proud. The varnish goes along the grain and stays longest in the pores
    e = lambda x0, t0, rx, rt, k=0.: 1 - np.hypot(((q - x0) + k * (T - t0)) / rx, (T - t0) / rt); rag = .080 * b + .018 * c + .040 * streak + .05 * a
    w = np.maximum(e(.030, 1.050, .262, .372, .12), .70 * e(-.395, .950, .130, .260)); w = np.maximum(w, .62 * e(.420, 1.130, .110, .190)); w = np.maximum(w, -.34 + .36 * np.exp(-((T - 1.586) / .017) ** 2)); w = np.maximum(w, -.42 + .40 * np.exp(-((T - .505) / .016) ** 2)) + rag
    nick = strokes(X, T, 20, 8, (-.26, .66, .26, 1.42), (.012, .040), (.0022, .0046), math.pi / 2, .7); chip = sstep(.30, .62, nick); W = np.maximum(sstep(.10, .52, w - .10 * pore), chip); thin = np.maximum(sstep(-.34, .26, w), .8 * sstep(.05, .30, nick))
    col = dark; mixc(col, amber, thin); mixc(col, bare, W); hand = sstep(.36, .92, w); mixc(col, (.420, .205, .0720), hand * .40 * (.7 + .3 * sstep(-1, 1, b))); mixc(col, (.110, .046, .0170), W * sstep(.4, 2.2, b + .4 * a) * .26)
    # and what happened to it
    H = .0008 * a - .0021 * pore * (.35 + .65 * W) - .0009 * late * W + .0019 * (1 - W) + .0004 * hair * W; cut = np.zeros_like(X)
    for t0, k in CUTS: g = np.exp(-(np.maximum(np.abs(T - t0) - .0050, 0) / .0066) ** 2) * k; cut = np.maximum(cut, g); mixc(col, (.0100, .0042, .0026), np.clip(g * 1.25, 0, 1) * .94); mixc(col, (.170, .075, .028), np.exp(-((np.abs(T - t0) - .0190) / .0060) ** 2) * (.25 + .4 * sstep(-.3, .3, w)) * k)
    sc = np.maximum(strokes(X, T, 26, 3, (-.28, .60, .28, 1.5), lean=0., spread=.35), strokes(X, T, 34, 4, (-.28, .60, .28, 1.5), (.03, .13))); mixc(col, amber * 1.15, sc * (1 - W) * .75); mixc(col, (.110, .052, .022), sc * W * .55); H -= .0011 * sc + .0016 * chip
    dent = np.zeros_like(X); g = np.random.default_rng(6)
    for x0, t0, rx, rt, an, d in ((.205, 1.235, .030, .012, .5, .0085), (-.140, .760, .020, .011, -.4, .0060), (.090, 1.360, .014, .020, .2, .0065), (-.215, 1.175, .012, .024, .25, .0060), (.165, .800, .010, .018, -.3, .0045)): c_, s_ = math.cos(an), math.sin(an); u, v = (X - x0) * c_ + (T - t0) * s_, -(X - x0) * s_ + (T - t0) * c_; k = np.exp(-((u / rx) ** 2 + (v / rt) ** 2) ** 1.3); dent = np.maximum(dent, k); H -= d * k; H += d * .28 * np.exp(-((np.hypot(u / rx, v / rt) - 1.45) / .30) ** 2)
    mixc(col, (.030, .0125, .0065), dent * .55)
    d, s, _ = polyline(X, T, [(-.030, 1.672), (-.050, 1.600), (-.056, 1.520), (-.074, 1.430), (-.080, 1.330), (-.098, 1.240), (-.100, 1.165)], np.linspace(1, 0, 7), .0022, 5); wd = .0030 + .0052 * s ** .8; ck = np.exp(-(d / wd) ** 2) * sstep(0, .22, s); mixc(col, (.0060, .0028, .0018), ck * .95); mixc(col, (.230, .108, .042), np.exp(-((d - wd * 2.1) / (wd * .9)) ** 2) * (1 - ck) * .30 * s); H -= .0070 * ck * sstep(.1, .9, s)       # it dried out: a check from the tip up
    grime = sstep(.075, .0, T - .475 + .012 * b); mixc(col, (.0100, .0050, .0030), grime * .85); mixc(col, (.0150, .0070, .0040), sstep(.022, .004, np.abs(T - 1.549)) * .80)
    rough = np.clip(.150 + .025 * b + .04 * sstep(.2, 1.6, a) + .10 * thin * (1 - W) + W * (.420 - .10 * hand) + .14 * pore * W + .40 * cut + .40 * grime + .3 * ck + .12 * sc, .10, .9); write_png(os.path.join(lib.CACHE, 'pull_k.png'), u8((1 - W) * (1 - .45 * thin) * (1 - cut) * (1 - grime))); return col, H, rough

def m_pull():
    s = PM('pull'); uv = s.n('UVMap', uv_map='uv').outputs[0]; im = lambda suf, raw=True: image(s, os.path.join(lib.CACHE, 'pull' + suf), uv, raw, 'EXTEND').outputs[0]; k = s.mul(s.cavity(.09, .28, .85), .75); H = s.add(s.mul(im('_h.png'), lib.HHI - lib.HLO), lib.HLO)
    return s.fin(s.mix(k, im('_c.png', False), (.0080, .0040, .0026)), im('_r.png'), 0., s.bump(H, 1., 1.), coat=s.mul(im('_k.png'), .55), coat_rough=.13, spec=.45)

def spun(name, T, R, mat, seg=360, uv=None, attr=None):
    """Turned piece along the axis of the pull: T, R are (rows,) or (rows, seg). The axis runs from the pivot to -y, the seam is underneath."""
    a = np.linspace(-math.pi, math.pi, seg, endpoint=False)[None]; T, R = [np.broadcast_to(q if np.ndim(q) == 2 else np.asarray(q)[:, None], (len(T), seg)) for q in (T, R)]; X, Z = R * np.sin(a), R * np.cos(a)
    o = nmesh(name, np.stack([X, -T, Z], -1), quads(len(T), seg, True)[:, ::-1], mat, None if uv is None else np.stack(uv(X, T), -1))
    if attr is not None: paint_soot(o, attr)
    return o

def m_old(name, **kw):
    """Brass somebody has had in their hands for years: the attribute `soot` is what stayed where no finger goes."""
    m = m_brass(name, **{**dict(base=(.72, .455, .155), tarnish=.50, rough=.205, radius=.008, grime=.85, verd=.40, wear=.9), **kw}); s = PM.__new__(PM); s.m, s.t = m, m.node_tree; b = s.t.nodes['BEAUTY']; at = s.n('Attribute', attribute_name='soot').outputs['Fac']; f = s.noise(s.co(), 30, 4, .6); k = s.sat(s.add(at, s.mul(s.math('SUBTRACT', f, .5), s.mul(at, .6)))); c0, r0 = [b.inputs[q].links[0].from_socket for q in ('Base Color', 'Roughness')]
    s.link(s.mix(s.mul(k, .92), c0, s.mix(s.ramp(f, [(.50, 0.), (.62, 1.)]), (.030, .016, .008), (.028, .040, .028))), b.inputs['Base Color']); r1 = s.sat(s.add(r0, s.mul(k, .45))); s.link(r1, b.inputs['Roughness']); cc = [n for n in s.t.nodes if n.type == 'COMBINE_COLOR'][-1]; s.link(r1, cc.inputs[0]); return m

CAP = [(.300, .060, 0), (.200, .076, 0), (.146, .077, 0), (.137, .083, 0), (.133, .092, 0), (.136, .102, 0), (.146, .108, 0), (.158, .107, 0), (.170, .098, 0), (.186, .093, 0), (.208, .092, 0), (.226, .096, 0), (.240, .106, 0), (.247, .114, 0), (.252, .118, .4), (.268, .134, 1), (.300, .163, 1), (.340, .190, 1), (.378, .208, 1), (.392, .213, .5), (.397, .213, 0), (.402, .210, 0), (.408, .211, 0), (.414, .220, 0), (.422, .2295, 0), (.434, .2355, 0), (.448, .2365, 0), (.462, .2330, 0), (.472, .2250, 0), (.478, .2140, 0), (.480, .2000, 0)]      # distance, radius, how much of it is knurled

def cap(mat, n=34, amp=.0125, seg=1088):
    P = np.array(CAP); d = np.r_[0, np.cumsum(np.hypot(*np.diff(P[:, :2], axis=0).T))]; u = np.linspace(0, d[-1], 520); T, R, K = [np.interp(u, d, P[:, i]) for i in range(3)]; a = np.linspace(-math.pi, math.pi, seg, endpoint=False)[None]
    run = np.cumsum(np.r_[0, np.diff(u) / np.maximum(R[1:], .05)]) * n / tau; tri = lambda x: 1 - np.abs(2 * (x - np.floor(x)) - 1); h = np.minimum(tri(a * n / tau + run[:, None]), tri(a * n / tau - run[:, None])); h = np.minimum(h, .58) / .58; k = K[:, None]
    worn = 1 - .35 * np.exp(-((a - .35) / .8) ** 2); return spun('cap', T, R[:, None] + k * amp * worn * (h - 1) * np.clip(R[:, None] / .18, .6, 1.1), mat, seg, attr=k * (1 - sstep(.10, .62, h)) * .95)

def cord_pull(H):
    maps('pull', '6', pull_maps); q = spline([(a, b, 0) for a, b in WOOD], 620); T, R = q[:, 0], np.maximum(q[:, 1], .0005)
    for t0, k in CUTS: R = R - .0080 * k * np.exp(-((T - t0) / .0100) ** 2)
    lie = math.asin((.330 - .2365) / (1.060 - .448))                    # it rests on its belly and on the rim of the brass
    with Group(loc=(0, PY, 0), rot=(lie, 0, 0)) as g:
        spun('wood', T, R, m_pull(), 420, lambda x, t: (x / (2 * WX) + .5, (t - W0) / (W1 - W0))); br = m_old('capbrass'); cap(br); a = .62; lathe('pin', [(0, .0105), (.0085, .0092), (.0140, .0050), (.0158, -.002)], br, (.2365 * math.sin(a), -.441, .2365 * math.cos(a)), (0, a, 0), seg=24)
    z = .330 + 1.060 * math.sin(lie); g.obj.location.z = z
    y = np.linspace(PY + .75, PY - .24, 90); cord(np.stack([0 * y, y, 0 * y + z - .19 * math.sin(lie)], 1), H, .75)

def fade(name, up):
    """The stub melts into the strip the game draws under it: full from the pivot down, nothing `up` above it."""
    for k, q in raws(name)[:1 if FAST else 5]:
        if k in ('_n', '_r', '_s0'): continue
        f = os.path.join(lib.OUT, name + k + '.npy'); a = np.load(f).astype(np.float32); v = json.loads(bpy.context.scene['v']); y = (np.arange(a.shape[0]) + .5) / a.shape[0] * v['h'] - (v['h'] / 2 - PY); w = sstep(-up, -.012, y)[:, None, None]
        a = a * w if k == '_b' else a * w + np.load(os.path.join(lib.OUT, name + '_s0.npy')).astype(np.float32) * (1 - w); np.save(f, a.astype(np.float16))

# ---------------------------------------------------------------- the ring
RZ, RM = .165, .3435                   # the band of the ring: height and radius of its middle
BAND = [(.27, 0, 0), (.2747, -.0238, 0), (.2935, -.0486, 0), (.3435, -.0594, 0), (.3935, -.0486, 0), (.4123, -.0238, 0), (.417, 0, 0), (.4152, .0151, 0), (.4088, .0292, 0), (.3994, .0373, 0), (.3917, .0394, 0), (.3882, .0335, 0), (.3847, .0313, 0), (.3817, .0346, 0.3), (.3782, .0448, 1), (.37, .0562, 1), (.3582, .0637, 1), (.3435, .0664, 1), (.3288, .0637, 1), (.317, .0562, 1), (.3088, .0448, 1), (.3053, .0346, 0.3), (.3023, .0313, 0), (.2988, .0335, 0), (.2953, .0394, 0), (.2876, .0373, 0), (.2782, .0292, 0), (.2718, .0151, 0), (.27, 0, 0)]      # radius, height, how much of it is cut
WAY = math.degrees(math.atan2(.81915, -.57358))      # where the window is, seen from the ring
HANG = 172.                             # where the bell is wired on

def polar(r, deg, z=0., side=0.):
    """r out from the middle at an angle, `side` to the left of that way."""
    a = np.radians(deg); return np.stack(np.broadcast_arrays(r * np.cos(a) - side * np.sin(a), r * np.sin(a) + side * np.cos(a), z), -1)

def band(mat, n=36, amp=.0150, lean=1.5, seg=1368):
    """Cast ring with a cable cut into its crown, rubbed nearly flat where hands and cords have been at it, and knocked about on its edge."""
    P = np.array(BAND); d = np.r_[0, np.cumsum(np.hypot(*np.diff(P[:, :2], axis=0).T))]; u = np.linspace(0, d[-1], 330); R, Z, K = [np.interp(u, d, P[:, i])[:, None] for i in range(3)]; a = np.linspace(0, tau, seg, endpoint=False)[None]
    g = np.random.default_rng(4); rub = sum(np.cos(a * k + g.uniform(0, 6)) / k for k in (1, 2, 3, 5)); rub = sstep(-.3, 1.5, rub); h = np.abs(np.cos((a * n + lean * tau * (R - RM) / .073) / 2)) ** .42; cut = K * amp * (1 - .80 * rub) * (h - 1) - K * .0035 * rub; nx, nz = np.gradient(Z[:, 0]), -np.gradient(R[:, 0]); l = np.maximum(np.hypot(nx, nz), 1e-9); lip = np.exp(-((R - .402) / .016) ** 2) * (Z > 0)
    for a0, w, q in zip(g.uniform(0, tau, 13), g.uniform(.008, .030, 13), g.uniform(.0025, .0075, 13)): cut = cut - q * np.exp(-(((a - a0 + math.pi) % tau - math.pi) / w) ** 2) * lip
    R, Z = R + cut * (nx / l)[:, None], Z + cut * (nz / l)[:, None]; R = R * (1 + .0045 * np.cos(2 * a + 1.) + .0025 * np.cos(3 * a)); o = nmesh('band', np.stack([R * np.cos(a), R * np.sin(a), RZ + Z + 0 * a], -1), quads(len(u), seg, True), mat); paint_soot(o, K * (1 - sstep(.30, .80, h)) * (1 - .55 * rub) * .95); return o

BELL = [(.000, .000), (.040, .000), (.066, .004), (.086, .015), (.097, .032), (.1005, .050), (.1015, .064), (.0985, .068), (.0990, .073), (.1035, .077), (.1060, .100), (.1100, .150), (.1180, .200), (.1290, .240), (.1345, .254), (.1320, .259), (.1340, .265), (.1410, .270), (.1530, .291), (.1690, .311), (.1850, .325), (.1925, .331), (.1940, .338), (.1905, .344), (.1830, .344), (.1760, .336), (.1620, .316), (.1440, .290), (.1240, .245), (.1080, .180), (.0980, .100), (.0880, .040), (.0600, .014), (.000, .010)]      # radius, distance from the crown; up to the lip and back inside

def bell(mat, loc, rot, k=1.):
    with Group(loc=loc, rot=rot, scale=k):
        q = spline([(a, b, 0) for a, b in BELL], 460); R, H, a = np.maximum(q[:, 0], .0005)[:, None], q[:, 1][:, None], np.linspace(0, tau, 420, endpoint=False)[None]; inside = np.arange(460)[:, None] > int(np.argmax(q[:, 1])); R = R * (1 + .014 * sstep(.1, .34, H) * np.cos(2 * a + .7)); o = nmesh('bell', np.stack([R * np.cos(a), R * np.sin(a), H + 0 * a], -1), quads(460, 420, True), mat); paint_soot(o, np.where(inside, .80 * sstep(.335, .24, H) + .10, .55 * np.exp(-((H - .0705) / .0045) ** 2) + .55 * np.exp(-((H - .260) / .0050) ** 2)) + 0 * a)
        iron = m_steel('tongue', base=(.150, .125, .105), dark=(.030, .022, .017), bright=(.55, .50, .45), tarnish=.9, rust=.60, rough=.40); sweep('rod', [(.002, 0, .012), (.030, .004, .110), (.066, .006, .230), (.082, .008, .275)], .0085, iron, 12, n=30); ball('tongue', .045, iron, (.096, .010, .303), (1, 1, 1.12), seg=48); ring('argent', .034, .0105, mat, (0, 0, -.027), (math.pi / 2, 0, 0), seg=60, sec=16)

def lash(name, path, a, b, turns, r, mat, seed=5, end=.05):
    """Thread wound tightly round something: path is its axis, a and b the half axes of what is under it (to the side, up)."""
    g = np.random.default_rng(seed); n = int(turns * 40); t = np.linspace(0, 1, n); P = spline(path, 200); P = np.stack([np.interp(t, np.linspace(0, 1, 200), P[:, i]) for i in range(3)], 1); T = unit(np.gradient(P, axis=0)); S = unit(np.cross((0, 0, 1.), T)); U = np.cross(T, S); ph = tau * turns * t + .6; w = np.interp(t * turns, np.arange(int(turns) + 2), g.normal(0, .0035, int(turns) + 2))
    X = P + S * (a * np.cos(ph))[:, None] + U * (b * np.sin(ph))[:, None] + T * w[:, None]
    if end: k = np.linspace(0, 1, 16)[1:, None]; d = X[-1] - X[-2]; X = np.r_[X, X[-1] + (d / np.linalg.norm(d)) * end * k - T[-1] * end * .4 * k ** 2 + np.array((0, 0, .02)) * k ** 2]
    return tubes(name, X[None], np.full((1, len(X)), r), mat, 12)

def m_thread(name='thread', col=(.034, .0200, .0125), edge=(.115, .070, .042)):
    """Tarred thread: nearly black, waxy, paler where it rubs."""
    s = PM(name); f = s.noise(s.co(), 90, 3, .6); k = s.mul(s.convex(.006, .55, .95), s.ramp(f, [(.35, .1), (.62, 1.)])); return s.fin(s.mix(s.mul(k, .8), col, edge), s.add(.42, s.mul(f, .14)), 0., s.bump(f, .3, .004), spec=.5)

def cord_ring(H):
    band(m_old('band', tarnish=.62, verd=.55)); lean = 58.; bell(m_old('bell', base=(.68, .385, .155), dark=(.080, .042, .020), bright=(.98, .76, .46), tarnish=.80, rough=.19, radius=.010, verd=.45, wear=1.), tuple(polar(.232, HANG, .150)), (0, rad(lean), rad(HANG - 180)), 1.09)
    wire = m_steel('wire', base=(.17, .145, .125), dark=(.030, .024, .020), rust=.40, rough=.34); t = np.linspace(.1, 2.25 * tau, 150); tubes('wire', polar(RM + .0850 * np.cos(t), HANG - 3.2 + 2.9 * t / tau, RZ + .0760 * np.sin(t))[None], np.full((1, 150), .0070), wire, 10)
    # the cord from the window: once round the band and lashed to itself
    q = [(.80, .30, 0), (.68, .268, 0), (.58, .250, 0), (.50, .244, 0), (.445, .262, 0), (.390, .290, 0), (.330, .292, 0), (.262, .264, 0), (.214, .205, 0), (.208, .140, 0), (.242, .078, 0), (.310, .050, .004), (.385, .060, .012), (.440, .100, .030), (.488, .128, .046), (.526, .136, .066), (.552, .140, .096), (.570, .140, .126)]; P = np.array([polar(r, WAY, z, o) for r, z, o in q]); C = even(P / THIN, .0118) * THIN
    cord(C, H, .80, fuzz=90, seed=12, tips=(False, True), part=.10, gap=.9); lash('lash', [tuple(polar(a, WAY, .186, .020)) for a in (.427, .471, .515)], .100, .136, 6.4, .0088, m_thread())

def leave(name):
    """Out of the lashing the cord goes on in cord_rise, which lies under it: this end of it melts away."""
    for k, q in raws(name)[:1 if FAST else 5]:
        if k in ('_n', '_r', '_s0'): continue
        f = os.path.join(lib.OUT, name + k + '.npy'); a = np.load(f).astype(np.float32); X, Y = field(-.5, -.5, .5, .5, a.shape[0]); c, s_ = math.cos(rad(WAY)), math.sin(rad(WAY)); r, o = X * c - Y * s_, X * s_ + Y * c; w = np.maximum(sstep(.546, .519, r), sstep(.080, .100, -o))[..., None]
        a = a * w if k == '_b' else a * w + np.load(os.path.join(lib.OUT, name + '_s0.npy')).astype(np.float32) * (1 - w); np.save(f, a.astype(np.float16))

# ---------------------------------------------------------------- the pencil
QX, QY, QP = 1.15, .30, 560             # half its frame, pixels per unit of its maps
TIP, END = -1.050, 1.050                # the point, and the end somebody has had between their teeth
QW, QF, QT = .205, .130, .105           # half its width, half the flat on top, half its thickness
LW, LT = .070, .036                     # the lead: a joiner's, wide and flat
BITES = ((.800, .098, .050, .026, .030, .25), (.822, -.062, .052, .027, .034, -.1), (.915, .030, .046, .030, .040, .1), (.930, -.128, .046, .025, .032, -.3), (.990, .110, .036, .027, .030, .2), (.705, -.150, .038, .017, .013, 0.), (.722, .058, .036, .016, .010, .1))      # x, y, half its length, half its width, depth, turn

def word(X, Y, body, x0, y0, h, spacing=1.08, font='C:/Windows/Fonts/georgiab.ttf'):
    """Letters as a mask over a plan-view map: they begin at x0, stand on y0 and their capitals are h tall."""
    cu = bpy.data.curves.new('w', 'FONT'); cu.body = body; cu.size = 1.; cu.space_character = spacing
    if os.path.exists(font): cu.font = bpy.data.fonts.load(font)
    o = bpy.data.objects.new('w', cu); bpy.context.scene.collection.objects.link(o); bpy.context.view_layer.update(); me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); me.calc_loop_triangles(); V = np.array([v.co[:2] for v in me.vertices]); k = h / .692; V = V * k + (x0, y0); M = np.zeros(X.shape, np.float32); px = 1 / (X[0, 1] - X[0, 0])
    for t in me.loop_triangles:
        a, b, c = V[list(t.vertices)]; i0, i1 = [int(np.clip((v - X[0, 0]) * px + d, 0, X.shape[1] - 1)) for v, d in ((min(a[0], b[0], c[0]), -1), (max(a[0], b[0], c[0]), 2))]; j0, j1 = [int(np.clip((v - Y[0, 0]) * px + d, 0, X.shape[0] - 1)) for v, d in ((min(a[1], b[1], c[1]), -1), (max(a[1], b[1], c[1]), 2))]; x, y = X[j0:j1, i0:i1], Y[j0:j1, i0:i1]
        e = [(q[0] - p_[0]) * (y - p_[1]) - (q[1] - p_[1]) * (x - p_[0]) for p_, q in ((a, b), (b, c), (c, a))]; M[j0:j1, i0:i1][np.all([v >= -1e-9 for v in e], 0) | np.all([v <= 1e-9 for v in e], 0)] = 1
    bpy.data.objects.remove(o); return M, V[:, 0].max()

def pencil_body():
    """Heights seen from above: what the mill made of it, what the knife took off the front, what teeth did to the back."""
    X, Y = field(-QX, -QY, QX, QY, QP); n = lambda feat, seed, beta=2., ay=1., ax=1., cut=0.: gnoise(*X.shape, QP, feat, seed, beta, ay, ax, cut); ay = np.abs(Y); g = np.random.default_rng(21); row = lambda feat, seed, beta=1.8: n(feat, seed, beta)[X.shape[0] // 2][None]; col = lambda feat, seed, beta=2.2: n(feat, seed, beta)[:, X.shape[1] // 3][:, None]
    w = QW + .0016 * row(.5, 1); bite = np.zeros_like(X); rim = bite.copy()
    for x0, y0, a, b, d, t in BITES: c, s_ = math.cos(t), math.sin(t); u, v = (X - x0) * c + (Y - y0) * s_, -(X - x0) * s_ + (Y - y0) * c; q = np.hypot(u / a, v / b); bite = np.maximum(bite, d * np.exp(-q ** 2.8 * .9)); rim = np.maximum(rim, d * .22 * np.exp(-((q - 1.42) / .30) ** 2))
    k = .010; top = QT - k * np.log(np.exp((ay - QF) * 1.12 / k) + 1); far = sstep(.93, 1.05, X + .010 * col(.12, 5)); split = np.zeros_like(X)
    for y0, l, q in ((.022, .150, .0050), (-.088, .095, .0042), (.142, .110, .0040), (-.160, .070, .0040)): t = np.clip((X - END + l) / l, 0, 1.2); split = np.maximum(split, np.exp(-((Y - y0 - .010 * np.sin((X - y0) * 21)) / (q * t + 1e-5)) ** 2) * sstep(0, .25, t))
    top = top - bite + rim * (1 - np.clip(bite / .030, 0, 1)) - far ** 1.6 * .088 - .030 * split + .0010 * n(.05, 3, 1.6, 1., 9.) * sstep(.62, .95, X)
    # knife: planes round the axis. Each goes along the lead first and then out through the wood, and no two leave the paint at the same place
    z = top.copy(); who = np.zeros(X.shape, np.int8); F = [(-67, .600, .16, 0.), (-36, .720, .190, .004), (-4, .575, .175, 0.), (24, .700, .195, .003), (55, .610, .165, .001)]
    def plane(D, a, k):
        q = (D - Y * np.sin(a)) / np.cos(a); m = q < z; who[m] = k; z[m] = q[m]
    sup = lambda a, hw, hf, ht, dz=0.: max(hf * abs(math.sin(a)) + ht * math.cos(a), hw * abs(math.sin(a)) + (ht - dz) * math.cos(a))
    for i, (deg, L, l, d) in enumerate(F): a = rad(deg); b = sup(a, QW, QF, QT, (QW - QF) * 1.12); plane(np.interp(X, (TIP, TIP + l, TIP + L, TIP + L + 1.), (sup(a, .036, .030, .016), sup(a, LW + .004, LW - .008, LT + .003, .012) + d, b, b + (b - sup(a, LW, LW, LT)) / (L - l))) - .0060 * np.sin(np.clip((X - TIP - l) / (L - l), 0, 1) * math.pi), a, i + 1)
    # shorter strokes over them: a blade that goes in and comes out again leaves the shape of a willow leaf
    for i, (deg, xm, l, d) in enumerate(((-24, -.655, .150, .0130), (9, -.745, .115, .0100), (43, -.665, .165, .0140), (-55, -.735, .135, .0120), (-3, -.560, .105, .0120), (27, -.545, .080, .0100))):
        a = rad(deg); base = np.interp(X, (TIP, TIP + .178, TIP + .64), (sup(a, .036, .030, .016), sup(a, LW, LW - .01, LT), sup(a, QW, QF, QT, (QW - QF) * 1.12))); plane(base - d * (1 - ((X - xm + .25 * Y) / l) ** 2), a + .10 * (X - xm), i + 7)
    out = lambda sg, L, l: np.interp(X, (TIP, TIP + l, TIP + L, 9.), (.037, LW + .002, QW, QW)) - .004 * np.sin(np.clip((X - TIP - l) / (L - l), 0, 1) * math.pi); hi, lo = np.minimum(w, out(1, .63, .18)), np.minimum(w, out(-1, .69, .165)); nib = lambda y0: sum(d * np.exp(-((X - x) / r) ** 2) for x, r, d in y0)
    hi, lo = hi - nib(((.905, .038, .017), (.985, .032, .022), (.800, .034, .010), (.300, .016, .005), (-.660, .060, .006))), lo - nib(((.930, .042, .021), (.850, .036, .011), (1.005, .030, .016), (-.140, .022, .006), (-.720, .050, .007)))
    e = END - .062 * (ay / QW) ** 3.4 + .0075 * col(.10, 6) + .0022 * col(.016, 7, 1.4) - .055 * split; tip = TIP + .020 * (ay / .036) ** 2.2; on = (Y < hi) & (Y > -lo) & (X < e) & (X > tip); z = np.minimum(z, .016 + 1.6 * np.maximum(X - tip, 0)); z = np.minimum(z, .030 + 1.5 * np.maximum(e - X, 0) ** .7); return X, Y, np.where(on, np.maximum(z, -.060), -9.), top, on, split, who

def pencil_maps():
    """Dark red lacquer over a pale ground over cedar; gold leaf most of which has gone; and what a pocket, a knife and teeth leave."""
    X, Y, z, top, on, split, who = pencil_body(); n = lambda feat, seed, beta=2., ay=1., ax=1., cut=0.: gnoise(*X.shape, QP, feat, seed, beta, ay, ax, cut); ay = np.abs(Y); z = np.where(on, z, 0); deep = np.maximum(top - z, 0); a, b, c, grain, hair = n(.6, 11), n(.12, 12), n(.030, 13, 1.8), n(.030, 14, 1.6, 1., 22.), n(.010, 15, 1.3, 1., 40.)
    wood = np.zeros((*X.shape, 3), np.float32) + np.array((.300, .135, .052), np.float32); mixc(wood, (.530, .300, .135), sstep(-2.2, 2.4, .7 * grain + .8 * a)); mixc(wood, (.185, .080, .032), sstep(.9, 2.6, hair) * .30); tone = np.array((0, .04, -.24, .14, -.08, .26, 0, -.20, .22, -.10, .10, .02, -.12), np.float32)[who]; wood *= (1 + tone)[..., None]; edge = np.zeros_like(X); edge[:, 1:] += who[:, 1:] != who[:, :-1]; edge[1:] += who[1:] != who[:-1]; edge = np.clip(gblur(np.clip(edge, 0, 1).astype(np.float32), 1.1) * 2.2, 0, 1) * (who > 0); mixc(wood, (.660, .430, .230), edge * .75)
    lead = (ay / LW) ** 4 + (np.abs(z) / LT) ** 4 < 1; core = gblur((lead & on).astype(np.float32), .8); near = gblur((lead & on).astype(np.float32), 26, 40); mixc(wood, (.060, .052, .047), np.clip(near * 1.5, 0, 1) * (.42 + .20 * sstep(-1, 1, grain))); mixc(wood, (.190, .088, .040), sstep(.2, 1.8, b + .6 * a) * .35)
    gl = np.zeros_like(wood) + np.array((.035, .030, .023), np.float32); mixc(gl, (.156, .132, .101), sstep(-.6, 1.6, hair + .7 * grain) * .75); mixc(gl, (.011, .010, .008), sstep(.8, 1.8, c) * .5); gl *= (1 + 2.4 * tone)[..., None]; mixc(gl, (.306, .262, .203), edge * .55); mixc(gl, (.340, .291, .225), np.exp(-((X - TIP - .030 - .5 * np.maximum(Y, 0)) / .026) ** 2) * sstep(-.030, .012, Y) * (.55 + .25 * sstep(-1, 1, hair)))      # warm, or it turns blue on the paper; what it wrote with last shines
    # lacquer: thin on the edges, lifted round the teeth and where the knife went in, and knocked off here and there
    m1, x1 = word(X, Y, 'IND\u00daSTRIA BRASILEIRA', -.705, -.033, .066, 1.12); m2, x2 = word(X, Y, 'N\u00ba 2', x1 + .140, -.033, .066, 1.05); keep = np.exp(-(((X - (x1 + x2) / 2 - .070) / .110) ** 2 + (Y / .060) ** 2) ** 2)      # the number is the part nobody rubbed away
    ridge = np.exp(-((ay - QF) / .013) ** 2); side = sstep(.180, .204, ay); start = np.exp(-np.maximum(X + .47, 0) / .05); back = sstep(.68, 1.00, X); teeth = np.zeros_like(X)
    for x0, y0, r0, r1, d, t in BITES: teeth = np.maximum(teeth, np.exp(-(((X - x0) / (r0 * 1.35)) ** 2 + ((Y - y0) / (r1 * 1.45)) ** 2) ** 1.5) * min(1, d / .020))
    f = .90 * n(.095, 16, 2.4, 1.35) + .12 * c + .14 * grain - .16; f = f + 1.45 * ridge * sstep(-.6, 1.2, b + a) + 1.30 * side * sstep(-.4, 1.0, b) + .60 * start * sstep(-.5, 1., b) + .95 * back + 1.05 * teeth + 2.6 * sstep(.965, 1.020, X + .010 * b) - 1.6 * keep; rub = sstep(.35, .95, n(.16, 26, 2.2, 3., .7) + .25 * c - .3) * np.maximum(np.exp(-((ay - QF - .002 * c) / .0075) ** 2), .9 * sstep(.194, .203, ay)) * sstep(-.42, -.2, X); bare = np.maximum(sstep(1.84, 1.93, f), sstep(.42, .62, rub)); thin = np.maximum(sstep(1.40, 1.90, f), sstep(.05, .45, rub)) * (1 - bare)
    red = np.zeros_like(wood) + np.array((.172, .0105, .0085), np.float32); mixc(red, (.092, .0060, .0060), sstep(-.3, 1.7, a + .7 * b) * .75); mixc(red, (.260, .0240, .0165), sstep(.2, 1.9, n(.05, 17, 2., 1., 5.) - .3 * a) * .5); mixc(red, (.330, .062, .040), thin * .55)
    sc = np.maximum(strokes(X, Y, 44, 23, (-.55, -.20, .95, .20), (.05, .30), (.0008, .0018), 0., .22, .03), strokes(X, Y, 34, 24, (-.50, -.20, 1., .20), (.02, .08), (.0009, .0020), None, .5, .04)); mixc(red, (.310, .060, .042), sc * .50); crack = sstep(.955, 1.0, 1 - np.abs(n(.070, 18, 2.2, 1., 2.2))) * sstep(.50, .85, X) * .7; mixc(red, (.020, .004, .004), crack)
    sx = x1 + .072; r, t = np.hypot(X - sx, Y), np.arctan2(Y, X - sx); sun = np.maximum(r < .0145, (r > .020) & (r < .020 + .020 * np.abs(np.cos(t * 4)) ** 3)); leaf = gblur(np.maximum(np.maximum(m1, m2), sun).astype(np.float32), .7)
    worn = sstep(-.70, .55, n(.16, 19, 2.) + .45 * c + .35 * grain + .30) * (1 - .8 * sc); worn = np.maximum(worn, .80 * keep * (1 - .6 * sc)) * (1 - bare); gold = leaf * worn; mixc(red, (.075, .0060, .0055), leaf * .55); mixc(red, (.500, .300, .092), gold * .92); mixc(red, (.800, .580, .250), gold * sstep(.4, 1.6, c) * .35)
    old = wood.copy(); mixc(old, (.150, .070, .030), .42 + .20 * sstep(-1, 1, b)); mixc(old, (.420, .225, .100), sstep(.0, 1.4, grain) * .40); inside = gblur(bare, 2.2); ring_ = np.clip((1 - inside) * bare * 2.1, 0, 1); mixc(old, (.480, .375, .255), ring_ * .75)
    mixc(old, (.055, .026, .013), np.clip(teeth * 1.1, 0, 1) * .45)
    col = red; mixc(col, old, bare); cut = sstep(.0022, .0036, deep) * (X < -.2); ground = sstep(.0003, .0010, deep) * (1 - cut) * (X < -.2); mixc(col, (.560, .450, .310), ground); mixc(col, wood, cut); mixc(col, gl, core)
    mixc(col, (.020, .010, .007), sstep(.9, 2.2, b + .5 * c) * .20); mixc(col, (.030, .006, .005), (1 - cut) * (1 - bare) * np.clip(.42 * np.exp(-np.maximum(X + .47, 0) / .16) + .30 * sstep(.62, .95, X), 0, 1) * sstep(-1.4, .8, a + .8 * b)); mixc(col, (.035, .020, .012), crack * bare); mixc(col, (.030, .015, .008), split * (X > .8) * .9)
    chat = np.sin(X * tau / .021 + 2.2 * b + 9 * Y) * sstep(-.2, 1.2, n(.12, 20)); H = (.0006 * grain + .0004 * hair) * cut + (.0012 * grain + .0007 * hair) * bare * (1 - cut) - .0036 * gblur(bare * (1 - cut), 1.3) + .0005 * chat * cut * (1 - core) - .0014 * sc * (1 - cut) - .0016 * leaf * (1 - bare) - .0022 * crack + .0006 * hair * core + .0004 * a
    rough = .235 + .025 * b + .16 * thin + .10 * sstep(.2, 1.8, a) + .10 * sc - .04 * gold; rough = rough * (1 - bare) + .66 * bare; rough = rough * (1 - np.maximum(cut, ground)) + (.60 + .05 * grain) * np.maximum(cut, ground); rough = rough * (1 - core) + (.30 + .05 * hair) * core; return col, H, np.clip(rough, .12, .95)

def pencil_stub():
    maps('pencil', '8', pencil_maps); X, Y, z, top, on, split, who = pencil_body(); mt = painted('pencil', 'pencil', -QX, -QY, 2 * QX, 2 * QY, spec=.30); z = np.where(on, z + QT + .010, 0)
    heightfield('pencil', z, -QX + .5 / QP, -QY + .5 / QP, QP, mt, .004)

# ---------------------------------------------------------------- from the ring to the window
VW, VH, VX, VY = 6.2, 8.6, .95, .96     # its frame, and where in it the ring is
LENS, OPEN, GROW = 3.6, .33, .222       # height of the eye over the ring, width of its pupil, and how much wider the cord looks with every unit of table it has crossed

def cord_rise(H):
    """The cord on its way up to the blind, over the heads of the two of them: it comes towards the eye, so it swells and goes out of focus."""
    m = GROW * LENS; r = np.linspace(.30, 4.05, 300); z = .244 + m * (np.maximum(r - .50, 0) ** 2 / (np.maximum(r - .50, 0) + .55)); P = polar(r, WAY, z)[::-1]; C = even(P / THIN, .0118) * THIN; L = np.linalg.norm(np.diff(C, axis=0), axis=1).sum(); cord(C, H, L + .30, fuzz=110, seed=31)
    l = bpy.data.lights.new('window', 'SUN'); l.energy = 5.5; l.angle = rad(8); l.color = (1, .97, .92); o = bpy.data.objects.new('window', l); o.rotation_euler = Vector((-.92718, .37461, .46)).to_track_quat('Z', 'Y').to_euler(); bpy.context.scene.collection.objects.link(o)

def eye():
    """Not from straight above, as everything else: from where the two of them look, with a lens as wide open as an eye in the dark."""
    c = bpy.context.scene.camera; d = c.data; d.type = 'PERSP'; d.sensor_fit = 'AUTO'; d.sensor_width = 36.; d.lens = 36. * LENS / VH; d.shift_x, d.shift_y = (.5 - VX) * VW / VH, (VY - .5); c.location = (0, 0, .244 + LENS); c.rotation_euler = (0, 0, 0); d.clip_start = .01; d.dof.use_dof = True; d.dof.focus_distance = LENS; d.dof.aperture_fstop = d.lens / 1000 / OPEN

def dissolve(name):
    """It begins under the lashing of the ring and is gone before the frame ends."""
    f = os.path.join(lib.OUT, name + '_b.npy'); a = np.load(f).astype(np.float32); h, w = a.shape[:2]; X, Y = np.meshgrid(((np.arange(w) + .5) / w - VX) * VW, (VY - (np.arange(h) + .5) / h) * VH); c, s_ = math.cos(rad(WAY)), math.sin(rad(WAY)); r = X * c + Y * s_; k = sstep(.44, .48, r) * (1 - sstep(4.4, 9.4, r)); a *= k[..., None]; a[..., :3] *= (1 - .55 * np.exp(-((r - .52) / .055) ** 2))[..., None]; np.save(f, a.astype(np.float16))

if __name__ == '__main__':
    t0 = time.time(); H = paint_rope() if any(want(n) for n in ('cord_pull', 'cord_ring', 'cord_rise')) else None
    if want('cord_pull'): ring_sky(); cord_pull(H); print('BUILT %.1f s' % (time.time() - t0), flush=True); view(1.2, 2., 200, (0, 0), 0.); passes('cord_pull', 400, flat=True); fade('cord_pull', .13); note('cord_pull', pivot=project((0, PY, 0)), cordWidth=round(2 * RR * THIN, 4), axis='the cord comes in from above, at the pivot')
    if want('cord_ring'): ring_sky(); cord_ring(H); print('BUILT %.1f s' % (time.time() - t0), flush=True); view(1., 1., 256, (0, 0), 0.); passes('cord_ring', 400, flat=True); leave('cord_ring'); note('cord_ring', anchor='ring centre = frame centre', window=[-.57358, -.81915])
    if want('pencil_stub'): suns(stage(0.)); pencil_stub(); print('BUILT %.1f s' % (time.time() - t0), flush=True); view(2 * QX, 2 * QY, 300, (0, 0), 0.); passes('pencil_stub', 400, flat=True); note('pencil_stub', axis='lies along x, the point on the left', length=END - TIP)
    if want('cord_rise'): neutral(); cord_rise(H); print('BUILT %.1f s' % (time.time() - t0), flush=True); view(VW, VH, 100, ((.5 - VX) * VW, (VY - .5) * VH), 0.); eye(); passes('cord_rise', 900, nr=False, shadow=False); dissolve('cord_rise'); note('cord_rise', pivot=[VX * VW * 100, VY * VH * 100], way=[-.57358, -.81915], grows=round(1 + GROW * 9, 2))
    print('TIME %.0f s' % (time.time() - t0), flush=True)

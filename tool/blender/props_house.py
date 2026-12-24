"""The watch without hands (item_watch), its big face for the middle of the table (watch_dial) with a loose hand of blued steel (watch_hand), and the
brass cups of black wax where the house keeps its blue flames (cup, cup_glow, cup_broken).

    blender -b --factory-startup -t 4 -P tool/blender/props_house.py -- only=item_watch,watch_dial,watch_hand,cup,cup_glow,cup_broken [draft|fast|spp=N]

The big face is read from both ends of the table, so it survives half a turn, cracks included. Its only numbers are the two sevens, one upright for each
person: the mark their hand has to reach. The hand turns in the game: its light has no side."""
import sys, os, time; sys.path.insert(0, os.path.dirname(__file__))
from props_letters import *
import props_items as I

# ---------------------------------------------------------------- face of the watch
def cracks_of(kind, X, Y):
    """Broken glass: distance to the nearest crack over its own width, and how strong the crack is there. Radius of the face = 1."""
    D, K = np.full(X.shape, 9., np.float32), np.zeros_like(X); big = kind == 'big'; r0 = .95; ph = rad(128) if big else rad(146); ip = np.array((math.cos(ph), math.sin(ph))) * (.90 if big else .56); g = np.random.default_rng(4 if big else 9)
    rays = [(-88, .46), (-52, .92), (-24, .60), (8, 1.05), (37, .52), (70, .34)] if big else [(-150, .40), (-96, .52), (-48, 1.06), (-8, 1.32), (30, 1.20), (74, .70), (122, .42)]
    for sg in ((1, -1) if big else (1,)):
        for i, (a, L) in enumerate(rays):
            a = ph + math.pi + rad(a); p = [ip]; q = ip.copy(); n = 5
            for j in range(n): a += g.normal(0, .13) if sg > 0 else 0; q = q + L / n * np.array((math.cos(a), math.sin(a))); p.append(q)
            if sg > 0: cracks_of.keep[(kind, i)] = p
            p = cracks_of.keep[(kind, i)]; d, t, _ = polyline(X * sg, Y * sg, p, np.linspace(0, 1, n + 1), .004, 60 + i); w = (.0021 if big else .0040) * (1.25 - .75 * t); k = (1 - .80 * t); m = d / w < D; D, K = np.where(m, d / w, D), np.where(m, k, K)
            if i in (1, 3):                                              # a side crack
                b = p[2] + (p[3] - p[2]) * .4; e = a + .75 * (-1) ** i; pts = [b, b + .14 * np.array((math.cos(e), math.sin(e))), b + .30 * np.array((math.cos(e + .2), math.sin(e + .2)))]; d, t, _ = polyline(X * sg, Y * sg, pts, (0, .5, 1), .004, 80 + i); m = d / (w * .7) < D; D, K = np.where(m, d / (w * .7), D), np.where(m, (1 - t) * .7, K)
        q = np.hypot(X * sg - ip[0], Y * sg - ip[1]); star = sstep(.034, .010, q + .010 * np.sin(np.arctan2(Y * sg - ip[1], X * sg - ip[0]) * 7)) * (.75 if big else 1.); K = np.maximum(np.where(D < 3, K, 0), star); D = np.where(star > .3, np.minimum(D, .2), D)
    return D, K * (np.hypot(X, Y) < r0 + .04)
cracks_of.keep = {}

SEVEN = (130 / 262, 54 / 262)           # the sevens of the big face: distance from the centre and height, in radii (262 px of the table)
def seven(U, V):
    """Signed distance, positive inside, to a fat old watchmaker's 7: one unit tall, centred, its stem flared like a ray of the house sun."""
    P = np.vstack([bez((-.375, .500), (0, .482), (.375, .500), 14), bez((.375, .500), (.352, .440), (.352, .372), 6)[1:], bez((.352, .372), (.110, .060), (.098, -.500), 26)[1:], bez((.098, -.500), (-.050, -.486), (-.198, -.500), 8)[1:], bez((-.198, -.500), (-.165, -.050), (.112, .272), 26)[1:], bez((.112, .272), (-.080, .268), (-.205, .272), 8)[1:], bez((-.205, .272), (-.232, .180), (-.262, .118), 8)[1:], bez((-.262, .118), (-.320, .126), (-.385, .118), 5)[1:], bez((-.385, .118), (-.362, .310), (-.375, .500), 12)[1:]])
    out = np.full(U.shape, -9., np.float32); m = (np.abs(U) < .85) & (np.abs(V) < .95); u, v = U[m], V[m]; d = np.full(u.shape, 9.); ins = np.zeros(u.shape, bool)
    for a, b in zip(P[:-1], P[1:]):
        e = b - a; q = np.clip(((u - a[0]) * e[0] + (v - a[1]) * e[1]) / max(e @ e, 1e-12), 0, 1); d = np.minimum(d, np.hypot(u - a[0] - q * e[0], v - a[1] - q * e[1])); c = (a[1] > v) != (b[1] > v); ins ^= c & (u < a[0] + (v - a[1]) * e[0] / (e[1] if abs(e[1]) > 1e-9 else 1e-9))
    out[m] = np.where(ins, d, -d); return out

def face_maps(kind):
    """Fired enamel: railway track of 60 marks, twelve batons, the house sun in the middle. No numbers but the two sevens of the big one."""
    big = kind == 'big'; PX = 620 if big else 460; X, Y = field(-1.02, -1.02, 1.02, 1.02, PX); sh = X.shape; n = lambda feat, seed, beta=2., cut=0.: gnoise(*sh, PX, feat, seed, beta, 1., 1., cut); r, th = np.hypot(X, Y), np.arctan2(X, Y); aa = .7 / PX; B = 1. if big else 1.75
    a, b, fine = n(.9, 1), n(.16, 2), n(.02, 3, 1.4); col = np.zeros((*sh, 3), np.float32) + np.array((.600, .520, .375), np.float32); mixc(col, (.470, .370, .225), sstep(-.4, 1.8, a + .4 * b) * .60); mixc(col, (.700, .640, .500), sstep(.2, 1.7, -a + .3 * b) * .45)
    mixc(col, (.330, .225, .110), sstep(.80, 1.0, r + .03 * b + .02 * a) * .50); mixc(col, (.300, .200, .100), sstep(.20, .03, r + .02 * b) * .55)
    k = np.round(th / (tau / 60)); t = r * np.sin(th - k * tau / 60); k = k.astype(int) % 60; five = k % 5 == 0; quarter = k % 15 == 0; bar = lambda w, r0, r1: np.clip(.5 + np.minimum(np.minimum(w - np.abs(t), r - r0), r1 - r) / (2 * aa), 0, 1); ln = lambda R, w: np.clip(.5 + (w - np.abs(r - R)) / (2 * aa), 0, 1)
    if big:
        ink = np.maximum(ln(.948, .0028), ln(.886, .0028)); ink = np.maximum(ink, np.where(five, bar(.0125, .886, .948), bar(.0038, .886, .948))); w = .0125 + .0110 * np.clip((r - .70) / .16, 0, 1); one = bar(w, .700, .862); two = np.clip(.5 + np.minimum(np.minimum(.0085 + .004 * (r - .7) / .16 - np.abs(np.abs(t) - .0185), r - .672), .862 - r) / (2 * aa), 0, 1); ink = np.maximum(ink, np.where(quarter, two, np.where(five, one, 0)))
    else: ink = np.maximum(ln(.940, .0060), np.where(five, 0, bar(.0095, .870, .940))); ink = np.maximum(ink, np.where(five, bar(.032 + .014 * quarter, .640 - .06 * quarter, .940), 0))
    num = np.full_like(X, -9.)
    if big:                                                               # one seven for each person; rings and rays stop short of it
        for sg in (1, -1): num = np.maximum(num, seven(X * sg / SEVEN[1], (Y * sg + SEVEN[0]) / SEVEN[1]))
    free = 1 - sstep(-.215, -.115, num); pull = 1 + .042 * sstep(.215, .335, r) * (np.abs(X) < .062) * big / np.maximum(r, 1e-3)
    st = picture('stamp_live.png')[..., 0]; Rs = .40 if big else .46; sun = bil(st, X * pull / (2 * Rs) + .5, Y * pull / (2 * Rs) + .5) * (r * pull < Rs); wave = np.cos(th * 120) * sstep(.480, .495, r) * sstep(.652, .635, r); wear = sstep(-2.6, -1.5, b + .5 * fine)
    mixc(col, (.330, .225, .105), sstep(-.2, .5, wave) * (sstep(.47, .51, r) * .20 * free if big else 0.)); mixc(col, (.340, .135, .032), sun * wear * .86); mixc(col, (.090, .045, .020), np.clip(lib.gblur(sun, .0035 * PX) * (1 - lib.gblur(sun, .0035 * PX)) * 4 - .35, 0, 1) * wear * (.55 if big else 0))
    if big: mixc(col, (.300, .185, .075), np.maximum(ln(.455, .0030), np.maximum(ln(.662, .0030), ln(.474, .0014))) * .75 * free)
    if big: k7 = num * SEVEN[1] * PX + .9 * b + .5 * fine; mixc(col, (.160, .0095, .0055), np.clip(.5 + k7 / 1.5, 0, 1) * (.96 * wear + .03)); mixc(col, (.060, .010, .007), np.exp(-((k7 - 1.6) / 1.5) ** 2) * wear * .62)
    mixc(col, (.022, .017, .015), ink * (.90 * wear + .06))
    f1, f2, _ = lib.cells(X + .012 * b, Y + .012 * a, .066 if big else .12, 5); cz = sstep(.050, .010, f2 - f1) * sstep(-.6, 1.2, n(.35, 6) + .6 * sstep(.5, 1., r)); mixc(col, (.215, .140, .070), cz * (.34 if big else .22))
    H = .0010 * a - .0012 * cz; chip = np.zeros_like(X); g = np.random.default_rng(12)
    for an, rr, s in (((38, .975, .070), (163, .985, .055), (100, .990, .038)) if big else ((25, .97, .075), (250, .98, .090))):                      # knocked-off enamel shows the copper; both ends of the table get the same
        for q in ((0, 180) if big else (0,)): c = rr * math.cos(rad(an + q)), rr * math.sin(rad(an + q)); d = np.hypot(X - c[0], Y - c[1]) / s + .30 * b + .10 * fine; chip = np.maximum(chip, sstep(1.0, .93, d)); mixc(col, (.780, .730, .620), sstep(1.16, 1.02, d) * sstep(.90, 1.0, d) * .8)
    cu = np.zeros_like(col) + np.array((.110, .050, .026), np.float32); mixc(cu, (.030, .045, .036), sstep(.2, 1.2, b)); col = col * (1 - chip[..., None]) + cu * chip[..., None]; H -= .010 * chip
    dirt = sstep(.92, 1.0, r + .012 * b); mixc(col, (.060, .036, .018), dirt * .75); return col, H, np.clip(.20 + .04 * b + .35 * chip + .10 * cz + .2 * dirt, .12, .8)

def crystal_maps(kind):
    big = kind == 'big'; PX = 620 if big else 460; X, Y = field(-1.02, -1.02, 1.02, 1.02, PX); d, k = cracks_of(kind, X, Y); line = np.exp(-np.minimum(d, 6) ** 2) * k; side = np.exp(-(np.minimum(d, 9) / 2.6) ** 2) * k; g = gnoise(*X.shape, PX, .5, 21, 2.4); sc = np.exp(-(np.sin(X * 31 + Y * 17 + 2.1 * g) / .010) ** 2) * sstep(1.0, 1.8, gnoise(*X.shape, PX, .3, 22)) * .25
    r = np.hypot(X, Y); th = np.arctan2(Y, X); sheen = sstep(.60, 1.0, r) * (1. if big else .25 + .75 * np.clip(np.cos(th - rad(150)), 0, 1)); c = np.stack([np.maximum(line, sc), side, sheen], -1).astype(np.float32); return c ** 2.2 * 0 + np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4), .004 * side, np.full_like(line, .08)

def m_enamel(tag):
    s = PM('enamel'); uv = s.n('UVMap', uv_map='uv').outputs[0]; im = lambda suf, raw: image(s, os.path.join(lib.CACHE, tag + suf), uv, raw, 'EXTEND').outputs[0]; H = s.add(s.mul(im('_h.png', True), lib.HHI - lib.HLO), lib.HLO); k = s.mul(s.cavity(.10, .30, .9), .6)
    return s.fin(s.mix(k, im('_c.png', False), (.050, .030, .016)), im('_r.png', True), 0., s.bump(H, 1., 1.), coat=.45, coat_rough=.08)

def m_crystal(tag, shine=1.6, amt=.75):
    """Thin watch glass: see-through, a Fresnel sheen, white where it is broken with a dark lip beside it."""
    s = PM('glass_crystal'); uv = s.n('UVMap', uv_map='uv').outputs[0]; t = image(s, os.path.join(lib.CACHE, tag + '_c.png'), uv, True, 'EXTEND'); sp = s.n('SeparateColor', i_0=t.outputs[0]); line, side = sp.outputs[0], sp.outputs[1]; nrm = s.bump(side, .16, .012)
    f = s.n('Fresnel', i_IOR=1.5); s.link(nrm, f.inputs['Normal']); gl = s.n('BsdfGlossy', i_0=(1, 1, 1), i_Roughness=.04); s.link(nrm, gl.inputs['Normal']); cl = s.n('BsdfTransparent', i_0=s.mix(s.mul(side, .55), (1, 1, 1), (.10, .09, .07))); m = s.n('MixShader', i_0=s.sat(s.mul(f.outputs[0], shine, s.add(.05, s.mul(sp.outputs[2], .95)))), i_1=cl, i_2=gl)
    w = s.n('BsdfDiffuse', i_0=(.86, .90, .92)); m = s.n('MixShader', i_0=s.mul(line, amt), i_1=m, i_2=w); m = s.n('MixShader', i_0=s.n('LightPath').outputs['Is Shadow Ray'], i_1=m, i_2=s.n('BsdfTransparent', i_0=(.97, .98, .97))); m.name = 'BEAUTY'; helper(s, (1, 1, 1), .10, 0., nrm); return s.m

def disc(name, R, z, dome, mat, uvr, rings=60, seg=240):
    """Round sheet with a uv drawn for radius `uvr`."""
    q = np.linspace(0, 1, rings) ** .8; a = np.linspace(0, tau, seg + 1); r, t = np.meshgrid(q * R, a, indexing='ij'); X, Y = r * np.cos(t), r * np.sin(t); return nmesh(name, np.stack([X, Y, z + dome * (1 - (r / R) ** 2)], -1), quads(rings, seg + 1), mat, np.stack([X / (2.04 * uvr) + .5, Y / (2.04 * uvr) + .5], -1))

def turned_ring(name, prof, mat, seg=720, notch=None):
    """Lathe with a rippled band. prof: (r, z, notch weight)."""
    P = np.array(prof, float); d = np.r_[0, np.cumsum(np.hypot(*np.diff(P[:, :2], axis=0).T))]; u = np.sort(np.r_[np.linspace(0, d[-1], len(P) * 7), d]); R, Z, W = [np.interp(u, d, P[:, k]) for k in range(3)]; a = np.linspace(0, tau, seg, endpoint=False)[None]; k = 0
    if notch: n, amp = notch; k = amp * (np.abs(np.cos(a * n / 2)) ** .45 - 1)
    R, Z = R[:, None] + W[:, None] * k, Z[:, None] + 0 * a; o = nmesh(name, np.stack([R * np.cos(a), R * np.sin(a), Z], -1), quads(len(u), seg, True), mat); e = o.modifiers.new('es', 'EDGE_SPLIT'); e.split_angle = rad(34); return o

def item_watch():
    maps('face_small', '5', lambda: face_maps('small')); maps('crystal_small', '5', lambda: crystal_maps('small')); stage(28.); brass = m_brass('brass', tarnish=.55, rough=.21, radius=.012, verd=.25); dark = m_flat('dark', (.018, .013, .010), .6)
    with Group(loc=(-.385, -.040, .032), rot=(rad(-4), rad(3), rad(-47)), scale=1.06):
        turned_ring('case', [(.10, .000, 0), (.36, .002, 0), (.50, .018, 0), (.585, .052, 0), (.618, .092, 0), (.632, .100, 1), (.636, .110, 1), (.636, .152, 1), (.632, .162, 1), (.618, .170, 0), (.622, .182, 0), (.614, .206, 0), (.592, .222, 0), (.562, .224, 0), (.543, .212, 0), (.534, .190, 0), (.532, .150, 0)], brass, 1120, (112, .014))
        disc('face', .534, .158, .006, m_enamel('face_small'), .534); disc('crystal', .540, .196, .038, m_crystal('crystal_small', 1.7, .90), .534); lathe('arbor', [(.0, .180), (.014, .180), (.018, .176), (.034, .174), (.040, .168), (.042, .150)], brass, seg=40); lathe('hole', [(0, .1815), (.0125, .1812)], dark, seg=24)
        # neck, winding crown, bow
        ax = (-math.pi / 2, 0, 0); z = .118; turned('neck', [(.600, .086), (.640, .080), (.668, .062), (.700, .058), (.716, .066), (.728, .064)], brass, 60, loc=(0, 0, z), rot=ax, seg=56); hull = [(r * (1 + .0 * h), h) for h, r in ((.728, .050), (.734, .084), (.744, .096), (.820, .096), (.836, .086), (.846, .060), (.850, .0))]
        c = turned_ring('crown', [(r, h, 1. if .090 < r else .3 * (r > .06)) for r, h in hull], brass, 480, (22, .020)); c.location = (0, 0, z); c.rotation_euler = ax
        b = ring('bow', .175, .0215, brass, (0, .815, z), (rad(14), 0, 0), seg=110, sec=20, arc=(-68, 248)); b.scale = (1.0, 1.08, 1)
        for sx in (-1, 1): ball('lug', .034, brass, (sx * .066, .652, z), (1.15, .9, .95), 30)
    # short chain and its bar
    ch = m_brass('brass2', tarnish=.45, rough=.20, radius=.008, verd=.2); I.chain([(.395, .640, .115), (.545, .665, .060), (.735, .560, .042), (.880, .330, .040), (.850, .080, .040), (.700, -.120, .040), (.640, -.330, .042)], ch, L=.066, W=.046, r=.0150)
    with Group(loc=(.690, -.470, .052), rot=(0, 0, rad(-28))):
        turned('bar', [(-.215, .0), (-.212, .020), (-.196, .034), (-.176, .030), (-.160, .019), (-.060, .021), (-.040, .032), (0, .036), (.040, .032), (.060, .021), (.160, .019), (.176, .030), (.196, .034), (.212, .020), (.215, .0)], ch, 90, rot=XR, seg=40); ring('eye', .042, .0135, ch, (0, .066, 0), (rad(12), 0, 0), seg=44, sec=14)
    view(2.3, 2.3, 512 / 2.3, (-.0526, .0595), 28., aim_z=.08)

DR = 2.62                               # radius of the enamel; the brass goes on to 3.0
def watch_dial():
    maps('face_big', '8', lambda: face_maps('big')); maps('crystal_big', '5', lambda: crystal_maps('big')); sc = suns(stage(tilt=0., lift=24.)); brass = m_brass('brass', base=(.60, .385, .140), tarnish=.80, rough=.26, radius=.030, verd=.30, dents=.12); steel = m_steel('steel', rough=.28, radius=.010, rust=.2)
    turned_ring('bezel', [(2.600, .060, 0), (2.612, .150, 0), (2.632, .196, 0), (2.668, .214, 0), (2.712, .205, 0), (2.736, .176, 0), (2.744, .140, 0), (2.846, .138, 0), (2.852, .168, 0), (2.866, .182, 1), (2.940, .180, 1), (2.972, .162, 1), (2.994, .120, 1), (3.0, .060, 1), (2.99, .0, 1)], brass, 2880, (240, .030))
    disc('face', DR, .060, .030, m_enamel('face_big'), DR, 90, 360); disc('crystal', 2.62, .150, .040, m_crystal('crystal_big', 1.1, .50), DR, 90, 360)
    for i in range(4):                                                    # slotted screws hold the brass down
        a = rad(45 + 90 * i); x, y = 2.795 * math.cos(a), 2.795 * math.sin(a); lathe('screw', [(0, .168), (.030, .167), (.040, .160), (.044, .148), (.044, .130)], steel, (x, y, 0), seg=40); box('slot', (.074, .011, .012), (x, y, .1655), m_flat('slot', (.010, .008, .007), .9), 0, (0, 0, a * 2 + .6))
    lathe('arbor', [(0, .222), (.060, .221), (.082, .212), (.090, .196), (.094, .150), (.150, .140), (.158, .120), (.160, .090)], brass, seg=72)
    view(6.4, 6.4, 150, (0, 0), 0.)

def ring_sky(level=1.):
    """A room that is the same on every side: dark overhead, a bright band half way up. Bevels shine whichever way the piece is turned."""
    sc = neutral(level); t = sc.world.node_tree; s = NT.__new__(NT); s.t = t; bg = [n for n in t.nodes if n.type == 'BACKGROUND'][0]; z = s.n('SeparateXYZ', i_0=s.n('VectorMath', operation='NORMALIZE', i_0=s.n('TexCoord').outputs['Generated']).outputs[0]).outputs[2]
    k = s.ramp(z, [(.0, (.03, .03, .035)), (.30, (.30, .29, .28)), (.52, (2.2, 2.05, 1.85)), (.72, (.60, .58, .56)), (.90, (.20, .20, .22)), (1., (.34, .34, .36))]); s.link(s.mix(s.n('LightPath').outputs['Is Diffuse Ray'], k, (1, .985, .96)), bg.inputs[0]); bg.inputs[1].default_value = .55 * level; return sc

HX0, HX1, HY_ = -.72, 2.48, .26         # frame of the hand; it points right and turns around (0, 0)
def watch_hand():
    """Blued steel, bevelled, with a hollow moon near the tip."""
    ring_sky(); px = 520; X, Y = field(HX0, -HY_, HX1, HY_, px); y = np.abs(Y); R = lambda cx, r: r - np.hypot(X - cx, Y); smax = lambda a, b, k: np.maximum(a, b) + np.maximum(k - np.abs(a - b), 0) ** 2 / (4 * k)
    w = np.interp(X, (-.40, 0, .12, 1.60), (.030, .046, .044, .026)); arm = np.minimum(w - y, np.minimum(X + .40, 1.62 - X)); d = smax(arm, R(0, .135), .05); d = smax(d, R(-.47, .098), .04); d = smax(d, R(1.735, .150), .025); tip = np.minimum((.052 - .052 * np.clip((X - 1.86) / .50, 0, 1) ** .85) - y, X - 1.84); d = smax(d, tip * .92, .02)
    d = np.minimum(d, np.hypot(X - 1.735, Y) - .092); d = np.minimum(d, np.hypot(X + .47, Y) - .046); z = np.where(d > 0, .014 + np.minimum(d * 1.0, .026) * 1.25, 0); b = np.hypot(X, Y); z = np.where(b < .098, np.maximum(z, .046 + .020 * np.sqrt(np.clip(1 - (b / .098) ** 2, 0, 1)) + .012), z)
    s = PM('blued'); c = s.co(); big = s.noise(c, 2.2, 4, .6, .5); mid = s.noise(c, 14, 5, .66); fine = s.noise(c, 60, 4, .7); col = s.ramp(s.add(s.mul(big, .8), s.mul(mid, .2)), [(.34, (.016, .040, .170)), (.50, (.022, .070, .270)), (.60, (.060, .042, .200)), (.72, (.120, .050, .085))]); hp = s.n('SeparateXYZ', i_0=s.co(rnd=False)); hd = s.math('SQRT', s.add(s.mul(hp.outputs[0], hp.outputs[0]), s.mul(hp.outputs[1], hp.outputs[1]))); col = s.mix(s.ramp(hd, [(.105, 1.), (.190, 0.)]), col, (.013, .036, .130))                 # no heat colours on the hub
    e = s.mul(s.convex(.014), s.ramp(fine, [(.38, .1), (.60, 1.)])); sc = s.math('MAXIMUM', s.scratches(9, .016, .4, .2), s.scratches(13, .013, .4, -1.)); col = s.mix(s.sat(s.add(s.mul(e, .75), s.mul(sc, .30))), col, (.50, .56, .66)); mt = s.fin(col, s.sat(s.add(.22, s.mul(mid, .12), s.mul(fine, .06))), 1., s.bump(s.add(s.mul(fine, .4), s.mul(sc, -.4)), .06, .01))
    heightfield('hand', z, HX0 + .5 / px, -HY_ + .5 / px, px, mt, .004); lathe('cap', [(0, .0800), (.020, .0795), (.036, .0775), (.050, .0725), (.058, .0640), (.061, .0540), (.062, .0400)], m_brass('brass', base=(.200, .125, .048), bright=(.36, .25, .12), tarnish=.7, rough=.52, radius=.006, wear=.5, verd=0.), seg=64); view(HX1 - HX0, 2 * HY_, 200, ((HX0 + HX1) / 2, 0), 0.)

# ---------------------------------------------------------------- the cups of the house
CUP = [(.300, .000), (.372, .018), (.430, .062), (.462, .105), (.474, .132), (.473, .150), (.462, .161), (.444, .161), (.430, .150), (.408, .126), (.378, .098), (.346, .070), (.324, .046), (.308, .030), (.250, .022), (.160, .021), (.002, .020)]      # from the foot over the lip and down the slope
WAXR, WAXZ = .340, .066                 # the wax: radius and level
CW_, CP = 1.4, 240                      # frame and pixels per unit

def cup_grid(nt=1280):
    """Rolled lip, slope hammered into sixteen petals: from above, the house sun again."""
    P = np.array(CUP); Q = spline(np.c_[P, np.zeros(len(P))], 230)[:, :2]; a = np.linspace(0, tau, nt, endpoint=False)[None]; up = np.arange(len(Q)) > len(Q) * .30; w = sstep(.312, .350, Q[:, 0]) * sstep(.436, .418, Q[:, 0]) * up; k = np.abs(np.cos(a * 8)) ** .55; bead = np.exp(-((Q[:, 0] - .4525) / .0085) ** 2) * up; g = np.abs(np.cos(a * 36)) ** .8
    return Q[:, :1] + .0030 * w[:, None] * k, Q[:, 1:] + w[:, None] * .0270 * (k - .72) + bead[:, None] * .0060 * (g - .5), np.broadcast_to(a, (len(Q), nt)).copy()

def m_cupbrass(heavy=1.):
    """Table brass with smoke on it: the attribute `soot` says where."""
    m = m_brass('brass', base=(.78, .50, .175), tarnish=.34, rough=.17, radius=.012, grime=.75, verd=.18); s = PM.__new__(PM); s.m, s.t = m, m.node_tree; b = s.t.nodes['BEAUTY']; at = s.n('Attribute', attribute_name='soot').outputs['Fac']; f = s.noise(s.co(), 22, 4, .6); k = s.sat(s.add(s.mul(at, 1.15 * heavy), s.mul(s.math('SUBTRACT', f, .5), s.mul(at, .75)))); c0 = b.inputs['Base Color'].links[0].from_socket; r0 = b.inputs['Roughness'].links[0].from_socket
    s.link(s.mix(s.mul(k, .97), c0, (.0085, .0070, .0065)), b.inputs['Base Color']); r1 = s.sat(s.add(r0, s.mul(k, .60))); s.link(r1, b.inputs['Roughness']); s.link(s.math('SUBTRACT', 1., s.mul(k, .92)), b.inputs['Metallic']); cc = [n for n in s.t.nodes if n.type == 'COMBINE_COLOR'][-1]; s.link(r1, cc.inputs[0]); return m

def m_blackwax(hot=False):
    s = PM('blackwax'); c = s.co(); big = s.noise(c, 5, 5, .6, .4); fine = s.noise(c, 44, 4, .66); col = s.mix(s.ramp(big, [(.36, 0.), (.68, 1.)]), (.0080, .0066, .0074), (.0140, .0108, .0122)); ed = s.mul(s.convex(.016), s.ramp(fine, [(.36, .2), (.60, 1.)])); col = s.mix(s.mul(ed, .5), col, (.060, .044, .054)); col = s.mix(s.mul(s.cavity(.05, .3, .9), .6), col, (.004, .003, .004)); dust = s.ramp(s.add(s.mul(big, .6), s.mul(fine, .4)), [(.60, 0.), (.74, .10)]); col = s.mix(dust, col, (.080, .066, .062))
    if hot:                                # the flame lights the wax from inside: strongest at the foot of the wick
        p = s.n('SeparateXYZ', i_0=s.co(rnd=False)); d = s.math('SQRT', s.add(s.math('POWER', s.math('ABSOLUTE', s.math('SUBTRACT', p.outputs[0], WICK[0] * .4)), 2.), s.math('POWER', s.math('ABSOLUTE', s.math('SUBTRACT', p.outputs[1], WICK[1] * .4)), 2.))); d = s.add(d, s.mul(s.math('SUBTRACT', big, .5), .06))
        return s.fin((.170, .230, .500), .4, 0., None, coat=.15, sss=1., sss_r=(.30, .60, 1.), sss_scale=.150, emit=s.ramp(d, [(.015, (.130, .420, 1.)), (.060, (.040, .190, .740)), (.120, (.008, .055, .330)), (.200, (.0015, .013, .110)), (.310, (.0004, .003, .032))]), emit_k=1.)
    return s.fin(col, s.sat(s.add(.27, s.mul(fine, .10), s.mul(dust, .8), s.mul(big, .10))), 0., s.bump(s.add(fine, s.mul(s.noise(c, 15, 4, .6), 1.4)), .05, .010), coat=.28, coat_rough=.14, spec=.36, sss=.10, sss_r=(.5, .4, 1.), sss_scale=.03)

def paint_soot(o, v): a = o.data.attributes.new('soot', 'FLOAT', 'POINT'); a.data.foreach_set('value', np.clip(v, 0, 1).astype(np.float32).ravel())

def cup_body(mat):
    R, Z, A = cup_grid(); V = np.stack([R * np.cos(A), R * np.sin(A), Z], -1); o = nmesh('cup', V, quads(R.shape[0], R.shape[1], True), mat); n = np.array([[mnoise.fractal(Vector((math.cos(a) * 2.6, math.sin(a) * 2.6, 3.)), 1., 2., 4) for a in A[0]]]); f = np.array([[mnoise.noise(Vector((math.cos(a) * 9, math.sin(a) * 9, 5.))) for a in A[0]]])
    lick = lambda a0, w, top: np.exp(-(((A - a0 + math.pi) % tau - math.pi) / w) ** 2) * sstep(top + .035, top - .045, R + .030 * f); vale = (1 - np.abs(np.cos(A * 8)) ** .55) ** 1.3 * sstep(.448, .400, R) * .62; deep = sstep(.392, .338, R + .020 * n) * .60; far = np.maximum(lick(1.95, .46, .505), np.maximum(.55 * lick(-.62, .26, .455), .45 * lick(3.7, .22, .445))); paint_soot(o, 1 - (1 - vale) * (1 - deep) * (1 - far)); return V

def cup_wax(mat):
    """Black wax a finger below the lip, a sunken pool round the wick, one run that went over the edge and a few splashes."""
    px = 560; X, Y = field(-.56, -.56, .56, .56, px); r, a = np.hypot(X, Y), np.arctan2(Y, X); n = lambda feat, seed, cut=.022: gnoise(*X.shape, px, feat, seed, 3., 1., 1., cut); P = np.array(CUP[4:]); zb = np.interp(r, P[::-1, 0], P[::-1, 1]) + .0175 * .28 * 0; zb = np.where(r > .473, np.interp(r, (.473, .497), (.135, .0)), zb)
    q = np.hypot(X - .018, (Y + .012) * 1.06) + .024 * n(.30, 2, .03) + .007 * n(.09, 12, .008); pool = sstep(.232, .110, q); skin = sstep(.300, .262, q + .010 * n(.16, 15, .01)); z = WAXZ + .0034 * n(.26, 1, .02) + .0012 * n(.085, 9, .006) - .0050 * skin - .0125 * pool * (1 + .22 * n(.14, 13, .01)) + .0026 * np.exp(-((q - .236) / .014) ** 2) * (.7 + .5 * n(.13, 14, .01)) + .0011 * np.sin(q * 210 + 2 * n(.2, 16, .02)) * np.exp(-((q - .165) / .040) ** 2) + .011 * np.exp(-(r / .032) ** 2) + .017 * np.exp(-np.maximum(WAXR - r, 0) / .016); wax = r < WAXR + .006 * n(.12, 3, .01); z = np.where(wax, z, 0)
    run = np.zeros_like(X)
    for a0, w, r1, h in ((2.55, .040, .462, .0120), (-1.10, .028, .440, .0100)):                    # runs down the slope into the pool
        d = ((a - a0 + math.pi) % tau - math.pi) * r + .012 * np.sin(r * 22 + a0); k = np.clip(1 - (d / (w * (1.35 - 1.1 * np.clip((r - .34) / .12, 0, 1)))) ** 2, 0, 1) * sstep(r1, r1 - .020, r) * sstep(.30, .345, r); run = np.maximum(run, h * k ** .8); e = np.hypot(X - (r1 - .022) * math.cos(a0), Y - (r1 - .022) * math.sin(a0)) / (w * .72); run = np.maximum(run, h * 1.25 * np.clip(1 - e ** 2.4, 0, 1) ** .6)
    for a0, r0, s in ((.62, .405, .017), (.78, .448, .010), (1.20, .392, .012), (4.55, .414, .014), (3.35, .458, .009), (5.75, .398, .011)): e = np.hypot(X - r0 * math.cos(a0), Y - r0 * math.sin(a0)) / s; run = np.maximum(run, .55 * s * np.clip(1 - e * e, 0, 1) ** .5)
    z = np.maximum(z, np.where(run > .0012, np.maximum(zb, WAXZ) + run, 0)); return heightfield('wax', z, -.56 + .5 / px, -.56 + .5 / px, px, mat, .024)

WICK = (.062, -.046, .150)
def cup_wick():
    """Burnt down and bent over, so that it shows from above."""
    pts = [(-.040, .034, .050), (-.044, .037, .096), (-.030, .025, .136), (.012, -.008, .152), WICK]; char = m_flat('char', (.018, .015, .014), .9, bump=.6, scale=60); sweep('wick', pts, [.0200, .0210, .0215, .0200, .0140], char, n=34, up=(.3, 1, 0)); rough_up(bake(bpy.data.objects['wick']), .0055, 26, 3, 1.); ball('ember', .0190, m_flat('ash', (.26, .225, .205), .95, bump=.6, scale=70), WICK, (1, 1, .9), 16)

def cup_ash():
    g = np.random.default_rng(21); mats = [m_flat('ash%d' % i, c, .95, bump=.6, scale=70) for i, c in enumerate(((.200, .180, .165), (.020, .017, .016)))]
    for i, (a, d) in enumerate(((2.6, .120), (2.2, .190), (-1.9, .150), (.75, .235), (-2.7, .260), (.20, .285), (1.30, .275), (-.85, .215))):
        q = g.uniform(.0060, .0115); m = 6; t = np.sort(g.uniform(0, tau, m)); pts = np.c_[np.cos(t), np.sin(t) * .6] * q * g.uniform(.7, 1.2, (m, 1)); vs = [(*p, 0) for p in pts] + [(*(p * .6), q * .7) for p in pts]; mesh('crumb', vs, [tuple(range(m, 2 * m))] + [(j, (j + 1) % m, m + (j + 1) % m, m + j) for j in range(m)], mats[i % 3 > 0], smooth=False, bevel=.001, seg=1); c = bpy.context.scene.collection.objects[-1]; c.location = (d * math.cos(a), d * math.sin(a), WAXZ - .0165 * (d < .17) - .006 * (d < .25) + .0015); c.rotation_euler = (0, 0, g.uniform(0, 6))

def cup(hot=False): cup_body(m_cupbrass()); cup_wax(m_blackwax(hot)); cup_wick(); cup_ash(); view(CW_, CW_, CP, (0, 0), 0.)

def cup_glow():
    """Only what the blue flame does to the wax and to the inside of the brass. Added on top of `cup`."""
    stage(tilt=0., env=0.); cup(True); [bpy.data.objects.remove(o) for o in list(bpy.data.objects) if o.type == 'LIGHT']; x, y, z = WICK; point((0, 0, .150), .085, .030, (.10, .34, 1.)); point((0, 0, .330), .11, .070, (.12, .38, 1.))

def cup_broken():
    """Shot through: lip beaten in on one side, torn and holed, the wax in pieces, two pellets still there."""
    stage(tilt=0., lift=16.); R, Z, A = cup_grid(1280); g = np.random.default_rng(6); hit = -.62; da = lambda a0: (A - a0 + math.pi) % tau - math.pi; k = np.exp(-(da(hit) / .52) ** 2) * sstep(.30, .46, R); k2 = np.exp(-(da(2.05) / .30) ** 2) * sstep(.36, .46, R); k3 = np.exp(-(da(-2.45) / .24) ** 2) * sstep(.36, .46, R); jag = np.interp(A, np.linspace(0, tau, 90), g.normal(0, 1, 90))
    X, Y = R * np.cos(A), R * np.sin(A); ux, uy = math.cos(hit), math.sin(hit); push = .185 * k; X, Y, Z = X - ux * push, Y - uy * push, Z * (1 - .55 * k) + .012 * jag * k; X, Y = X * (1 - .13 * k2 - .09 * k3), Y * (1 - .13 * k2 - .09 * k3); Z = Z + .030 * k2 - .020 * k3 + .010 * np.sin(5 * A + 1) * sstep(.36, .46, R)
    X, Y = X + .012 * np.sin(3 * A) * (R > .38), Y + .010 * np.cos(2 * A + 1) * (R > .38); keep = np.ones(R.shape, bool); lift = np.zeros_like(R)
    for a0, dep, wd in ((hit + .34, .365, .120), (hit - .42, .375, .085), (2.12, .405, .060)):                                       # tears: V-shaped, edges curled up
        w = wd * np.clip((R - dep) / (.474 - dep), 0, 1) * (1 + .22 * jag); d = np.abs(da(a0)); c = (R > dep) & (d < w) & (Z > .02); keep &= ~c; lift += .055 * np.exp(-np.maximum(d - w, 0) / .045) * sstep(dep, .470, R)
    for r0, a0, s in ((.392, 2.62, .032), (.215, -1.95, .033), (.415, .42, .030), (.130, .95, .031)):                                 # pellet holes punched through
        d = np.hypot(R * np.cos(A) - r0 * math.cos(a0), R * np.sin(A) - r0 * math.sin(a0)); keep &= ~(d < s * (1 + .12 * np.sin(9 * A) + .10 * jag)); lift += .020 * np.exp(-((d - s * 1.25) / .012) ** 2)
    V = np.stack([X, Y, np.maximum(Z + lift, .001)], -1); F = quads(R.shape[0], R.shape[1], True); ok = keep.ravel()[F].all(1); o = nmesh('cup', V, F[ok], m_cupbrass(.9)); m = o.modifiers.new('sol', 'SOLIDIFY'); m.thickness = .010; m.offset = -1; n = jag * .02; paint_soot(o, sstep(.44, .34, R + n) * .80 + .9 * np.exp(-(da(1.95) / .45) ** 2) * sstep(.50, .42, R) + .45 * k)
    cyl('under', .30, .0, .006, m_flat('under', (.010, .008, .007), .95), ch=.001)
    # what is left of the wax: slabs tipped every way, bright where they broke
    px = 560; x, y = field(-.46, -.46, .46, .46, px); r = np.hypot(x, y); nz = lambda feat, sd: gnoise(*x.shape, px, feat, sd, 2.2, 1., 1., .003); wob = .018 * nz(.20, 3); f1, f2, idd = lib.cells(x + wob, y + .018 * nz(.20, 4), .170, 9, .95); gap = f2 - f1; h1, h2, h3 = [((idd * q) % 1) for q in (7.31, 13.7, 29.9)]
    gone = (h1 < .24) | (np.hypot(x - .30 * ux, y - .30 * uy) < .135 + .03 * nz(.10, 5)) | (np.hypot(x - .13 * math.cos(.95), y - .13 * math.sin(.95)) < .060); solid = (gap > .070 + .030 * nz(.06, 6).clip(-1, 1)) & ~gone & (r < .330); tilt_ = (h2 - .5) * .22 * x + (h3 - .5) * .22 * y; z = np.where(solid, .072 + .020 * (h2 - .5) + tilt_ + .0025 * nz(.2, 7) - .014 * sstep(.20, .15, r) - .020 * sstep(.17, .07, gap), 0); fresh = np.where(solid, sstep(.190, .085, gap), 0)
    w = m_blackwax(); s = PM.__new__(PM); s.m, s.t = w, w.node_tree; b = s.t.nodes['BEAUTY']; at = s.n('Attribute', attribute_name='soot').outputs['Fac']; c0 = b.inputs['Base Color'].links[0].from_socket; s.link(s.mix(s.mul(at, .75), c0, (.140, .112, .122)), b.inputs['Base Color']); o = heightfield('slabs', z, -.46 + .5 / px, -.46 + .5 / px, px, w, .024); v = np.empty(len(o.data.vertices) * 3, np.float32); o.data.vertices.foreach_get('co', v); v = v.reshape(-1, 3); paint_soot(o, bil(fresh, v[:, 0] / .92 + .5, v[:, 1] / .92 + .5))
    for i in range(17):                                                   # chips thrown out, more on the far side of the shot
        a = hit + math.pi + g.normal(0, 1.15); d = g.uniform(.505, .640); q = g.uniform(.012, .034) * (1.15 if i < 5 else .75); m = int(g.integers(5, 8)); t = np.sort(g.uniform(0, tau, m)); pts = np.c_[np.cos(t), np.sin(t)] * q * g.uniform(.6, 1.15, (m, 1)); top = pts * g.uniform(.55, .8); vs = [(*p, 0) for p in pts] + [(*p, q * g.uniform(.45, .85)) for p in top]; fs = [tuple(range(m, 2 * m))] + [(j, (j + 1) % m, m + (j + 1) % m, m + j) for j in range(m)]
        mesh('chip', vs, fs, w, smooth=False, bevel=.0022, seg=2); c = bpy.context.scene.collection.objects[-1]; c.location = (d * math.cos(a), d * math.sin(a), .002); c.rotation_euler = (g.normal(0, .22), g.normal(0, .22), g.uniform(0, 6)); paint_soot(c, np.full(len(c.data.vertices), g.uniform(.05, .42)))
    I.pellet((.300 * ux + .02, .300 * uy - .01, .052), .034, 3); I.pellet((-.560, -.235, .030), .030, 7); pts = [(.03, .02, .060), (.055, .045, .072), (.095, .050, .070), (.125, .085, .066)]; sweep('wick', pts, [.0180, .0180, .0170, .0110], m_flat('char', (.013, .011, .010), .9, bump=.6, scale=60), n=24, up=(0, 0, 1)); view(CW_, CW_, CP, (0, 0), 0.)

if __name__ == '__main__':
    t0 = time.time()
    if want('item_watch'): item_watch(); passes('item_watch', 384); note('item_watch')
    if want('watch_dial'): watch_dial(); passes('watch_dial', 320); note('watch_dial', center=project((0, 0, 0)), marks=60, tickRadius=[round(.886 * DR * 150, 1), round(.948 * DR * 150, 1)], batonRadius=round(.700 * DR * 150, 1), sevens=[project((0, -SEVEN[0] * DR, 0)), project((0, SEVEN[0] * DR, 0))], sevenHeight=round(SEVEN[1] * DR * 150, 1))
    if want('watch_hand'): watch_hand(); passes('watch_hand', 320, flat=True); note('watch_hand', pivot=project((0, 0, 0)), tip=project((2.36, 0, 0)), points='right')
    if want('cup'): stage(tilt=0., lift=16.); cup(); passes('cup', 384); note('cup', wax=project((0, 0, 0)), wick=project(WICK), waxRadius=round(WAXR * CP, 1))
    if want('cup_glow'): cup_glow(); render('cup_glow_b', spp=spp(512)); note('cup_glow', blend='additive over cup', light='already blue: multiply by white')
    if want('cup_broken'): cup_broken(); passes('cup_broken', 384); note('cup_broken', center=project((0, 0, 0)))
    print('TIME %.0f s' % (time.time() - t0), flush=True)

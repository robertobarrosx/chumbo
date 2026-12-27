"""Colete de couro do velho oeste: a gunslinger's waistcoat of waxed leather, worn open over the lid of a wood stove that two straps hold against the chest.
item_vest (dropped on the tray), vest_up (standing on its hem as on an invisible dummy), vest_shot (the same picture a moment after a live shell), vest_limp (straps
undone, plate gone) and vest_lid (the plate alone, from straight above: it spins on its centre). vest_shot_glow is only the fire of vest_shot and the light it throws
round itself: the game adds it on top and lets it cool, so vest_shot paints the same embers almost out.

    blender -b --factory-startup -t 4 -P tool/blender/props_vest.py -- only=item_vest,vest_up,vest_shot,vest_shot_glow,vest_limp,vest_lid [draft|fast|spp=N]

The drape comes from vest_sim.py (build/props_tex/vest_up|flat|limp.npz). It only gives the surfaces: the leather is cut out of them here, piece by piece, along the
lines of the pattern, with its own thickness and skived edges. Garment axes: x right, y up, z towards us. vest_up and vest_shot share drape, camera and plate."""
import sys, os, time; sys.path.insert(0, os.path.dirname(__file__))
from props_letters import *
from props_house import ring_sky
import vest_sim as VS

BX0, BY0, BX1, BY1 = -.74, -.98, .74, .90             # the painted part of the pattern
MPX = 620                                             # samples per unit of the painted maps
PLATE, PR = np.array(VS.PLATE), VS.PR
PT_ = .046                                            # how thick the plate is
TH = .020                                             # the leather
TILT_UP, LEAN = 38., 25.
FIT = .895                                            # item_vest: as in props_items.py, how much of the world its frame of 2.3 x 2.3 shows

# ---------------------------------------------------------------- shapes on the pattern
def dist(P, X, Y):
    """Signed distance to a closed outline, positive inside."""
    P = np.asarray(P, float); d = np.full(X.shape, 9., np.float32); c = np.zeros(X.shape, bool)
    for (ax, ay), (bx, by) in zip(P, np.roll(P, -1, 0)):
        ux, uy = bx - ax, by - ay; t = np.clip(((X - ax) * ux + (Y - ay) * uy) / max(ux * ux + uy * uy, 1e-12), 0, 1); d = np.minimum(d, np.hypot(X - ax - t * ux, Y - ay - t * uy))
        if ay != by: c ^= ((ay > Y) != (by > Y)) & (X < ux * (Y - ay) / uy + ax)
    return np.where(c, d, -d)

def way(P, X, Y):
    """Distance to an open line."""
    d = np.full(X.shape, 9., np.float32)
    for (ax, ay), (bx, by) in zip(P[:-1], P[1:]): ux, uy = bx - ax, by - ay; t = np.clip(((X - ax) * ux + (Y - ay) * uy) / max(ux * ux + uy * uy, 1e-12), 0, 1); d = np.minimum(d, np.hypot(X - ax - t * ux, Y - ay - t * uy))
    return d

def soft(fn, X, Y):
    """A distance field measured at half the resolution and read back: it is smooth anyway."""
    x, y = np.linspace(X[0, 0], X[0, -1], X.shape[1] // 2), np.linspace(Y[0, 0], Y[-1, 0], X.shape[0] // 2); A = fn(*np.meshgrid(x, y)).astype(np.float32); return bil(A, (np.arange(X.shape[1]) + .5)[None] / X.shape[1] * np.ones((X.shape[0], 1)), (np.arange(X.shape[0]) + .5)[:, None] / X.shape[0] * np.ones((1, X.shape[1])))

mir = lambda P: np.asarray(P) * (-1, 1)
def edge_x(y): e = VS.EDGE; return np.interp(y, e[:, 1], e[:, 0])                              # how far from the middle the front edge runs
BP = (float(edge_x(.252)), .252)                                                               # where the lapel leaves the front edge
_in = lambda y0, y1, o: np.stack([edge_x(np.linspace(y0, y1, 24)) + o, np.linspace(y0, y1, 24)], 1)
# closed outlines as lists of curves that meet at corners, right half
TIP = (.420, .622)                                                                             # the peak of the lapel
LAPEL = [_in(BP[1], .500, -.007), np.array([(edge_x(.500) - .007, .500), (.266, .512)]), VS.cat([(.266, .512), (.340, .562), TIP]), VS.cat([TIP, (.396, .512), (.348, .412), (.274, .322), (BP[0] - .007, BP[1])])]
COLLAR = [_in(.511, .795, -.007), np.array([(edge_x(.795) - .007, .795), (.300, .771)]), VS.cat([(.300, .771), (.338, .694), (.330, .616)]), VS.cat([(.330, .616), (.304, .568), (.258, .523)]), np.array([(.258, .523), (edge_x(.511) - .007, .511)])]
POCKET = VS.cat([(.278, -.392), (.338, -.418), (.408, -.424), (.478, -.408), (.536, -.372)])     # a smile, as on western jackets
def fat(C, w):
    """A line drawn as a narrow closed piece."""
    C = VS.even(C, .012); T = unit(np.gradient(C, axis=0)); n = np.stack([-T[:, 1], T[:, 0]], 1); return [C - n * w / 2, np.array([C[-1] - n[-1] * w / 2, C[-1] + n[-1] * w / 2]), (C + n * w / 2)[::-1], np.array([C[0] + n[0] * w / 2, C[0] - n[0] * w / 2])]
WELT = fat(POCKET, .040)
FRONT = [VS.SHO, VS.ARM, VS.SIDE, VS.HEM1, VS.HEM2, VS.EDGE]
BACK = [VS.NECKB, VS.SHO, VS.ARMB, VS.SIDE, VS.HEMB, mir(VS.HEMB)[::-1], mir(VS.SIDE)[::-1], mir(VS.ARMB)[::-1], mir(VS.SHO)[::-1], mir(VS.NECKB)[::-1]]
flatten = lambda curves, h=.016: np.vstack([VS.even(np.asarray(c, float), h)[:-1] for c in curves])

STAR, STAR_R = (.392, .035), .081
BUTTONS = (-.215, -.350, -.485)                                                                # heights of the buttons on the front edge
STRAPS = ((.168, .456, .115), (-.084, .505, .135))                                             # height of each strap, how far out it is riveted, and how far from that end its buckle sits

# ---------------------------------------------------------------- leather
def hide(X, Y, px, seed, base, dark, light, grain=.0105):
    """Waxed full grain: slow tone, pores, and the paler lines where it has been bent."""
    sh = X.shape; n = lambda feat, sd, ax=1., ay=1., b=1.9: gnoise(*sh, px, feat, seed * 10 + sd, b, ay, ax); big, mid, fine = n(.55, 1, b=2.4), n(.13, 2), n(.012, 3, b=1.2); f1, f2, _ = cells(X + .004 * mid, Y + .004 * fine, grain, seed + 4); pore = sstep(.02, .17, f2 - f1)
    col = np.zeros((*sh, 3), np.float32) + np.array(base, np.float32); mixc(col, dark, sstep(-.1, 1.9, big + .35 * mid) * .72); mixc(col, light, sstep(.2, 2.3, -big + .4 * mid) * .40); mixc(col, tuple(v * .5 for v in dark), (1 - pore) * .30)
    cr = n(.36, 5, .32, 1.8, 2.3); fold = np.exp(-(cr / .034) ** 2) * sstep(.0, 1.2, n(.5, 6)); mixc(col, light, fold * .42); spot = sstep(1.5, 2.5, n(.07, 7) + .3 * fine); mixc(col, dark, spot * .35)
    return col, -.0009 * (1 - pore) + .0011 * big + .0002 * fine - .0010 * fold, .40 + .045 * mid + .06 * (1 - pore) + .04 * fold, (mid, fine)

def border(col, H, R, d, mid, dark, light, lines=(.017, .032)):
    """What a saddler does along a cut edge: burnished black, rubbed pale by use, sewn in two lines whose grooves hold the wax."""
    m = sstep(-.004, .002, d); deep = tuple(v * .32 for v in dark); mixc(col, deep, sstep(.120, .008, d) ** 1.3 * m * .52); mixc(col, light, sstep(.017, .007, d) * sstep(.001, .006, d) * (.50 + .30 * mid).clip(0, .95)); mixc(col, deep, sstep(.0055, .0015, d) * .85)
    for k in lines: w = np.abs(d - k); mixc(col, deep, np.exp(-(w / .0042) ** 2) * .60); H -= .0018 * np.exp(-(w / .0050) ** 2) * m
    R += .10 * sstep(.017, .007, d) * m; return col, H, R

COGNAC = ((.172, .060, .019), (.070, .022, .008), (.380, .165, .060)); TOBACCO = ((.120, .042, .015), (.050, .017, .007), (.300, .130, .050)); TAN = ((.360, .165, .052), (.175, .070, .022), (.600, .340, .140))

HOLES = [(-.474, .044, .0215), (.350, -.270, .0200), (-.480, -.270, .0185)]                     # pellets that went past the plate, on the pattern: x, y, radius
def front_map(shot=False):
    """Both fronts on the pattern: hide, sewn edges, the mouths of the pockets, buttonholes, wear."""
    X, Y = field(BX0, BY0, BX1, BY1, MPX); A = np.abs(X); col, H, R, (mid, fine) = hide(X, Y, MPX, 11, *COGNAC); dark, light = COGNAC[1:]; P = flatten(FRONT); d = soft(lambda x, y: dist(P, np.abs(x), y), X, Y); border(col, H, R, d, mid, dark, light)
    for C, k in ((LAPEL, .75), (COLLAR, .75), (WELT, .85)): q = flatten(C); e = soft(lambda x, y: dist(q, np.abs(x), y), X, Y); mixc(col, (.030, .010, .004), np.exp(-(np.maximum(-e, 0) / .016) ** 2) * k)      # wax and shade beside every piece that lies on it
    w = soft(lambda x, y: way(VS.even(POCKET + (0, .024), .02), np.abs(x), y), X, Y); mixc(col, (.012, .005, .003), np.exp(-(w / .0070) ** 2) * .97); H -= .006 * np.exp(-(w / .010) ** 2)
    sag = sstep(.10, .0, soft(lambda x, y: way(VS.even(POCKET - (0, .045), .02), np.abs(x), y), X, Y)); mixc(col, light, sag * (.18 + .10 * mid).clip(0, .4)); H += .004 * sag                                  # a hand has bulged the pocket
    for y in BUTTONS:                                                                          # buttonholes, on the right as we look
        u, v = X - (edge_x(y) + .070), Y - y; k = np.maximum(np.abs(u) - .021, 0); q = np.hypot(k, v); mixc(col, (.500, .370, .210), np.exp(-((q - .0070) / .0026) ** 2) * .75); mixc(col, (.014, .006, .003), sstep(.0055, .003, q)); H += .0012 * np.exp(-((q - .0075) / .003) ** 2) - .004 * sstep(.006, .003, q)
    if shot:
        n = lambda f, sd: gnoise(*X.shape, MPX, f, sd, 1.7)
        for x, y, r in HOLES: q = np.hypot(X - x, Y - y) - r + .0045 * n(.03, 71); mixc(col, (.420, .200, .075), sstep(.060, .030, q) * .30); mixc(col, (.012, .007, .005), sstep(.040, .004, q) ** 1.2 * .97); H += .006 * np.exp(-((q - .006) / .006) ** 2); R += .35 * sstep(.04, .0, q)
        g = np.hypot(X - PLATE[0], Y - PLATE[1]) - PR + .020 * mid; mixc(col, (.014, .009, .006), sstep(.14, -.02, g) * (.66 + .2 * n(.09, 66)).clip(0, .9))      # powder
    return col, H, np.clip(R, .2, .98)

def torn():
    """vest_shot: leather that is left (red) and where a hole still glows (green)."""
    X, Y = field(BX0, BY0, BX1, BY1, MPX); q = np.min([np.hypot(X - x, Y - y) - r for x, y, r in HOLES], 0) + .0045 * gnoise(*X.shape, MPX, .03, 71, 1.7); return np.stack([sstep(-.001, .001, q), np.exp(-((q - .0028) / .0027) ** 2) * sstep(-.2, .8, gnoise(*X.shape, MPX, .030, 90, 1.7)), 0 * q], -1)

def trim_map():
    """Lapels, collar and pocket welts: the same hide, stained to tobacco."""
    X, Y = field(BX0, BY0, BX1, BY1, MPX); col, H, R, (mid, fine) = hide(X, Y, MPX, 23, *TOBACCO); dark, light = TOBACCO[1:]
    for C, lines in ((LAPEL, (.015, .028)), (COLLAR, (.015, .028)), (WELT, (.0075,))): q = flatten(C); border(col, H, R, soft(lambda x, y: dist(q, np.abs(x), y), X, Y), mid, dark, light, lines)
    return col, H, np.clip(R + .08, .2, .98)

def lining(shot=False):
    """Wine satin with a fine stripe, and the leather facing round its border."""
    X, Y = field(BX0, BY0, BX1, BY1, MPX); sh = X.shape; n = lambda feat, sd, ax=1., ay=1., b=2.2: gnoise(*sh, MPX, feat, sd, b, ay, ax); big, mid = n(.6, 301), n(.14, 302); u = X + .0035 * n(.5, 303); th = np.sin(X * MPX * 1.05) * .5 + .5
    col = np.zeros((*sh, 3), np.float32) + np.array((.150, .012, .020), np.float32); mixc(col, (.070, .005, .010), sstep(-.2, 1.8, big + .3 * mid) * .7); s = lambda c, w: sstep(w / 2 + .0011, w / 2 - .0011, np.abs(((u - c) / .066 + .5) % 1 - .5) * .066); mixc(col, (.360, .190, .085), s(0, .0048) * .72); mixc(col, (.050, .004, .008), (s(.0072, .005) + s(-.0072, .005)) * .6); col *= (.90 + .10 * th)[..., None]
    if shot:
        for x, y, r in HOLES: mixc(col, (.004, .003, .003), sstep(r * 3.2, r * 1.6, np.hypot(X - x, Y - y)))
    H = .0016 * gblur(n(.10, 304, .8, 3.4, 3.4), 6) + .0001 * th; return col, H, np.clip(.46 + .03 * mid, .3, .7)

def strap_map(torn=False):
    """A strap of harness leather, 1.24 long (u) and .080 wide (v)."""
    X, Y = field(0, -.040, 1.24, .040, 1000); col, H, R, (mid, fine) = hide(X, Y, 1000, 37, *TAN, grain=.0085); d = .040 - np.abs(Y); border(col, H, R, d, mid, *TAN[1:], lines=(.0125,)); g = gnoise(*X.shape, 1000, .16, 371, 2.2, .5, 1.6); mixc(col, TAN[1], np.exp(-(g / .05) ** 2) * .30)
    if torn: k = sstep(TEAR - .115, TEAR - .012, X + .012 * mid); mixc(col, (.012, .007, .005), k ** 1.3 * .97); R += .3 * k
    return col, H, np.clip(R + .03, .2, .98)

def mask(name, version, fn):
    """A painted map that is not a colour, cached like the others."""
    p, t = os.path.join(lib.CACHE, name + '.png'), os.path.join(lib.CACHE, name + '.txt')
    if not (os.path.exists(p) and os.path.exists(t) and open(t).read() == version) or 'remap' in ARGS: write_png(p, (np.clip(fn(), 0, 1) * 255 + .5).astype(np.uint8)); open(t, 'w').write(version)
    return p

def m_mapped(name, tag, ember=None, coat=0., coat_rough=.22, cav=.55, dark=(.018, .008, .004), sheen=.0, spec=.5, bump=1., reach=.09, metal=0., burn=3.6):
    """Painted colour, relief and roughness through the uv; ember: red = coverage, green = where the edge still burns."""
    s = PM(name); uv = s.n('UVMap', uv_map='uv').outputs[0]; im = lambda suf, raw: image(s, os.path.join(lib.CACHE, tag + suf), uv, raw, 'EXTEND').outputs[0]; H = s.add(s.mul(im('_h.png', True), lib.HHI - lib.HLO), lib.HLO); k = s.mul(s.cavity(reach, .30, .92), cav); c = s.mix(k, im('_c.png', False), dark); r = im('_r.png', True); kw = {}
    if ember: e = s.n('SeparateColor', i_0=image(s, ember, uv, True, 'EXTEND').outputs[0]); f = s.noise(s.n('TexCoord').outputs['Object'], 60, 3, .6); kw = dict(alpha=e.outputs[0], emit=s.mix(f, (1., .050, .004), (1., .240, .024)), emit_k=s.mul(e.outputs[1], burn))
    return s.fin(c, r, metal, s.bump(H, bump, 1.), coat=coat, coat_rough=coat_rough, sheen=sheen, spec=spec, **kw)

# ---------------------------------------------------------------- the settled drape
CREASES = [(.592, -.215, .400, -.222, .018, .010), (.590, -.290, .440, -.283, .015, .007), (.612, .105, .520, .085, .014, .006), (.488, .160, .580, .125, .010, .007), (.515, -.070, .590, -.042, .010, .007), (.515, -.102, .585, -.132, .010, .007), (.290, -.500, .320, -.720, .020, .006), (.460, -.490, .445, -.660, .020, .005),
           (-.592, -.222, -.390, -.210, .017, .010), (-.592, -.303, -.430, -.305, .015, .008), (-.612, .100, -.520, .080, .014, .006), (-.488, .160, -.580, .130, .010, .007), (-.515, -.070, -.590, -.032, .010, .007), (-.515, -.102, -.585, -.125, .010, .007), (-.310, -.505, -.330, -.725, .020, .006)]      # start, end, half width, depth

class Vest:
    """The surfaces of one state. at(q, sheet, h, side): positions h above the surface and outward normals for pattern points, read from smoothed pictures of it. sheet: 0 front, 1 back, 2 the front without its creases, for what lies on top of it."""
    PX = 170
    def __init__(s, state):
        d = np.load(os.path.join(TEX, 'vest_%s.npz' % state)); s.P, s.Q, s.S, s.F = d['P'].astype(float), d['Q'].astype(float), d['S'], d['F']; face = s.S[s.F].max(1); mid = s.Q[s.F][:, :, 0].mean(1)      # a face of the back has at least one vertex that belongs only to it
        s.maps = {(0, sd): s.picture(s.F[(face == 0) & (mid * sd > 0)], 1) for sd in (-1, 1)}; s.maps[1, 0] = s.picture(s.F[face == 1], -1); s.maps.update({(2, sd): s.picture(s.F[(face == 0) & (mid * sd > 0)], 1, 8.) for sd in (-1, 1)})
    def picture(s, F, sg, blur=3.4):
        nx, ny = round((BX1 - BX0) * s.PX), round((BY1 - BY0) * s.PX); W, A = np.zeros((ny, nx)), np.zeros((ny, nx, 3)); q = (s.Q[F] - (BX0, BY0)) * s.PX - .5
        for t, p in zip(q, s.P[F]):
            x0, y0 = np.maximum(np.floor(t.min(0)).astype(int), 0); x1, y1 = np.minimum(np.ceil(t.max(0)).astype(int) + 1, (nx, ny)); gx, gy = np.meshgrid(np.arange(x0, x1), np.arange(y0, y1)); (ax, ay), (bx, by), (cx, cy) = t; D = (by - cy) * (ax - cx) + (cx - bx) * (ay - cy)
            if abs(D) < 1e-9: continue
            a = ((by - cy) * (gx - cx) + (cx - bx) * (gy - cy)) / D; b = ((cy - ay) * (gx - cx) + (ax - cx) * (gy - cy)) / D; c = 1 - a - b; m = (a > -.02) & (b > -.02) & (c > -.02); A[gy[m], gx[m]] = a[m][:, None] * p[0] + b[m][:, None] * p[1] + c[m][:, None] * p[2]; W[gy[m], gx[m]] = 1
        B = A.copy(); M = (W > 0).astype(float); sh = lambda Z, r, x: np.roll(Z, r, x)
        for _ in range(34):                                                                    # carry the surface on past its edge
            k = sum(sh(M, r, x) for r, x in ((1, 0), (-1, 0), (1, 1), (-1, 1))); u = sum(sh(B * M[..., None], r, x) for r, x in ((1, 0), (-1, 0), (1, 1), (-1, 1))); new = (M == 0) & (k > 0); ext = u / np.maximum(k, 1)[..., None]
            L = [(sh(B, r, x) * 2 - sh(B, 2 * r, x), sh(M, r, x) * sh(M, 2 * r, x)) for r, x in ((1, 1), (-1, 1), (1, 0), (-1, 0))]; w = sum(l[1] for l in L); lin = sum(l[0] * l[1][..., None] for l in L) / np.maximum(w, 1)[..., None]; B[new] = np.where((w > 0)[..., None], .6 * lin + .4 * ext, ext)[new]; M[new] = 1
        m = round(blur * 2.6); k = np.exp(-.5 * (np.arange(-m, m + 1) / blur) ** 2); k /= k.sum()                         # wide enough to lose the facets of the coarse mesh
        for ax in (0, 1): B = sum(w * np.roll(B, i - m, ax) for i, w in enumerate(k))
        nrm = lambda Z: unit(np.cross(np.gradient(Z, axis=1), np.gradient(Z, axis=0))) * sg; X, Y = np.meshgrid(BX0 + (np.arange(nx) + .5) / s.PX, BY0 + (np.arange(ny) + .5) / s.PX); B = B if blur > 5 else B + nrm(B) * s.creases(X, Y, sg)[..., None]; return B, nrm(B)
    def creases(s, X, Y, sg):
        """What the solver is too coarse for: the leather bends at the waist and pulls from the armholes, the lining hangs in long soft folds."""
        n = lambda f, sd, ax=1., ay=1.: gnoise(*X.shape, s.PX, f, sd, 2.2, ay, ax)
        if sg < 0: return .0065 * n(.17, 611, .8, 3.) * sstep(.80, .55, Y) * sstep(.0, .14, dist(flatten(BACK, .03), X, Y))
        d = np.min([way(C, np.abs(X), Y) for C in (VS.even(VS.HEM1, .03), VS.even(VS.HEM2, .03))], 0); z = .0030 * n(.20, 601) + .034 * sstep(.20, .0, d) ** 1.5
        for x0, y0, x1, y1, w, d in CREASES: ux, uy = x1 - x0, y1 - y0; L = math.hypot(ux, uy); t = ((X - x0) * ux + (Y - y0) * uy) / L / L; q = ((X - x0) * uy - (Y - y0) * ux) / L + .010 * np.sin(5 * t + 9 * x0); f = sstep(-.06, .22, t) * sstep(1.05, .35, t); z += d * f * (np.exp(-((q - 1.7 * w) / (1.5 * w)) ** 2) * .8 - np.exp(-(q / w) ** 2))
        return z
    def at(s, q, sheet=0, h=0., side=None):
        q = np.asarray(q, float); sd = 0 if sheet == 1 else side if side else (1 if np.mean(q[..., 0]) >= 0 else -1); B, N = s.maps[sheet, sd]; u, v = (q[..., 0] - BX0) / (BX1 - BX0), (q[..., 1] - BY0) / (BY1 - BY0); n = unit(bil(N, u, v)); return bil(B, u, v) + n * np.asarray(h)[..., None], n

def rim(curves, step):
    """Even points along curves that meet at corners, counter-clockwise, and at each the step inwards that keeps every side parallel to itself."""
    P = flatten(curves, step); x, y = P.T; P = P if np.sum(x * np.roll(y, -1) - np.roll(x, -1) * y) > 0 else P[::-1]; e = unit(np.roll(P, -1, 0) - P); n = np.stack([-e[:, 1], e[:, 0]], 1); p = np.roll(n, 1, 0); return P, (n + p) / np.maximum(1 + (n * p).sum(1), .45)[:, None]

def far(P, Q):
    """Distance of points Q to a closed outline P."""
    a = P[None]; b = np.roll(P, -1, 0)[None] - a; o = np.empty(len(Q))
    for i in range(0, len(Q), 2000): q = Q[i:i + 2000, None] - a; t = np.clip((q * b).sum(-1) / np.maximum((b * b).sum(-1), 1e-12), 0, 1); o[i:i + 2000] = np.sqrt((((q - b * t[..., None]) ** 2).sum(-1)).min(1))
    return o

def piece(name, v, curves, mat, side=None, sheet=0, h0=0., h1=TH, r=.015, step=.010, flip=False, seed=1):
    """A piece of leather cut along `curves` and laid on the surface: a skived round edge from h0 up to h1. h0, h1: heights, or functions of pattern points. flip: on the inside."""
    P, M = rim(curves, step); n = len(P); H0, H1 = ((f if callable(f) else (lambda q, f=f: np.full(len(q), float(f)))) for f in (h0, h1)); X = [P]
    for k in np.linspace(0, math.pi / 2, 5)[1:]: d = r * (1 - math.cos(k)); R = P + M * d; X.append(R[(far(P, R) > .94 * d) & VS.inside(P, *R.T)])
    e = step * 1.35; g = np.random.default_rng(seed); (x0, y0), (x1, y1) = P.min(0), P.max(0); G = np.concatenate([np.stack([x, np.full(len(x), y)], 1) for x, y in ((np.arange(x0 + (j % 2) * e / 2, x1, e), y) for j, y in enumerate(np.arange(y0, y1, e * .866)))]); G = G + g.uniform(-.2, .2, G.shape) * e; G = G[VS.inside(P, *G.T)]; X.append(G[far(P, G) > r + .55 * e]); X = np.vstack(X)
    V, _, F, *_ = VS.delaunay_2d_cdt([Vector(p) for p in X], [(i, (i + 1) % n) for i in range(n)], [], 1, 1e-6); q = np.array([tuple(p) for p in V]); F = np.array([t for t in F], int); d = np.minimum(far(P, q) / r, 1); h = H0(q) + (H1(q) - H0(q)) * np.sqrt(np.clip(1 - (1 - d) ** 2, 0, 1)); F = F if (sheet != 1) != flip else F[:, ::-1]
    o = mesh(name, v.at(q, sheet, -h if flip else h, side)[0], F.tolist(), mat); add_uv(o, ((q - (BX0, BY0)) / (BX1 - BX0, BY1 - BY0)).tolist()); return o

# ---------------------------------------------------------------- sewn on it
def m_thread(name='thread', col=(.640, .500, .310), dark=(.360, .245, .130)):
    s = PM(name); c = s.n('TexCoord').outputs['Object']; n = s.noise(c, 80, 3, .6); return s.fin(s.mix(s.mul(s.cavity(.012, .25, .85), .55), s.mix(s.ramp(n, [(.36, 0.), (.64, 1.)]), dark, col), (.060, .030, .014)), .55, 0., None, sheen=.1)

def inset(C, d, skip=.0):
    """A line parallel to C, d to its left, short by `skip` at both ends (or at each)."""
    C = VS.even(np.asarray(C, float), .006); T = unit(np.gradient(C, axis=0)); a, b = (round(k / .006) for k in (skip if isinstance(skip, tuple) else (skip, skip))); q = C + np.stack([-T[:, 1], T[:, 0]], 1) * d; return q[a:len(q) - b]

def sew(v, q, mat, g, L=.0135, gap=.0058, r=.0021, h=TH, sheet=0, side=None):
    """Machine-even stitches along a pattern path, set into their groove. h: height, or a function of pattern points."""
    q = VS.even(np.asarray(q, float), .004); S = len(q) * .004; X = []; x = gap; u = np.linspace(0, 1, 7); f = h if callable(h) else (lambda p: np.full(len(p), float(h)))
    while x < S - L: i = x / .004; k = i + u * L / .004; p = np.stack([np.interp(k, np.arange(len(q)), q[:, j]) for j in (0, 1)], 1); X.append(v.at(p, sheet, f(p) - .0032 + .0040 * np.sin(math.pi * u) ** .5, side)[0]); x += L + gap
    if X: X = np.array(X); tubes('sew', X, np.full(X.shape[:2], r) * (1 - .4 * np.abs(2 * u - 1)[None] ** 5), mat, 6)

def dome(p, n, r, mat, h=.55, name='rivet'):
    """Round-headed rivet or button, sitting on p."""
    with Group(loc=tuple(p), rot=tuple(Vector(n).to_track_quat('Z', 'Y').to_euler())): lathe(name, [(.0001, r * h), (r * .35, r * h * .96), (r * .68, r * h * .74), (r * .90, r * h * .40), (r, r * h * .10), (r, -.004)], mat, seg=40)

def button(p, n, r, mat):
    """Brass: a raised rim round a shallow dome."""
    with Group(loc=tuple(p), rot=tuple(Vector(n).to_track_quat('Z', 'Y').to_euler())): lathe('button', [(.0001, .0165), (r * .30, .0155), (r * .52, .0120), (r * .64, .0088), (r * .74, .0120), (r * .88, .0130), (r, .0085), (r, -.004)], mat, seg=48)

def star(p, n, R, mat, turn=0.):
    """Five points with a ridge down each, a ball on every tip."""
    with Group(loc=tuple(p), rot=tuple(Vector(n).to_track_quat('Z', 'Y').to_euler())):
        A = [((R if i % 2 == 0 else R * .43) * math.sin(i * math.pi / 5 + turn), (R if i % 2 == 0 else R * .43) * math.cos(i * math.pi / 5 + turn)) for i in range(10)]; V = [(0, 0, .024)] + [(x, y, .008) for x, y in A] + [(x * 1.03, y * 1.03, -.004) for x, y in A]; mesh('star', V, [(0, 1 + (i + 1) % 10, 1 + i) for i in range(10)] + [(1 + i, 1 + (i + 1) % 10, 11 + (i + 1) % 10, 11 + i) for i in range(10)], mat, smooth=False)
        for i in range(5): x, y = A[2 * i]; ball('tip', R * .105, mat, (x * 1.05, y * 1.05, .009), seg=24)

def ribbon(name, C, W, w, t, mat, u0=0., taper=None):
    """A strap: centre line C (its underside), W across it, rounded edges. Returns the function (s, across) -> point on its face."""
    C = np.asarray(C, float); T = unit(np.gradient(C, axis=0)); W = unit(W - T * (W * T).sum(-1, keepdims=True)); N = np.cross(T, W); sg = np.sign(N[:max(3, len(N) // 3), 2].mean()) or 1.; N *= sg; L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]; k = np.ones(len(C)) if taper is None else np.asarray(taper); r = t * .45
    prof = [(-1, 0., 0.), (-1, 0., .55), (-1, r * .3, .85), (-1, r, 1.)] + [(x, 0., 1.02) for x in np.linspace(-.6, .6, 7)] + [(1, -r, 1.), (1, -r * .3, .85), (1, 0., .55), (1, 0., 0.)]; hw = k * w / 2
    V = np.stack([C + W * (x * hw + o)[:, None] + N * (z * t) for x, o, z in prof], 1); uv = np.stack(np.broadcast_arrays((u0 + L)[:, None] / 1.24, np.array([(x * w / 2 + o) / .080 + .5 for x, o, z in prof])[None]), -1); V, uv = (V, uv) if sg > 0 else (V[:, ::-1], uv[:, ::-1]); o = nmesh(name, V, quads(len(C), len(prof)), mat, uv)
    def face(s, x): i = np.asarray(s, float); g = lambda A: np.stack([np.interp(i, L, A[:, j]) for j in range(3)], -1); return g(C) + g(W) * (np.asarray(x) * w / 2)[..., None] + g(N) * t, g(N), g(T), g(W)
    face.L = L[-1]; return face

def buckle(face, s, mat, sg=1, w=.080):
    """Brass frame round the strap, prong and keeper. s: where along the strap; sg: which way the tongue points."""
    p, n, t, a = (x for x in face(np.array(s), np.array(0.))); t = t * sg; loc = lambda x, y, z: p + t * x + a * y + n * z; P = rrect(0, 0, .092, w + .040, .020, 6); sweep('buckle', [loc(x, y, .006 + .003 * abs(y) / .06) for x, y in P], (.0092, .0078), mat, seg=14, closed=True, up=tuple(n), power=2.6)
    sweep('bar', [loc(-.012, y, .004) for y in (-w / 2 - .016, 0, w / 2 + .016)], .0062, mat, seg=10, up=tuple(n)); sweep('prong', [loc(*q) for q in ((-.012, 0, .010), (.012, 0, .016), (.034, 0, .015), (.050, 0, .012))], .0056, mat, seg=10, up=tuple(n))

def keeper(face, s, mat, w=.080):
    p, n, t, a = face(np.array(s), np.array(0.)); ribbon('keeper', [p + a * y + n * z for y, z in ((-w / 2 - .010, -.016), (-w / 2 - .008, .000), (-w / 2 + .004, .007), (0, .009), (w / 2 - .004, .007), (w / 2 + .008, .000), (w / 2 + .010, -.016))], np.tile(t, (7, 1)), .030, .009, mat, .2)

# ---------------------------------------------------------------- the plate
SLOT = (-1.93, .246, .038, .0185)                                                              # the hole for the lifter, along a radius: its angle, how far out, half sizes
RINGS = ((.303, .0100), (.186, .0095), (.088, .0080))                                           # grooves: radius and half width
def relief_(x, y):
    """Height of the face of a stove lid: a raised rim, two broad rings and a boss with grooves between them, and the hole for the lifter."""
    r = np.hypot(x, y); z = PT_ - .0040 * (r / PR) ** 2 + .0070 * sstep(.313, .325, r) + .0030 * sstep(.076, .066, r)
    for q, w in RINGS: z = z - .0150 * np.exp(-((r - q) / w) ** 4) + .0022 * (np.exp(-((r - q - 2.1 * w) / (.8 * w)) ** 2) + np.exp(-((r - q + 2.1 * w) / (.8 * w)) ** 2))
    a, r0, hx, hy = SLOT; q = np.hypot(np.maximum(np.abs(x * math.cos(a) + y * math.sin(a) - r0) - hx + hy, 0), y * math.cos(a) - x * math.sin(a)) - hy; z = z + .0035 * np.exp(-((q - .009) / .006) ** 2); return z - .032 * sstep(.0035, -.0035, q), q

def wound(x, y):
    """Signed distance to the ragged mouth where the load went in, negative inside; and the angle round it."""
    x, y = x - .008, y - .036; a = np.arctan2(y, x); return np.hypot(x / 1.05, y / .95) - (.108 + .013 * np.cos(3 * a + .6) + .010 * np.cos(5 * a + 2.1) + .008 * np.cos(8 * a + .4) + .005 * np.cos(13 * a + 1.7)), a

def dents(x, y):
    """The iron is stove in round the load, its rings beaten flat; the lip stands up in teeth, and stray pellets leave cups of their own."""
    d, a = wound(x, y); z = -.026 * np.exp(-(np.maximum(d + .114, 0) / .205) ** 2.6) - .050 * sstep(.008, -.052, d) + .015 * np.exp(-((d - .012) / .010) ** 2) * (.55 + .45 * np.cos(5 * a + 1.)) + (.016 * np.abs(np.sin(24 * x + 13 * y + 1.4 * np.sin(19 * y))) + .012 * np.abs(np.sin(31 * y - 11 * x + 1.1))) * sstep(-.006, -.040, d)
    for px, py, r in pellets(): q = np.hypot(x - px, y - py); z = z - .014 * np.exp(-(q / r) ** 2) + .004 * np.exp(-((q - 1.5 * r) / (.4 * r)) ** 2)
    return z

def pellets():
    """x, y, radius of the lead that went wide of the rest."""
    return np.array([(-.200, .098, .0230), (.226, .066, .0210), (.150, .205, .0235), (-.082, .226, .0200), (.250, -.066, .0190), (-.226, -.060, .0180), (-.192, -.158, .0225), (.128, -.214, .0200), (.020, -.262, .0170)])

def slugs(x, y):
    """Three balls of lead beaten flat at the bottom of the dent: distance to the nearest in units of its ragged radius."""
    return np.min([np.hypot(x - px, y - py) / (q * (1 + .16 * np.cos(3 * (a := np.arctan2(y - py, x - px)) + k) + .10 * np.cos(5 * a + 2 * k))) for k, (px, py, q) in enumerate(((-.040, .064, .026), (.040, .040, .031), (-.024, -.010, .022)))], 0)

HOT, COAL = .36, .040                                                                          # how hot the embers are: in vest_shot_glow, as far as red goes without clipping, and in vest_shot
SPLASH = np.array([(2.02, .105, .205, .0100), (2.34, .108, .166, .0070), (.72, .105, .222, .0090), (-.34, .108, .182, .0080), (3.36, .105, .196, .0085), (-1.75, .108, .262, .0095), (1.36, .108, .158, .0060)])      # lead that sprayed out over the lip: angle, start, end, width

def arcs(r, a, fine, long, seed):
    """Noise that runs round the plate, as a wire brush leaves it."""
    A = gnoise(800, 2048, 1., fine, seed, 1.7, 1., long); return bil(np.concatenate([A, A[:, :2]], 1), (a / tau) % 1 * 2048 / 2050, r / .42)

def plate_map(shot=False, spin=False):
    """Stove-blacked cast iron: pitted skin, bright on every edge a hand or a pot has rubbed. With shot: soot, splashes of lead, the rims still hot."""
    X, Y = field(-.40, -.40, .40, .40, 1100); sh = X.shape; n = lambda feat, sd, b=1.9, ax=1., ay=1.: gnoise(*sh, 1100, feat, sd, b, ay, ax); r = np.hypot(X, Y); big, mid, fine = n(.26, 401), n(.06, 402), n(.011, 403, 1.3); Z, slot = relief_(X, Y); Z = PT_ + (Z - PT_) * sstep(.012, .105, wound(X, Y)[0] + .012 * mid) if shot else Z; up = Z - gblur(Z, 11); lo = Z - gblur(Z, 22)
    th = np.arctan2(Y, X); br = arcs(r, th, 5., 60., 421); lo2 = arcs(r, th, 30., 30., 422); cone = .5 + .5 * np.cos(2 * (th - 2.25)); cone = cone ** 2.4 * (.72 + .28 * np.cos(th - 2.25)); k = .55 if spin else 1.
    col = np.zeros((*sh, 3), np.float32) + np.array((.046, .051, .058), np.float32); mixc(col, (.022, .024, .028), sstep(-.2, 1.8, big + .3 * mid) * .6); mixc(col, (.150, .062, .026), sstep(1.0, 2.3, n(.10, 404) + .4 * fine) * .40)
    mixc(col, (.012, .009, .008), sstep(-.0006, -.0050, lo) * .92); edge = sstep(.0003, .0024, up); rim_ = sstep(.314, .326, r); wear = np.clip(edge * (.80 + .16 * mid) + rim_ * (1 - edge) * ((.34 if spin else .17) + .06 * br + .08 * lo2) + (1 - edge) * (1 - rim_) * sstep(-.0006, .0002, lo) * ((.12 if spin else .05) + .04 * br + .04 * lo2), 0, 1); mixc(col, (.560, .580, .600), wear * .92)
    col *= (1 - .28 * k + 1.00 * k * cone)[..., None]; col = np.minimum(col, .82); R = np.clip(.50 + .04 * fine - .20 * wear + .12 * sstep(-.0006, -.005, lo), .16, .9)
    H = (.0007 * n(.016, 405, 1.4) - .0010 * sstep(1.3, 2.2, n(.022, 406, 1.5))) * (1 - .7 * rim_) + .0004 * mid + .00012 * br; mixc(col, (.004, .003, .003), sstep(.002, -.004, slot))
    if shot:
        d, a = wound(X, Y); lead = (.62, .61, .59); d_ = d + .010 * mid; mixc(col, (.007, .006, .006), sstep(.165, .015, d + .020 * mid) ** .8 * .95); mixc(col, (.060, .057, .056), sstep(-.004, -.030, d) * (.75 + .25 * mid).clip(.2, 1)); R += .30 * sstep(.15, .0, d_) * sstep(-.03, .0, d)
        for k, (t, r0, r1) in enumerate(((.55, .11, .335), (2.45, .11, .300), (3.75, .11, .325), (5.35, .11, .290))):      # cast iron cracks
            w = (np.angle(np.exp(1j * (a - t))) + .030 * np.sin(60 * r + k) + .018 * np.sin(140 * r)) * r; k_ = sstep(r1, r1 - .05, r) * sstep(r0 - .01, r0, r); mixc(col, (.60, .58, .55), np.exp(-((w - .0040) / .0018) ** 2) * k_ * .7); mixc(col, (.004, .003, .003), np.exp(-(w / .0026) ** 2) * k_); H -= .004 * np.exp(-(w / .0030) ** 2) * k_
        m = sstep(1.06, .92, slugs(X, Y) + .05 * fine)
        for i, (t, r0, r1, w) in enumerate(SPLASH): u = X * math.cos(t) + Y * math.sin(t); v = -X * math.sin(t) + Y * math.cos(t); q = np.clip((u - r0) / (r1 - r0), 0, 1); m = np.maximum(m, sstep(1.10, .75, np.hypot(np.where(u < r0, u - r0, np.where(u > r1, u - r1, 0)), v) / (w * (1.65 - 1.35 * q) * (1 + .22 * fine)))); m = np.maximum(m, sstep(1.1, .8, np.hypot(u - r1 - .016, v) / (w * .55)))
        for i, (px, py, q) in enumerate(pellets()): t = np.arctan2(Y - py, X - px); m = np.maximum(m, sstep(1.10, .86, np.hypot(X - px, Y - py) / (q * (1.0 + .10 * mid + .10 * np.cos(3 * t + i) + .08 * np.cos(7 * t + 2 * i)))))
        mixc(col, lead, m * (.88 + .06 * fine - .10 * mid * (d < -.02)).clip(0, 1)); R = R * (1 - m) + .32 * m; H += .0030 * m
        for px, py, q in pellets(): mixc(col, (.012, .010, .010), sstep(.62, .40, np.hypot(X - px, Y - py) / q) * .95)
    return col, H, np.clip(R, .12, .95)

def heat_map():
    """vest_shot: green where the torn lip and the deepest marks still glow."""
    X, Y = field(-.40, -.40, .40, .40, 1100); n = lambda f, sd: gnoise(*X.shape, 1100, f, sd, 1.7); d, a = wound(X, Y); part = sstep(-1.0, .1, .8 * np.cos(a + 2.0) + .7 * np.cos(3 * a + .5) + .35 * n(.03, 441)); g = np.exp(-((d + .001 + .0015 * n(.02, 442)) / .0056) ** 2) * part + .8 * np.exp(-((slugs(X, Y) - 1.10) / .10) ** 2) * sstep(-.3, .7, n(.030, 443))
    for i, (x, y, q) in enumerate(pellets()): t = np.arctan2(Y - y, X - x); g = np.maximum(g, np.exp(-((np.hypot(X - x, Y - y) - q * .56) / .0030) ** 2) * sstep(-.2, .6, np.cos(t - i * 1.9)) * (.9 if i % 2 else .4))
    return np.stack([np.ones_like(d), g, 0 * d], -1)

def plate(shot=0., spin=False):
    """The lid of a wood stove in its own axes: back on z = 0, face up. shot: 0, or how hot the wound is."""
    ver = '22'; tag = 'plate_shot' if shot else 'plate_spin' if spin else 'plate'; maps(tag, '12' if spin else ver, lambda: plate_map(shot, spin)); em = mask('plate_heat', '22', heat_map) if shot else None; m = m_mapped('iron' + tag, tag, em, cav=.55, dark=(.010, .007, .006), metal=.60, reach=.05, burn=3.6 * shot); nt = 720; R = np.r_[1e-4, np.linspace(.004, PR - .010, 230)]; t = np.linspace(0, tau, nt, endpoint=False); a = np.linspace(0, math.pi / 2, 7)[1:]
    w = 1 + (.0020 * np.cos(2 * t + 1.) + .0012 * np.cos(5 * t)) - (sum(.016 * d * np.exp(-((np.angle(np.exp(1j * (t - a0)))) / z) ** 2) for a0, d, z in ((1.2, 1., .22), (4.4, .8, .18))) if shot else 0); X, Y = R[:, None] * np.cos(t) * w, R[:, None] * np.sin(t) * w; Z = relief_(X, Y)[0]; Z = PT_ + (Z - PT_) * sstep(.012, .105, wound(X, Y)[0]) + dents(X, Y) if shot else Z; rows = [np.stack([X, Y, Z], -1)]; top = Z[-1]
    for k in a: q = PR - .010 + .010 * math.sin(k); rows.append(np.stack([q * np.cos(t) * w, q * np.sin(t) * w, top - .010 * (1 - math.cos(k))], -1)[None])
    rows.append(np.stack([PR * np.cos(t) * w, PR * np.sin(t) * w, 0 * t], -1)[None]); V = np.concatenate(rows); return nmesh('plate', V, np.array(quads(len(V), nt, True))[:, ::-1], m, V[..., :2] / .80 + .5)

# ---------------------------------------------------------------- putting it together
def height(q):
    """How high the face of the leather stands above the drape: the front, and the lapel or collar on top of it."""
    q = np.atleast_2d(q); A = np.stack([np.abs(q[:, 0]), q[:, 1]], 1); h = np.full(len(q), TH)
    for C in (LAPEL, COLLAR): d = dist(flatten(C, .02), A[:, 0], A[:, 1]); h = np.maximum(h, TH + .020 * sstep(-.002, .012, d))
    return h

def roll(q):
    """Lapels spring from their fold: full height at the front edge, lying down towards the outside; the point curls a little."""
    A = np.stack([np.abs(q[:, 0]), q[:, 1]], 1); e = A[:, 0] - edge_x(A[:, 1]); return TH + .019 + .016 * np.exp(-(np.maximum(e, 0) / .060) ** 2) * sstep(.03, .20, A[:, 1]) + .014 * np.exp(-(np.hypot(A[:, 0] - TIP[0], A[:, 1] - TIP[1]) / .055) ** 2)

def seam(v, C, sd, mat, r=.0195):
    """Where front and back are joined the leather turns round in one roll."""
    q = VS.even(C, .012); a, b = v.at(q, 0, 0, sd)[0], v.at(q, 1, 0)[0]; p = (a + b) / 2; T = unit(np.gradient(p, axis=0)); n = v.at(q, 0, 0, sd)[1]; n = unit(n - T * (n * T).sum(1, keepdims=True)); w = np.cross(T, n); t = np.linspace(0, tau, 15); k = np.ones(len(q)); k[0] = k[-1] = .12; k[1] = k[-2] = .80
    V = p[:, None] + (n[:, None] * np.cos(t)[None, :, None] + w[:, None] * np.sin(t)[None, :, None]) * (r * k)[:, None, None]; uv = np.stack(np.broadcast_arrays((q[:, :1] - BX0) / (BX1 - BX0) - sd * .012, (q[:, 1:] - BY0) / (BY1 - BY0) + 0 * t[None]), -1); nmesh('seam', V, quads(len(q), 15), mat, uv)

def leather(v, shot, g, brass):
    """The vest itself."""
    ver = '12'; tag = 'west_f_shot' if shot else 'west_f'; maps(tag, ver, lambda: front_map(shot)); maps('west_t', ver, trim_map); lin = 'west_l_shot' if shot else 'west_l'; maps(lin, '6', lambda: lining(shot)); em = mask('west_torn', ver, torn) if shot else None; out = m_mapped('hide', tag, em, coat=.24, coat_rough=.24, spec=.28, burn=2.6 * shot); trim = m_mapped('trim', 'west_t', coat=.16, coat_rough=.28, spec=.3); satin = m_mapped('satin', lin, cav=.8, dark=(.012, .002, .003), spec=.35, sheen=.06); thr = m_thread(); foot = lambda q: TH * sstep(.0, .026, np.abs(q[:, 0]) - edge_x(q[:, 1]))
    for sd in (1, -1):
        f = (lambda C: C) if sd == 1 else (lambda C: [mir(c) for c in C]); piece('front', v, f(FRONT), out, sd); piece('inside', v, f(FRONT), satin, sd, h0=0., h1=.003, r=.003, step=.016, flip=True)
        for n, C in (('lapel', LAPEL), ('collar', COLLAR)): piece(n, v, f(C), trim, sd, 2, h0=foot, h1=roll, r=.016, step=.008)
        piece('welt', v, f(WELT), trim, sd, h0=TH - .004, h1=TH + .010, r=.0075, step=.006); s_ = lambda C, d, k=.012: f([inset(C, d, k)])[0]
        for d in (.017, .032):
            for C, k in ((VS.ARM, (.03, .13)), (VS.HEM1, .03), (VS.HEM2, .03), (VS.EDGE[VS.EDGE[:, 1] < BP[1] - .03], .02)): sew(v, s_(C, -d, k), thr, g, side=sd)      # the outlines run clockwise: inside is on the right
        for C, k0, k1 in ((LAPEL[2], .5, 2.6), (LAPEL[3], 2.6, 1.6), (np.vstack([COLLAR[2][:-1], COLLAR[3]]), .8, 1.2)):
            for d in (.015, .028):
                k = (k0 * d, k1 * d)
                sew(v, s_(C, -d, k), thr, g, L=.0125, r=.0020, h=roll, sheet=2, side=sd)
        sew(v, s_(POCKET - (0, .029), 0., 0.), thr, g, side=sd)
        for q in (POCKET[0], POCKET[-1]): p, n = v.at(f([q[None]])[0][0], 0, TH + .010, sd); dome(p, n, .0135, brass)
        for C in (VS.SIDE, VS.SHO): seam(v, f([C])[0], sd, out)
    piece('back', v, BACK, out, sheet=1); piece('facing', v, BACK, out, sheet=1, h0=0., h1=.004, r=.004, step=.014, flip=True); k = .030; inner = rim(BACK, .012); piece('lining', v, [np.vstack([inner[0] + inner[1] * k, (inner[0] + inner[1] * k)[:1]])], satin, sheet=1, h0=.003, h1=.008, r=.005, step=.012, flip=True)
    nb = VS.even(np.vstack([mir(VS.NECKB)[::-1], VS.NECKB[1:]]), .012); y = np.linspace(.785, .690, 9); e = np.stack([edge_x(y) + .030, y], 1); p = np.vstack([v.at(mir(e)[::-1], 2, .024, -1)[0], v.at(nb, 1, .010)[0], v.at(e, 2, .024, 1)[0]]); n = np.vstack([-v.at(mir(e)[::-1], 2, 0., -1)[1], v.at(nb, 1)[1], -v.at(e, 2, 0., 1)[1]]); m = len(p); w = np.r_[np.linspace(.35, 1, 9), np.ones(len(nb)), np.linspace(1, .35, 9)]
    for _ in range(14): p[1:-1] = (p[:-2] + 2 * p[1:-1] + p[2:]) / 4; n[1:-1] = (n[:-2] + 2 * n[1:-1] + n[2:]) / 4
    T = unit(np.gradient(p, axis=0)); n = unit(n - T * (n * T).sum(1, keepdims=True)); B = np.cross(T, n); a = np.linspace(0, tau, 19); c, s_ = np.sign(np.cos(a)) * np.abs(np.cos(a)) ** .7, np.sign(np.sin(a)) * np.abs(np.sin(a)) ** .7; V = p[:, None] + B[:, None] * (.034 * c * w[:, None])[..., None] + n[:, None] * (.026 * s_ * w[:, None])[..., None]; nmesh('neckband', V, quads(m, 19), trim, np.stack(np.broadcast_arrays(.70 + .1 * c[None], np.linspace(.80, .95, m)[:, None]), -1)); return out, trim, satin, thr

def across(v, y, x1, n=72, sag=.018):
    """Centre line of a strap from one side to the other: over the leather, taut from front edge to front edge, resting on the plate."""
    x = np.linspace(-x1, x1, n); q = np.stack([x, 0 * x + y], 1); e = edge_x(q[:, 1]); C = np.empty((n, 3))
    for sd in (-1, 1): m = (x * sd > 0) | (np.abs(x) < 1e-9); C[m] = v.at(q[m], 0, height(q[m]) + .002, sd)[0]
    m = np.abs(x) < e + .012; i, j = np.nonzero(m)[0][[0, -1]]; t = (x[m] - x[i]) / (x[j] - x[i]); a, b = C[i - 1], C[j + 1]; z = a[2] + (b[2] - a[2]) * t - sag * np.sin(math.pi * t) ** .7; C[m] = np.stack([a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, np.maximum(z, v.pz + PT_ + .004)], 1)
    k = np.exp(-.5 * (np.arange(-5, 6) / 2.) ** 2); k /= k.sum(); Z = np.pad(C, ((5, 5), (0, 0)), 'edge'); S = sum(c * Z[i_:i_ + n] for i_, c in enumerate(k)); S[:3], S[-3:] = C[:3], C[-3:]; return spline(S, 150), np.tile((0., 1., 0.), (150, 1))

TEAR = 1.10                                                                                    # where along the map of a strap its torn end lies
def strap(C, W, mat, brass, thr, w=.074, at=.135, ends=(1, 1), holes=3, torn=False, tip=False):
    """One strap along C. ends: riveted at the start, at the end. at: where its buckle sits (None: no buckle). torn: the far end is burnt off; tip: it is cut to a point, with its row of holes."""
    L = np.linalg.norm(np.diff(C, axis=0), axis=1).sum(); u = np.r_[0, np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]; f = ribbon('strap', C, W, w, .013, mat, TEAR - L if torn else .02, np.clip((L - u) / .052, .10, 1) ** .55 if tip else None)
    for s in (.018, .050):
        for e in [s] * ends[0] + [L - s] * ends[1]: p, n, t, a = f(np.array(e), np.array(0.)); dome(p - n * .002, n, .0125, brass)
    H = []
    if at is not None:
        buckle(f, at, brass, sg=1, w=w)
        if L > at + .1: keeper(f, at + .078, mat, w); H = [at + .118 + .034 * i for i in range(holes)]
    if tip: H = [L - .085 - .036 * i for i in range(holes)]
    for s in H: p, n, t, a = f(np.array(s), np.array(0.)); o = lathe('hole', [(.0001, .0012), (.0058, .0012)], m_flat('pit', (.010, .006, .004), .9, bump=0.), seg=16); o.location = p; o.rotation_euler = Vector(n).to_track_quat('Z', 'Y').to_euler()
    for x in (-.70, .70): S = np.arange(.012, L - (.060 if torn or tip else .022), .0193); u = np.linspace(0, 1, 6); tubes('ss', np.array([f(q + u * .0135, np.full(6, x))[0] + f(q + u * .0135, np.full(6, x))[1] * (.0002 + .0018 * np.sin(math.pi * u) ** .5)[:, None] for q in S]), np.full((len(S), 6), .0021), thr, 6)
    return f

def curl(C, W, s0, L, turn, droop=0.):
    """The strap C cut off at length L; past s0 it has sprung loose and rolls up towards us by `turn` radians, its end sinking by `droop`."""
    u = np.r_[0, np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]; g = lambda A, q: np.stack([np.interp(q, u, A[:, j]) for j in range(3)], 1); a = np.linspace(0, s0, round(s0 / .012)); b = np.linspace(s0, L, 46)[1:]; P = g(C, a); T = unit(P[-1] - P[-3]); N = unit(np.cross(T, g(W, a[-1:])[0])); N = N * np.sign(N[2]); k = (b - s0) / (L - s0); ph = turn * k ** 1.3; d = np.diff(np.r_[s0, b])[:, None]; Q = P[-1] + np.cumsum((T * np.cos(ph)[:, None] + N * np.sin(ph)[:, None]) * d, 0); Q[:, 1] -= droop * k ** 1.7
    return np.vstack([P, Q]), np.tile((0., 1., 0.), (len(P) + len(Q), 1))

def trail(v, pts, twist=(0., 0.), n=120):
    """A loose strap through pts (x, y, h): on the leather h is the height above it, past its edge the height above the last leather point. Returns its line and the way across it."""
    P = []; z = None
    for x, y, h in pts:
        if abs(x) > edge_x(y) - .004: q = np.array((x, y)); p = v.at(q, 0, float(height(q)[0]) + .002 + h, 1 if x > 0 else -1)[0]; z = p[2] - h
        else: p = np.array((x, y, z + h))
        P.append(p)
    C = spline(np.array(P), n); T = unit(np.gradient(C, axis=0)); W = unit(np.stack([T[:, 1], -T[:, 0], 0 * T[:, 0]], 1)) * (1 if pts[0][0] > 0 else -1); N = np.cross(T, W); a = np.interp(np.linspace(0, 1, n), (0, .35, 1), (0, twist[0], twist[1])); return C, W * np.cos(a)[:, None] + N * np.sin(a)[:, None]

def strap_torn():
    """vest_shot: what is left of a strap (red), and the sparks along its burnt end (green)."""
    X, Y = field(0, -.040, 1.24, .040, 1000); e = TEAR - .012 + .010 * gnoise(*X.shape, 1000, .035, 375, 1.4, .8, 30.) + .0035 * gnoise(*X.shape, 1000, .008, 376, 1.2, .8, 30.); return np.stack([sstep(-.0008, .0008, e - X), np.exp(-((e - X - .003) / .0045) ** 2) * sstep(-.5, .7, gnoise(*X.shape, 1000, .02, 377, 1.6)), 0 * X], -1)

def dress(state, shot=0.):
    """Everything in garment axes. shot: 0, or how hot the marks of the shell are. Returns the surfaces, with `hot`, the places it burns and how much light each throws, and the middle of the plate's face."""
    v = Vest(state); v.hot = []; v.pz = (VS.FZ if state == 'flat' else VS.PZ) - .025; g = np.random.default_rng(21); brass = m_brass('vbrass', base=(.80, .55, .22), tarnish=.26, rough=.24, radius=.006); out, trim, satin, thr = leather(v, shot, g, brass); maps('west_s', '3', strap_map); belt = m_mapped('belt', 'west_s', coat=.10, coat_rough=.3)
    for y in BUTTONS: p, n = v.at(np.array((-(edge_x(y) + .068), y)), 0, TH, -1); button(p, n, .0275, brass)
    p, n = v.at(np.array(STAR), 2, TH + .029, 1); n = unit(n + np.array((0, 0, .9))); star(p, n, STAR_R, m_brass('badge', base=(.88, .64, .28), tarnish=.12, rough=.36, radius=.008), .06)
    if state == 'limp':
        for pts in (((-.456, .168, 0.), (-.418, .170, 0.), (-.373, .160, .004), (-.338, .126, .010)), ((-.505, -.084, 0.), (-.465, -.083, 0.), (-.420, -.092, .004), (-.386, -.124, .010))): C, W = trail(v, pts, n=40); L = np.linalg.norm(np.diff(C, axis=0), axis=1).sum(); strap(C, W, belt, brass, thr, at=L - .002, ends=(1, 0))
        strap(*trail(v, ((.456, .168, 0.), (.392, .170, 0.), (.312, .164, .002), (.225, .142, .010), (.142, .092, .006), (.093, .008, -.012), (.069, -.092, -.026), (.056, -.195, -.032), (.028, -.292, -.024)), (.10, -.35)), belt, brass, thr, at=None, ends=(1, 0), tip=True)
        strap(*trail(v, ((.505, -.084, 0.), (.430, -.085, 0.), (.330, -.092, .002), (.238, -.112, .010), (.168, -.162, .020), (.130, -.252, .030), (.126, -.352, .040), (.138, -.452, .048), (.122, -.552, .046), (.088, -.634, .036)), (.10, .28)), belt, brass, thr, at=None, ends=(1, 0), tip=True); return v, None
    with Group(loc=(*PLATE, v.pz)): plate(shot)
    if shot: v.hot += [((PLATE[0] + .008 + .160 * math.cos(a), PLATE[1] + .036 + .160 * math.sin(a), v.pz + PT_ + .050), 1.) for a in np.arange(10) * tau / 10] + [(v.at(np.array([(x, y)]), 0, TH + .040, 1 if x > 0 else -1)[0][0], .30) for x, y, r in HOLES]
    for i, (y, x1, at) in enumerate(STRAPS):
        C, W = across(v, y, x1)
        if shot and i == 0:                                                                 # it snapped over the middle of the plate
            maps('west_s_torn', '1', lambda: strap_map(True)); b_ = m_mapped('belt_torn', 'west_s_torn', mask('west_s_mask', '1', strap_torn), coat=.05, coat_rough=.3, burn=3.6 * shot); q = curl(C, W, .285, .505, 2.1, .020), curl(C[::-1], W, .235, .430, 1.7, .060); strap(*q[0], b_, brass, thr, at=at, ends=(1, 0), holes=1, torn=True); strap(*q[1], b_, brass, thr, at=None, ends=(1, 0), torn=True); v.hot += [(c[-1] + (0, 0, .030), .25) for c, _ in q]
        else: strap(C, W, belt, brass, thr, at=at)
    return v, (*PLATE, v.pz + PT_)

# ---------------------------------------------------------------- the pictures
def standing(env=1.):
    """The candles' camera and light, as for everything that stands on their ruler, and two windows that only make things shine."""
    stage(TILT_UP, env=env, fill=.6, fill_col=HONEY); [bpy.data.objects.remove(q) for q in list(bpy.data.objects) if q.type == 'LIGHT' and q.location.y > 0]
    for loc, size, pw, c in (((.9, -3.4, 7.4), 3.4, 640, (1, .925, .82)), ((-2.6, 4.6, 4.2), 2.0, 260, (1, .80, .56))): q = area(loc, size, pw, c, target=(0, .4, .7)); q.visible_glossy = False
    for name, loc, size, pw, c, z in (('wax_window', (-1.5, -5.4, 1.5), 1.7, 38, (1, .80, .56), .62), ('metal_window', (-1.2, -5.2, 1.2), 2.2, 210, (1, .95, .88), .70)): q = area(loc, size, pw, c, target=(0, 0, z)); q.visible_diffuse = False; q.name = name

def windows():
    """Each window shines on its own materials alone."""
    for w, names in (('metal_window', ('iron', 'vbrass')), ('wax_window', ('hide', 'trim', 'belt', 'badge'))):
        c = bpy.data.collections.new(w); [c.objects.link(o) for o in bpy.data.objects if o.type == 'MESH' and any(m and m.name.startswith(names) for m in o.data.materials)]; bpy.data.objects[w].light_linking.receiver_collection = c

def world_(p, o): return tuple(o.matrix_world @ Vector(p))

def stand(state, shot=0., dark=False):
    """On the points of its hem, as on a tailor's invisible dummy. dark: no light but its own embers. Returns the notes for the manifest: middle and radius of the plate, foot of the hem, in pixels."""
    standing(0. if dark else 1.); out = {}
    with Group(loc=(0, 0, .660), rot=(rad(90 - LEAN), 0, rad(-3))) as G: v, c = dress(state, shot)
    windows(); bpy.context.view_layer.update(); a = rad(TILT_UP); hi, lo = (world_(p, G.obj) for p in ((0, .82, -.02), (0, -.800, .20))); f = lambda p: p[1] * math.cos(a) + p[2] * math.sin(a); view(1.5, 1.9, 240, (0, 0), TILT_UP, aim_z=(f(hi) + f(lo)) / 2 / math.sin(a))
    if c is not None: out['lid'] = project(world_(c, G.obj)); out['lid_r'] = round(PR * 240, 1)
    if dark:
        for q in [q for q in bpy.data.objects if q.type == 'LIGHT']: bpy.data.objects.remove(q)
        for p, k in v.hot: point(world_(p, G.obj), .036 * k, .030, (1, .20, .028))      # the embers are too thin to light much by themselves
    out['base'] = project(world_((0, -.80, .10), G.obj)); return out

def item_vest():
    """Dropped on the tray, under the light of every other item."""
    stage(fill_col=HONEY)
    with Group(rot=(0, 0, rad(7))) as G: v, c = dress('flat')
    bpy.context.view_layer.update(); w = 2.3 * FIT; view(w, w, 512 / w, (.082, .026), 28., .10); return dict(lid=project(world_(c, G.obj)))

def vest_lid():
    """From straight above, light without a side: the game turns it."""
    stage(tilt=0.); ring_sky(1.); plate(spin=True); view(.8, .8, 240, (0, 0), 0.)
    for o in bpy.data.objects:
        if o.type == 'LIGHT': o.visible_glossy = False        # the lamp overhead would bleach the flat iron

if __name__ == '__main__':
    t0 = time.time()
    if want('vest_lid'): vest_lid(); passes('vest_lid', 320, flat=True); note('vest_lid', center=project((0, 0, 0)), radius=round(PR * 240, 1))
    if want('item_vest'): k = item_vest(); passes('item_vest', 320); note('item_vest', anchor='frame centre', units=[2.3, 2.3], pxPerUnit=222.61, fit=FIT, **k)
    for n, st, sh in (('vest_up', 'up', 0.), ('vest_shot', 'up', COAL), ('vest_limp', 'limp', 0.)):
        if want(n): k = stand(st, sh); passes(n, 320); note(n, **k)
    if want('vest_shot_glow'): stand('up', HOT, True); render('vest_shot_glow_b', spp=spp(512)); note('vest_shot_glow', blend='additive over vest_shot', light='white, as its colour is in it: 2.2 to 2.5 at the shot, down to 0 as it cools')
    print('TIME %.0f s' % (time.time() - t0), flush=True)

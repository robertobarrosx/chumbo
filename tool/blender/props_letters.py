"""The seven letters: the envelope with its two flaps (env, env_open_00..07), the wax seal whole and broken (seal, seal_l, seal_r, seal_cracks),
the letter paper (letter_paper, letter_fold) and the holy card of Sao Nunca (item_saint, saint_up).

    blender -b --factory-startup -t 4 -P tool/blender/props_letters.py -- only=env,env_open,seal,seal_l,seal_r,letter_paper,letter_fold,item_saint,saint_up [draft|fast|spp=N]

Two people read the envelope at once, one at each long edge, so everything built here survives half a turn: two equal flaps meet under the seal, each with
a clean strip for an address, and both sheets come out at the same time, one per person. Drafts (draft, fast) go to build/raw/v7, finals to build/raw.
The card needs build/props_tex/saint.png (letters_art.py); the sun of the seal and of the lining is stamp_live.png, the one printed on the live shell."""
import sys, os, time; sys.path.insert(0, os.path.dirname(__file__))
from props_rope import *
import lib, props_lib

def home(sub):
    lib.OUT = os.path.join(ROOT, 'build', 'raw', sub); props_lib.META = os.path.join(lib.OUT, 'props_meta'); os.makedirs(props_lib.META, exist_ok=True)
if DRAFT or FAST: home('v7')
rad, tau = math.radians, 2 * math.pi

# ---------------------------------------------------------------- light and paint
def suns(sc):
    """The rig's three area lights as suns of the same strength, for pieces so wide that a lamp above them would burn one end and starve the other."""
    for o in [o for o in bpy.data.objects if o.type == 'LIGHT']: bpy.data.objects.remove(o)
    for d, e, a, c in (((.9, 5.2, 6.4), 2.86, 24, (1, .925, .82)), ((-4.5, 4.2, 5.5), .56, 16, (1, .86, .70)), ((0, -6.5, 3.8), .53, 34, COLD)):
        l = bpy.data.lights.new('sun', 'SUN'); l.energy = e; l.angle = rad(a); l.color = c; o = bpy.data.objects.new('sun', l); o.rotation_euler = Vector(d).to_track_quat('Z', 'Y').to_euler(); sc.collection.objects.link(o); o.visible_glossy = False
    return sc

def field(x0, y0, x1, y1, px):
    """Pixel centres of a plan-view map, row 0 at the bottom."""
    nx, ny = round((x1 - x0) * px), round((y1 - y0) * px); Y, X = np.mgrid[0:ny, 0:nx].astype(np.float32); return x0 + (X + .5) / px, y0 + (Y + .5) / px

def picture(name):
    """Grey picture from build/props_tex as an array, row 0 at the bottom."""
    im = bpy.data.images.load(os.path.join(TEX, name), check_existing=True); im.colorspace_settings.name = 'Non-Color'; a = np.empty(im.size[0] * im.size[1] * 4, np.float32); im.pixels.foreach_get(a); return a.reshape(im.size[1], im.size[0], 4)

def bil(A, u, v):
    """Bilinear lookup, u and v in 0..1, clamped."""
    h, w = A.shape[:2]; x, y = np.clip(np.asarray(u) * w - .5, 0, w - 1.001), np.clip(np.asarray(v) * h - .5, 0, h - 1.001); i, j = x.astype(int), y.astype(int); a, b = x - i, y - j
    if A.ndim == 3: a, b = a[..., None], b[..., None]
    return (A[j, i] * (1 - a) + A[j, i + 1] * a) * (1 - b) + (A[j + 1, i] * (1 - a) + A[j + 1, i + 1] * a) * b

def fibres(shape, px, n, L, seed, bend=1.2):
    """Short curved hairs laid at random, soft edges, 0..1: what paper is made of."""
    ny, nx = shape; g = np.random.default_rng(seed); m = 26; t = np.linspace(-.5, .5, m)[None]; a = g.uniform(0, tau, n)[:, None] + g.normal(0, bend, n)[:, None] * t; l = L * np.exp(g.normal(0, .4, n))[:, None] * px / m
    X = g.uniform(0, nx, n)[:, None] + np.cumsum(np.cos(a) * l, 1); Y = g.uniform(0, ny, n)[:, None] + np.cumsum(np.sin(a) * l, 1); w = g.uniform(.4, 1, n)[:, None] * (1 - (2 * t) ** 4); o = np.zeros(nx * ny, np.float32)
    i, j = np.floor(X).astype(int), np.floor(Y).astype(int); fx, fy = X - i, Y - j
    for di, dj, k in ((0, 0, (1 - fx) * (1 - fy)), (1, 0, fx * (1 - fy)), (0, 1, (1 - fx) * fy), (1, 1, fx * fy)): o += np.bincount((((j + dj) % ny) * nx + (i + di) % nx).ravel(), (k * w).ravel(), nx * ny).astype(np.float32)
    return np.clip(o.reshape(ny, nx), 0, 1)

def creases(X, Y, n, seed, L=(.5, 1.7), amp=.010, keep=None):
    """Handled paper: straight-ish folds that fade at both ends. Returns the relief and where the skin is rubbed (convex) or dirty (concave)."""
    g = np.random.default_rng(seed); H = np.zeros_like(X); up = np.zeros_like(X); dn = np.zeros_like(X); x0, x1, y0, y1 = X.min(), X.max(), Y.min(), Y.max()
    for _ in range(n):
        a = g.uniform(0, math.pi); c, s = math.cos(a), math.sin(a); u, v = X - g.uniform(x0, x1), Y - g.uniform(y0, y1); l = g.uniform(*L); t = (u * c + v * s) / l; q = g.normal(0, .06, 3)
        d = (v * c - u * s) - l * (q[0] * np.sin(3 * t + q[2] * 40) + q[1] * t * t); w = np.clip(1 - (2 * t) ** 2, 0, 1) ** 1.2; k = amp * g.uniform(.35, 1.) * g.choice((-1, 1)); f = g.uniform(.05, .13); H += k * w * np.exp(-np.abs(d) / f)
        r = np.exp(-(d / .0065) ** 2) * w * min(1, abs(k) / amp * 1.3)
        if k > 0: up = np.maximum(up, r)
        else: dn = np.maximum(dn, r)
    if keep is not None: H, up, dn = H * keep, up * keep, dn * keep
    return H, up, dn

def m_paint2(name, tag, uvname='uv', rough=.80, bump=1., cav=.55, dark=(.050, .026, .012), sheen=.05, spec=.35, tint=None, lo=.30, hi=.92, reach=.10):
    """Material from three painted maps read through the mesh's own uv, so that a drawing travels with the paper it is on."""
    s = PM(name); uv = s.n('UVMap', uv_map=uvname).outputs[0]; im = lambda suf, raw: image(s, os.path.join(lib.CACHE, tag + suf), uv, raw, 'EXTEND').outputs[0]; c = im('_c.png', False)
    if tint: c = s.mix(1., c, tint, 'MULTIPLY')
    k = s.mul(s.cavity(reach, lo, hi), cav); H = s.add(s.mul(im('_h.png', True), lib.HHI - lib.HLO), lib.HLO); return s.fin(s.mix(k, c, dark), im('_r.png', True), 0., s.bump(H, bump, 1.), sheen=sheen, spec=spec)

# ---------------------------------------------------------------- the envelope
EW, EH = 2.60, 1.70                     # half size of the closed envelope
RF, RS = .055, .032                     # fold radius of the long flaps and of the side ones
YH = EH - RF                            # where a long flap leaves its fold; the paper of the flap is measured from here
TIP = .014                              # the two tips stop just short of each other, under the seal

def bez(a, b, c, n=16): t = np.linspace(0, 1, n)[:, None]; return (1 - t) ** 2 * np.array(a) + 2 * t * (1 - t) * np.array(b) + t * t * np.array(c)
def outline():
    """Edge of a long flap in the closed envelope, right half: (half width, y) from the fold down to the tip."""
    A, B, C = np.array((2.580, YH)), np.array((2.405, .800)), np.array((0., -.055)); u, v = (A - B) / np.linalg.norm(A - B), (C - B) / np.linalg.norm(C - B); w = -v
    return np.vstack([[A], bez(B + u * .20, B, B + v * .20), bez(C + w * .43, C + w * .206, (0, TIP), 26)])
OUT_ = outline(); OUTX = np.interp(np.linspace(0, 1, 900), np.r_[0, np.cumsum(np.hypot(*np.diff(OUT_, axis=0).T))] / np.hypot(*np.diff(OUT_, axis=0).T).sum(), OUT_[:, 0]); OUTY = np.interp(np.linspace(0, 1, 900), np.r_[0, np.cumsum(np.hypot(*np.diff(OUT_, axis=0).T))] / np.hypot(*np.diff(OUT_, axis=0).T).sum(), OUT_[:, 1])
wedge = lambda x: np.interp(np.abs(x), OUTX[::-1], OUTY[::-1])                          # height of the flap's edge over x
half = lambda y: np.interp(np.abs(y), OUTY[::-1], OUTX[::-1])                           # half width of the flap at y

def edge_far(X, Y):
    """Distance from (x, y) to the slanted edge of the long flap (both flaps, by symmetry)."""
    d = np.full(X.shape, 9., np.float32); ax, ay = np.abs(X), np.abs(Y)
    for x, y in zip(OUTX[::7], OUTY[::7]): d = np.minimum(d, np.hypot(ax - x, ay - y))
    return d

def kraft():
    """Old brown paper, painted on the closed envelope so that every mark crosses from one panel to the next. Returns base colour, relief, roughness and the marks."""
    X, Y = field(-EW, -EH, EW, EH, 260); sh = X.shape; n = lambda feat, seed, beta=1.8, cut=0.: gnoise(*sh, 260, feat, seed, beta, 1., 1., cut)
    calm = sstep(2.30, 2.05, np.abs(X)) * sstep(.74, .90, np.abs(Y)) * sstep(1.60, 1.46, np.abs(Y)); keep = 1 - .86 * calm                                        # the two strips where the app writes the addresses
    big, mid, fine = n(1.6, 1), n(.34, 2), n(.05, 3, 1.2); tone = .52 + keep * (.115 * big + .075 * mid) + .030 * fine
    col = np.zeros((*sh, 3), np.float32) + np.array((.205, .112, .046), np.float32); mixc(col, (.455, .285, .135), sstep(.12, .88, tone))
    lf, df = fibres(sh, 260, 15000, .16, 5), fibres(sh, 260, 11000, .13, 6); mixc(col, (.640, .450, .245), lf * .34); mixc(col, (.120, .062, .026), df * .30); shive = fibres(sh, 260, 420, .10, 7, .4); mixc(col, (.085, .040, .016), shive * .75 * keep)
    H, up, dn = creases(X, Y, 34, 11, keep=keep); H2, up2, dn2 = creases(X, Y, 60, 12, (.15, .5), .0045, keep); H = H + H2 + keep * (.0060 * n(.9, 21, 2.6, .05) + .0016 * n(.25, 22, 2.4, .02)) + .00045 * fine + .0006 * lf - .0004 * df; up, dn = np.maximum(up, .7 * up2), np.maximum(dn, .7 * dn2)
    fray = sstep(-.6, .9, mid + .5 * fine); mixc(col, (.660, .480, .275), up * fray * .62); mixc(col, (.110, .055, .023), dn * .50)
    # hands and years: grey-brown film round the border, polished folds, bald corners
    e = np.minimum(EW - np.abs(X), EH - np.abs(Y)); cr = np.hypot(np.maximum(np.abs(X) - EW + .34, 0), np.maximum(np.abs(Y) - EH + .34, 0)); mixc(col, (.120, .066, .032), sstep(.30, .0, e + .07 * mid) * (.34 + .10 * big).clip(0, .6)); smut = sstep(.75, 1.9, n(.8, 31) + .35 * mid) * keep; mixc(col, (.095, .052, .026), smut * .55)
    bald = np.maximum(sstep(.030, .004, e + .010 * mid) * .75 * sstep(-.9, .4, n(.22, 32)), sstep(.27, .40, cr + .035 * mid + .02 * fine)); mixc(col, (.680, .510, .310), bald * .85); H += -.0045 * bald * (1 + .5 * fine).clip(0, 2)
    # a wet corner that dried: soft film with a dark tide line
    t = n(.9, 41, 2.6, .05) * .30 + 1.05 - np.hypot((X - 2.45) / 1.05, (Y - 1.02) / .72); tide = np.exp(-((t - .02) / .030) ** 2) * .55 + np.exp(-((t - .13) / .055) ** 2) * .22; film = sstep(0, .10, t) * .16; wet = (tide + film) * (1 - .80 * calm); mixc(col, (.110, .054, .020), wet)
    R = np.clip(.80 + .05 * fine - .06 * up - .04 * smut + .04 * bald, .55, .95)
    return dict(X=X, Y=Y, n=n, col=col, H=H, R=R, mid=mid, fine=fine, big=big, calm=calm)

def marks(k, side):
    """What was left on the closed envelope. side: the flaps under the long ones, which only show between them."""
    X, Y, n, mid, fine = (k[q] for q in ('X', 'Y', 'n', 'mid', 'fine')); col, H, R = k['col'].copy(), k['H'].copy(), k['R'].copy(); seen = sstep(-.012, .012, wedge(X) - np.abs(Y)) if side else 1.
    if side: a = X + .31 * Y; col *= (.93 + .05 * n(1.2, 61))[..., None]; H = np.roll(H, 311, 1)
    for cx, cy, r, amt, sd in ((-1.93, .185, .605, 1., 51), (-1.90, .165, .612, .35, 52)):                                      # a wet glass stood here, twice
        q = np.hypot(X - cx, Y - cy) - r + .010 * n(.5, sd, 2.6); a = np.arctan2(Y - cy, X - cx); br = .78 + .30 * np.sin(a * 2.0 + sd) + .20 * mid
        ring_ = (np.exp(-(q / .024) ** 2) * .85 + np.exp(-((q - .028) / .0095) ** 2) * 1.05 + sstep(-.18, 0, q) * sstep(.03, .0, q) * .22) * np.clip(br, .12, 1.2); mixc(col, (.062, .022, .009), ring_ * amt * .92 * seen); R -= ring_ * .10 * amt * seen
    g = np.hypot((X - 1.93) / .56, (Y + .05) / .40) + .16 * n(.4, 53, 2.4); mixc(col, (.170, .092, .036), sstep(1.02, .72, g) * .62 * seen)                                       # candle fat soaked in around the drops
    if not side:                                                                                                                                            # under the seal: a skin of old wax, and paper that came off with it
        r = np.hypot(X, Y) + .05 * n(.30, 54, 2.2) + .012 * mid; mixc(col, (.150, .062, .030), sstep(.66, .50, r) * .60); w = np.clip(np.exp(-((r - .50) / .040) ** 2) * sstep(.1, .8, n(.14, 55)) + sstep(.48, .40, r) * sstep(1.15, 1.45, n(.10, 56)), 0, 1)
        torn = sstep(.44, .38, r) * sstep(.55, .85, n(.26, 57, 2.2)); mixc(col, (.560, .390, .215), torn * .75); H -= .006 * torn; mixc(col, (.170, .010, .008), w * .92); H += .0050 * w; R += -.34 * w + .06 * torn
    if not side: q = np.abs(X) * .656 - .045 - np.abs(Y); H += .0034 * sstep(-.030, .012, q) * (1 - .7 * k['calm'])                                             # the side flap below shows through
    f = np.abs(Y + .010 * np.sin(X * 3)); tie = np.exp(-((f - .030) / .012) ** 2) * sstep(.55, .75, np.abs(X)) * (.6 + .4 * mid).clip(0, 1); mixc(col, (.150, .080, .036), tie * .40 * (1 if side else .5)); H -= .0022 * np.exp(-(f / .026) ** 2) * sstep(.55, .75, np.abs(X))      # dent of the string
    e = edge_far(X, Y) if not side else None
    if side: d = np.abs(Y) - wedge(X); mixc(col, (.120, .064, .028), np.exp(-(d / .035) ** 2) * .42)                                                         # dirt gathered along the edge of the flap above
    else: rub = sstep(.026, .004, e + .008 * mid) * sstep(-.8, .5, n(.3, 58)); mixc(col, (.670, .490, .285), rub * .70)
    return col, H, R

def lining():
    """Petrol paper printed with the house sun, running on from the pocket to both flaps. y is measured along the paper."""
    PX = 200; X, Y = field(-EW, -3.4, EW, 3.4, PX); sh = X.shape; n = lambda feat, seed, beta=1.8, cut=0.: gnoise(*sh, PX, feat, seed, beta, 1., 1., cut); big, mid, fine = n(1.4, 71), n(.30, 72), n(.04, 73, 1.2)
    col = np.zeros((*sh, 3), np.float32) + np.array((.0155, .0560, .0660), np.float32); mixc(col, (.0330, .1000, .1100), sstep(-1.5, 1.6, big * .7 + mid * .5) * .8)
    st = picture('stamp_live.png')[..., 0]; S, R = .46, .150; j = np.round(Y / (S * .866)); u = X / S - .5 * (np.abs(j) % 2); du, dv = (u - np.round(u)) * S, Y - j * S * .866; sun = bil(st, du / (2 * R) + .5, dv / (2 * R) + .5) * (np.maximum(np.abs(du), np.abs(dv)) < R)
    u2 = X / S - .5 * (np.abs(j) % 2) + .5; dx = (u2 - np.round(u2)) * S; dia = sstep(.030, .022, np.abs(dx) + np.abs(dv) * .75); ink = np.maximum(sun, dia) * (.55 + .45 * sstep(-1.1, .3, mid + .6 * fine)); mixc(col, (.520, .330, .120), ink * .86)
    ny, nx = sh; lf = fibres(sh, PX, 5000, .12, 74); mixc(col, (.10, .17, .17), lf * .16)
    H, up, dn = creases(X, Y, 30, 75, amp=.008); rubbed = up * sstep(-.8, .6, mid); mixc(col, (.230, .260, .220), rubbed * .55); mixc(col, (.006, .020, .024), dn * .5); H += .0060 * n(1., 76, 2.6, .05) + .0004 * fine
    s = np.abs(Y) - YH; yc = YH - s; e = edge_far(X, np.maximum(yc, 0)); rim = (s > .04) * sstep(.120, .108, e + .004 * mid); gum = (s > .04) * sstep(.135, .120, e + .004 * mid)          # bare kraft along the free edges, where the gum was
    kf = np.zeros_like(col) + np.array((.400, .245, .112), np.float32); kf *= (1 + .10 * mid + .06 * fine)[..., None]; mixc(kf, (.640, .450, .245), lf * .3); mixc(kf, (.205, .105, .040), sstep(.2, 1.4, n(.5, 77)) * .45); col = col * (1 - rim[..., None]) + kf * rim[..., None]; mixc(col, (.010, .020, .020), (gum - rim).clip(0, 1) * .6); H -= .0035 * rim
    hinge = np.exp(-((np.abs(Y) - YH - .02) / .014) ** 2); mixc(col, (.300, .300, .230), hinge * sstep(-.9, .7, mid + .4 * fine) * .75); mixc(col, (.006, .018, .020), np.exp(-((np.abs(Y) - YH + .035) / .030) ** 2) * .55)
    mixc(col, (.012, .024, .024), sstep(.55, 0, EW - np.abs(X)) * (np.abs(Y) < YH) * .35); return col, H, np.clip(.72 + .05 * fine + .10 * rim - .08 * ink, .5, .95)

def envelope_maps():
    k = {}
    def base():
        if not k: k.update(kraft())
        return k
    v = '10'; maps('env_flap', v, lambda: marks(base(), False)); maps('env_side', v, lambda: marks(base(), True)); maps('env_lining', v, lining)

def relief(tag, x, y, w, h):
    """Low relief of a painted map, for the mesh itself (the bump carries the rest)."""
    a = relief.c.setdefault(tag, None)
    if a is None: a = gnoise(340, 520, 100, 1.1, 91 if tag == 'long' else 92, 2.8, 1., 1., .06); relief.c[tag] = a
    return bil(a, np.asarray(x) / w + .5, np.asarray(y) / h + .5)
relief.c = {}

def puff(x, y):
    """Two folded sheets inside: a soft belly."""
    return .050 * sstep(2.55, 1.75, np.abs(x)) * sstep(1.55, .55, np.abs(y))

LIFT = ((0, 0, 1.), (13, .55, .85), (36, .42, .55), (66, .30, .3), (100, .20, .12), (134, .13, .05), (158, .085, 0), (171, .055, 0))      # angle of the flap, how much its tip lags behind, how full the belly still is

def long_flap(sg, step, mats):
    """One of the two big flaps. sg: +1 the one hinged at the top of the picture. Both faces and the cut edge."""
    th, lag, full = LIFT[step]; th = rad(th); ps = math.pi - th; D = YH - TIP; g = np.random.default_rng(40)
    k = np.linspace(0, 1, 300); a = np.r_[0, np.cumsum(np.hypot(np.diff(OUTX), np.diff(OUTY)))]; a /= a[-1]; yr = np.interp(k, a, OUTY); wr = np.interp(k, a, OUTX); s = YH - yr                              # rows follow the edge, so the tip stays round
    nz = lambda f, sd: np.interp(s, np.linspace(0, D, 60), np.convolve(np.random.default_rng(sd).normal(0, 1, 60 + 2 * f), np.hanning(2 * f + 1) / f, 'valid')[:60])
    u = np.linspace(-1, 1, 430)[None]; soft = np.minimum(1, wr / .30); L, R = wr + soft * (.0050 * nz(1, 41) + .006 * nz(3, 42)), wr + soft * (.0050 * nz(1, 43) + .006 * nz(3, 44))
    for sd, at, dp, wd in ((0, .55, .030, .020), (1, .93, .042, .016), (1, .30, .016, .030), (0, 1.12, .020, .012)): c = dp * np.clip(1 - np.abs(s - at) / wd, 0, 1); L, R = (L - c, R) if sd == 0 else (L, R - c)      # nicks
    x = np.where(u < 0, u * L[:, None], u * R[:, None]); y = np.broadcast_to(yr[:, None], x.shape); ed = np.minimum(np.abs(np.abs(x) - wr[:, None]) * .335 + 0 * x, 9)
    hug = 1 - np.exp(-(x / .55) ** 2 - (y / .42) ** 2); dl = .010 * relief('long', x * sg, y * sg, 5.2, 3.4) + hug * (.016 + .012 * np.sin(2.3 * x * sg + 1.1) * np.sin(3.1 * y + .4)) * np.exp(-ed / .085) + full * puff(x, y)
    hd = ps + th * lag * (s / D); q = np.gradient(s); py = YH + RF * math.sin(ps) + np.cumsum(np.cos(hd) * q) - np.cos(hd[0]) * q[0]; pz = RF - RF * math.cos(ps) + np.cumsum(np.sin(hd) * q) - np.sin(hd[0]) * q[0]
    na = 16; ar = np.linspace(0, ps, na, endpoint=False); X = np.vstack([np.linspace(-1, 1, 430)[None] * np.linspace(2.590, 2.582, na)[:, None], x]); PY = np.r_[YH + RF * np.sin(ar), py][:, None]; PZ = np.r_[RF - RF * np.cos(ar), pz][:, None]; HD = np.r_[ar, hd][:, None]
    N = np.concatenate([np.zeros_like(HD), np.sin(HD), -np.cos(HD)], 1)[:, None]; dv = np.vstack([dl[:1] * sstep(0, 1, np.arange(na) / na)[:, None], dl]); P = np.stack([X, np.broadcast_to(PY, X.shape), np.broadcast_to(PZ, X.shape)], -1); T = .012
    O = P + N * dv[..., None]; I = O - N * T; yc = np.r_[YH + RF * .5 * np.linspace(2, 0, na), yr][:, None]; sl = np.r_[np.linspace(-.02, 0, na), s][:, None]
    turn = np.array((sg, sg, 1.)); uo = np.stack([X * sg / (2 * EW) + .5, np.broadcast_to(np.minimum(yc, EH) * sg / (2 * EH) + .5, X.shape)], -1); ui = np.stack([X * sg / (2 * EW) + .5, np.broadcast_to((YH + sl) * sg / 6.8 + .5, X.shape)], -1); nr, nc = X.shape
    nmesh('flap_out', O * turn, quads(nr, nc), mats[0], uo); nmesh('flap_in', (I * turn)[:, ::-1], quads(nr, nc), mats[1], ui[:, ::-1])
    b = np.concatenate([O[:, 0], O[::-1, -1]]), np.concatenate([I[:, 0], I[::-1, -1]]); nmesh('flap_rim', np.stack(b, 1) * turn, quads(2 * nr, 2), mats[2])

def side_flap(sg, mats):
    """Short flap folded in first; it never moves."""
    D = 2.61; k = np.linspace(0, 1, 230); c = SIDE = np.vstack([[(1.640, 0)], bez((1.500, .16), (1.420, .30), (1.320, .455), 8), bez((.300, 2.098), (.052, D - .022), (0, D), 40)]); a = np.r_[0, np.cumsum(np.hypot(*np.diff(c, axis=0).T))]; hw = np.interp(k, a / a[-1], c[:, 0]); d = np.interp(k, a / a[-1], c[:, 1]); keep = hw > .02; hw, d = hw[keep], d[keep]
    d = np.r_[np.linspace(0, d[0], 2)[:1], d]; hw = np.r_[hw[:1], hw]; na = 12; ar = np.linspace(0, math.pi, na, endpoint=False); v = np.linspace(-1, 1, 330)[None]; X = np.r_[EW - RS + RS * np.sin(ar), EW - RS - d]; Z = np.r_[RS - RS * np.cos(ar), np.full(len(d), 2 * RS)]; W = np.r_[np.linspace(1.665, hw[0], na), hw]
    Y = v * W[:, None]; X, Z = np.broadcast_to(X[:, None], Y.shape), np.broadcast_to(Z[:, None], Y.shape); up = np.broadcast_to(np.r_[np.linspace(0, 1, na) ** 2, np.ones(len(d))][:, None], Y.shape); dp = np.maximum(EW - RS - X, 0); sl = np.maximum(np.interp(dp, c[:, 1], c[:, 0]) - np.abs(Y), 0); lift = .013 * np.exp(-sl / .07) * sstep(.55, .95, np.abs(X)) * up * (.6 + .4 * np.sin(4.1 * Y + 2 * X))
    Z = Z + up * (puff(X, Y) * .85 + .006 * relief('side', X * sg, Y * sg, 5.2, 3.4)) + lift + (.016 * np.exp(-(X / .30) ** 2) * up if sg > 0 else 0); V = np.stack([X * sg, Y * sg, Z], -1); uv = np.stack([X * sg / (2 * EW) + .5, Y * sg / (2 * EH) + .5], -1); nr, nc = Y.shape; nmesh('side', V, quads(nr, nc), mats[3], uv)
    B = np.concatenate([V[na:, 0], V[-1, 1:-1], V[na:, -1][::-1]]); L = B.copy(); L[:, 2] -= .012; nmesh('side_rim', np.stack([B, L], 1), quads(len(B), 2), mats[2]); return V

def drops(mat):
    """Candle wax spilled on the right-hand flap, long cold."""
    px = 170; X, Y = field(1.30, -.58, 2.50, .46, px); g = np.random.default_rng(3); z = np.zeros_like(X); w = .0030 * gnoise(*X.shape, px, .22, 81, 2.4, 1., 1., .015)
    for cx, cy, r, h, e, an in ((1.900, -.095, .118, .034, 1.35, .5), (1.990, -.020, .080, .030, 1., 0), (1.905, -.200, .046, .024, 1.9, 1.45), (1.755, .150, .052, .024, 1.2, 2.2), (2.200, -.245, .040, .020, 1.3, .9), (1.640, -.205, .026, .016, 1., 0), (2.115, .165, .021, .014, 1., 0), (1.560, -.015, .014, .011, 1., 0)):
        c, s = math.cos(an), math.sin(an); q = np.hypot(((X - cx) * c + (Y - cy) * s) / e, -(X - cx) * s + (Y - cy) * c) / r + 9 * w; d = h * np.clip(1 - q ** 3, 0, 1) ** .55 * (1 - .34 * np.exp(-(q / .50) ** 2)); z = np.sqrt(z * z + d * d)
    z = np.where(z > .0025, z + w, 0); base = 2 * RS + puff(X, Y) * .85 + .006 * relief('side', X, Y, 5.2, 3.4) - .002; o = heightfield('drops', z, 1.30 + .5 / px, -.58 + .5 / px, px, mat, .002); v = np.empty(len(o.data.vertices) * 3, np.float32); o.data.vertices.foreach_get('co', v); v = v.reshape(-1, 3)
    v[:, 2] += bil(base, (v[:, 0] - 1.30) / 1.20, (v[:, 1] + .58) / 1.04); o.data.vertices.foreach_set('co', v.ravel()); o.data.update()

def m_oldwax():
    s = PM('oldwax'); c = s.co(); big = s.noise(c, 6, 5, .6, .4); fine = s.noise(c, 46, 4, .66); k = s.mix(s.ramp(big, [(.36, 0.), (.68, 1.)]), (.720, .500, .235), (.560, .350, .140)); k = s.mix(s.mul(s.cavity(.05, .30, .92), .7), k, (.260, .150, .065)); k = s.mix(s.ramp(fine, [(.60, 0.), (.74, .5)]), k, (.180, .100, .045))
    return s.fin(k, s.sat(s.add(.36, s.mul(fine, .22))), 0., s.bump(fine, .12, .015), coat=.15, coat_rough=.3, sss=.35, sss_r=(1., .75, .5), sss_scale=.030)

AGED = (.84, .83, .81)                  # the lamp of the game is strong: paper this old should not outshine the wax
def m_edge(): return m_flat('cutedge', (.490, .335, .180), .85, bump=.4, scale=60, var=.5)

FW, FH, PP = 5.76, 7.20, 150            # one frame for the closed envelope and for the eight of the opening: centre = centre of the seal
def envelope(step):
    """Whole scene at one step of the opening."""
    envelope_maps(); sc = suns(stage(tilt=0.)); mats = (m_paint2('kraft', 'env_flap', tint=AGED), m_paint2('lining', 'env_lining', rough=.7, dark=(.004, .010, .011), cav=.70, reach=.16), m_edge(), m_paint2('kraft_side', 'env_side', cav=.75, reach=.12, tint=AGED))
    q = np.array(rrect(0, 0, 2 * EW - .02, 2 * EH - .02, .05, 6)); slab('back', [tuple(p) for p in q], .006, m_paint2('kraft_b', 'env_flap', tint=AGED), .002, (0, 0, .003), smooth_pts=False)
    X, Y = np.meshgrid(np.linspace(-EW + .03, EW - .03, 420), np.linspace(-YH - .035, YH + .035, 280)); Z = .010 + .010 * (relief('side', X, Y, 5.2, 3.4) * .4 + .5).clip(0, 1.2); nmesh('pocket', np.stack([X, Y, Z], -1), quads(280, 420), mats[1], np.stack([X / (2 * EW) + .5, Y / 6.8 + .5], -1))
    for sg in (1, -1): side_flap(sg, mats)
    drops(m_oldwax())
    for sg in (1, -1): long_flap(sg, step, mats)
    view(FW, FH, PP, (0, 0), 0.)

def env_note(name, **kw): note(name, seal=project((0, 0, 0)), address=[[*project((-2.05, y1, 0)), *project((2.05, y0, 0))] for y0, y1 in ((-1.52, -.88), (.88, 1.52))], closed=[*project((-EW, EH, 0)), *project((EW, -EH, 0))], **kw)

# ---------------------------------------------------------------- the seal
SF, SP = 2., 400                        # frame of the seal, pixels per unit
SM = 620                                # samples per unit of its height map
SR = .452                               # radius of the stamp

def crack_paths():
    """The break and its side cracks as polylines (x, y, position 0..1 along the way in). It starts at both ends, one per person, and meets in the middle; the second half is the first one after half a turn."""
    main = [(.052, .760), (.046, .690), (.005, .612), (.030, .548), (-.028, .470), (-.012, .405), (-.071, .322), (-.030, .262), (-.046, .196), (.021, .128), (.004, .066), (0, 0)]; s = 1 - np.array([y for _, y in main]) / .760
    side = [([(.030, .548), (.092, .500), (.118, .430), (.190, .392), (.232, .318)], .30, .46), ([(-.028, .470), (-.108, .452), (-.150, .396), (-.236, .388), (-.300, .330), (-.392, .318)], .36, .64), ([(-.071, .322), (-.138, .262), (-.152, .196), (-.216, .150)], .60, .74),
            ([(-.046, .196), (.040, .212), (.098, .176), (.176, .186), (.262, .140), (.330, .150)], .64, .88), ([(.190, .392), (.262, .420), (.300, .486)], .44, .56), ([(.021, .128), (.092, .092), (.120, .030)], .90, .97)]
    return main, s, side
JUMPS = (.05, .30, .60, .88)            # the wax gives way in four snaps
def when(s):
    """Position along the main crack (0 rim, 1 centre) -> moment. Four quick runs with a wait before each."""
    a, b = (0, .24, .50, .78, 1.), JUMPS; return np.interp(s, np.ravel([[a[i] + 1e-4, a[i + 1]] for i in range(4)]), np.ravel([[b[i], b[i] + .07] for i in range(4)]))

def polyline(X, Y, P, T, jag, seed):
    """Distance to a jagged line and the value T carried along it."""
    g = np.random.default_rng(seed); P, T = np.array(P, float), np.array(T, float); Q, V = [P[0]], [T[0]]
    for a, b, u, v in zip(P, P[1:], T, T[1:]):
        L = np.linalg.norm(b - a); m = max(1, int(L / .020)); n = np.array((a[1] - b[1], b[0] - a[0])) / L
        for i in range(1, m + 1): q = i / m; Q.append(a + (b - a) * q + (n * g.normal(0, jag) if i < m else 0)); V.append(u + (v - u) * q)
    D = np.full(X.shape, 9., np.float32); W = np.zeros_like(D)
    for a, b, u, v in zip(Q, Q[1:], V, V[1:]):
        d = b - a; t = np.clip(((X - a[0]) * d[0] + (Y - a[1]) * d[1]) / (d @ d), 0, 1); r = np.hypot(X - a[0] - t * d[0], Y - a[1] - t * d[1]); k = r < D; D = np.where(k, r, D); W = np.where(k, u + (v - u) * t, W)
    return D, W, np.array(Q)

def crack_maps(px):
    """All cracks at px samples per unit: distance, moment, thickness factor of the nearest one; plus the line of the break."""
    X, Y = field(-SF / 2, -SF / 2, SF / 2, SF / 2, px); main, s, side = crack_paths(); out = None; seam = None; hair = np.full(X.shape, 9., np.float32)
    for sg in (1, -1):
        A, B = X * sg, Y * sg; D, T, Q = polyline(A, B, [(x, y) for x, y in main], when(s), .0052, 5); lines = [(D, T, np.full_like(D, 1.) * (1 - .25 * sstep(.6, .0, B) * 0))]
        if seam is None: seam = Q
        for i, (P, t0, t1) in enumerate(side):
            d, w, _ = polyline(A, B, P, np.linspace(t0, t1, len(P)), .0042, 20 + i); taper = 1 - .72 * (w - t0) / (t1 - t0); lines.append((d, w, .62 * taper)); hair = np.minimum(hair, d / np.maximum(.62 * taper, .15))
        for d, w, k in lines:
            q = d / k
            if out is None: out = [q.copy(), w.copy(), np.where(sg > 0, 1., 0.) * np.ones_like(q)]
            else: m = q < out[0]; out = [np.where(m, q, out[0]), np.where(m, w, out[1]), np.where(m, 1. if sg > 0 else 0., out[2])]
    y = np.r_[-seam[:, 1], seam[::-1, 1]]; x = np.r_[-seam[:, 0], seam[::-1, 0]]; o = np.argsort(y, kind='stable'); return X, Y, out, (x[o], y[o]), hair

def seal_maps(part):
    """Height, colour, roughness of the wax. part: '' whole, 'l' or 'r' after the break."""
    X, Y, (cq, ct, cs), (fx, fy), hair = crack_maps(SM); sh = X.shape; r, a = np.hypot(X, Y), np.arctan2(Y, X); n = lambda feat, seed, beta=2., cut=0.: gnoise(*sh, SM, feat, seed, beta, 1., 1., cut); big, mid, fine = n(.5, 1, 2.6), n(.10, 2, 2.2, .008), n(.02, 3, 1.4)
    # the puddle: poured off centre and squeezed out by the stamp, in lobes
    R = .606 + .030 * np.sin(a + 2.2) + .016 * np.sin(2 * a + .6) + .012 * np.sin(3 * a + 2.1) + .008 * np.sin(5 * a + .4) + .005 * np.sin(9 * a + 1.) + .005 * big; slump = np.zeros_like(X)
    for a0, wd, l in ((-.92, .150, .105), (2.30, .19, .050), (.52, .22, .045), (-2.55, .17, .040), (1.42, .12, .030), (-.52, .10, .035)): k = np.exp(-np.abs(((a - a0 + math.pi) % tau - math.pi) / wd) ** 2.3); R = R + l * k; slump = np.maximum(slump, k * l / .105)
    z = np.zeros_like(X)
    t = np.clip((r - SR) / (R - SR), 0, 1); t0 = .40 - .16 * slump; hr = .122 + .05 * (R - .60) + .010 * np.sin(4 * a + 1.) + .006 * big - .018 * slump * t; roll = np.clip(1 - (np.maximum(t - t0, 0) / (1 - t0)) ** 2.3, 0, 1) ** .52; rise = .70 + .30 * sstep(0, t0, t)
    z = np.where(r > SR, hr * roll * rise, 0)
    for a0, wd, q, dp in ((1.9, .55, .60, .016), (-.2, .45, .66, .013), (-2.0, .50, .56, .014), (3.0, .35, .70, .010)):                                                                     # folds where a lip of wax lapped over the next one
        k = np.exp(-(((a - a0 + math.pi) % tau - math.pi) / wd) ** 2); g = t - q - .07 * np.sin(5 * a + a0); z -= dp * k * np.exp(-(g / .075) ** 2) * (r > SR); z += dp * .55 * k * np.exp(-((g + .13) / .10) ** 2) * (r > SR)
    z += (r > SR) * (z > .01) * (.0040 * big + .0007 * mid)
    z += .020 * np.exp(-((Y - .006 * np.sin(9 * X)) / .046) ** 2) * sstep(SR + .015, .66, np.abs(X)) * (z > .02)                                                                         # the string under the wax
    # the stamp
    st = picture('stamp_live.png')[..., 0]; Rs = .400; m = bil(st, X / (2 * Rs) + .5, Y / (2 * Rs) + .5) * (r < Rs); b1, b2 = lib.gblur(m, .0030 * SM), lib.gblur(m, .0105 * SM); sun = sstep(.22, .78, b1); weak = 1 - .42 * sstep(.05, .42, -.62 * X - .60 * Y + .05 * big); rel = (.0175 * sun + .0215 * b2) * weak
    ba = (a / tau * 44) % 1 - .5; bead = np.clip(1 - ((r - .423) ** 2 + (ba * tau / 44 * .423) ** 2) / .0165 ** 2, 0, 1) ** .5 * .0145; floor_ = .060 + .012 * (r / SR) ** 2 + .010 * X - .006 * Y + rel + bead + .0022 * n(.22, 6, 2.6) + .00012 * fine
    k = sstep(SR + .003 * mid + .006, SR - .012, r); lipz = hr * .70; z = np.where(r < SR + .02, floor_ * k + np.where(r > SR, z, lipz) * (1 - k), z); z += .0045 * np.exp(-((r - SR - .012) / .010) ** 2) * sstep(-.6, .8, n(.2, 4))      # burr left by the edge of the stamp
    pits = np.zeros_like(z); g = np.random.default_rng(8)
    for _ in range(34): px_, py_ = g.uniform(-.62, .62, 2); q = g.uniform(.0030, .0085); pits = np.maximum(pits, np.clip(1 - ((X - px_) ** 2 + (Y - py_) ** 2) / q ** 2, 0, 1) ** .5 * q)
    z = np.where(z > .012, z - .8 * pits, z)
    # colour: burnt streaks, bright where fingers rubbed, dirt in the hollows
    base = np.zeros((*sh, 3), np.float32) + np.array((.235, .0072, .0066), np.float32); sw = np.sin(8 * X + 5 * Y + 1.9 * big + .35 * mid); mixc(base, (.085, .0032, .0034), sstep(.25, 1.1, sw + .25 * big) * .60); mixc(base, (.330, .0125, .0095), sstep(.5, 1.6, -sw + .3 * mid) * .45)
    low = lib.gblur(z, .022 * SM); cv = np.clip((low - z) / .012, -1, 1); inside = r < SR + .01; mixc(base, (.400, .0230, .0150), sstep(.10, .80, -cv) * (.55 + .2 * mid).clip(0, 1) * .70); mixc(base, (.034, .0020, .0022), sstep(.05, .80, cv) * .80); mixc(base, (.420, .0260, .0165), sun * inside * weak * .55); mixc(base, (.070, .0030, .0032), (1 - sun) * inside * .42)
    dust = sstep(.7, 2.0, n(.16, 9) + .4 * fine) * sstep(.05, .6, cv + .2); mixc(base, (.230, .120, .080), dust * .30); mixc(base, (.020, .003, .003), sstep(0, .006, pits) * .7); worn = sstep(.3, 1.5, n(.30, 7, 2.4)); rough = np.clip(.23 + .015 * fine + .03 * mid + .20 * sstep(.05, .8, cv) + .16 * worn + .25 * dust, .14, .8)
    if part:
        zs = .010; sgn = -1 if part == 'l' else 1; f = np.interp(Y, fy, fx); d = (X - f) * sgn; g1 = np.random.default_rng(31); yy = np.linspace(-.8, .8, 26); S = sstep(.25, .75, np.interp(Y, yy, np.clip(.5 + .5 * np.sin(yy * 13. + 1.2) + g1.normal(0, .22, 26), 0, 1))); S = S if part == 'l' else 1 - S
        wd = (.016 + .066 * S) * (1 + .22 * mid) * np.clip(z / .085, .35, 1.25); u = np.clip(d / wd, 0, 1); e = .80 + 1.1 * S; prof = u ** e; steps = np.floor(prof * 3 + .35 * mid) / 3; prof = np.clip(.62 * prof + .38 * steps, 0, 1); hit = (d < wd) & (z > .004); zb = zs + np.maximum(z - zs, 0) * prof + (.0016 * n(.03, 32, 1.8) + .0010 * np.sin(d * 420 + 3 * mid)) * (u < .97)
        z2 = np.where(hit, np.minimum(zb, z), z); keep = d > (-.0045 if part == 'l' else 0.); z2 = np.where(keep, z2, 0); edge_ = np.exp(-((d - wd) / .0055) ** 2) * keep; fr = np.where(hit, 1., 0.) * keep; fr = lib.gblur(fr, .8) * keep
        mixc(base, (.560, .070, .042), fr * (.86 + .10 * mid).clip(0, 1)); mixc(base, (.270, .014, .011), fr * sstep(.2, 1.4, n(.045, 33, 1.8)) * .55); mixc(base, (.700, .160, .105), edge_ * .60); mixc(base, (.100, .006, .005), fr * sstep(.30, .0, u) * .50); rough = rough * (1 - fr) + fr * (.62 + .06 * fine); z = z2
        if part == 'r': h = np.clip(1 - (Y / .040) ** 2, 0, 1) ** .5 * .052; tn = (h > 0) & (d < wd * 1.02) & (d > 0) & keep; z = np.where(tn & (z < h + .004), np.minimum(z, .004), z); mixc(base, (.040, .004, .004), np.where(tn, .75, 0.))       # the hole the string left
        k = np.exp(-(hair / .0060) ** 2) * keep * (z > .012); z -= .014 * k; mixc(base, (.045, .0035, .0035), k * .85); lipk = np.exp(-((hair - .0125) / .0055) ** 2) * keep * (z > .012); mixc(base, (.480, .055, .035), lipk * .40)
    return np.clip(z, 0, None), base, rough

def m_sealwax(tag):
    s = PM('sealwax'); uv = s.n('UVMap', uv_map='uv').outputs[0]; im = lambda suf, raw: image(s, os.path.join(lib.CACHE, tag + suf), uv, raw, 'EXTEND').outputs[0]; fine = s.noise(s.n('TexCoord').outputs['Object'], 70, 3, .6)
    return s.fin(s.mix(1., im('_c.png', False), (.86, .74, .74), 'MULTIPLY'), im('_r.png', True), 0., s.bump(fine, .025, .004), coat=.55, coat_rough=.09, sss=.10, sss_r=(1., .08, .06), sss_scale=.022, spec=.5, ior=1.5)

def m_hemp(name='hemp'):
    s = PM(name); c = s.n('TexCoord').outputs['Object']; n = s.noise(c, 60, 4, .7); b = s.noise(c, 9, 3, .6); k = s.mix(s.ramp(n, [(.34, 0.), (.66, 1.)]), (.250, .150, .062), (.600, .430, .220)); k = s.mix(s.mul(s.ramp(b, [(.45, 0.), (.70, 1.)]), .5), k, (.170, .095, .040)); k = s.mix(s.mul(s.cavity(.030, .28, .86), .8), k, (.050, .026, .012)); return s.fin(k, .72, 0., s.bump(n, .5, .004), sheen=.12)

def string_end(sg, seed, inner=.50):
    """End of the string that runs under the wax, with its tip coming undone."""
    g = np.random.default_rng(seed); P = np.array([(inner, .000, .020), (.600, .004, .024), (.690, .022, .030), (.775, .016, .034), (.850, -.034, .030)]) * (sg, sg, 1); C = even(spline(P, 200), .0040); T, N, B = frames(C); L = len(C); q = np.arange(L) / L; ph = tau * np.arange(L) * .0040 / .110; op = sstep(.80, 1., q)
    X = np.array([C + (.0170 + .020 * op)[:, None] * (np.cos(ph * (1 - .3 * op) + k * tau / 3)[:, None] * N + np.sin(ph * (1 - .3 * op) + k * tau / 3)[:, None] * B) for k in range(3)]); X[..., 2] = np.maximum(X[..., 2], .012); hemp = m_hemp(); tubes('string', X, np.tile(.0168 * (1 - .45 * op), (3, 1)), hemp, 10)
    F = []
    for i in range(54):                                          # loose hairs along it, a brush at the tip
        tip = i < 30; j = L - 1 - int(g.integers(0, 6)) if tip else int(g.integers(int(L * .25), L - 8)); l = g.uniform(.030, .085) if tip else g.uniform(.018, .045); d = unit(T[j] * (1. if tip else g.choice((-1, 1)) * .8) + g.normal(0, .34 if tip else .55, 3) * (1, 1, .35)); u = np.linspace(0, 1, 9)[:, None]; p = X[int(g.integers(0, 3)), j]
        F.append(p + l * (d * u + g.normal(0, .30, 3) * (1, 1, .2) * u ** 2)); F[-1][:, 2] = np.maximum(F[-1][:, 2], .004)
    tubes('hairs', np.array(F), np.full((len(F), 9), .0021) * (1 - .6 * np.linspace(0, 1, 9)[None] ** 2), m_fibre('hempf', (.70, .53, .30), (.42, .28, .13)), 5)

def string_torn():
    """Fibres of the string pulled out of the right half: they lie under it while the seal is whole."""
    g = np.random.default_rng(12); F = []; u = np.linspace(0, 1, 11)[:, None]; hemp = m_fibre('hempf', (.70, .53, .30), (.42, .28, .13))
    for i in range(46): p = np.array((-.055 + g.uniform(-.01, .02), g.normal(0, .017), .022 + abs(g.normal(0, .010)))); l = g.uniform(.075, .165); d = unit(np.array((1., g.normal(0, .30), g.normal(.02, .12)))); F.append(p + l * (d * u + np.array((0, g.normal(0, .22), g.normal(-.02, .08))) * u ** 2)); F[-1][:, 2] = np.clip(F[-1][:, 2], .004, .055)
    tubes('torn', np.array(F), np.full((len(F), 11), .0030) * (1 - .7 * u[:, 0][None] ** 2), hemp, 5)

def seal(part=''):
    tag = 'seal' + (part and '_' + part); z0 = []
    def paint():
        z, c, r = seal_maps(part); np.save(os.path.join(lib.CACHE, tag + '_z.npy'), z.astype(np.float32)); return c, np.zeros_like(z), r
    maps(tag, '8', paint); z = np.load(os.path.join(lib.CACHE, tag + '_z.npy')); stage(tilt=0., env=1.4, key=.94); o = heightfield(tag, z, -SF / 2 + .5 / SM, -SF / 2 + .5 / SM, SM, m_sealwax(tag), .0030); v = np.empty(len(o.data.vertices) * 3, np.float32); o.data.vertices.foreach_get('co', v); v = v.reshape(-1, 3)
    i = np.empty(len(o.data.loops), np.int32); o.data.loops.foreach_get('vertex_index', i); o.data.uv_layers.new(name='uv').data.foreach_set('uv', (v[:, :2] / SF + .5)[i].ravel())
    if part != 'r': string_end(-1, 3)
    if part != 'l': string_end(1, 4)
    if part == 'l': string_torn()
    view(SF, SF, SP, (0, 0), 0.); return o

def cracks():
    """seal_cracks: red = moment the crack reaches that spot (1 = never), green = depth of the crack, blue = 1 on the half that belongs to the far person."""
    X, Y, (q, t, s), _, _ = crack_maps(SP); w0, w1 = .0040, .0135; k = np.clip((q - w0) / (w1 - w0), 0, 1); T = np.clip(t + (1 - t) * .92 * k ** 1.5, 0, 1); T = np.where(q < w1, np.minimum(T, 250 / 255), 1.); G = np.clip(1 - q / w1, 0, 1); np.save(os.path.join(lib.OUT, 'seal_cracks.npy'), np.stack([T, G, s], -1)[::-1].astype(np.float32))
    json.dump(dict(size=[round(SF * SP)] * 2, units=[SF, SF], pxPerUnit=SP, tilt=0., red='when the crack opens, 0 first, 1 never', green='depth of the crack', blue='1 on the far half', jumps=list(JUMPS)), open(os.path.join(props_lib.META, 'seal_cracks.json'), 'w'))

# ---------------------------------------------------------------- the letter
LW, LH = 9.0, 5.0; F1, F2 = LH / 6, -LH / 6        # the sheet and its two folds: exact thirds, the app cuts the picture there

def deckle(X, Y, seed, px, amt=.030):
    """Distance inside the torn edge of the sheet."""
    n = lambda feat, sd, beta=2.: gnoise(*X.shape, px, feat, sd, beta); e = np.minimum(LW / 2 - np.abs(X), LH / 2 - np.abs(Y)); return e - .020 - amt * (.42 * n(.9, seed) + .30 * n(.12, seed + 1, 1.6) + .16 * n(.035, seed + 2, 1.2)).clip(-1.3, 2.2) * .8

def letter_maps(kind):
    """Rag paper, laid lines, two folds. kind: '' the open sheet (clean in the middle, the ink is the game's), 'fold' the outside of the folded one."""
    PX = 170; fold = kind == 'fold'; X, Y = field(-LW / 2, -LH / 2, LW / 2, LH / 2, PX); sh = X.shape; n = lambda feat, seed, beta=1.8, cut=0., ax=1., ay=1.: gnoise(*sh, PX, feat, seed, beta, ay, ax, cut); o = 200 if fold else 100
    big, mid, fine = n(2.2, o + 1), n(.45, o + 2), n(.05, o + 3, 1.2); e = deckle(X, Y, 90, PX); calm = sstep(.35, .95, np.minimum(LW / 2 - np.abs(X), LH / 2 - np.abs(Y))) * (1 if not fold else .3); keep = 1 - .72 * calm
    col = np.zeros((*sh, 3), np.float32) + np.array((.690, .520, .278), np.float32); mott, tooth = n(.13, o + 31, 1.5), n(.020, o + 32, .9); rad_ = np.hypot(X / (LW / 2), Y / (LH / 2)); mixc(col, (.500, .345, .168), sstep(-.4, 2.0, big * .8 + mid * .35) * .40 * (1 - .45 * calm)); mixc(col, (.800, .660, .430), sstep(0, 1.9, -big + .3 * mid) * .42)
    mixc(col, (.790, .655, .430), sstep(.95, .05, np.hypot((X + .6) / (LW / 2), (Y - .5) / (LH / 2))) * .34); mixc(col, (.430, .265, .108), sstep(.58, 1.38, rad_ + .06 * big) * .62); mixc(col, (.500, .345, .165), sstep(.15, 1.9, mott + .45 * fine) * .34); mixc(col, (.830, .695, .465), sstep(.15, 1.9, -mott - .45 * fine) * .30); col *= (1 + .050 * tooth + .022 * fine).clip(.75, 1.25)[..., None]                                                                       # tooth: what keeps it from looking like plaster
    lf, df = fibres(sh, PX, 16000, .12, o + 5), fibres(sh, PX, 7000, .10, o + 6); hair_ = fibres(sh, PX, 520, .34, o + 33, 2.2); mixc(col, (.860, .730, .505), lf * .36); mixc(col, (.360, .230, .105), df * .30); mixc(col, (.270, .165, .075), hair_ * .34)
    laid = np.sin(tau * Y / .052 + .5 * n(1., o + 7, 2.6)) * (.5 + .3 * mid); chain = np.exp(-(((X / .82) % 1 - .5) * .82 / .012) ** 2); mixc(col, (.560, .410, .225), (laid * .5 + .5) * .075 + chain * .12)
    H, up, dn = creases(X, Y, 34, o + 11, (.4, 1.6), .0055, keep); H += keep * .0060 * n(1.3, o + 12, 2.8, .06) + (1 - .5 * calm) * .0022 * n(.30, o + 13, 2.4, .02) + .00034 * laid - .0006 * chain + .0007 * fine + .0009 * mott + .0004 * tooth; mixc(col, (.850, .725, .520), up * .40); mixc(col, (.330, .205, .095), dn * .34)
    rim = sstep(.62, .0, e + .10 * mid + .05 * big); mixc(col, (.360, .205, .085), rim * (.42 + .16 * big).clip(.12, .7)); mixc(col, (.210, .110, .042), sstep(.16, .0, e + .035 * mid) * .55); mixc(col, (.780, .620, .400), sstep(.030, .004, e + .010 * fine) * .70)                         # sun-browned border, frayed rim
    g = np.random.default_rng(o + 20)
    for _ in range(80 if not fold else 26):                                                                                                                                                          # foxing keeps to the border
        while True:
            cx, cy = g.uniform(-LW / 2, LW / 2), g.uniform(-LH / 2, LH / 2)
            if fold or min(LW / 2 - abs(cx), LH / 2 - abs(cy)) < g.uniform(.05, .75): break
        r = g.uniform(.012, .045); i0, i1, j0, j1 = [int(np.clip(v, 0, m)) for v, m in (((cx - 4 * r + LW / 2) * PX, sh[1]), ((cx + 4 * r + LW / 2) * PX + 1, sh[1]), ((cy - 4 * r + LH / 2) * PX, sh[0]), ((cy + 4 * r + LH / 2) * PX + 1, sh[0]))]; sl = (slice(j0, j1), slice(i0, i1)); q = np.hypot(X[sl] - cx, Y[sl] - cy) / r; c = col[sl]; mixc(c, (.330, .160, .060), sstep(1.9, .3, q + .25 * mid[sl]) * g.uniform(.15, .55)); col[sl] = c
    for _ in range(170):                                                                                                                                                                             # pinpricks of rust everywhere, faint where the ink goes
        cx, cy, r = g.uniform(-LW / 2, LW / 2), g.uniform(-LH / 2, LH / 2), g.uniform(.007, .020); i0, i1, j0, j1 = [int(np.clip(v, 0, m)) for v, m in (((cx - 3 * r + LW / 2) * PX, sh[1]), ((cx + 3 * r + LW / 2) * PX + 1, sh[1]), ((cy - 3 * r + LH / 2) * PX, sh[0]), ((cy + 3 * r + LH / 2) * PX + 1, sh[0]))]; sl = (slice(j0, j1), slice(i0, i1)); q = np.hypot(X[sl] - cx, Y[sl] - cy) / r; c = col[sl]; mixc(c, (.330, .175, .070), sstep(1.7, .3, q + .3 * mott[sl]) * g.uniform(.12, .42)); col[sl] = c
    t = n(.8, o + 41, 2.8, .05) * .07 + 1.0 - np.hypot((X + 4.45) / 1.05, (Y + 2.45) / .95); tide = np.exp(-((t - .02) / .022) ** 2) * .34 * (.7 + .4 * mid).clip(0, 1) + sstep(0, .12, t) * .16; mixc(col, (.300, .165, .070), tide)                                               # one wet corner
    for y in ((F1, F2) if not fold else (F1, F2)):                                                                                                                                                  # the folds: dirty valley, rubbed crest, worn through at the ends
        d = Y - y - .006 * n(2., 7 + int(y > 0), 2.8); w = .50 + .32 * mid + .20 * fine; endw = sstep(3.3, 4.5, np.abs(X)); mixc(col, (.360, .225, .105), np.exp(-(d / .045) ** 2) * (.34 + .12 * big).clip(.05, .6)); mixc(col, (.860, .745, .540), np.exp(-((d - .008) / .013) ** 2) * (w * (.62 + .5 * endw)).clip(0, .9)); mixc(col, (.250, .145, .065), np.exp(-((d + .013) / .0075) ** 2) * (.30 + .28 * mid - .25 * fine).clip(0, .62)); H -= .0040 * np.exp(-(d / .022) ** 2)
    return col, H, np.clip(.78 + .03 * fine, .6, .92)

def sheet_edge(tag):
    """Coverage of the sheet (1 inside), as a map of its own."""
    p = os.path.join(lib.CACHE, tag + '_a.png')
    if not os.path.exists(p): X, Y = field(-LW / 2, -LH / 2, LW / 2, LH / 2, 260); e = deckle(X, Y, 90, 260); write_png(p, (np.clip(e * 260 + .5, 0, 1) * 255 + .5).astype(np.uint8))
    return p

def m_letter(tag, alpha=True):
    s = PM('letter' + tag); uv = s.n('UVMap', uv_map='uv').outputs[0]; im = lambda suf, raw: image(s, os.path.join(lib.CACHE, tag + suf), uv, raw, 'EXTEND').outputs[0]; H = s.add(s.mul(im('_h.png', True), lib.HHI - lib.HLO), lib.HLO); k = s.mul(s.cavity(.10, .30, .92), .45)
    return s.fin(s.mix(k, im('_c.png', False), (.110, .060, .026)), im('_r.png', True), 0., s.bump(H, 1., 1.), sheen=.05, spec=.3, alpha=im('_a.png', True) if alpha else None)

def letter_paper():
    """The sheet lying open: the outer thirds rise a little from their folds."""
    maps('letter_open', '8', lambda: letter_maps('')); sheet_edge('letter_open'); suns(stage(tilt=0.)); nx, ny = 620, 380; x, y = np.linspace(-LW / 2, LW / 2, nx), np.linspace(-LH / 2, LH / 2, ny); X, Y = np.meshgrid(x, y); w = gnoise(ny, nx, nx / LW, 2.6, 301, 3., 1., 1., .12); cv = gnoise(ny, nx, nx / LW, 1.4, 302, 3., 1., 1., .10)
    up = lambda d, k, q: k * d * (1 - q * d / (LH / 3)); Z = .020 + np.where(Y > F1, up(np.maximum(Y - F1, 0), .115, .42), 0) + np.where(Y < F2, up(np.maximum(F2 - Y, 0), .085, .40), 0); Z += .018 * w + .010 * cv; c = np.maximum(np.abs(X) / (LW / 2) - .80, 0) / .2; Z += .070 * c ** 2 * np.maximum(np.abs(Y) / (LH / 2) - .55, 0) / .45 * (1 + .6 * np.sign(X * Y)); Z -= Z.min() - .012
    nmesh('letter', np.stack([X, Y, Z], -1), quads(ny, nx), m_letter('letter_open'), np.stack([X / LW + .5, Y / LH + .5], -1)); view(LW, LH, 132, (0, 0), 0.)            # no margin: the app lays this picture on a 900 x 500 sheet and draws the shadow itself

def letter_fold():
    """The same sheet folded in three, as it slides out of the envelope: 9.0 x 1.67, its loose edge on this side."""
    maps('letter_back', '7', lambda: letter_maps('fold')); sheet_edge('letter_back'); suns(stage(tilt=0.)); H = LH / 3; nx = 620; x = np.linspace(-LW / 2, LW / 2, nx); mat = m_letter('letter_back'); r1, r2 = .030, .046; w = lambda sd: gnoise(8, nx, nx / LW, 2.2, sd, 3., 1., 1., .10)[3]
    def leaf(name, prof, uvy, sd):
        """prof: (y, z) along the paper; uvy: where each point sits on the flat sheet."""
        P = np.array(prof); X = np.broadcast_to(x[None], (len(P), nx)); wob = w(sd) * .012 + .006 * np.sin(x * 2.1 + sd); Z = P[:, 1:] + wob[None] * np.linspace(.2, 1, len(P))[:, None] * (P[:, 1:] > .01); nmesh(name, np.stack([X, np.broadcast_to(P[:, :1], X.shape), Z], -1), quads(len(P), nx), mat, np.stack([X / LW + .5, np.broadcast_to(np.array(uvy)[:, None] / LH + .5, X.shape)], -1))
    arc = lambda y0, z0, r, a0, a1, n=14: [(y0 + r * math.cos(a), z0 + r * math.sin(a)) for a in np.linspace(a0, a1, n)]
    # bottom leaf, then the inner third folded up at the lower edge, then the outer third folded down over it from the upper edge
    b = H / 2; low = [(y, .008) for y in np.linspace(-b + r1, b - r2, 30)]; leaf('under', low, np.linspace(F2, F1, 30), 1)
    mid = arc(-b + r1, .008 + r1, r1, -math.pi / 2, -3 * math.pi / 2) + [(y, .008 + 2 * r1 + .012 * math.sin((y + b) / H * math.pi)) for y in np.linspace(-b + r1 + .02, b - .07, 70)]; leaf('inner', mid, F2 - np.linspace(0, H, len(mid)), 2)
    top = arc(b - r2, .008 + r2, r2, -math.pi / 2, math.pi / 2) + [(y, .008 + 2 * r2 + .034 * math.sin((b - y) / H * math.pi * .55) + .030 * max(0, (b - y) / H - .72) / .28) for y in np.linspace(b - r2 - .02, -b + .075, 110)]; leaf('outer', top, F1 + np.linspace(0, H, len(top)), 3); view(9.2, 248 / 130, 130, (0, 0), 0.)

# ---------------------------------------------------------------- the card of Sao Nunca
def m_card():
    s = PM('saint'); uv = s.n('UVMap', uv_map='uv').outputs[0]; c = image(s, os.path.join(TEX, 'saint.png'), uv).outputs[0]; q = s.n('TexCoord').outputs['Object']; fine = s.noise(q, 60, 4, .66); big = s.noise(q, 3.2, 5, .6); lum = s.n('RGBToBW', i_0=c).outputs[0]
    k = s.mix(s.mul(s.cavity(.05, .30, .90), .5), c, (.10, .055, .025)); return s.fin(k, s.sat(s.add(.50, s.mul(fine, .14), s.mul(big, .10))), 0., s.bump(s.add(s.mul(fine, .20), s.mul(big, .5), s.mul(lum, .30)), .16, .010), coat=.03, coat_rough=.4, spec=.25)

def holy_card(w, h, bend, curl, seed, twist=0., res=(150, 220)):
    """Thick old card, slightly bowed, corners lifted and bald. Lies in the xy plane, centred, face up. Returns its object."""
    nx, ny = res; g = gnoise(ny, nx, nx / w, .5, seed, 2.8, 1., 1., .03); U, V = np.meshgrid(np.linspace(-1, 1, nx), np.linspace(-1, 1, ny)); r = .055; X, Y = U * w / 2, V * h / 2
    ex, ey = np.maximum(np.abs(X) - w / 2 + r, 0), np.maximum(np.abs(Y) - h / 2 + r, 0); q = np.hypot(ex, ey); m = q > r; k = np.where(m, r / np.maximum(q, 1e-6), 1.); X = np.sign(X) * (np.abs(X) - ex * (1 - k)); Y = np.sign(Y) * (np.abs(Y) - ey * (1 - k)); wob = gnoise(ny, nx, nx / w, .10, seed + 1, 1.8, 1., 1., .01) * .0035; edge_ = np.maximum(np.abs(U), np.abs(V)) > .985; X = X - np.sign(X) * np.where(edge_, np.abs(wob), 0); Y = Y - np.sign(Y) * np.where(edge_, np.abs(wob), 0)
    c = lambda a, b: np.clip((a * U + b * V) / 2 ** .5 - .74, 0, 1) ** 1.6; Z = bend * (1 - U ** 2) + twist * U * V + .008 * g + curl * (1.5 * c(1, 1) + .8 * c(-1, -1) + .5 * c(-1, 1) + .7 * c(1, -1)) * 4
    uv = np.stack([X / w + .5, Y / h + .5], -1); T = .020; o = nmesh('card', np.stack([X, Y, Z + T], -1), quads(ny, nx), m_card(), uv); i = lambda A: np.concatenate([A[0], A[1:, -1], A[-1, ::-1][1:], A[::-1, 0][1:]]); P = np.stack([X, Y, Z], -1); a = i(P + (0, 0, T)); b = i(P)
    rim = nmesh('card_rim', np.stack([a, (a + b) / 2 + (0, 0, 0), b], 1), quads(len(a), 3), m_flat('card_edge', (.560, .440, .290), .85, bump=.5, scale=70, var=.6)); back = nmesh('card_back', P[:, ::-1], quads(ny, nx), m_flat('card_backf', (.520, .410, .270), .8, bump=.3)); return [o, rim, back]

def item_saint():
    stage(28.); obs = holy_card(1.12, 1.68, .070, .085, 5)
    for o in obs: o.rotation_euler = (0, 0, rad(11)); o.location = (0, 0, .004)
    view(2.3 / .912, 2.3 / .912, 512 / 2.3 * .912, (.0, .0795), 28., aim_z=.05)

SAINT = (1.16, 1.74, 27.)              # width, height of the card, degrees it leans back
def saint_up():
    """Leaning back against the candles, seen by its owner with the candles' own camera."""
    sc = stage(38., fill=.6, fill_col=HONEY); w, h, lean = SAINT; [bpy.data.objects.remove(q) for q in list(bpy.data.objects) if q.type == 'LIGHT' and q.location.y > 0]
    for loc, size, pw, c in (((.9, -3.4, 7.4), 3.4, 640, (1, .925, .82)), ((-2.6, 4.6, 4.2), 2.0, 260, (1, .80, .56))): q = area(loc, size, pw, c, target=(0, .4, .7)); q.visible_glossy = False
    obs = holy_card(w, h, .050, .045, 9, twist=.02)
    for o in obs: o.rotation_euler = (rad(90 - lean), 0, rad(-3)); o.location = (0, h / 2 * math.sin(rad(lean)), h / 2 * math.cos(rad(lean)))
    top = (0, h * math.sin(rad(lean)), h * math.cos(rad(lean))); a = rad(38.); mid = (top[1] * math.cos(a) + top[2] * math.sin(a)) / 2; view(1.5, 1.9, 240, (0, 0), 38., aim_z=mid / math.sin(a))

if __name__ == '__main__':
    t0 = time.time()
    if want('env'): envelope(0); passes('env', 256); env_note('env')
    if want('env_open'):
        for i in ([int(a) for a in arg('frames', '').split(',') if a] or range(8)): envelope(i); passes('env_open_%02d' % i, 256)
        env_note('env_open', frames=8, cols=4, rows=2)
    for k in ('', '_l', '_r'):
        if want('seal' + k): seal(k[1:]); passes('seal' + k, 384); note('seal' + k, center=project((0, 0, 0)))
    if want('seal') or want('seal_cracks'): cracks()
    if want('letter_paper'): letter_paper(); passes('letter_paper', 256, shadow=False); note('letter_paper', sheet=[*project((-LW / 2, LH / 2, 0)), *project((LW / 2, -LH / 2, 0))], folds=[project((0, F1, 0))[1], project((0, F2, 0))[1]])
    if want('letter_fold'): letter_fold(); passes('letter_fold', 256); note('letter_fold', sheet=[*project((-LW / 2, LH / 6, 0)), *project((LW / 2, -LH / 6, 0))])
    if want('item_saint'): item_saint(); passes('item_saint', 320); note('item_saint')
    if want('saint_up'): saint_up(); passes('saint_up', 320); note('saint_up', base=project((0, 0, 0)), flame=project((0, SAINT[1] * .81 * math.sin(rad(SAINT[2])), SAINT[1] * .81 * math.cos(rad(SAINT[2])))))
    print('TIME %.0f s' % (time.time() - t0), flush=True)

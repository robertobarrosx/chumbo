"""The stairs to the cellar, from straight above: eight worn stone steps round a black shaft, a stub of candle on each, and what people left there.

    blender -b --factory-startup -t 4 -P tool/blender/well.py -- build [draft] [tag=_t]                          -> build/raw/well<tag>.blend, .json
    blender -b --factory-startup -t 4 -P tool/blender/well.py -- light [only=room,1,..,8] [px=1024] [spp=N] [win=x0,y0,x1,y1] [tag=_t]
    python tool/pack_well.py            -> assets/img/well.webp, well_light.webp and `well` in props.json

win: only that part of the picture (0 to 1 from the top left), px wide, to look at one thing from close.

Units: the mouth has radius 1 and lies at z = 0. Twelve o'clock is +y and the steps go down clockwise. The lens is on the axis, EYE above the
mouth, so whatever points at the axis keeps its angle however deep it lies: an eighth of a turn of stairs is an eighth of the picture. The
price is that nothing upright and turned sideways can be seen, so the faces between two steps lean: that is what SLANT is for.
Each light is rendered alone, and white; the shader gives them colour and strength.
"""
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from props_lib import *
import time
import props_rope as rope
from props_candles import wax_body
from props_rope import nmesh, quads
import well_things as left

EYE, TOP, RISE, N = 2.2, .22, .32, 8      # the lens over the mouth; the first step under it; from each step to the next
RW, R0, RIM = 1.03, .37, 1.045            # brick wall, shaft, outer edge of the hoop: .96 of the half frame
SLANT = .100                              # how far the foot of a step stands out from its edge
PX = int(arg('px', 512 if DRAFT else 1024)); TAG = arg('tag', ''); WIN = arg('win')
tau, F = 2 * math.pi, np.float32
level = lambda n: -(TOP + RISE * n)       # n: 0 to 7
swirl = lambda r: .165 * (r - .66) + .10 * (r - .66) ** 2                     # the edges are not quite radial: a slow turn, like the blades of a fan
tread = lambda r, w=.155: np.exp(-((r - .665) / w) ** 2)                       # where people set their feet
shift = lambda r: (swirl(r) - .024 - .034 * tread(r)) / np.maximum(r, .05)     # and they have eaten into the edges
edge = lambda k, r: k * tau / N + (shift(r) if 0 < k < N else 0.)              # angle of the edge between step k - 1 and step k; at noon there is a cliff instead
broken = lambda r: .0030 + .0050 * np.abs(np.sin(r * 23 + 1.3 * np.sin(r * 41))) + sum(d * np.exp(-((r - c) / w) ** 2) for c, w, d in ((.445, .020, .012), (.585, .010, .008), (.700, .034, .016), (.905, .015, .011)))      # how much of the first edge is gone
spot = lambda n, a, r: edge(n, r) * (1 - a) + edge(n + 1, r) * a               # on step n (0 to 7), a: 0 at its back, 1 at its edge
at = lambda phi, r, z=0.: (r * math.sin(phi), r * math.cos(phi), z)           # phi: clockwise from noon
def polar(x, y):
    """Radius, step, and how far across it (0 back, 1 front), and how wide it is there."""
    r = np.hypot(x, y); phi = np.arctan2(x, y) % tau; sh = shift(r); k = np.clip(np.floor((phi - sh) / (tau / N)), 0, N - 1).astype(int); e0, e1 = k * tau / N + np.where(k > 0, sh, 0), (k + 1) * tau / N + np.where(k < N - 1, sh, 0)
    return r, k, np.clip((phi - e0) / (e1 - e0), 0, 1), r * (e1 - e0)

# ================================================================ painted stone, in plan
SP, SB = 1000, 1.10                       # pixels per unit; half the side of the sheet
STONE = [(.222, .204, .172), (.184, .178, .164), (.226, .198, .158), (.170, .168, .160), (.196, .182, .156), (.178, .162, .138), (.150, .150, .146), (.160, .150, .134)]
POOL = [(4, .34, .455, .050), (5, .80, .470, .060), (6, .86, .720, .062), (6, .22, .470, .056), (7, .32, .650, .066)]      # standing water: step, across, radius, size
def stone_maps():
    n = int(2 * SB * SP); ax = ((np.arange(n) + .5) / SP - SB).astype(F); X, Y = np.meshgrid(ax, ax); r, k, a, arc = polar(X, Y); r, a, arc = r.astype(F), a.astype(F), arc.astype(F); deep = k / 7.; last = k == N - 1
    G = lambda feat, seed, beta=1.6, **kw: gnoise(n, n, SP, feat, 4000 + seed, beta, **kw)
    noon = np.where(k > 0, 1, 0)
    back, front, wall, inner = a * arc - np.where(k > 0, SLANT, 0), np.where(last, 9, (1 - a) * arc), RW - r, r - R0
    big, mid, small, fine = G(.60, 1, 1.9), G(.16, 2, 1.6), G(.045, 3, 1.3), G(.012, 4, .9); slow = G(1.2, 5, 2.2)
    # trodden: a hollow from the back of the step to its edge, polished; the corners keep the marks of the chisel
    walk = np.exp(-((r - .665 - .03 * slow) / .165) ** 2) * sm(-.02, .26, back) * np.where(last, sm(1., .5, a), 1); rub = np.clip(walk * 1.25 + .10 * big, 0, 1); lip = np.exp(-((r - .665) / .20) ** 2) * sm(.115, .012, front + .008 * mid)
    turn = np.random.default_rng(3).uniform(-.5, .5, N)[k] + (k + .5) * tau / N + .8; u = X * np.cos(turn) - Y * np.sin(turn); v = X * np.sin(turn) + Y * np.cos(turn)
    cut = np.abs(((v + .012 * mid + .03 * slow) / .021) % 1 - .5) * 2; tool = sm(.35, .95, cut) * sm(-.6, .7, mid + .5 * big) * (1 - rub) * sm(.0, .03, np.minimum(front, inner)); pits = sm(1.35, 2.3, small + .35 * fine) * (1 - .55 * rub)
    crack = np.zeros_like(r)
    for j, (kk, line_) in enumerate(((2, .42), (5, .60), (7, .22))): crack = np.maximum(crack, (k == kk) * np.exp(-((a - line_ - .10 * (r - .7) - .020 * G(.25, 20 + j, 2.) - .004 * mid) * arc / .0045) ** 2))
    basin = np.zeros_like(r)
    for kk, a_, r_, s_ in POOL: q = spot(kk, a_, r_); basin = np.maximum(basin, sm(1.25, .70, np.hypot(X - r_ * math.sin(q), Y - r_ * math.cos(q)) / s_ + .16 * mid + .10 * big) * (k == kk))
    calm = 1 - .72 * rub; rad = .030 + .058 * tread(r)      # a rounder edge where it is trodden
    H = -.034 * walk ** 1.3 - .54 * rad * np.clip(1 - front / rad, 0, 1) ** 2 + .0038 * big + (.0016 * mid + .0008 * small + .0003 * fine) * calm - .0030 * tool - .0052 * pits - .022 * crack - .016 * basin + .005 * np.random.default_rng(5).uniform(-1, 1, N)[k]
    H += .014 * sm(.05, .0, wall) * (1 + .5 * mid) + .010 * sm(.045, .0, np.abs(back)) * (1 + .6 * mid) * (k > 0) - .015 * np.where(k > 0, 0, np.clip(1 - back / .030, 0, 1) ** 2)                 # dirt trodden into the corners
    c = np.array(STONE, F)[k] * (1 + .10 * big + .085 * mid + .06 * small + .05 * fine)[..., None]
    mixc(c, c * np.array((1.12, 1.0, .84), F), sm(-.2, 1.6, slow + .4 * mid) * .7); mixc(c, (.115, .104, .090), sm(.7, 1.9, mid + .5 * small) * .45); mixc(c, (.36, .335, .285), sm(1.2, 2.2, small - .4 * mid) * .40)
    mixc(c, c * 1.45 + .010, rub * .50); mixc(c, c * .50, pits * .8); mixc(c, c * .62, tool * .55)
    damp = sm(.1, 1.0, .75 * G(.42, 11, 2.0) + .22 * mid + .55 * walk * (1 - lip) * (.25 + .75 * deep) - .62 + .9 * sm(.13, .0, wall) + .85 * sm(.10, .0, back) * noon + 1.05 * np.clip(deep * 1.35 - .35, 0, 1) + 1.6 * basin)
    for kk, a_, r_, s_ in ((6, .52, .60, .20), (1, .57, .56, .20), (4, .55, .57, .19)): q = spot(kk, a_, r_); damp = damp * (1 - .90 * np.exp(-(np.hypot(X - r_ * math.sin(q), Y - r_ * math.cos(q)) / s_) ** 4))        # the wet foot needs dry stone round it, and so does chalk
    grime = np.clip(sm(.075, .0, back) * .9 * noon + sm(.10, .0, wall + .02 * mid) * .95 + .5 * sm(.05, .0, inner) * sm(-.5, 1, mid), 0, 1); mixc(c, (.036, .029, .022), grime * .78)
    moss = sm(.3, 1.3, .8 * mid + .5 * big + 1.5 * sm(.14, .0, wall) + .8 * sm(.10, .0, back) * noon - 1.0) * (.25 + .75 * deep); mixc(c, (.034, .054, .020), moss * .55)
    salt = sm(1.1, 2.6, .9 * G(.13, 12, 1.7) + .5 * small + 1.1 * sm(.16, .02, wall) - .55 + .55 * deep) * sm(.0, .03, wall) * (1 - .6 * basin); mixc(c, (.52, .51, .47), salt * .55)
    polish = np.maximum(lip, .55 * (1 - noon) * sm(.026, .006, back)) * (.75 + .25 * sm(-1, 1, mid)); mixc(c, c * 1.55 + .055, polish * .85)      # the edge itself: pale and smooth as a bone
    c *= (1 - .60 * damp)[..., None]; mixc(c, (.006, .005, .005), crack * .95); mixc(c, c * .45, basin * .7)
    # what people left written: chalk only takes where the stone stands up. Step 2: one eye open, one shut. Step 5: somebody kept count, and a hand wiped it
    def local(n_, a_, r_): q = spot(n_, a_, r_); return X * math.cos(q) - Y * math.sin(q), X * math.sin(q) + Y * math.cos(q) - r_
    line = lambda d, w=.0062: sm(w, w * .45, np.abs(d) + .0016 * small); takes = sm(-2.0, .0, .8 * fine + .6 * small - 1.2 * pits); draw = np.zeros_like(r)
    u, v = local(1, .57, .560); e = (u + .104) / .086; on = np.abs(e) < 1.02; arch = np.clip(1 - e * e, 0, 1); ball_ = np.hypot(u + .104, v - .003)
    for d in (np.where(on, v - .050 * arch, 9), np.where(on, v + .042 * arch, 9), ball_ - .0275): draw = np.maximum(draw, line(d, .0098))
    draw = np.maximum(draw, sm(.0150, .0105, ball_ + .0016 * small)); e = (u - .104) / .086; on = np.abs(e) < 1.02; low = -.026 * np.clip(1 - e * e, 0, 1) + .008; draw = np.maximum(draw, line(np.where(on, v - low, 9), .0104))
    for q in (-.80, -.42, 0, .42, .80): x0, y0 = .104 + .086 * q, -.026 * (1 - q * q) + .008; dx, dy = q * .55, -1.; m_ = math.hypot(dx, dy); dx, dy = dx / m_, dy / m_; t_ = np.clip((u - x0) * dx + (v - y0) * dy, 0, .036); draw = np.maximum(draw, line(np.hypot(u - x0 - dx * t_, v - y0 - dy * t_), .0090))
    u, v = local(4, .56, .570); wob = .0024 * mid
    for y0, many in ((.055, 15), (-.055, 12)):
        for j in range(many):
            g5, i5 = divmod(j, 5); x0 = -.166 + g5 * .124 + i5 * .0215; lean_ = .06 * math.sin(j * 3.) * (v - y0)
            if i5 < 4: d = np.where(np.abs(v - y0 + .004 * math.sin(j * 7)) < .039, u - x0 - .0035 * math.sin(j * 5.) - lean_ + wob, 9)
            else: x1 = x0 - .100; t_ = np.clip(((u - x1) * .094 + (v - y0 + .028) * .056) / (.094 ** 2 + .056 ** 2), 0, 1); d = np.hypot(u - x1 - .094 * t_, v - y0 + .028 - .056 * t_)
            draw = np.maximum(draw, line(d, .0084))
    wipe = np.exp(-((u - .075 - .5 * v) / .100) ** 4) * np.exp(-((v + .005) / .105) ** 4); streak = .5 + .5 * np.sin((v + .22 * u + .008 * mid) / .0060); chalky = np.maximum(draw * (1 - .72 * wipe), wipe * (.26 + .34 * streak) * sm(-1.2, .8, mid + .6 * small + .4)); chalky = np.where(k == 4, chalky, np.where(k == 1, draw, 0)) * takes; mixc(c, (.88, .87, .82), chalky * .94)
    # step 7: a bare foot, still wet. Its shoe stayed one step above
    u, v = local(6, .50, .600); u, v = u * .97 + v * .24, v * .97 - u * .24; foot = np.full_like(r, 9.)
    for cx, cy, rx, ry in ((-.104, .004, .037, .031), (-.048, .018, .052, .018), (.012, .017, .046, .026), (.055, .004, .038, .048), (.128, -.030, .023, .018), (.136, -.001, .0150, .0130), (.130, .020, .0140, .0120), (.118, .038, .0130, .0112), (.102, .053, .0120, .0105)):
        d = (np.hypot((u - cx) / rx, (v - cy) / ry) - 1) * min(rx, ry); q = np.clip(.5 + .5 * (foot - d) / .008, 0, 1) if cx < .10 else (d < foot).astype(F); foot = foot * (1 - q) + d * q - .008 * q * (1 - q) * (cx < .10)
    wet = sm(.0035, -.0035, foot + .0016 * small + .0012 * mid) * (k == 6)
    for a_, r_, s_ in ((.70, .68, .011), (.76, .62, .006), (.66, .53, .008), (.33, .57, .009), (.84, .66, .007)): u, v = local(6, a_, r_); wet = np.maximum(wet, sm(.002, -.002, np.hypot(u, v) - s_ * (1 + .12 * mid)))
    c *= (1 - .70 * wet)[..., None]
    rough = np.clip(.66 + .06 * small - .14 * rub - .20 * polish + .14 * grime - .52 * damp * (.75 + .25 * sm(-1, 1, mid)) + .1 * salt, .10, .95); rough = rough * (1 - wet) + .09 * wet; rough = np.maximum(rough, .9 * chalky)
    return c, H.astype(F), rough.astype(F)

# ================================================================ painted wall, unrolled: angle clockwise from noon, and height
WP = 490; WX = int(round(tau * RW * WP / 32)) * 32; WZ0, WZ1 = -3.10, -.05; WZ = int((WZ1 - WZ0) * WP)
COURSE = .118
def wall_maps():
    P = WX / (tau * RW); U, Z = np.meshgrid((np.arange(WX) + .5) / P, WZ0 + (np.arange(WZ) + .5) / WP); U, Z = U.astype(F), Z.astype(F); g = np.random.default_rng(17)
    G = lambda feat, seed, beta=1.6, **kw: gnoise(WZ, WX, WP, feat, 4400 + seed, beta, **kw); big, mid, small, fine = G(.75, 1, 1.9), G(.17, 2, 1.6), G(.045, 3, 1.3), G(.012, 4, .9)
    # courses of hand-made bricks, none quite level
    nb = 20; L = tau * RW / nb; zz = Z + .008 * G(1.3, 5, 2.4) + .0020 * mid; row = np.floor(zz / COURSE).astype(int); fz = zz / COURSE - row; m = row - row.min()
    off = np.where(m % 2 == 0, 0, .5) + g.uniform(-.09, .09, m.max() + 1)[m]; x = U / L + off + .012 * mid; col_ = np.floor(x).astype(int); fx = x - col_; q = (m * 131 + (col_ % nb) * 17) % 4096; rnd = lambda s, lo=0., hi=1.: np.random.default_rng(s).uniform(lo, hi, 4096).astype(F)[q]
    joint = .0070 + .0016 * mid; dx, dz = np.minimum(fx, 1 - fx) * L - joint, np.minimum(fz, 1 - fz) * COURSE - joint; rr = .012; d = rr - np.hypot(np.maximum(rr - dx, 0), np.maximum(rr - dz, 0)) + .0022 * small
    face = sm(-.0005, .0080, d); gone = (rnd(31) > .988) * sm(.0, .006, d)
    HB = -.017 * (1 - face) + face * (rnd(32, -.006, .006) + (fx - .5) * rnd(33, -.010, .010) + (fz - .5) * rnd(34, -.006, .006)) + .0022 * mid + .0015 * small + .0006 * fine - .0035 * sm(1.2, 2.2, small) - .060 * gone
    tone = rnd(35); cb = np.empty((WZ, WX, 3), F); cb[:] = (.262, .098, .050); mixc(cb, (.350, .158, .072), sm(.55, 1., tone) * .85); mixc(cb, (.130, .056, .040), sm(.36, .0, tone) * .9); mixc(cb, (.060, .048, .046), (rnd(36) > .90) * .75)
    cb *= (1 + .13 * mid + .10 * small + .07 * fine)[..., None]; mort = np.array((.265, .238, .190), F) * (1 + .12 * small + .10 * fine)[..., None]; cb = cb * face[..., None] + mort * (1 - face)[..., None]; mixc(cb, (.012, .009, .008), gone * .95)
    # many coats of lime, thick over the joints, coming off in plates; more of it the deeper and the damper
    s_ = np.clip(U / (tau * RW) * N - .06, 0, 7.99); above = Z + TOP + RISE * np.maximum(np.floor(s_) - 1 + sm(0, .20, s_ - np.floor(s_)), 0); low_ = sm(-.7, -2.7, Z)      # how far over the step that lies there; how deep
    w = 1.0 * big + .34 * mid + .085 * small + .030 * fine; hold = w + .52 - .70 * sm(.30, .02, above) - .24 * low_ - .6 * gone; lime = sm(-.030, .030, hold); rim_ = np.exp(-((hold - .06) / .060) ** 2)
    HL = gblur(HB, .016 * WP) * .50 + .0052 + .0014 * mid + .0005 * small; HW = HB * (1 - lime) + np.maximum(HL, HB + .0015) * lime + .0026 * rim_ * lime
    craze1, craze2, _ = cells(U + .02 * mid + 7, Z + .02 * big + 7, .070, 21); craze = np.exp(-((craze2 - craze1) / .035) ** 2) * sm(.2, 1.2, mid + .4 * big) * lime; HW -= .0022 * craze
    run = G(.10, 7, 1.7, ay=9.); cl = np.empty((WZ, WX, 3), F); cl[:] = (.600, .560, .470); cl *= (1 + .045 * big + .05 * mid + .03 * small)[..., None]; mixc(cl, (.330, .255, .150), sm(.5, 2.0, run + .5 * big) * .55); mixc(cl, (.440, .415, .330), sm(.0, 1.5, G(.5, 8, 1.8)) * .5)
    mixc(cl, (.135, .110, .085), craze * .70); mixc(cl, (.235, .205, .165), sm(1.0, 2.2, fine * .5 + small) * .35)
    c = cb * (1 - lime)[..., None] + cl * lime[..., None]; mixc(c, (.050, .034, .024), np.exp(-((hold + .035) / .040) ** 2) * .55)
    salt = sm(.7, 1.7, .8 * G(.13, 9, 1.5) + .5 * small + .9 * np.exp(-((above - .30) / .13) ** 2) - .45 + .45 * low_) * (1 - .6 * lime); mixc(c, (.62, .61, .57), salt * .72); HW += .0022 * salt * (1 + .5 * fine)
    damp = sm(-.1, 1.2, .8 * mid + .5 * big + 2.2 * sm(.24, .0, above) - .75 + 1.15 * low_ + .8 * low_ * run); c *= (1 - .56 * damp)[..., None]; green = sm(.4, 1.6, mid + .5 * run + 1.4 * sm(.16, .0, above) - .8) * sm(-.4, -1.4, Z); mixc(c, (.034, .052, .020), green * .6)
    # smoke of the candles that stood here every night
    for i in range(N):
        ph, rc = SPOT[i][0], SPOT[i][1]; du = (U - ph * RW + tau * RW / 2) % (tau * RW) - tau * RW / 2; up = Z - level(i) - .16; k_ = np.exp(-(du / (.060 + .24 * np.clip(up, 0, 2)) + .14 * mid) ** 2) * sm(-.04, .12, up) * np.exp(-np.clip(up, 0, 9) / .50) * (2.2 - 2.4 * (RW - rc)); mixc(c, (.016, .013, .012), np.clip(k_ + .10 * small * k_, 0, 1) * .88)
    rough = np.clip(.80 - .10 * lime + .05 * small - .56 * damp * (.7 + .3 * sm(-1, 1, run)) + .1 * salt, .12, .97); return c, HW.astype(F), rough.astype(F)

# ================================================================ sampling a painted height again, to build and to stand things on it
def height_of(tag):
    im = bpy.data.images.load(os.path.join(lib.CACHE, tag + '_h.png'), check_existing=True); im.colorspace_settings.name = 'Non-Color'; w, h = im.size; a = np.empty(w * h * im.channels, F); im.pixels.foreach_get(a); return a.reshape(h, w, im.channels)[..., 0] * (lib.HHI - lib.HLO) + lib.HLO
def bil(A, x, y, wrap=False):
    h, w = A.shape; i, j = np.floor(x).astype(int), np.floor(y).astype(int); a, b = x - i, y - j; X = (lambda q: q % w) if wrap else (lambda q: np.clip(q, 0, w - 1)); Y = lambda q: np.clip(q, 0, h - 1)
    return (A[Y(j), X(i)] * (1 - a) + A[Y(j), X(i + 1)] * a) * (1 - b) + (A[Y(j + 1), X(i)] * (1 - a) + A[Y(j + 1), X(i + 1)] * a) * b
def relief(x, y): return bil(HS, (np.asarray(x) + SB) * SP - .5, (np.asarray(y) + SB) * SP - .5)
def floor_at(n, x, y): return level(n) + relief(x, y)
def fall(X, Y, z0=-.06):
    """Drops a ray at each point: height and steepness (z of the normal) of whatever lies there."""
    sc = bpy.context.scene; bpy.context.view_layer.update(); dg = bpy.context.evaluated_depsgraph_get(); Z, S = np.full(X.size, -9., F), np.ones(X.size, F); down = Vector((0, 0, -1))
    for i, (x, y) in enumerate(zip(X.ravel().tolist(), Y.ravel().tolist())):
        hit, p, no, *_ = sc.ray_cast(dg, Vector((x, y, z0)), down)
        if hit: Z[i], S[i] = p.z, abs(no.z)
    return Z.reshape(X.shape), S.reshape(X.shape)

# ================================================================ geometry
def m_sheet(name, tag, vec, bump=1., spec=.5, side=None, cav=.0, reach=.05):
    """Painted colour, relief and roughness; where it is wet, a film of water over it. side: colour of what the sheet cannot reach, the faces that hang down."""
    s = PM(name); v = vec(s); im = lambda suf, raw, ext: image(s, os.path.join(lib.CACHE, tag + suf), v, raw, ext).outputs[0]; ext = 'EXTEND' if side else 'REPEAT'
    c = im('_c.png', False, ext); r = im('_r.png', True, ext); h = s.add(s.mul(im('_h.png', True, ext), lib.HHI - lib.HLO), lib.HLO); film = s.ramp(r, [(.16, 1.), (.36, 0.)])
    if side:
        o = s.n('TexCoord').outputs['Object']; big, fine = s.noise(o, 6, 6, .65, .4), s.noise(o, 60, 5, .7); up = s.ramp(s.n('SeparateXYZ', i_0=s.n('NewGeometry').outputs['True Normal']).outputs[2], [(.38, 0.), (.66, 1.)]); z = s.n('SeparateXYZ', i_0=o).outputs[2]
        wet = s.ramp(s.add(s.mul(z, -.32), s.mul(big, .55)), [(.42, 0.), (.78, 1.)]); hang = s.mix(s.ramp(big, [(.34, 0.), (.68, 1.)]), side, tuple(q * .42 for q in side)); hang = s.mix(s.mul(wet, .62), hang, (.018, .016, .013)); film = s.add(s.mul(up, film), s.mul(s.math('SUBTRACT', 1., up), wet, .8))
        c = s.mix(up, hang, c); r = s.add(s.mul(up, r), s.mul(s.math('SUBTRACT', 1., up), s.add(.58, s.mul(fine, .30), s.mul(wet, -.44)))); h = s.add(s.mul(up, h), s.mul(s.math('SUBTRACT', 1., up), s.add(s.mul(big, .02), s.mul(fine, .005))))
    if cav: c = s.mix(s.mul(s.cavity(reach, .25, .9), cav), c, (.010, .008, .007))
    return s.fin(c, s.sat(r), 0., s.bump(h, bump, 1.), spec=spec, coat=s.sat(film), coat_rough=.07)

def block(n, mat):
    """One step: a wedge of stone as thick as the drop to the next one, its edge rounded by feet, its face leaning out."""
    rs = np.linspace(R0, 1.10, 74); back = lambda r: edge(n, r) + (-.12 if n else broken(r)) / r; front = lambda r: edge(n + 1, r) + (.012 / r if n == N - 1 else 0.); q = np.linspace(0, 1, 24)[1:-1]
    out = [(front(r), r, 1.) for r in rs] + [(front(1.10) + (back(1.10) - front(1.10)) * t, 1.10, 1 - t) for t in q] + [(back(r), r, 0.) for r in rs[::-1]] + [(back(R0) + (front(R0) - back(R0)) * t, R0, t) for t in q]
    top = level(n); rings = [(d, SLANT * (d / RISE) ** .82 if n < N - 1 else 0.) for d in (0., .035, .09, .17, .26, RISE, RISE + .10)]; vs = [at(p + w * sl / r, r, top - d) for d, sl in rings for p, r, w in out]; m = len(out); fs = [tuple(range(m))[::-1], tuple((len(rings) - 1) * m + i for i in range(m))] + [(j * m + i, j * m + (i + 1) % m, (j + 1) * m + (i + 1) % m, (j + 1) * m + i) for j in range(len(rings) - 1) for i in range(m)]
    me = bpy.data.meshes.new('step'); me.from_pydata(vs, [], fs); bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.edges.ensure_lookup_table(); rim = [d for d in bm.edges if all(abs(v.co.z - top) < 1e-6 for v in d.verts)]; bmesh.ops.bevel(bm, geom=rim, offset=.022, segments=4, profile=.5, affect='EDGES')
    bm.to_mesh(me); bm.free(); o = bpy.data.objects.new('step', me); bpy.context.scene.collection.objects.link(o); m_ = o.modifiers.new('r', 'REMESH'); m_.mode = 'VOXEL'; m_.voxel_size = .009 if DRAFT else .0050; m_.use_smooth_shade = True; bake(o); me = o.data; me.materials.clear(); me.materials.append(mat)
    k = len(me.vertices); co, no = np.empty(k * 3, F), np.empty(k * 3, F); me.vertices.foreach_get('co', co); me.vertex_normals.foreach_get('vector', no); co, no = co.reshape(-1, 3), no.reshape(-1, 3); x, y, z = co.T; up = sm(.30, .80, no[:, 2]); near = sm(top - .11, top - .01, z)
    r = np.hypot(x, y); s = (np.arctan2(x, y) % tau) * r; nz = lambda f_, j: bil(NOI, (s * f_ + j * 77) % 1 * 1023, (z * f_ + j * 31) % 1 * 1023, True)      # rough dressing of the hanging faces
    sheet = relief(*[q_ * np.minimum(1, (RW + .02) / r) for q_ in (x, y)]); co[:, 2] += sheet * np.maximum(up, near * .85); co += no * ((1 - up) * (.0075 * nz(.8, 1) + .0045 * nz(3.1, 2)))[:, None]; chip = np.clip(nz(1.3, 5) - .9, 0, 1.4) * sm(top - .10, top - .015, z) * (1 - up * .6); co -= no * (.018 * chip)[:, None]
    me.vertices.foreach_set('co', co.ravel()); me.polygons.foreach_set('use_smooth', np.ones(len(me.polygons), bool)); me.update(); return o

def wall(mat):
    h = height_of('well_wall'); nx, nz = (1200, 560) if DRAFT else (1800, 840); u = np.linspace(0, 1, nx + 1); v = np.linspace(0, 1, nz); U, V = np.meshgrid(u, v); r = RW - bil(h, U * WX - .5, V * WZ - .5, True); a = U * tau
    return nmesh('wall', np.stack([r * np.sin(a), r * np.cos(a), WZ0 + V * (WZ1 - WZ0)], -1), quads(nz, nx + 1), mat, np.stack([U, V], -1))

def mouth():
    """What the lid rests on: an iron hoop let into the table, and under it the cut edge of the boards. And what lies at the bottom: nothing."""
    iron = m_iron('hoop', rust=.42, base=(.120, .112, .110), rough=.40, radius=.010, pit=.5, wear=.95, spot=2.); lathe('hoop', [(.996, -.050), (.996, -.010), (.999, -.003), (1.006, 0.), (1.036, .0005), (1.044, -.003), (1.050, -.012), (1.052, -.050)], iron, seg=360)
    g = random.Random(4)
    for k in range(20): a = tau * (k + .5) / 20 + g.gauss(0, .006); lathe('rivet', [(0, .0085), (.0050, .0078), (.0088, .0046), (.0105, 0)], iron, at(a, 1.022, -.001), seg=24)
    w = m_wood('boards', dark=(.022, .010, .006), mid_=(.085, .036, .016), light=(.190, .090, .040), axis='Z', scale=9., rough=.62, coat=.0, wear=.9, bump=.6, radius=.010); g = random.Random(9); a = 0.
    while a < tau - 1e-6:
        b = min(tau, a + g.uniform(.20, .34)); b = tau if tau - b < .12 else b; r1 = 1.0 + g.uniform(-.004, .005); th = np.linspace(a + .0035, b - .0035, 14); prof = [(r1 + .06, -.045), (r1 + .003, -.045), (r1, -.050), (r1 - .001, -.085), (r1 + .003, -.106 - g.uniform(0, .008)), (r1 + .012, -.114), (r1 + .06, -.114)]
        V = np.array([[at(t, r, z) for t in th] for r, z in prof]); nmesh('board', V, quads(len(prof), len(th)), w).modifiers.new('es', 'EDGE_SPLIT').split_angle = math.radians(40); a = b
    dark = m_flat('void', (.004, .0035, .003), .95, bump=0.); lathe('backing', [(1.012, -.125), (1.012, -.03)], dark, seg=180); lathe('lap', [(1.0, -.07), (1.13, -.07), (1.13, -.04)], dark, seg=90); lathe('table', [(1.05, -.03), (7., -.03)], dark, seg=90); lathe('bottom', [(0, -5.2), (2.2, -5.2)], m_flat('nothing', (.0012, .0014, .0016), .9, bump=0., spec=.02), seg=90)

# ================================================================ candles and their wax: the colour of old bone. The blue is in the flame
#        across, radius, height / width, width, seed, drips
CANDLE = [(.56, .800, 1.42, .068, 11, 9), (.58, .775, 1.16, .072, 12, 11), (.55, .815, 1.66, .064, 13, 10), (.60, .785, 1.24, .070, 14, 12), (.56, .805, 1.50, .066, 15, 9), (.58, .780, 1.06, .073, 16, 12), (.57, .800, 1.34, .068, 17, 10), (.34, .860, 1.16, .071, 18, 13)]
SPOT = [(spot(n, a, r), r) for n, (a, r, *_) in enumerate(CANDLE)]

def m_tallow(name, body=False):
    """Old tallow: cream where it is thick, a little grey where dust stuck to it. body: the candle itself, black round the wick and faintly blue where the flame has been."""
    s = PM(name); o = s.n('TexCoord').outputs['Object']; c = s.co(); big = s.noise(c, 3.4 if body else 11., 6, .6, .4); fine = s.noise(c, 34 if body else 110., 4, .66); col = s.mix(s.ramp(big, [(.36, 0.), (.68, 1.)]), (.760, .640, .440), (.640, .500, .310))
    dust = s.mul(s.cavity(.030, .30, .92), s.ramp(fine, [(.34, .3), (.60, .9)])); col = s.mix(s.mul(dust, .65), col, (.150, .110, .070)); col = s.mix(s.mul(s.ramp(s.add(s.mul(big, .5), s.mul(fine, .5)), [(.52, 0.), (.68, 1.)]), .45), col, (.780, .740, .660))
    if body: soot = s.n('Attribute', attribute_name='soot').outputs['Fac']; col = s.mix(s.mul(s.ramp(soot, [(.02, 0.), (.45, 1.)]), .35), col, (.52, .62, .78)); col = s.mix(s.mul(s.ramp(soot, [(.25, 0.), (.95, 1.)]), s.ramp(fine, [(.30, .6), (.62, 1.)])), col, (.018, .015, .014))
    return s.fin(col, s.sat(s.add(.30, s.mul(fine, .20), s.mul(dust, .25))), 0., s.bump(s.add(s.mul(big, .6), s.mul(fine, .3)), .14, .02 if body else .006), coat=.30, coat_rough=.20, sss=.90, sss_r=(1., .82, .62), sss_scale=.030, ior=1.44)

def candle(n, wax):
    """A fat stub with a melted rim. Returns the tip of its wick."""
    _, _, tall, w, seed, nd = CANDLE[n]; phi, r = SPOT[n]; x, y, _ = at(phi, r); k = w / .33; z = float(floor_at(n, x, y)) - .003; h = tall * .33 * 1.05
    with Group(loc=(x, y, z), rot=(0, 0, seed * 1.3), scale=k, name='candle%d' % n) as G:
        lean = (.016, -.010); o, pool = wax_body('wax', h, .33, .262, lean, seed, nd); o.data.materials.clear(); o.data.materials.append(wax); g = random.Random(seed); cd = g.choice((-1, 1)) * .055; L = .17
        pts = [(lean[0], lean[1], pool - .03), (lean[0] + cd * .1, lean[1], pool + .04), (lean[0] + cd * .4, lean[1] - .01, pool + L * .62), (lean[0] + cd, lean[1] - .02, pool + L)]; char = m_flat('char', (.014, .012, .011), .9, bump=.6, scale=60)
        wk = rough_up(bake(sweep('wick', pts, [.0270, .0250, .0235, .0170], char, n=24, up=(0, 1, 0))), .0070, 24, 3, 1.); em = ball('ember', .0215, m_flat('ash', (.13, .115, .105), .95, bump=.6, scale=70), pts[-1], (1, 1, .9), 16); soot = np.empty(len(o.data.vertices), F); o.data.attributes['soot'].data.foreach_get('value', soot); one = join('wax', [o, wk, em]); one.data.attributes.new('soot', 'FLOAT', 'POINT').data.foreach_set('value', np.r_[soot, np.zeros(len(one.data.vertices) - len(soot), F)])
    bpy.context.view_layer.update(); return tuple(G.obj.matrix_world @ Vector(pts[-1]))

#      for each candle its runnels: how wide, where they end (step, across, radius) and how large the bead there is. The last one's finds the hats
FLOW = [[(.026, (1, .270, .735), .034), (.018, (0, .80, .650), .022)], [(.030, (2, .235, .725), .030)], [(.022, (3, .300, .790), .032), (.017, (2, .74, .620), .020)], [(.028, (4, .245, .735), .036)],
        [(.023, (5, .285, .755), .030), (.018, (4, .72, .640), .022)], [(.030, (6, .230, .745), .034)], [(.025, (7, .290, .745), .030)], [(.028, (7, .52, .720), .032), (.022, (7, .44, .600), .028)]]
def spilt(n, wax):
    """Wax that ran down and set, night after night: a thick bun round the foot, and runnels that find the edge, go over it and end in a bead on the next step."""
    phi, r = SPOT[n]; cx, cy, _ = at(phi, r); w = CANDLE[n][3]; g = np.random.default_rng(90 + n); P = 300 if DRAFT else 520; ways = []
    for wide, (m, a, r1), bead in FLOW[n]:
        p1 = spot(m, a, r1); q = np.linspace(0, 1, 150); wob = np.sin(q * g.uniform(8, 12) + g.uniform(0, tau)) * .010 * np.sin(q * math.pi) + .012 * np.sin(q * 4.2 + g.uniform(0, tau)) * np.sin(q * math.pi); rr = r + (r1 - r) * q ** 1.3 + wob; ph = phi + (p1 - phi) * q; ways.append((rr * np.sin(ph), rr * np.cos(ph), wide * (1 - .30 * q + .13 * np.sin(q * 21 + g.uniform(0, tau))), bead))
    xs, ys = np.concatenate([[cx - w * 2.6, cx + w * 2.6]] + [e[0] for e in ways]), np.concatenate([[cy - w * 2.6, cy + w * 2.6]] + [e[1] for e in ways]); x0, x1, y0, y1 = xs.min() - .05, xs.max() + .05, ys.min() - .05, ys.max() + .05; nx, ny = int((x1 - x0) * P), int((y1 - y0) * P); X, Y = np.meshgrid(x0 + np.arange(nx) / P, y0 + np.arange(ny) / P)
    wx, wy = .0045 * gnoise(ny, nx, P, .10, 700 + n, 2.2), .0045 * gnoise(ny, nx, P, .10, 720 + n, 2.2); Xw, Yw = X + wx, Y + wy; ang, rad = np.arctan2(Yw - cy, Xw - cx), np.hypot(Xw - cx, Yw - cy); t = np.zeros_like(X)
    dome = lambda d, thick, e: thick * np.sqrt(np.clip(1 - (1 - np.clip(-d / e, 0, 1)) ** 2, 0, 1))
    for R, thick in ((2.05, .0080), (1.66, .0100), (1.34, .0120)):       # the oldest is the widest; each night sets on the one before
        lob = sum(g.uniform(.02, .085) / q ** .4 * np.cos(q * (ang - g.uniform(0, tau))) for q in (1, 2, 3, 5)); t = np.maximum(t, t * .62 + dome(rad - w * R * (1 + lob), thick, .020))
    for px, py, wide, bead in ways:
        d = np.full(X.shape, 9., F)
        for x_, y_, w_ in zip(px, py, wide): d = np.minimum(d, np.hypot(Xw - x_, Yw - y_) - w_)
        t = np.maximum(t, dome(d, float(wide.mean()) * .50, float(wide.mean()) * .95)); e = np.hypot((Xw - px[-1]), (Yw - py[-1])) - bead * (1 + .10 * np.cos(3 * np.arctan2(Yw - py[-1], Xw - px[-1]) + n)); t = np.maximum(t, dome(e, bead * .40, bead * .8))
    for j in range(7): q, s_, z_ = g.integers(0, len(ways)), g.uniform(.05, .13), g.uniform(.0055, .012); i = int(g.uniform(20, 149)); a = g.uniform(0, tau); t = np.maximum(t, dome(np.hypot(X - ways[q][0][i] - s_ * math.cos(a), Y - ways[q][1][i] - s_ * math.sin(a)) - z_, z_ * .5, z_))
    ok = t > .0004; Z, S = fall(X, Y); keep = (Z > level(min(n + 1, N - 1)) - .05) & (np.hypot(X, Y) < RW - .012); ok &= keep; m_ = gblur(ok.astype(F), .010 * P); soft = np.where(ok, gblur(np.where(ok, Z, 0).astype(F), .010 * P) / np.maximum(m_, .05), Z); f = np.clip(t / .012, 0, 1); f = f * f * (3 - 2 * f)
    z = np.where(ok, np.maximum(Z + .0004, Z * (1 - f) + np.maximum(soft, Z - .012) * f) + t / np.maximum(S, .36), Z - .005); z = np.where(ok, z, np.where(keep, z, level(n) - .4)); q = ok[:-1, :-1] | ok[1:, :-1] | ok[:-1, 1:] | ok[1:, 1:]; q &= keep[:-1, :-1] & keep[1:, :-1] & keep[:-1, 1:] & keep[1:, 1:]
    j, i = np.nonzero(q); f = np.stack([j * nx + i, j * nx + i + 1, (j + 1) * nx + i + 1, (j + 1) * nx + i], 1); u, inv = np.unique(f, return_inverse=True); return nmesh('spilt', np.stack([X, Y, z], -1).reshape(-1, 3)[u], inv.reshape(-1, 4), wax)

# ================================================================ rope and water
ROPE = .0215
def m_oldrope():
    s = PM('oldrope'); uv = s.n('UVMap').outputs[0]; c = image(s, os.path.join(rope.TEX, 'rope_c.png'), uv, ext='REPEAT').outputs[0]; h = image(s, os.path.join(rope.TEX, 'rope_f.png'), uv, True, 'REPEAT').outputs[0]; big = s.noise(s.n('TexCoord').outputs['Object'], .22, 5, .6)
    col = s.mix(1., c, s.mix(s.ramp(big, [(.36, 0.), (.64, 1.)]), (.42, .43, .44), (.24, .22, .20)), 'MULTIPLY'); return s.fin(s.mix(s.mul(s.cavity(.070, .26, .86), .8), col, (.012, .009, .007)), s.sat(s.add(.62, s.mul(h, .2))), 0., s.bump(h, .42, .010), sheen=.06)
def handline():
    """The rope one holds on to: from ring to ring along the wall, slack in between."""
    iron = m_iron('ring', rust=.65, rough=.46, radius=.006, pit=.6, spot=4.); hang = []
    for k in range(N + 1):
        a = k * tau / N + (.05 if k == 0 else -.02); z = -.150 if k == 0 else level(k - 1) + .285 - .5 * RISE + (.03 if k == 1 else .0); hang.append((a, z))
    for a, z in hang[:-1] + [(hang[-1][0] - .03, hang[-1][1])]:
        r = RW - .052; t = np.array(at(a + math.pi / 2, 1.)); tn = np.array((t[0], t[1], -.36)); tn /= np.linalg.norm(tn); o = ring('eye', .0335, .0085, iron, at(a, r, z + .012), seg=48, sec=14); o.rotation_mode = 'QUATERNION'; o.rotation_quaternion = Vector(tn).to_track_quat('Z', 'Y')
        sweep('spike', [at(a, RW + .02, z + .012), at(a, RW - .012, z + .012), at(a, RW - .026, z + .012)], [.0130, .0110, .0095], iron, seg=16, power=3.); lathe('plate', [(0, .010), (.020, .009), (.026, .004), (.028, -.006)], iron, at(a, RW - .004, z + .012), (math.pi / 2, 0, -a), seg=28)
    C = []
    for (a0, z0), (a1, z1) in zip(hang[:-1], hang[1:]):
        for t in np.linspace(0, 1, 60, endpoint=False): sag = 4 * t * (1 - t); C.append(at(a0 + (a1 - a0) * t, RW - .052 + .006 * sag, z0 + (z1 - z0) * t - .060 * sag))
    C.append(at(hang[-1][0], RW - .052, hang[-1][1])); k = ROPE / rope.RR; H = rope.paint_rope(); mats = (m_oldrope(), rope.m_fibre('fibre', (.300, .250, .180), (.150, .115, .070)))
    with Group(scale=k, name='rope'): L = rope.Lay(rope.even(np.array(C) / k, .035), H, mats, seed=3, m=26); L.fuzz(26, 1.1, .0030)

def water():
    """It stands in the hollows of the last steps. Clear, with the rings of a drop that has just fallen from the wall."""
    for j, (n, a, r, size) in enumerate(POOL):
        s = PM('water%d' % j); o = s.n('TexCoord').outputs['Object']; g = random.Random(j); c = s.n('VectorMath', operation='SUBTRACT', i_0=o, i_1=(size * g.uniform(-.4, .4), size * g.uniform(-.4, .4), 0)).outputs[0]; q = s.n('VectorMath', operation='LENGTH', i_0=c).outputs['Value']
        wave = s.mul(s.math('SINE', s.mul(q, tau / .0165)), s.ramp(q, [(.004, 1.), (.052, 0.)])); h = s.add(s.mul(wave, .0011), s.mul(s.noise(o, 34, 3, .5), .0010)); no = s.bump(h, 1., 1.); fac = s.sat(s.add(s.mul(s.n('Fresnel', i_IOR=1.33, i_Normal=no).outputs[0], 2.6), .015))
        gl = s.n('BsdfGlossy', i_Color=(1, 1, 1), i_Roughness=.03, i_Normal=no); s.t.links.new(s.n('MixShader', i_0=fac, i_1=s.n('BsdfTransparent', i_0=(.42, .47, .47)), i_2=gl).outputs[0], s.n('OutputMaterial').inputs[0])
        phi = spot(n, a, r); x, y, _ = at(phi, r); th = np.linspace(0, tau, 60); edge_ = floor_at(n, x + size * .95 * np.cos(th), y + size * .95 * np.sin(th)); lathe('water', [(0, 0), (size * 1.45, 0)], s.m, (x, y, float(np.percentile(edge_, 30)) - .0015), seg=64)

# ================================================================ what was left there
def put(n, a, r, turn, build, size, k=.1, tip=(0., 0.), lift=0.):
    """Lays a thing on step n: on the plane that the stone under it has, at the height of its highest points. turn: counter-clockwise, from facing the wall."""
    phi = spot(n, a, r); x, y, _ = at(phi, r); q = np.stack(np.meshgrid(np.linspace(-1, 1, 11), np.linspace(-1, 1, 11)), -1).reshape(-1, 2); q = q[np.hypot(*q.T) <= 1] * size; q = q[np.hypot(x + q[:, 0], y + q[:, 1]) > R0 + .01]; z = floor_at(n, x + q[:, 0], y + q[:, 1]); A = np.c_[q, np.ones(len(q))]; c = np.linalg.lstsq(A, z, rcond=None)[0]; up = Vector((-c[0], -c[1], 1)).normalized()
    R = Vector((0, 0, 1)).rotation_difference(up).to_matrix() @ Matrix.Rotation(-phi + turn, 3, 'Z') @ Matrix.Rotation(tip[0], 3, 'X') @ Matrix.Rotation(tip[1], 3, 'Y'); before = {m.name for m in bpy.data.materials}
    with Group(loc=(x, y, float(c[2] + .55 * np.percentile(z - A @ c, 96)) + lift - .001), rot=tuple(R.to_euler()), scale=k, name='left%d' % n) as G: build()
    left.shrink(k, before); return G
def things():
    put(0, .30, .505, -.35, left.padlock, .06, .112); put(0, .72, .580, .62, left.key, .11)
    def meal():
        left.plate()
        with Group(loc=(.35, -.12, .060), rot=(0, .095, -.62)): left.spoon()
    put(2, .58, .520, .2, meal, .09, .105); put(3, .60, .545, .62, left.mirror, .11, tip=(-.235, 0.), lift=.030); put(4, .86, .455, .5, left.chalk, .04, .115); put(5, .53, .530, .24, left.shoe, .12, .122)
    before = {m.name for m in bpy.data.materials}; kinds = left.shells(); left.shrink(.118, before); g = np.random.default_rng(12)
    for kd, a, r, turn, roll, up in ((0, .90, .490, .30, .4, 0.), (1, .77, .430, 1.45, 2., 0.), (2, .75, .515, -.70, .9, 0.), (0, .97, .600, 2.2, 3., 0.), (1, .33, .425, .15, 1.2, 0.), (0, .86, .452, -.25, 2.2, .044)):
        phi = spot(6, a, r); x, y, _ = at(phi, r); e = bpy.data.objects.new('shell', None); bpy.context.scene.collection.objects.link(e); e.scale = (.118,) * 3; e.rotation_euler = (roll, g.normal(0, .05) + (.10 if up else 0), -phi + turn); e.location = (x, y, float(floor_at(6, x, y)) + .0335 + up)
        for o in kinds[kd].items: q = o.copy(); bpy.context.scene.collection.objects.link(q); q.parent = e
    for kd in kinds: [bpy.data.objects.remove(o) for o in kd.items]
    put(7, .60, .500, .25, left.hat, .10, .088); put(7, .74, .765, -.5, left.boater, .10, .112, tip=(-.11, .07), lift=.014)
def litter():
    """What falls off the walls, and the webs nobody sweeps."""
    lime, crumb = m_flat('limeflake', (.52, .49, .41), .9, bump=.4, scale=40), m_flat('crumb', (.20, .085, .045), .9, bump=.5, scale=40); g = np.random.default_rng(12)
    for n in range(N):
        for mat, many, big, s in ((lime, 26, .026, 0), (crumb, 12, .016, 1)):
            a, r = g.uniform(.20, .97, many), 1.012 - np.abs(g.normal(0, .045, many)); r = np.where(g.random(many) < .25, g.uniform(.45, .95, many), r); ph = np.array([spot(n, *q) for q in zip(a, r)]); x, y = r * np.sin(ph), r * np.cos(ph); left.flakes(np.stack([x, y, floor_at(n, x, y) - .002], 1), big * g.uniform(.18, 1, many) ** 1.6 + .003, 40 + n * 2 + s, mat)
    web = m_flat('web', (.42, .41, .39), .6, bump=0.); left.cobweb(at(-.012, RW - .012, -.13), at(-.42, RW - .022, -.16), at(-.012, .70, -.28), 5, web)

# ================================================================ light, lens and passes
def lens():
    sc = bpy.context.scene; cam = bpy.data.cameras.new('c'); cam.type = 'PERSP'; cam.sensor_fit = 'HORIZONTAL'; half = RIM / .96; cam.angle = 2 * math.atan(half / EYE); cam.clip_start, cam.clip_end = .05, 60; o = bpy.data.objects.new('c', cam); o.location = (0, 0, EYE); sc.collection.objects.link(o); sc.camera = o
def frame():
    sc = bpy.context.scene; sc.render.resolution_percentage = 100; sc.render.resolution_x = sc.render.resolution_y = PX; sc.render.use_border = False
    if WIN: x0, y0, x1, y1 = (float(q) for q in WIN.split(',')); lib.crop(x0, 1 - y1, x1, 1 - y0); sc.render.resolution_x = sc.render.resolution_y = int(PX / (x1 - x0))
def seen(p):
    """World point -> the picture, 0 to 1 from its top left corner."""
    k = EYE / (EYE - p[2]) * .96 / RIM / 2; return [round(.5 + p[0] * k, 4), round(.5 - p[1] * k, 4)]

def listed(o, side, names, state):
    """Who a light reaches (receiver) or who stops it (blocker): only these, or all but these."""
    c = bpy.data.collections.new('listed'); [c.objects.link(b) for b in bpy.data.objects if b.name.startswith(names)]; setattr(o.light_linking, side + '_collection', c)
    for q in c.collection_objects: q.light_linking.link_state = state
def room():
    """The lamp over the table: low and to one side, so that each step throws its shadow on the next and the light dies on the way down. And what little the bar gives back: the last two steps get theirs alone, or there would be no bottom to see."""
    world((1, 1, 1), .16); point((-.85, 1.05, 1.75), 95, .13); listed(point((-.05, .05, -1.90), 6, .30), 'receiver', ('step.006', 'step.007', 'bits', 'spilt', 'wax', 'water'), 'INCLUDE')
def flame(tip):
    """One flame, tall enough to look over the rim of its candle, and a third of it through the wax, or the pool round the foot would be the only dark place near the light. The candles get a sixteenth of what the stone gets: so close to a real flame they would be plain white."""
    for up, k, own, through in ((.036, .40, 0, 0), (.095, .28, 0, 0), (.070, .32, 0, 1), (.040, .062, 1, 0)):
        o = point((tip[0], tip[1], tip[2] + up), 5.5 * k, .018); listed(o, 'receiver', 'wax', 'INCLUDE' if own else 'EXCLUDE')
        if through: listed(o, 'blocker', 'wax', 'EXCLUDE')

def gather(apart=('step', 'wall', 'spilt', 'strand', 'fuzz', 'wax', 'water')):
    """The card builds a search tree for every object, one at a time: hundreds of beads, rivets and flakes cost minutes. They become one mesh, in which every point remembers where it was in its own object, because that is what the materials ask for."""
    bpy.context.view_layer.update(); dg = bpy.context.evaluated_depsgraph_get(); g = np.random.default_rng(1); sc = bpy.context.scene; out = dict(co=[], own=[], lot=[], start=[], loop=[], mat=[], soft=[]); mats = []; gone = []; nv = nl = 0
    def tell(me, co, lot):
        for name, kind, key, v in (('own', 'FLOAT_VECTOR', 'vector', co), ('lot', 'FLOAT', 'value', lot)): me.attributes.new(name, kind, 'POINT').data.foreach_set(key, np.asarray(v, F).ravel())
    for o in [o for o in sc.objects if o.type == 'MESH']:
        if o.name.startswith(apart): n = len(o.data.vertices); q = np.empty(n * 3, F); o.data.vertices.foreach_get('co', q); tell(o.data, q, np.full(n, g.random())); continue
        e = o.evaluated_get(dg); me = e.to_mesh(); n, l, f = len(me.vertices), len(me.loops), len(me.polygons); q = np.empty(n * 3, F); me.vertices.foreach_get('co', q); q = q.reshape(-1, 3); M = np.array(o.matrix_world, float); li, st, mi, so = np.empty(l, np.int32), np.empty(f, np.int32), np.empty(f, np.int32), np.empty(f, bool)
        me.loops.foreach_get('vertex_index', li); me.polygons.foreach_get('loop_start', st); me.polygons.foreach_get('material_index', mi); me.polygons.foreach_get('use_smooth', so); ids = []
        for m in o.data.materials: ids.append(mats.index(m) if m in mats else (mats.append(m) or len(mats) - 1))
        for key, v in dict(co=q @ M[:3, :3].T + M[:3, 3], own=q, lot=np.full(n, g.random()), start=st + nl, loop=li + nv, mat=np.array(ids or [0])[np.clip(mi, 0, max(len(ids) - 1, 0))], soft=so).items(): out[key].append(v)
        nv += n; nl += l; e.to_mesh_clear(); gone.append(o)
    out = {k: np.concatenate(v) for k, v in out.items()}; me = bpy.data.meshes.new('bits'); me.vertices.add(nv); me.vertices.foreach_set('co', out['co'].astype(F).ravel()); me.loops.add(nl); me.loops.foreach_set('vertex_index', out['loop'].astype(np.int32)); me.polygons.add(len(out['start'])); me.polygons.foreach_set('loop_start', out['start'].astype(np.int32))
    for m in mats: me.materials.append(m)
    me.polygons.foreach_set('material_index', out['mat'].astype(np.int32)); me.polygons.foreach_set('use_smooth', out['soft']); me.update(calc_edges=True); tell(me, out['own'], out['lot']); sc.collection.objects.link(bpy.data.objects.new('bits', me)); [bpy.data.objects.remove(o) for o in gone]
    for m in bpy.data.materials:
        if not m.node_tree: continue
        T = m.node_tree
        for kind, sock, name, res in (('TEX_COORD', 'Object', 'own', 'Vector'), ('OBJECT_INFO', 'Random', 'lot', 'Fac')):
            to = [l.to_socket for n in T.nodes if n.type == kind for l in n.outputs[sock].links]
            if to: a = T.nodes.new('ShaderNodeAttribute'); a.attribute_name = name; [T.links.new(a.outputs[res], s) for s in to]
    print('gathered', len(gone), 'objects,', nv, 'points;', len([o for o in sc.objects if o.type == 'MESH']), 'left', flush=True)

if __name__ == '__main__':
    t0 = time.time(); reset(); lib_draft(); path = os.path.join(lib.OUT, 'well%s' % TAG); clock = lambda s: print('TIME %-8s %4.0f s' % (s, time.time() - t0), flush=True)
    if 'build' in ARGS:
        maps('well_stone', 's8', stone_maps); maps('well_wall', 'w6', wall_maps); HS = height_of('well_stone'); NOI = gnoise(1024, 1024, 1024, .5, 77, 1.7); clock('maps')
        stone = m_sheet('stone', 'well_stone', lambda s: s.n('Mapping', i_Vector=s.n('TexCoord').outputs['Object'], i_Location=(.5, .5, 0), i_Scale=(.5 / SB, .5 / SB, 0)).outputs[0], bump=.35, side=(.150, .136, .114), cav=.55); brick = m_sheet('brick', 'well_wall', lambda s: s.n('UVMap', uv_map='uv').outputs[0], bump=.35, cav=.45, reach=.03)
        [block(n, stone) for n in range(N)]; clock('steps'); things(); clock('things'); tallow = m_tallow('runwax'); [spilt(n, tallow) for n in range(N)]; clock('wax'); body = m_tallow('candlewax', True); tips = [candle(n, body) for n in range(N)]; wall(brick); mouth(); handline(); water(); litter(); lens(); clock('rest'); gather(); clock('gather')
        json.dump(dict(wicks=[seen(t) for t in tips], scale=[round(EYE / (EYE - t[2]), 4) for t in tips], tips=tips), open(path + '.json', 'w')); bpy.ops.wm.save_as_mainfile(filepath=path + '.blend', compress=False); clock('saved')
    if 'light' in ARGS:
        if 'build' not in ARGS: bpy.ops.wm.open_mainfile(filepath=path + '.blend', load_ui=False)
        sc = bpy.context.scene; sc.cycles.device = 'CPU' if 'cpu' in ARGS else 'GPU'; sc.cycles.max_bounces = 10; sc.cycles.diffuse_bounces = 6; sc.cycles.glossy_bounces = 4; sc.cycles.transmission_bounces = 4; sc.cycles.transparent_max_bounces = 8; sc.cycles.caustics_reflective = sc.cycles.caustics_refractive = False; sc.cycles.sample_clamp_indirect = 8; sc.cycles.blur_glossy = .5
        sc.cycles.use_adaptive_sampling = True; sc.cycles.adaptive_threshold = .008; sc.render.use_persistent_data = True; frame()
        for m in bpy.data.materials:        # the masks of the materials shoot rays of their own at every bounce: two are enough, the samples of the picture average them
            for q in (m.node_tree.nodes if m.node_tree else ()):
                if q.type in ('AMBIENT_OCCLUSION', 'BEVEL'): q.samples = 2
        tips = json.load(open(path + '.json'))['tips']; clock('open')
        for i in ['room'] + list(range(1, N + 1)):
            if ONLY and str(i) not in ONLY: continue
            no_lights(); world((0, 0, 0), 0.); room() if i == 'room' else flame(tips[i - 1]); render('well_%s%s%s' % (i, TAG, 'w' if WIN else ''), spp=spp(48), alpha=True); clock(i)

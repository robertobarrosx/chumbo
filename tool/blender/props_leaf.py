"""The tear-off calendar of the bar: the block as it hangs on the wall (leaf_pad), and a leaf that has come off it (leaf_page).

    blender -b --factory-startup -t 8 -P tool/blender/props_leaf.py -- only=leaf_pad,leaf_page [draft|fast|spp=N]

Cardboard behind, what is left of the year, and over it a strip of tin with the sun of the house pressed into it: the brass rivet in the middle is the
sun, and it is what everything hangs from. No leaf has a day on it, the game prints that, and it folds and tears the top one by cutting it out of the
picture: so that one lies flat and fills its place to the edge. The places are those of lib/ui/leaf.dart, in widths of the block from its top."""
import sys, os, time; sys.path.insert(0, os.path.dirname(__file__))
from props_letters import *

TILT, PPU = 14., 200; COS, SIN = math.cos(rad(TILT)), math.sin(rad(TILT))
BW, TALL = 3., 1.32                                          # the block, and how many times its width it is high
LEAF, TOP, END = .93, .1597, 1.2764                          # width of a leaf, its upper edge, that goes in under the tin, and its lower one
HEAD, HOLES = .1703, TOP + .300 * LEAF                       # lower edge of the tin, and the line a leaf tears along: between the red bar and the day
CARD, BLOCK = .085, .200; FACE = CARD + BLOCK                # cardboard, leaves, and the height at which the top one lies
def down(q, z=FACE): return (BW * (TALL / 2 - q) - (z - FACE) * SIN) / COS
LW, Y0, Y1, YH = LEAF * BW, down(END), down(TOP) + .12, down(HOLES); PITCH, HOLE = LW / 43, .0128

# ---------------------------------------------------------------- paper
def line(x, seed, amp):
    """Something that wanders along x, for paper that no two people tear alike."""
    g = np.random.default_rng(seed); o = 0
    for step, a in amp: k = np.arange(-LW, LW, step); o = o + a * np.interp(x, k, g.normal(0, 1, len(k)))
    return o
def tear(x, seed, way=1):
    """The edge a leaf leaves behind it (way 1) or takes along (-1), over the line of holes: half of every hole is gone, and the paper between two of them gave way where it pleased."""
    q = np.abs((x / PITCH + .5) % 1 - .5) * PITCH; return line(x, seed, ((.36, .0085), (.055, .0052), (.0085, .0030))) + way * np.sqrt(np.maximum(HOLE ** 2 - q ** 2, 0)) * .9

def paper(torn=False, PX=300):
    """Thick cheap paper, browned from the edges in by a year of smoke. In the middle nothing darker than a hair: that is where the day goes."""
    X, Y = field(-LW / 2, Y0, LW / 2, Y1, PX); sh = X.shape; n = lambda feat, seed, beta=1.8, cut=0.: gnoise(*sh, PX, feat, seed, beta, 1., 1., cut)
    big, mid, fine, tooth = n(2.4, 501), n(.5, 502), n(.05, 503, 1.2), n(.016, 504, .8); e = np.minimum(LW / 2 - np.abs(X), Y - Y0); col = np.zeros((*sh, 3), np.float32) + np.array((.830, .725, .520), np.float32)
    mixc(col, (.900, .820, .650), sstep(-.4, 1.8, big + .3 * mid) * .55); mixc(col, (.760, .625, .395), sstep(0., 2., .4 * mid - big) * .35)
    mixc(col, (.640, .455, .230), sstep(.30, .0, e + .06 * mid + .05 * big) * .50); mixc(col, (.430, .270, .120), sstep(.045, .0, e + .012 * mid) * .42)
    lf, df = fibres(sh, PX, 9000, .06, 505), fibres(sh, PX, 4200, .05, 506); mixc(col, (.930, .865, .720), lf * .30); mixc(col, (.520, .375, .205), df * .22); mixc(col, (.330, .200, .090), fibres(sh, PX, 110, .045, 507, .3) * .42)
    col *= (1 + .030 * tooth + .016 * fine).clip(.8, 1.2)[..., None]
    H, up, dn = creases(X, Y, 9, 508, (.5, 1.6), .0030); H += .0026 * n(1.1, 509, 2.8, .06) + .00035 * tooth + .0005 * fine + .0005 * lf; mixc(col, (.920, .850, .700), up * .30); mixc(col, (.560, .405, .225), dn * .20)
    if torn: d = YH + tear(X, 61, -1) - Y; f = sstep(.052, .006, d + .009 * fine + .008 * mid); mixc(col, (.940, .895, .790), f * .85); H += -.0040 * f + .0016 * f * fine            # where it gave way the heart of the paper shows, whiter than its skin
    else:
        hx, hy = ((X / PITCH + .5) % 1 - .5) * PITCH, Y - YH; r = np.hypot(hx, hy); lip = np.exp(-((r - HOLE - .0045) / .0035) ** 2)
        mixc(col, (.930, .870, .740), lip * (hy < 0) * .55); mixc(col, (.045, .024, .011), sstep(HOLE + .003, HOLE - .003, r) * .92); H += .0025 * lip - .0018 * np.exp(-(hy / .022) ** 2)
    return col, H, np.clip(.80 + .03 * fine, .6, .92)

def m_leaf(tag): return m_paint2('m_' + tag, tag, cav=.30, dark=(.260, .155, .070), sheen=.04, spec=.2, reach=.05)
def m_edges():
    """The cut edges of many leaves: each its own shade."""
    s = PM('edges'); v = s.n('TexCoord').outputs['Object']; a = s.noise(s.n('Mapping', i_Vector=v, i_Scale=(.7, .7, 70)).outputs[0], 1., 3, .6); b = s.noise(v, 9., 5, .6)
    return s.fin(s.mix(s.mul(s.cavity(.03, .2, .9), .6), s.mix(s.ramp(s.add(s.mul(a, .8), s.mul(b, .2)), [(.40, 0.), (.60, 1.)]), (.400, .265, .125), (.950, .830, .600)), (.150, .085, .036)), .85, 0., s.bump(b, .15, .01), spec=.2)

def sheet(name, X, Y, Z, mat, rim, t=.0050):
    """A leaf: both its faces, and the edge where it was cut."""
    P = np.stack([X, Y, Z], -1); Q = P - unit(np.cross(np.gradient(P, axis=1), np.gradient(P, axis=0))) * t; r, c = X.shape; uv = np.stack([X / LW + .5, (Y - Y0) / (Y1 - Y0)], -1)
    nmesh(name, P, quads(r, c), mat, uv); nmesh(name, Q[:, ::-1], quads(r, c), mat, uv[:, ::-1]); a, b = (np.concatenate([k[0], k[1:, -1], k[-1, -2::-1], k[-2::-1, 0]]) for k in (P, Q)); nmesh(name, np.stack([a, b], 1), quads(len(a), 2), rim)

def leaves(rim, N=16):
    """What is under the top one. They were cut in one go and have slipped a little since, more so further down."""
    g = np.random.default_rng(520); t = BLOCK / N
    for i in range(N):
        k = 1 - i / N; dx, dy, out = g.normal(0, .0055), .036 * k ** 1.2 + g.normal(0, .0040), .0040 * k; box('leaf', (LW + 2 * out, Y1 - Y0 + dy, t * .86), (dx, (Y0 + Y1 - dy) / 2, CARD + (i + .5) * t - .009), rim, 0, (0, 0, g.normal(0, .0010)), smooth=False)

def shreds(rim):
    """What the tin still holds of the days before: they came out in one pull, almost."""
    s = PM('shred'); v = s.n('UVMap', uv_map='uv').outputs[0]; y = s.n('SeparateXYZ', i_0=v).outputs[1]; f = s.noise(s.n('TexCoord').outputs['Object'], 70, 4, .6); mat = s.fin(s.mix(s.ramp(s.add(y, s.mul(f, .4)), [(.22, 0.), (.55, 1.)]), (.930, .880, .770), (.780, .640, .410)), .85, 0., s.bump(f, .25, .01), spec=.2)
    x = np.linspace(-LW / 2 + .004, LW / 2 - .004, 1500); r = np.linspace(0, 1, 16)[:, None]
    for i, (q, amp) in enumerate(((.0310, 1.), (.0235, 1.3), (.0130, .9))):
        gone = sstep(.35, .75, line(x, 540 + i, ((.52, .7), (.11, .25)))); e = down(HEAD + q * (1 - .8 * gone)) + line(x, 530 + i, ((.20, .0050 * amp), (.028, .0040), (.0070, .0028))); Y = e + (down(.13) - e) * r; Z = FACE + .004 + .0050 * i + (.012 + .010 * i) * np.exp(-r / .22) * (1 + .5 * line(x, 550 + i, ((.3, 1.),)))
        nmesh('shred', np.stack([np.broadcast_to(x, Y.shape), Y, Z], -1), quads(*Y.shape), mat, np.stack([np.broadcast_to(x, Y.shape), np.broadcast_to(r, Y.shape)], -1))

# ---------------------------------------------------------------- tin
XT, BEAD, RIM = BW / 2, .030, .030; ZT = FACE + .060
YB, YC = down(HEAD - BEAD / BW, ZT - .010), down(.084, ZT); ARCH, SHOULDER = down(.001, ZT - RIM * .5), down(.027, ZT - RIM * .5); PANEL, RAYS = 1.165, 36; R0 = .172
def crown(x):
    """The upper edge: a low pediment over the sun, round shoulders."""
    a = np.abs(x); c = np.maximum(a - (XT - .075), 0); return SHOULDER + (ARCH - SHOULDER) * sstep(.72, .16, a) - .075 + np.sqrt(np.maximum(.075 ** 2 - c * c, 0))
def press(X, Y):
    """What the die did to the tin: how high it stands, and where the rays, the threads and the open edges are."""
    k = np.linspace(-XT, XT, 4001); slope = np.interp(X, k, np.clip(np.gradient(crown(k), k), -4, 4)); up = (crown(X) - Y) / np.sqrt(1 + slope ** 2); e = np.minimum(up, XT - np.abs(X)); p = np.minimum(np.minimum(up - .050, Y - YB - .052), PANEL - np.abs(X))
    r = np.hypot(X, Y - YC); q = np.abs((np.arctan2(Y - YC, X) / (tau / RAYS) + .5) % 1 - .5) * 2; half_ = .60 * math.pi / RAYS; inside = sstep(.016, .030, p) * sstep(R0, R0 + .020, r); ray = np.clip(1 - q / .60, 0, 1); thread = np.exp(-(p / .0080) ** 2); ring_ = np.exp(-((r - R0 + .012) / .0070) ** 2) * (p > .02)
    Z = np.minimum(ray * .42 * r * half_, .020) * inside + .0105 * np.maximum(thread, ring_) - (RIM - np.sqrt(np.maximum(RIM ** 2 - np.clip(RIM - e, 0, RIM) ** 2, 0))) - .004 * sstep(.03, 0, p) * (p > 0)
    return Z, dict(e=e, p=p, r=r, ray=sstep(0, .16, ray) * inside, crest=sstep(.55, .95, ray) * inside, gold=np.maximum(thread, ring_) ** .6)

TV0, TV1 = YB - .02, ARCH + .01
def tin(PX=420):
    """Petrol enamel, gold lacquer on whatever stands up, and bare tin where hands and years have been. The last map is where it is metal."""
    X, Y = field(-XT, TV0, XT, TV1, PX); sh = X.shape; n = lambda feat, seed, beta=1.8, cut=0., ax=1., ay=1.: gnoise(*sh, PX, feat, seed, beta, ay, ax, cut); big, mid, fine = n(1.1, 601), n(.16, 602), n(.020, 603, 1.2); _, k = press(X, Y)
    col = np.zeros((*sh, 3), np.float32) + np.array((.0090, .0720, .0880), np.float32); mixc(col, (.020, .125, .142), sstep(-.6, 1.7, big + .4 * mid) * .7); mixc(col, (.005, .032, .040), sstep(.3, 1.9, .6 * mid - big) * .6); M = np.zeros(sh, np.float32); R = .33 + .05 * mid + .03 * fine
    au = np.clip(np.maximum(k['ray'], sstep(.35, .6, k['gold'])), 0, 1); g = np.zeros_like(col) + np.array((.700, .440, .140), np.float32); mixc(g, (.360, .195, .055), sstep(-.3, 1.6, mid + .5 * big) * .7); mixc(g, (.930, .720, .370), k['crest'] * sstep(-1.2, .8, fine + mid) * .75); mixc(col, g, au); M = np.maximum(M, au * .92); R = R + au * (.02 - .06 * k['crest'])
    chip = sstep(1.55, 1.75, .8 * n(.10, 604, 1.6) + .45 * mid + .30 * fine + 1.5 * np.exp(-(k['e'] / .020) ** 2) + .55 * k['crest'] - .30 * au); scr = np.maximum(fibres(sh, PX, 90, .30, 605, .12) * sstep(-.2, .6, n(.3, 606)), .7 * fibres(sh, PX, 50, .16, 607, .3)) * .8; bare = np.maximum(chip, scr)
    t = np.zeros_like(col) + np.array((.560, .550, .530), np.float32); mixc(t, (.200, .190, .180), sstep(-.2, 1.5, mid + .4 * fine) * .75); mixc(col, (.018, .012, .008), sstep(1.25, 1.55, .8 * n(.10, 604, 1.6) + .45 * mid + .30 * fine + 1.4 * np.exp(-(k['e'] / .024) ** 2) + .5 * k['crest'] - .30 * au) * .55); mixc(col, t, bare); M = np.clip(np.maximum(M * (1 - bare), bare), 0, 1); R += bare * .04
    rust = sstep(1.75, 2.3, n(.09, 608, 1.5) + .7 * mid + .9 * np.exp(-(k['e'] / .030) ** 2) - .2 * au) * .8; mixc(col, (.180, .062, .020), rust); M *= 1 - rust; R += rust * .40
    H = -.0014 * bare + .0002 * mid + .00022 * fine - .0007 * scr + .0010 * rust * fine; tin.metal = M; return col, H, np.clip(R, .16, .95)
def m_tin():
    v = '5'; maps('leaf_tin', v, tin); p = os.path.join(lib.CACHE, 'leaf_tin_m.png')
    if hasattr(tin, 'metal') or not os.path.exists(p):
        if not hasattr(tin, 'metal'): tin()
        write_png(p, (tin.metal * 255 + .5).astype(np.uint8))
    s = PM('leaf_tin'); uv = s.n('UVMap', uv_map='uv').outputs[0]; im = lambda suf, raw: image(s, os.path.join(lib.CACHE, 'leaf_tin' + suf), uv, raw, 'EXTEND').outputs[0]; H = s.add(s.mul(im('_h.png', True), lib.HHI - lib.HLO), lib.HLO); m = im('_m.png', True); k = s.mul(s.cavity(.045, .30, .92), .80)
    return s.fin(s.mix(k, im('_c.png', False), (.010, .009, .007)), im('_r.png', True), m, s.bump(H, 1., 1.), coat=s.mul(s.math('SUBTRACT', 1., m), .10), coat_rough=.13, spec=.22)

def head(mat, brass):
    """The strip of tin, folded over the top of the block."""
    nx, ny = 1500, 210; x = np.linspace(-XT, XT, nx); t = np.linspace(0, 1, ny)[:, None]; Y = YB + (crown(x) - YB) * t; X = np.broadcast_to(x, Y.shape); w = gnoise(ny, nx, nx / BW, .8, 610, 2.6, 1., 1., .05); Z, _ = press(X, Y); Z = ZT + Z + .010 * (1 - (X / XT) ** 2) + .0030 * w; r = np.hypot(X, Y - YC); Z -= .010 * np.exp(-((r - .150) / .035) ** 2)
    nmesh('tin', np.stack([X, Y, Z], -1), quads(ny, nx), mat, np.stack([X / BW + .5, (Y - TV0) / (TV1 - TV0)], -1)); b = np.concatenate([np.stack([X, Y, Z], -1)[k] for k in ((slice(None), 0), (-1, slice(None)), (slice(None, None, -1), -1))]); low = b * np.array((1, 1, 0)) + np.array((0, 0, .03)); nmesh('fold', np.stack([b, low], 1), quads(len(b), 2), mat, np.full((len(b), 2, 2), .5))
    gilt = m_brass('gilt', base=(.560, .350, .120), rough=.30, tarnish=.75, grime=.9, verd=.25, radius=.010, wear=1.); tube('bead', -XT + .010, XT - .010, YB, ZT - .010, BEAD, gilt, ch=.016)
    z = ZT + .004; lathe('rivet', [(.0001, .086), (.030, .0845), (.056, .078), (.080, .064), (.098, .044), (.108, .022), (.111, .012), (.118, .009), (.138, .0085), (.146, .005), (.148, -.02)], brass, (0, YC, z), seg=128)
    for sg in (-1, 1): lathe('stud', [(.0001, .024), (.014, .0232), (.026, .017), (.034, .008), (.037, -.01)], brass, (sg * 1.335, down(.092, ZT), ZT - .002), seg=48)

def card():
    """The cardboard: covered in oxblood paper once, and handled by its edges ever since."""
    s = PM('card'); c = s.co(); big, mid, fine = s.noise(c, 1.6, 6, .62, .4), s.noise(c, 9, 7, .7), s.noise(c, 60, 4, .7); e = s.mul(s.convex(.030, .80, .99), s.ramp(s.add(s.mul(fine, .5), s.mul(mid, .5)), [(.36, .15), (.56, 1.)])); col = s.mix(s.ramp(big, [(.35, 0.), (.68, 1.)]), (.200, .024, .018), (.110, .013, .011)); col = s.mix(s.mul(s.ramp(mid, [(.56, 0.), (.70, 1.)]), .45), col, (.330, .150, .090))
    mat = s.fin(s.mix(e, s.mix(s.mul(s.cavity(.08, .25, .9), .7), col, (.020, .006, .005)), (.520, .375, .230)), .72, 0., s.bump(s.add(fine, mid), .25, .015), spec=.3); x1 = BW * .4835; y0, y1 = down(TALL - .0035, .010), down(.05, CARD)
    slab('card', rrect(0, (y0 + y1) / 2, 2 * x1, y1 - y0, .040), CARD, mat, round_=.016, loc=(0, 0, CARD / 2), smooth_pts=False, res=4)

# ---------------------------------------------------------------- the two pictures
def light():
    """The light of the other props, with a warm wall instead of a cold one in front: what lies in the shade here is paper, and blue would make it look wet."""
    suns(stage(tilt=TILT, lift=14., fill_col=HONEY)); l = sorted((o for o in bpy.data.objects if o.type == 'LIGHT'), key=lambda o: o.name)[-1].data; l.color = (1., .88, .72); l.energy = 1.15
def pad():
    light(); maps('leaf_paper', '2', paper); rim = m_edges(); mat = m_leaf('leaf_paper'); card(); leaves(rim); x, y = np.linspace(-LW / 2, LW / 2, 160), np.linspace(Y0, Y1, 190); X, Y = np.meshgrid(x, y); sheet('top', X, Y, FACE + .0012 * gnoise(190, 160, 160 / LW, 1.4, 560, 3., 1., 1., .15), mat, rim); shreds(rim)
    head(m_tin(), m_brass('rivet', rough=.19, tarnish=.45, grime=.9, verd=.20, radius=.012, wear=1.)); view(BW, BW * TALL, PPU, (0, 0), TILT, FACE)
def page():
    """Seen from the same place, by the same light, on the same paper: the game puts it where the leaf was."""
    light(); maps('leaf_torn', '3', lambda: paper(True)); mat = m_leaf('leaf_torn'); rim = m_edges(); x = np.linspace(-LW / 2, LW / 2, 1700); e = YH + tear(x, 61, -1); r = np.r_[np.linspace(Y0, YH - .05, 90), np.linspace(YH - .05, YH, 22)[1:]][:, None]; Y = r + (e - YH) * sstep(YH - .05, YH, r); X = np.broadcast_to(x, Y.shape)
    sheet('page', X, Y, FACE + .0035 * gnoise(len(r), 170, 170 / LW, 1.4, 560, 3., 1., 1., .15).repeat(10, 1) * sstep(Y0, Y0 + .2, r) + .010 * sstep(YH - .16, YH, Y) * (1 + .6 * line(x, 63, ((.25, 1.),))), mat, rim); at = BW * (TALL / 2 - TOP) - (.28 + .46) * LW; view(LW, .92 * LW, 600 / LW, (0, at / COS), TILT, FACE)

if __name__ == '__main__':
    t0 = time.time()
    if want('leaf_pad'): pad(); passes('leaf_pad', 400, nr=False, shadow=False); note('leaf_pad', leaf=[round(v, 5) for v in ((1 - LEAF) / 2, TOP / TALL, (1 + LEAF) / 2, END / TALL)], head=round(HEAD / TALL, 5), holes=round(HOLES / TALL, 5))
    if want('leaf_page'): page(); passes('leaf_page', 400, nr=False, shadow=False); note('leaf_page', leaf=[0, round(-.28 / .92, 5), 1, 1])
    print('TIME %.0f s' % (time.time() - t0), flush=True)

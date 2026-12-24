"""2D art of the seven letters: the holy card of Sao Nunca, patron of whoever owes. Same woodcut toolkit as the cards and the matchbox.
System python, numpy + Pillow.

    python tool/blender/letters_art.py [names]     -> build/props_tex/saint.png, saint_h.npy

He does not exist, so nothing here may recall a saint who does: no face, no cross, heart, beads, cord or book. His halo is a candle
stuck on his bald head, his hands are open and empty, and his pockets hang inside out.
"""
import sys, os; sys.path.insert(0, os.path.dirname(__file__))
from props_art import *

K, HX, HY = 560, 1., 1.5
W, H = round(2 * HX * K), round(2 * HY * K)
PAPER = (226, 204, 160)

def block(seed=1): b = Block(W, H, K, (W / 2, H / 2)); b.rng = RNG(seed); return b
def mir(pts, sx): return [(x * sx, y) for x, y in pts]
def grow(pts, d):
    """Pushes a closed outline outwards by d (inwards when negative)."""
    P = np.array(pts, float); a = np.roll(P, -1, 0) - np.roll(P, 1, 0); a /= np.maximum(np.linalg.norm(a, axis=1, keepdims=True), 1e-9); n = np.stack([a[:, 1], -a[:, 0]], 1)
    area = (P[:, 0] * np.roll(P[:, 1], -1) - np.roll(P[:, 0], -1) * P[:, 1]).sum(); return [tuple(p) for p in P + n * d * (1 if area > 0 else -1)]

def niche(t=0.):
    """Arch the figure stands in."""
    x, y0, y1 = .815 - t, -.985 + t, .62; r = x; return [(-x, y0), (x, y0)] + [(r * math.cos(a), y1 + (r - .06) * math.sin(a)) for a in np.linspace(0, math.pi, 60)]

def hand(cx, cy, s, sx):
    """Open hand, palm to the viewer, thumb towards the head: long bony fingers with a bend in each. Returns the outlines of palm and fingers."""
    P = lambda pts: [(cx + sx * x * s, cy + y * s) for x, y in pts]
    palm = cat(P([(-.30, -.62), (-.40, -.30), (-.45, .10), (-.36, .36), (-.08, .44), (.20, .38), (.37, .16), (.36, -.16), (.28, -.42), (.22, -.64)]), 10); out = [palm]
    for pts, w in (([(-.335, .20), (-.500, .62), (-.560, .98)], (.105, .092, .070)), ([(-.150, .32), (-.215, .86), (-.200, 1.30)], (.112, .100, .072)), ([(.045, .32), (.080, .90), (.055, 1.38)], (.114, .102, .072)), ([(.235, .26), (.350, .76), (.370, 1.18)], (.110, .098, .070)), ([(.230, -.26), (.560, .02), (.740, .42)], (.150, .118, .078))):
        C = np.array(cat(pts, 8, False)); T = np.gradient(C, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True); N = np.stack([-T[:, 1], T[:, 0]], 1); u = np.linspace(0, 1, len(C)); W = np.interp(u, (0, .5, 1), w) * (1 + .10 * np.exp(-((u - .52) / .10) ** 2))
        a = C[-1] + T[-1] * w[2] * .55; out.append(P([tuple(p) for p in np.vstack([C + N * W[:, None], [a + N[-1] * w[2] * .45], [a - N[-1] * w[2] * .45], (C - N * W[:, None])[::-1]])]))
    return out, P

def saint(seed=7):
    b, c, o = block(seed), block(seed + 1), block(seed + 2); fy = .935                         # black, red, ochre; height of the flame
    N = niche(); b.poly(N)
    # light of the candle, cut into the dark: long ochre beams with bare ones between them
    m = block(5); n = 34
    for i in range(n):
        a = tau * (i + .5) / n + b.rng.normal(0, .012); u = np.array((math.cos(a), math.sin(a))); q = np.array((0, fy)); long = i % 2 == 0; r1 = 2.4 if long else .92
        m.gouge(tuple(q + u * .425), tuple(q + u * r1), .118 if long else .052, 255, head=.60 if long else .3)
        if long: o.gouge(tuple(q + u * .425), tuple(q + u * r1), .100, 255, head=.60)
    for i in range(80):                                                                     # sparks between the beams
        a = tau * b.rng.random(); r = b.rng.uniform(.62, 1.9); u = np.array((math.cos(a), math.sin(a))); p = np.array((0, fy)) + u * r; m.gouge(tuple(p), tuple(p + u * b.rng.uniform(.03, .08)), .013, 255)
    inside = block(6); inside.poly(grow(N, -.030)); k = ImageChops.multiply(m.im, inside.im); b.im = ImageChops.subtract(b.im, k); b.d = ImageDraw.Draw(b.im); o.im = ImageChops.multiply(o.im, inside.im); o.d = ImageDraw.Draw(o.im)
    # the halo
    q = (0, fy); b.disc(q, .405, 255); b.disc(q, .375, 0); o.disc(q, .390, 255); b.ringd(q, .345, .012, 255)
    for i in range(40): a = tau * i / 40; b.gouge((.335 * math.cos(a), fy + .335 * math.sin(a)), (.275 * math.cos(a), fy + .275 * math.sin(a)), .020, 255, head=.2)
    for bb, r in ((b, .205), (o, .190)): bb.disc((0, fy + .01), r, 0)                                 # bare paper round the flame: the brightest spot of the print
    # robe: a beggar's coat, wide hanging sleeves
    def solid(pl, pts, g, ink_): pl.poly(grow(pts, g), ink_)
    robe = cat([(-.10, .085), (-.27, .030), (-.40, -.09), (-.44, -.36), (-.50, -.70), (-.575, -1.2), (.575, -1.2), (.50, -.70), (.44, -.36), (.40, -.09), (.27, .030), (.10, .085)], 12)
    sl = {sx: cat(mir([(.215, .040), (.335, -.010), (.440, -.170), (.520, -.090), (.545, .030), (.650, .062), (.752, .030), (.782, -.10), (.790, -.36), (.735, -.60), (.655, -.715), (.560, -.640), (.440, -.560), (.350, -.40)], sx), 10) for sx in (-1, 1)}
    for pl, g, i in ((b, .042, 0), (b, .024, 255), (o, .040, 0)):                              # a bare line, then a black one, so the red reads against the dark
        solid(pl, robe, g, i)
        for sx in (-1, 1): solid(pl, sl[sx], g, i)
    solid(b, robe, 0, 0); solid(c, robe, .006, 255)
    for x0, x1, w in ((-.30, -.42, .050), (-.185, -.25, .060), (-.070, -.085, .042), (.075, .090, .048), (.200, .270, .062), (.310, .430, .050)): b.gouge((x0 * .72, -.16), (x1, -1.12), w, 255, head=.72, bend=.012 * np.sign(x0))
    for x0, x1, y0 in ((-.24, -.33, -.42), (.01, .015, -.42), (.26, .36, -.42), (-.13, -.17, -.62), (.14, .18, -.62)): b.gouge((x0, y0), (x1, -1.08), .020, 255, head=.6); c.gouge((x0 + .030, y0 - .06), (x1 + .034, -1.06), .015, 0, head=.6)
    for k in range(4):                                                                       # rags wound round the neck
        y = .070 - .058 * k; w = .150 + .046 * k; q = cat([(-w, y + .040), (-w * .55, y - .034), (0, y - .062), (w * .55, y - .034), (w, y + .040)], 8, False); b.line(q, .030, 255); c.line([(x, y - .020) for x, y in q], .011, 0)
    for i in range(2): y = -.30 - .170 * i; b.disc((0, y), .038); b.disc((0, y), .025, 0); c.disc((0, y), .025, 0); b.disc((-.009, y), .006); b.disc((.009, y), .006)       # two buttons, the third is gone
    b.gouge((-.004, -.632), (.030, -.700), .010, 255); b.gouge((.004, -.632), (-.016, -.690), .009, 255)
    for sx in (-1, 1):                                                                       # sleeves: dark mouth, bare forearm coming out of it
        S = sl[sx]; solid(b, S, .017, 255); solid(b, S, 0, 0); solid(c, S, .004, 255); X = lambda pts: mir(pts, sx)
        for (x0, y0), (x1, y1), w in (((.470, -.18), (.640, -.66), .046), ((.560, -.10), (.690, -.62), .036), ((.735, -.08), (.752, -.50), .032), ((.360, -.12), (.480, -.52), .034), ((.655, -.14), (.715, -.52), .024)): b.gouge((sx * x0, y0), (sx * x1, y1), w, 255, head=.55, bend=.04 * sx)
        mouth = cat(X([(.548, .022), (.600, .070), (.690, .070), (.748, .022), (.735, -.055), (.655, -.105), (.575, -.060)]), 8); b.poly(mouth); c.poly(mouth, 0)
        arm = X([(.588, .150), (.592, .020), (.588, -.050), (.655, -.078), (.712, -.046), (.706, .020), (.704, .150)]); b.poly(grow(arm, .013)); b.poly(arm, 0)
        for j in range(5): y = -.030 + .042 * j; b.gouge((sx * .590, y), (sx * (.640 - .006 * j), y + .012), .014, 255, head=.15)
    # pockets turned inside out: limp, empty, one of them with a hole
    for sx in (-1, 1):
        P = lambda pts: [(sx * (.300 + x), -.690 + y) for x, y in pts]
        bag = cat(P([(-.085, .100), (0, .112), (.095, .104), (.082, .010), (.112, -.085), (.092, -.185), (.030, -.262), (-.030, -.205), (-.098, -.165), (-.072, -.060), (-.100, .010)]), 9)
        for pl, g, i in ((c, .026, 0), (b, .024, 255), (b, 0, 0)): solid(pl, bag, g, i)
        b.line(P([(-.150, .108), (0, .128), (.155, .116)]), .036, 255); b.line(P([(-.118, .108), (0, .126), (.122, .114)]), .010, 0)
        for (x0, y0), (x1, y1), w in (((-.050, .085), (-.040, -.120), .017), ((.004, .092), (.020, -.190), .020), ((.056, .085), (.062, -.120), .015), ((-.075, -.02), (-.030, -.150), .011), ((.090, -.09), (.050, -.200), .011)): b.gouge(P([(x0, y0)])[0], P([(x1, y1)])[0], w, 255, head=.25)
        if sx > 0: b.blob(P([(-.012, -.130), (.020, -.108), (.044, -.140), (.026, -.176), (-.008, -.168)])); [b.gouge(P([(.016 + .03 * math.cos(a), -.142 + .034 * math.sin(a))])[0], P([(.016 + .058 * math.cos(a), -.142 + .062 * math.sin(a))])[0], .008, 255) for a in (.4, 1.7, 2.9, 4.3, 5.4)]
    # patches with stitches
    for pt in ([(-.215, -.265), (-.095, -.245), (-.080, -.385), (-.205, -.410)], [(-.060, -.800), (.075, -.780), (.085, -.915), (-.045, -.930)]):
        c.poly(pt, 0); o.poly(pt); b.poly(pt, 0); b.line(pt, .014, 255, closed=True)
        for (ax, ay), (bx, by) in zip(pt, pt[1:] + pt[:1]):
            for i in range(3): t = (i + .5) / 3; x, y = ax + (bx - ax) * t, ay + (by - ay) * t; nx, ny = (by - ay), -(bx - ax); L = math.hypot(nx, ny); b.gouge((x - nx / L * .024, y - ny / L * .024), (x + nx / L * .024, y + ny / L * .024), .010, 255)
    cut = block(10); cut.poly([(-1, -.985), (1, -.985), (1, 1.5), (-1, 1.5)])                    # the coat ends at the sill of the niche
    for pl in (b, c, o): pl.im = ImageChops.multiply(pl.im, cut.im); pl.d = ImageDraw.Draw(pl.im)
    # hands
    for sx in (-1, 1):
        parts, P = hand(sx * .647, .270, .205, -sx)
        for g, i in ((.030, 0), (.016, 255)):
            for p in parts: solid(b, p, g, i)
        for p in parts: solid(o, p, .028, 0); solid(c, p, .016, 0); solid(b, p, 0, 0)
        b.poly(P([(-.27, -.70), (.21, -.70), (.21, -.55), (-.27, -.55)]), 0)                    # the wrist runs into the forearm
        for pts, w in (([(.34, -.30), (.10, -.16), (.00, .08), (.12, .26)], .058), ([(-.40, .02), (-.14, -.02), (.14, .10)], .046), ([(-.36, .20), (-.08, .16), (.24, .28)], .046), ([(-.10, -.50), (-.06, -.20), (-.10, .06)], .034)): b.line(P(cat(pts, 6, False)), w * .205, 255)
        for (x, y), w in (((-.500, .62), .075), ((-.215, .84), .080), ((.078, .88), .080), ((.345, .74), .078), ((-.42, .40), .080), ((-.18, .54), .085), ((.06, .56), .085), ((.29, .50), .08)): b.gouge(P([(x - w, y - .015)])[0], P([(x + w * .7, y + .02)])[0], .010, 255, head=.3)
    # neck and the head without a face
    hy = .300; head = [(.205 * math.cos(a) * (1 - .10 * max(0, -math.sin(a)) ** 1.5), hy + .262 * math.sin(a)) for a in np.linspace(0, tau, 80, endpoint=False)]
    for pl, g, i in ((b, .040, 0), (o, .040, 0), (b, .024, 255), (c, .024, 0), (b, 0, 0)): solid(pl, head, g, i)
    for i in range(11):                                                                      # shade on one cheek only: volume, no features
        a = 2.45 + 1.62 * i / 10; r0, r1 = 1., .80 - .10 * math.sin(math.pi * i / 10); f = lambda r: (.205 * r * math.cos(a) * (1 - .10 * max(0, -math.sin(a)) ** 1.5), hy + .262 * r * math.sin(a)); b.gouge(f(r0), f(r1), .022, 255, head=.12)
    # candle stuck on the crown, wax running down
    wax = cat([(-.072, .800), (-.074, .60), (-.112, .565), (-.150, .500), (-.142, .425), (-.112, .430), (-.098, .485), (-.066, .505), (-.050, .440), (-.032, .345), (-.006, .345), (.006, .450), (.030, .510), (.062, .500), (.082, .400), (.112, .405), (.124, .490), (.110, .560), (.074, .600), (.072, .800)], 6)
    for pl, g, i in ((b, .030, 255), (o, .024, 0), (b, 0, 0)): solid(pl, wax, g, i)
    for x, w in ((-.050, .022), (-.030, .014), (.048, .012)): b.gouge((x, .775), (x * 1.02, .57), w, 255, head=.3)
    b.disc((0, .800), .076, 255, .028); b.disc((0, .802), .058, 0, .017); b.gouge((0, .795), (.004, .862), .020, 255, head=.4)
    fl = cat([(0, 1.150), (.040, 1.045), (.078, .945), (.070, .868), (.036, .832), (0, .826), (-.036, .832), (-.070, .868), (-.074, .940), (-.030, 1.030)], 10); solid(b, fl, .020, 255); solid(b, fl, 0, 0); solid(c, fl, .004, 255)
    core = cat([(.004, 1.045), (.030, .955), (.026, .892), (0, .868), (-.026, .892), (-.026, .945)], 8); c.poly(core, 0); o.poly(core)
    b.gouge((0, .835), (.003, .905), .018, 255, head=.3)
    # frame and name
    f = grow(N, .040); b.line(f, .013, 255, closed=True); frame(b, HX, HY, .070, .013)
    for s in (-1, 1):                                                                       # corners over the arch: a small sun each, like the pips of the cards
        x, y = s * .735, 1.245; b.disc((x, y), .052); c.disc((x, y), .001); rays(b, (x, y), .058, .105, 12, .022)
    word(c, 'SÃO NUNCA', 0, -1.176, 1.56, .270); word(b, 'SÃO NUNCA', 0, -1.176, 1.56, .270, dx=.014, dy=-.016); m = block(9); word(m, 'SÃO NUNCA', 0, -1.176, 1.56, .270); b.im = ImageChops.subtract(b.im, m.im); b.d = ImageDraw.Draw(b.im)
    a = paper(W, H, seed, PAPER, 1.); a = ink(a, o.plate(), (206, 142, 44), seed, .92, .5, (-3, 3)); a = ink(a, c.plate(), (150, 26, 18), seed + 3, .97, .34, (4, -3)); a = ink(a, b.plate(1.2), INK, seed + 1, .98, .40)
    a = crease(a, (W * .70, H * .012), (W * .985, H * .205), .75, 3.0, seed); a = crease(a, (W * .015, H * .80), (W * .27, H * .985), .55, 2.6, seed + 4); a = rub(a, seed, .016, 1.05)
    save('saint', a); q = np.asarray(b.plate(1.2)); save16('saint_h', q)                       # the black block bites a little into the paper
    return a

if __name__ == '__main__':
    for n in (sys.argv[1:] or ['saint']): globals()[n]()

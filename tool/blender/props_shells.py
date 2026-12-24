"""Cartridges: live (oxblood ribbed plastic, tall brass, star crimp, sun stamp) and blank (bone waxed paper, short brass,
two dark bands, rolled crimp), unfired and spent, plus tumble sheets. Axis along +X, brass to the left."""
import sys, os; sys.path.insert(0, os.path.dirname(__file__))
from props_lib import *

X0, X1, R = -.80, .74, .245        # base of the rim, crimped end, hull radius

def hull_mesh(name, x0, x1, fr, mat, nx=60, nt=192, end=None, **kw):
    """Tube with radius fr(t 0..1, angle); `end` appends extra rings [(x, r) functions of angle]."""
    rows = [[(x0 + (x1 - x0) * i / (nx - 1), fr(i / (nx - 1), 2 * math.pi * k / nt)) for k in range(nt)] for i in range(nx)]
    for f in (end or []): rows.append([f(2 * math.pi * k / nt) for k in range(nt)])
    vs = [(x, r * math.cos(2 * math.pi * k / nt), r * math.sin(2 * math.pi * k / nt)) for row in rows for k, (x, r) in enumerate(row)]
    fs = [(i * nt + k, i * nt + (k + 1) % nt, (i + 1) * nt + (k + 1) % nt, (i + 1) * nt + k) for i in range(len(rows) - 1) for k in range(nt)]
    o = mesh(name, vs, fs, mat, **kw); return o

def m_hull(live, spent):
    s = PM('hull'); c = s.co(); o = s.n('TexCoord').outputs['Object']; sep = s.n('SeparateXYZ', i_0=o); x, y = sep.outputs[0], sep.outputs[1]
    big = s.noise(c, 4, 6, .62, .5); fine = s.noise(c, 46, 5, .72); fib = s.noise(s.co((1, 9, 9)), 26, 4, .7)
    if live:
        col = s.mix(s.ramp(big, [(.34, 0.), (.70, 1.)]), (.262, .0125, .0105), (.140, .0085, .0075))
        col = s.mix(s.mul(s.convex(.012, .90, .995), .55), col, (.46, .060, .042))
        # faded sun stamp, projected from above
        uv = s.n('CombineXYZ', i_0=s.add(s.mul(s.math('SUBTRACT', x, .175), 1 / .40), .5), i_1=s.add(s.mul(y, 1 / .40), .5))
        st = image(s, os.path.join(TEX, 'stamp_live.png'), uv.outputs[0], True)
        k = s.mul(st.outputs[0], s.ramp(s.add(s.mul(fine, .6), s.mul(big, .4)), [(.36, .15), (.52, .95)])); col = s.mix(k, col, (.66, .47, .27))
        rough, coat, bump = .34, .45, .10
    else:
        col = s.mix(s.ramp(big, [(.34, 0.), (.70, 1.)]), (.545, .560, .535), (.330, .355, .355))
        col = s.mix(s.mul(s.ramp(fib, [(.45, 0.), (.70, 1.)]), .30), col, (.62, .52, .37))
        seam = s.ramp(s.math('ABSOLUTE', s.math('SUBTRACT', s.n('Math', operation='FRACT', i_0=s.add(s.mul(x, 1.05), s.mul(y, .75), .37)).outputs[0], .5)), [(0., 1.), (.012, 0.)])
        col = s.mix(s.mul(seam, .5), col, (.10, .10, .10))
        for a, b in ((-.060, .085), (.215, .360)):
            e = s.mul(s.sub(fine, .5), .022); m = s.mul(s.math('GREATER_THAN', s.add(x, e), a), s.math('LESS_THAN', s.add(x, e), b))
            col = s.mix(s.mul(m, s.ramp(s.add(s.mul(fine, .5), s.mul(big, .5)), [(.30, .55), (.46, 1.)])), col, (.016, .021, .032))
        rough, coat, bump = .46, .28, .16
    sc = s.math('MAXIMUM', s.scratches(12, .020, .40, 1.4), s.scratches(16, .016, .35, .2))
    col = s.mix(s.mul(sc, .38), col, (.60, .30, .24) if live else (.75, .72, .64))
    col = s.mix(s.mul(s.cavity(.05, .35, .9), .75), col, (.020, .008, .007) if live else (.05, .045, .04))
    if spent:
        k = s.sat(s.add(s.mul(s.math('SUBTRACT', x, .30), 2.6), s.mul(s.sub(big, .5), 1.5), s.mul(s.sub(fine, .5), .5)))
        col = s.mix(s.mul(k, .96), col, (.010, .008, .008)); rough_ = s.add(rough, s.mul(k, .35))
        col = s.mix(s.mul(s.ramp(k, [(.0, 0.), (.22, 1.), (.55, 0.)]), .55), col, (.070, .026, .012) if live else (.16, .085, .035)); coat = s.mul(s.math('SUBTRACT', 1., k), coat)
    else: rough_ = rough
    r = s.sat(s.add(rough_, s.mul(fine, .16), s.mul(sc, .12), -.06))
    return s.fin(col, r, 0., s.bump(s.add(s.mul(fine, .35), s.mul(fib, .25 if not live else 0.), s.mul(sc, -.5)), bump, .015), coat=coat, coat_rough=.14, spec=s.mul(s.math('SUBTRACT', 1., k), .5) if spent else .5)

PM.sub = lambda s, a, b: s.math('SUBTRACT', a, b)

def shell(live=True, spent=False):
    br = m_brass('brass', tarnish=.55 if not spent else .85, grime=.95, verd=.20, rough=.22, radius=.010, bump=.10, dents=.25)
    hl = m_hull(live, spent); soot = m_flat('soot', (.010, .008, .008), .95, spec=.08); lead = m_steel('prim', (.62, .50, .30) if live else (.50, .49, .47), rough=.28, rust=0.)
    BL = .58 if live else .33                               # brass length: tall for live, short for blank
    xb = X0 + BL
    # rim, extraction groove, head, crimp ring, brass lip over the hull
    p = [(0, X0 + .014), (.085, X0 + .014), (.088, X0), (.270, X0), (.288, X0 + .008), (.297, X0 + .022), (.297, X0 + .040), (.288, X0 + .054), (.262, X0 + .062), (.252, X0 + .072), (.252, X0 + .098), (.262, X0 + .114)]
    for q in ((.40, .52, .90) if live else (.55, .86)):
        x = X0 + BL * q; p += [(.2625, x - .020), (.2625, x - .012), (.2530, x - .003), (.2530, x + .003), (.2625, x + .012), (.2625, x + .020)]
    p += [(.2625, xb - .014), (.2600, xb - .004), (.2520, xb), (.240, xb)]
    lathe('head', p, br, rot=XR, seg=160)
    lathe('primer', [(0, X0 + .004), (.050, X0 + .003), (.066, X0 + .006), (.072, X0 + .014)], lead, rot=XR, seg=64)
    if spent: lathe('dent', [(0, X0 + .034), (.014, X0 + .030), (.026, X0 + .002), (.030, X0 + .0025)], soot, rot=XR, seg=32)
    ribs = (lambda a: .0085 * (max(0, abs(math.cos(a * 13))) ** .35 - .8)) if live else (lambda a: 0.)
    if not spent:
        if live:                                             # six-fold star crimp
            star = lambda a: abs(((a / (2 * math.pi) * 6 + .25) % 1) - .5) * 2      # 0 on fold valleys, 1 on ridges
            val = lambda a: (1 - star(a)) ** 2.2                                     # 1 on the fold valleys
            def shoulder(q): return lambda a: (X1 - .062 + .062 * math.sin(q * math.pi / 2), R - .040 * (1 - math.cos(q * math.pi / 2)) - .034 * val(a) * q ** 1.1 + ribs(a) * max(0, .5 - q))
            ends = [shoulder(q) for q in np.linspace(.08, 1, 9)]
            for q in np.linspace(.80, .04, 12): ends.append(lambda a, q=q: (X1 - (.010 + .075 * val(a) + .024 * star(a)) * min(1, (.83 - q) * 2.6), R * q * (1 - .13 * val(a) * q)))
            ends.append(lambda a: (X1 - .070, .001))
            hull_mesh('hull', xb - .03, X1 - .064, lambda t, a: R + ribs(a) * min(1, t * 14) * min(1, .5 + (1 - t) * 14), hl, end=ends)
        else:                                                # rolled crimp around an over-shot card
            lip = [(X1 - .098, R), (X1 - .090, R - .010), (X1 - .083, R - .010)] + [(X1 - .040 - .042 * math.cos(t), R - .012 + .024 * math.sin(t)) for t in np.linspace(.15, math.pi * .62, 9)] + [(X1 - .004, R - .012), (X1 - .002, R - .034), (X1 - .016, R - .052), (X1 - .050, R - .062), (X1 - .078, R - .064)]
            ends = [lambda a, q=q: (q[0], q[1] + .0014 * math.sin(a * 5)) for q in lip]
            hull_mesh('hull', xb - .03, X1 - .10, lambda t, a: R + .0014 * math.sin(a * 3 + t * 7), hl, end=ends)
            cyl('card', R - .070, X1 - .095, X1 - .068, m_flat('ocard', (.42, .30, .17), .8, bump=.25), rot=XR, ch=.004)
    else:
        rnd = random.Random(5 if live else 9); n = 6 if live else 9; ph = 1.9 if live else .6
        amp = [rnd.uniform(.5, 1.) for _ in range(n)]
        def lip(a):                                          # torn petals, shorter on the upper side so the burnt bore shows
            u = ((a + ph) / (2 * math.pi) * n) % 1; k = int(((a + ph) / (2 * math.pi) * n) % n); pet = (1 - abs(u * 2 - 1) ** 2.4) * amp[k]; up = max(0., math.sin(a)) ** 1.5
            jag = .010 * mnoise.fractal(Vector((math.cos(a) * 9, math.sin(a) * 9, 2.)), 1., 2., 4)
            return pet, up, jag
        L = .150 if live else .060
        def end(f):
            def g(a):
                pet, up, jag = lip(a); x = X1 - .02 + (L * pet - .150 * up + jag) * f; return (x, R + (.050 if live else .022) * pet * f ** 1.6 - .012 * (1 - pet) * f + .012 * math.sin(2 * a) * f)
            return g
        ends = [end(f) for f in np.linspace(.1, 1, 10)]
        def inner(f):
            g = end(f); return lambda a: (g(a)[0] - .004, g(a)[1] - .016)
        hull_mesh('hull', xb - .03, X1 - .04, lambda t, a: R + ribs(a) * min(1, t * 14) + .010 * math.sin(2 * a) * t ** 3, hl, end=ends)
        hull_mesh('bore', X1 - .04, X1 - .95, lambda t, a: R - .016, soot, end=None); hull_mesh('bore2', X1 - .06, X1 - .04, lambda t, a: R - .016, soot, end=[inner(f) for f in np.linspace(.1, 1, 10)])
        cyl('wad', R - .018, X1 - .75, X1 - .70, soot, rot=XR)

STATES = {'shell_live': (True, False), 'shell_blank': (False, False), 'shell_live_spent': (True, True), 'shell_blank_spent': (False, True)}

if __name__ == '__main__':
    for name, (live, spent) in STATES.items():
        if want(name):
            stage()
            with Group(loc=(0, 0, .297), rot=(math.radians(18 if live else 32) if not spent else 0, 0, 0)): shell(live, spent)
            view(1.8, .8, 200, tilt=0); passes(name, 320); note(name, axis='brass left', length=1.54)
        t = name + '_tumble'
        if want(t):                                          # end over end around a slightly tilted axis; frame 0 is the resting sprite
            stage(); base = Matrix.Rotation(math.radians(18 if live else 32) if not spent else 0, 4, 'X')
            with Group() as g: shell(live, spent)
            view(2., 2., 128, tilt=0); ax = Vector((.10, .93, .34)).normalized(); g.obj.rotation_mode = 'QUATERNION'
            for i in range(16):
                g.obj.rotation_quaternion = (Matrix.Rotation(2 * math.pi * i / 16, 4, ax) @ base).to_quaternion()
                render('%s_%02d_b' % (t, i), spp=spp(160))
            note(t, frames=16, cols=8, rows=2, size=[256, 256], loop='full turn, frame 0 = resting sprite')

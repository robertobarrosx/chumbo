"""A shell on its end (shell_stand), seen from above: the same brass whether it is live or blank, so nobody can tell which one it is.
The head is the O of the logo before anybody fired it."""
import sys, os; sys.path.insert(0, os.path.dirname(__file__))
from props_lib import *
import logo as L

R, H = .30, 1.50

if want('shell_stand'):
    stage(tilt=0., lift=16.)
    head = L.shell_head((0, 0, H), R, rot=-.09)
    for o in list(bpy.data.objects):
        if o.name.startswith('primer'): bpy.data.objects.remove(o)
    pr = [(r, .046 + .006 * (1 - (r / .3) ** 2)) for r in np.linspace(0, .285, 90)] + [(.298, .046), (.310, .034), (.316, .010), (.318, -.04)]
    p = lathe('primer', pr, m_steel('prim', (.60, .56, .48), rough=.24, rust=0., bump=.06), seg=260); p.parent = head
    lathe('body', [(0, .01), (.25, .01), (.25, H - R * .6), (0, H - R * .6)], m_flat('dark', (.02, .016, .012), .9), seg=96)
    view(.8, .8, 240, tilt=0); passes('shell_stand', 384, flat=True); note('shell_stand', center=project((0, 0, 0)), seen='from above, the brass end up')

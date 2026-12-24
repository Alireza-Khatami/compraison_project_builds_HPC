"""obj_to_off.py IN.obj OUT.off : triangle obj -> OFF, vertices printed %.9g (same writer as adapters/qmat/prep_off.py, kind sf)."""
import sys
V, F = [], []
for l in open(sys.argv[1]):
    t = l.split()
    if not t: continue
    if t[0] == "v": V.append([float(x) for x in t[1:4]])
    elif t[0] == "f":
        q = [int(x.split("/")[0]) - 1 for x in t[1:]]
        if len(q) != 3: sys.exit("FAIL: non-triangle face")
        F.append(q)
with open(sys.argv[2], "w") as o:
    o.write("OFF\n%d %d 0\n" % (len(V), len(F)))
    for v in V: o.write("%.9g %.9g %.9g\n" % tuple(v))
    for q in F: o.write("3 %d %d %d\n" % tuple(q))

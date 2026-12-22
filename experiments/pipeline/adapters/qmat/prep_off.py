"""usage: prep_off.py SHAPE_JSON sf|hires OUT.off
sf: input_obj as OFF (input frame). hires: raw_obj mapped into the input frame by the uniform scale+shift that relates them
(x = (x_raw - bbmin_raw)*s + bbmin_input, s from the bbox extents; fails if the extents are not uniformly related)."""
import json, sys
import numpy as np
sh = json.load(open(sys.argv[1])); kind, out = sys.argv[2], sys.argv[3]
def read_obj(p):
    V, F = [], []
    for l in open(p):
        t = l.split()
        if not t: continue
        if t[0] == "v": V.append([float(x) for x in t[1:4]])
        elif t[0] == "f":
            q = [int(x.split("/")[0]) - 1 for x in t[1:]]
            if len(q) != 3: sys.exit("FAIL: non-triangle face in " + p)
            F.append(q)
    return np.array(V), F
Vs, Fs = read_obj(sh["input_obj"])
if kind == "sf": V, F = Vs, Fs
else:
    Vh, F = read_obj(sh["raw_obj"])
    es, eh = Vs.max(0) - Vs.min(0), Vh.max(0) - Vh.min(0); r = es / eh
    if r.max() - r.min() > 1e-3 * r[0]: sys.exit(f"FAIL: raw_obj -> input_obj not a uniform scale: {r}")
    V = (Vh - Vh.min(0)) * r[0] + Vs.min(0)
    print("scale", r[0], "bbox", V.min(0), V.max(0))
with open(out, "w") as o:
    o.write("OFF\n%d %d 0\n" % (len(V), len(F)))
    for v in V: o.write("%.9g %.9g %.9g\n" % tuple(v))
    for q in F: o.write("3 %d %d %d\n" % tuple(q))
print(kind, len(V), len(F))

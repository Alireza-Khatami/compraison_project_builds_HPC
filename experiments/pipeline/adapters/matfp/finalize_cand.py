#!/usr/bin/env python3
"""Convert a method .ma to the shape input frame, validate it, write <out>/result.ma + result.json.
usage: finalize_cand.py --method M --ma IN.ma --out DIR --shape SHAPE_JSON --frame tool1000|matfp10|none --params STR [--notes STR]
Frames are derived from the shape files (nothing hard-coded):
  tool1000: MATTopo/MATStruct tet frame (v-bbmin)*1000/maxside of sf_obj; inverse then affine sf_obj -> input_obj.
  matfp10 : MATFP_PRE normalises by (p-center)/(maxext/10) of its input (input_obj)."""
import argparse, json, os, sys
import numpy as np
ap = argparse.ArgumentParser()
ap.add_argument("--method", required=True); ap.add_argument("--ma", required=True); ap.add_argument("--out", required=True)
ap.add_argument("--shape", required=True); ap.add_argument("--frame", required=True, choices=["tool1000", "matfp10", "none"])
ap.add_argument("--params", default=""); ap.add_argument("--notes", default="")
a = ap.parse_args()
sh = json.load(open(a.shape))
def obj_v(p): return np.array([[float(x) for x in l.split()[1:4]] for l in open(p) if l.startswith("v ")])
L = open(a.ma).read().split("\n")
nv, ne, nf = [int(x) for x in L[0].split()[:3]]
V = np.array([[float(x) for x in l.split()[1:5]] for l in L[1:] if l.startswith("v ")]).reshape(-1, 4)
E = np.array([[int(x) for x in l.split()[1:3]] for l in L[1:] if l.startswith("e ")], dtype=int).reshape(-1, 2)
F = np.array([[int(x) for x in l.split()[1:4]] for l in L[1:] if l.startswith("f ")], dtype=int).reshape(-1, 3)
if (len(V), len(E), len(F)) != (nv, ne, nf): sys.exit(f"FAIL: header {nv} {ne} {nf} != parsed {len(V)} {len(E)} {len(F)}")
if nv == 0: sys.exit("FAIL: empty medial mesh")
D = obj_v(sh["input_obj"]); dmin, dmax = D.min(0), D.max(0)
if a.frame == "tool1000":
    S = obj_v(sh["sf_obj"]); smin, smax = S.min(0), S.max(0)
    ext = smax - smin; ms = ext.max(); ratio = (dmax - dmin) / ext
    if ratio.max() - ratio.min() > 1e-4 * ratio[0]: sys.exit(f"FAIL: sf_obj -> input_obj is not a uniform scale: {ratio}")
    s = ratio[0]; rs = ms / 1000.0 * s
    C = dmin + (V[:, :3] * ms / 1000.0) * s
elif a.frame == "matfp10":
    rs = (dmax - dmin).max() / 10.0; C = V[:, :3] * rs + (dmin + dmax) / 2
else:
    rs = 1.0; C = V[:, :3]
W = np.hstack([C, V[:, 3:4] * rs])
if not np.isfinite(W).all(): sys.exit("FAIL: NaN/inf in vertices")
if (W[:, 3] < 0).any(): sys.exit("FAIL: negative radius")
for n, arr, lim in (("e", E, nv), ("f", F, nv)):
    if arr.size and (arr.min() < 0 or arr.max() >= lim): sys.exit(f"FAIL: {n} index out of range")
tol = 0.01 * sh["diag"]
if (C < dmin - tol).any() or (C > dmax + tol).any():
    sys.exit(f"FAIL: centres outside the input bbox (wrong frame?) centres [{C.min(0)}, {C.max(0)}] input [{dmin}, {dmax}]")
os.makedirs(a.out, exist_ok=True)
with open(f"{a.out}/result.ma", "w") as f:
    f.write(f"{nv} {ne} {nf}\n")
    for w in W: f.write("v %.9g %.9g %.9g %.9g\n" % tuple(w))
    for e in E: f.write("e %d %d\n" % tuple(e))
    for t in F: f.write("f %d %d %d\n" % tuple(t))
res = dict(ok=True, method=a.method, n_vertices=nv, n_edges=ne, n_faces=nf, n_vertices_used_by_faces=int(len(set(F.ravel().tolist()))),
           params=a.params, notes=a.notes, frame=f"input frame of {sh['input_obj']} (converted from {a.frame})",
           source_ma=os.path.abspath(a.ma), centre_bbox=[C.min(0).tolist(), C.max(0).tolist()], radius_range=[float(W[:, 3].min()), float(W[:, 3].max())])
json.dump(res, open(f"{a.out}/result.json", "w"), indent=1)
print(json.dumps(res))

"""Structural MAT output (.obj: v / f / l, normalised frame: bbox centred, longest side 1) -> .ma in the INPUT frame.
Radius of each vertex = exact distance to the input surface (the obj has no radii; same convention as Q-MDF / Neural Skeleton).
usage: python structmat_to_ma.py OUT.obj INPUT_SURFACE.obj OUT.ma OUT.json"""
import json, sys
import numpy as np, trimesh

obj, inp, out, outj = sys.argv[1:5]
V, F, L = [], [], []
for ln in open(obj):
    t = ln.split()
    if not t: continue
    if t[0] == "v": V.append([float(x) for x in t[1:4]])
    elif t[0] == "f": F.append([int(x.split("/")[0]) - 1 for x in t[1:4]])
    elif t[0] == "l": L.append([int(x) - 1 for x in t[1:3]])
V, F, L = np.array(V), np.array(F, dtype=int).reshape(-1, 3), np.array(L, dtype=int).reshape(-1, 2)
S = trimesh.load(inp, process=False)
lo, hi = S.vertices.min(0), S.vertices.max(0)
maxext = float((hi - lo).max()); ctr = (lo + hi) / 2
P = V * maxext + ctr
r = trimesh.proximity.ProximityQuery(S).on_surface(P)[1]
E = {tuple(sorted(e)) for f in F for e in ((f[0], f[1]), (f[1], f[2]), (f[2], f[0]))} | {tuple(sorted(e)) for e in L}
assert np.isfinite(P).all() and (r >= 0).all() and len(F) and F.max() < len(V)
with open(out, "w") as f:
    f.write("%d %d %d\n" % (len(P), len(E), len(F)))
    for p, rr in zip(P, r): f.write("v %.9g %.9g %.9g %.9g\n" % (p[0], p[1], p[2], rr))
    for e in sorted(E): f.write("e %d %d\n" % e)
    for t in F: f.write("f %d %d %d\n" % tuple(t))
ob = P - 0  # sphere bbox vs input bbox
sl, sh = (P - r[:, None]).min(0), (P + r[:, None]).max(0)
json.dump(dict(ok=True, params="structural_mat --input INPUT --target-vertices (defaults: cad, 50000 samples, sigma 45)", n_vertices=len(P), n_edges=len(E), n_faces=len(F), wire_edges=len(L), maxext=maxext, centre=ctr.tolist(), r_min=float(r.min()), r_max=float(r.max()),
               sphere_bbox_ratio=((sh - sl) / (hi - lo)).tolist(), notes="radius = distance to the input surface (obj has no radii)"), open(outj, "w"), indent=1)
print("V %d E %d F %d (wire %d) | r %.3g..%.3g | sphere bbox / input bbox %s" % (len(P), len(E), len(F), len(L), r.min(), r.max(), np.round((sh - sl) / (hi - lo), 5)))

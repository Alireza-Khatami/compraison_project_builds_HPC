"""usage: fin.py RESULT.ma RESULT.json method params input notes  -- validate a .ma, write result.json, exit non-zero if invalid."""
import sys, json, numpy as np
ma, js, method, params, inp, notes = sys.argv[1:7]
L = open(ma).read().split("\n")
nv, ne, nf = map(int, L[0].split())
rows = [l.split() for l in L[1:] if l.strip()]
V = np.array([[float(x) for x in r[1:5]] for r in rows if r[0] == "v"]).reshape(-1, 4)
E = np.array([[int(x) for x in r[1:3]] for r in rows if r[0] == "e"], int).reshape(-1, 2)
F = np.array([[int(x) for x in r[1:4]] for r in rows if r[0] == "f"], int).reshape(-1, 3)
assert (len(V), len(E), len(F)) == (nv, ne, nf), ("header mismatch", (len(V), len(E), len(F)), (nv, ne, nf))
assert nv >= 2, ("degenerate result", nv)
assert np.isfinite(V).all(), "NaN/inf in vertices"
assert (V[:, 3] > 0).all(), "non-positive radius"
for A in (E, F):
    assert len(A) == 0 or (A.min() >= 0 and A.max() < nv), "index out of range"
chk = dict(bbox_min=V[:, :3].min(0).tolist(), bbox_max=V[:, :3].max(0).tolist(), min_radius=float(V[:, 3].min()), max_radius=float(V[:, 3].max()))
json.dump(dict(method=method, ok=True, n_vertices=nv, n_edges=ne, n_faces=nf, params=params, input=inp, notes=notes, checks=chk), open(js, "w"), indent=1)
print(method, nv, ne, nf, chk)

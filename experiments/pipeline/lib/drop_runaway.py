#!/usr/bin/env python3
"""Runaway vertices: centres far outside the input bbox (> 0.5 x bbox diagonal outside it), as produced by some Q-MAT variants.
usage: drop_runaway.py FINAL_DIR NAME [--check-only]     (env SHAPE_JSON)
  --check-only : exit 1 (fail loud) if FINAL_DIR/NAME.ma has runaway vertices. Used for the methods' own results, which are never edited.
  default      : for a labelled Q-MAT variant only. Keeps the original as NAME.with_runaway.ma/.json, then rewrites NAME.ma without those vertices
                 and the edges and faces that contain them (vertices re-indexed), and records it in NAME.json ("runaway_vertices_removed").
                 No-op when there are none."""
import json, os, shutil, sys
import numpy as np
THR = 0.5
d, name = sys.argv[1], sys.argv[2]; check_only = "--check-only" in sys.argv[3:]
S = json.load(open(os.environ["SHAPE_JSON"])); lo = np.array(S["bbox_lo"]); hi = np.array(S["bbox_hi"]); diag = float(S["diag"])
ma = f"{d}/{name}.ma"
L = open(ma).read().split("\n"); nv, ne, nf = [int(x) for x in L[0].split()[:3]]
V = np.array([[float(x) for x in L[1 + k].split()[1:5]] for k in range(nv)])
E = np.array([[int(x) for x in L[1 + nv + k].split()[1:3]] for k in range(ne)], dtype=np.int64).reshape(-1, 2)
F = np.array([[int(x) for x in L[1 + nv + ne + k].split()[1:4]] for k in range(nf)], dtype=np.int64).reshape(-1, 3)
out = np.maximum(np.maximum(lo - V[:, :3], V[:, :3] - hi), 0).max(1)
bad = np.flatnonzero(out > THR * diag)
if len(bad) == 0:
    print(f"{name}: no runaway vertices"); sys.exit(0)
msg = f"{name}: {len(bad)} runaway vertices (> {THR} x diag outside the input bbox): " + ", ".join(f"#{i} at {np.round(V[i, :3], 1).tolist()}" for i in bad[:5])
if check_only:
    print("FAIL: " + msg); sys.exit(1)
print(msg)
keep = np.ones(nv, bool); keep[bad] = False
newid = np.cumsum(keep) - 1
ek = keep[E[:, 0]] & keep[E[:, 1]] if len(E) else np.zeros(0, bool)
fk = keep[F[:, 0]] & keep[F[:, 1]] & keep[F[:, 2]] if len(F) else np.zeros(0, bool)
shutil.copy(ma, f"{d}/{name}.with_runaway.ma"); shutil.copy(f"{d}/{name}.json", f"{d}/{name}.with_runaway.json")
V2, E2, F2 = V[keep], newid[E[ek]], newid[F[fk]]
with open(ma, "w") as f:
    f.write("%d %d %d\n" % (len(V2), len(E2), len(F2)))
    for v in V2: f.write("v %.9g %.9g %.9g %.9g\n" % tuple(v))
    for e in E2: f.write("e %d %d\n" % tuple(e))
    for t in F2: f.write("f %d %d %d\n" % tuple(t))
J = json.load(open(f"{d}/{name}.json"))
J["runaway_vertices_removed"] = dict(count=int(len(bad)), ids=[int(i) for i in bad], positions=[V[i, :3].tolist() for i in bad], edges_removed=int((~ek).sum()), faces_removed=int((~fk).sum()),
                                      rule=f"centres more than {THR} x input bbox diagonal outside the input bbox; the vertex and every edge and face containing it are removed",
                                      original=f"{name}.with_runaway.ma")
J["n_vertices"], J["n_edges"], J["n_faces"] = int(len(V2)), int(len(E2)), int(len(F2))
used = np.zeros(len(V2), bool); used[F2.ravel()] = True; J["n_vertices_used_by_faces"] = int(used.sum())
J["notes"] = J.get("notes", "") + f" RUNAWAY VERTICES REMOVED: {len(bad)} vertex(es) with {int((~ek).sum())} edge(s) and {int((~fk).sum())} face(s) (the original is kept as {name}.with_runaway.ma)."
if "checks" in J: J["checks"]["centre_bbox"] = [V2[:, :3].min(0).tolist(), V2[:, :3].max(0).tolist()]
json.dump(J, open(f"{d}/{name}.json", "w"), indent=1)
print(f"{name}: removed {len(bad)} vertices, {int((~ek).sum())} edges, {int((~fk).sum())} faces -> V {len(V2)} E {len(E2)} F {len(F2)}")

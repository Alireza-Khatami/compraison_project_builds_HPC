#!/usr/bin/env python3
"""Structural MAT state file for a medial mesh from another method (no change to the Structural MAT code).
usage: make_state.py --state SURF.state --ma FOREIGN.ma --input INPUT.obj --out NEW.state --report REPORT.json
Structural MAT's simplifier (--stage simplify) reads a state: the medial mesh (vertices, triangles), per vertex four surface samples ("sites"),
the samples, the restricted Voronoi regions of the samples on the surface, and the per-sample feature flags. The surface part (samples, regions,
flags) belongs to the input surface, not to a medial mesh: it is copied byte for byte from SURF.state, a state written by the unmodified
`structural_mat --stage generate` on the same input. Only the medial part is replaced:
  vertices/faces   the foreign mesh, mapped into Structural MAT's frame x' = (x - bbox centre) / longest bbox side; vertices on no face are dropped
  vertex_sites     per vertex 4 samples around the contact points of its sphere (see sites_for): the sample nearest to the centre, then up to three
                   more among the samples within 1.15 x that distance (the shell grows to 1.3, 1.6, 2.0 x until it holds 4 samples; else the 4 nearest), each the farthest in direction from those chosen (a true Voronoi vertex has 4
                   equidistant samples; for a foreign mesh this is the closest analogue). The foreign radius is not stored (the program derives
                   radii from the surface); it is only compared with the nearest-sample distance in the report.
  face_sites       the first sites of the face's first two vertices; the simplifier never reads it (only the generate stage does).
This is an adaptation, not Structural MAT's own generation: every result made from it is labelled so."""
import argparse, json, struct, sys
import numpy as np
from scipy.spatial import cKDTree
import trimesh
ap = argparse.ArgumentParser()
for k in ("state", "ma", "input", "out", "report"): ap.add_argument("--" + k, required=True)
a = ap.parse_args()
buf = open(a.state, "rb").read(); pos = 0
def take(fmt):
    global pos
    v = struct.unpack_from(fmt, buf, pos); pos += struct.calcsize(fmt); return v
if buf[:8] != b"SMATST01": sys.exit("FAIL: not a Structural MAT state file")
head_end = 8 + 8 + 4 + 1 + 1 + 4 + 1; pos = head_end
r, c = take("<qq"); pos += r * c * 8           # voronoi_res.vertices (double, column-major)
r, c = take("<qq"); pos += r * c * 4           # faces (int)
(n,) = take("<Q"); pos += n * 8                # face_sites
(n,) = take("<Q"); pos += n * 16               # vertex_sites
tail0 = pos
(nr,) = take("<Q")
for _ in range(nr):                            # voronoi_regions: skip, copied raw
    (nb,) = take("<Q")
    for _ in range(nb):
        (npt,) = take("<Q"); pos += npt * 24
(ns,) = take("<Q"); samples = np.frombuffer(buf, "<f8", ns * 3, pos).reshape(-1, 3); pos += ns * 24
(nfl,) = take("<Q"); pos += nfl * 4
(end,) = take("<Q")
if end != 0x454E44454E44 or pos != len(buf): sys.exit("FAIL: state file layout not as expected (end marker / trailing bytes)")
if nfl != ns or nr != ns: sys.exit(f"FAIL: samples {ns}, regions {nr}, flags {nfl} differ")
# input surface in Structural MAT's frame (normalizeMesh); the state's samples must lie on it
V, Fi = [], []
for l in open(a.input):
    t = l.split()
    if not t: continue
    if t[0] == "v": V.append([float(x) for x in t[1:4]])
    elif t[0] == "f": Fi.append([int(x.split("/")[0]) - 1 for x in t[1:4]])
V = np.array(V); lo, hi = V.min(0), V.max(0); ctr = (lo + hi) / 2; ext = float((hi - lo).max())
surf = trimesh.Trimesh((V - ctr) / ext, np.array(Fi), process=False)
idx = np.random.default_rng(0).choice(ns, min(ns, 2000), replace=False)
dd = np.abs(trimesh.proximity.signed_distance(surf, samples[idx]))
if dd.max() > 1e-4: sys.exit(f"FAIL: the state's samples are not on the input surface in the assumed frame (max distance {dd.max():.3e})")
# foreign medial mesh
L = open(a.ma).read().split("\n"); nv, ne, nf = (int(x) for x in L[0].split()[:3])
M = np.array([[float(x) for x in L[1 + k].split()[1:5]] for k in range(nv)])
F = np.array([[int(x) for x in L[1 + nv + ne + k].split()[1:4]] for k in range(nf)], dtype=np.int64).reshape(-1, 3)
if nf == 0: sys.exit("FAIL: the medial mesh has no faces")
if F.max() >= nv or F.min() < 0: sys.exit("FAIL: face index out of range")
degenerate = int(((F[:, 0] == F[:, 1]) | (F[:, 1] == F[:, 2]) | (F[:, 0] == F[:, 2])).sum())
if degenerate: sys.exit(f"FAIL: {degenerate} degenerate faces in the input medial mesh")
used = np.unique(F); remap = -np.ones(nv, dtype=np.int64); remap[used] = np.arange(len(used))
F = remap[F]; M = M[used]
P = (M[:, :3] - ctr) / ext; R = M[:, 3] / ext
tree = cKDTree(samples)
dmin, inear = tree.query(P)
SHELLS = (1.15, 1.3, 1.6, 2.0)   # the shell grows until it holds 4 samples (a sphere with 2 contacts has few samples within 1.15 x)
sites = np.zeros((len(P), 4), dtype=np.int32); fallback = 0; shell_used = np.zeros(len(SHELLS) + 1, dtype=int)
CH = 20000; c0 = -CH; cands = None   # the shells are queried in chunks of CH vertices (all vertices at once ran out of memory on 460k-vertex meshes); same result
for i in range(len(P)):
    if i >= c0 + CH:
        c0 = i; cands = [tree.query_ball_point(P[c0:c0 + CH], dmin[c0:c0 + CH] * f + 1e-12) for f in SHELLS]
    k = next((k for k in range(len(SHELLS)) if len(cands[k][i - c0]) >= 4), None)
    if k is None:
        fallback += 1; shell_used[-1] += 1; sites[i] = tree.query(P[i], k=4)[1]; continue
    shell_used[k] += 1; s = np.array(cands[k][i - c0])
    u = samples[s] - P[i]; dist = np.linalg.norm(u, axis=1); u /= dist[:, None]
    chosen = [int(np.argmin(dist))]
    for _ in range(3):
        cosm = np.max(u @ u[chosen].T, axis=1); cosm[chosen] = 9
        chosen.append(int(np.argmin(cosm + 1e-9 * dist)))
    sites[i] = s[chosen]
fs = np.stack([sites[F[:, 0], 0], sites[F[:, 1], 0]], 1).astype(np.int32)
out = bytearray(buf[:head_end])
out += struct.pack("<qq", len(P), 3) + np.ascontiguousarray(P.T).astype("<f8").tobytes()
out += struct.pack("<qq", len(F), 3) + np.ascontiguousarray(F.T).astype("<i4").tobytes()
out += struct.pack("<Q", len(fs)) + fs.astype("<i4").tobytes()
out += struct.pack("<Q", len(sites)) + sites.astype("<i4").tobytes()
out += buf[tail0:]
open(a.out, "wb").write(out)
ratio = R / np.maximum(dmin, 1e-12)
json.dump(dict(vertices_in=nv, vertices_used_by_faces=int(len(used)), faces=int(len(F)), samples=int(ns), sites_fallback_nearest4=fallback, sites_shell_counts=dict(zip([str(f) for f in SHELLS] + ["nearest4"], shell_used.tolist())),
               radius_over_nearest_sample_distance=dict(min=float(ratio.min()), p05=float(np.percentile(ratio, 5)), median=float(np.median(ratio)), p95=float(np.percentile(ratio, 95)), max=float(ratio.max())),
               frame=dict(centre=ctr.tolist(), longest_side=ext), samples_on_surface_max_dist=float(dd.max()),
               note="surface part copied from the generate-stage state; medial part and vertex_sites from the foreign mesh (see make_state.py docstring)"), open(a.report, "w"), indent=1)
print(f"state written: {len(P)} vertices ({nv - len(used)} unused dropped), {len(F)} faces, sites fallback {fallback}, r/d_nearest median {np.median(ratio):.3f}")

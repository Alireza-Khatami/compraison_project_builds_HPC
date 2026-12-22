"""Describe one shape for the all-methods pipeline and write ROOT/shape.json + ROOT/original_ds.obj.
usage: python prep_shape.py SHAPE_NAME ROOT TARGET_VERTICES TARGET_FACES
SHAPE_NAME = folder name in the dataset (e.g. 01_00040093_6f8f50d16c8a4ef7abda5aea_trimesh_000) or a unique prefix (e.g. 01_00040093).
Evaluation (dataset) frame: x' = (x - c) / s, c = mean of the scaled_sf.obj vertices, s = max |v - c| (reproduces norm_centroid / norm_scale of s2p_meta.json for 0093: s = 761.21)."""
import glob, json, os, sys
import numpy as np

DATA = "/groups/xguo/axk230084/data/abc_full_10k/ABC_input(use scaled_sf.obj)"
name, root, tv, tf = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4])
cands = sorted(d for d in glob.glob(DATA + "/*") if os.path.isdir(d) and os.path.basename(d).startswith(name))
assert len(cands) == 1, ("shape name must match exactly one dataset folder", name, cands)
d = cands[0]; n = os.path.basename(d)
need = dict(input_obj=f"{d}/{n}_scaled_sf.obj", sf_obj=f"{d}/{n}.obj__sf.obj", msh=f"{d}/{n}.obj_.msh", poisson_xyz=f"{d}/{n}_scaled_poisson_40.xyz", geogram=f"{d}/{n}_scaled_sf.geogram", raw_obj=f"{d}/{n}.obj")
for k, p in need.items():
    assert os.path.isfile(p), ("missing dataset file", k, p)
V = np.array([[float(x) for x in l.split()[1:4]] for l in open(need["input_obj"]) if l.startswith("v ")])
nf = sum(1 for l in open(need["input_obj"]) if l.startswith("f "))
c = V.mean(0); s = float(np.linalg.norm(V - c, axis=1).max())
SC, TR = 1.0 / s, (-c / s).tolist()
os.makedirs(root, exist_ok=True)
with open(f"{root}/original_ds.obj", "w") as f:
    for p in (V - c) / s: f.write("v %.9g %.9g %.9g\n" % tuple(p))
    for l in open(need["input_obj"]):
        if l.startswith("f "): f.write(l)
lo, hi = V.min(0), V.max(0)
info = dict(name=n, dir=d, **need, TV=tv, TF=tf, n_input_vertices=len(V), n_input_faces=nf, bbox_lo=lo.tolist(), bbox_hi=hi.tolist(), diag=float(np.linalg.norm(hi - lo)),
            frame=dict(SC=SC, TR=TR, centroid=c.tolist(), scale=s), gt_ds=f"{root}/original_ds.obj", root=root,
            budget_rule="a result meets the target when V >= TV (more vertices is fine, fewer is not); among those the smallest V is chosen, otherwise the largest V (meets_target=false)")
json.dump(info, open(f"{root}/shape.json", "w"), indent=1)
print(json.dumps({k: info[k] for k in ("name", "TV", "TF", "n_input_vertices", "n_input_faces", "frame")}, indent=1))

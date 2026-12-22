"""Stage our neural result (ngf_budget run) so the figure scripts treat it like a recon_metro_* run.
usage: stage_ours.py ROOT RUN_NAME  (RUN_NAME e.g. bud_L3F6W49_pe8_omega30_lr4x_s2p)
writes ROOT/recon_ours/ours__nqmat/{original_eval.json, original_mat/{mat_dsframe.ma, output_surface.obj (symlink), stage_note.txt}}
coarse medial mesh = Neural-QMAT c2f simplified_*.obj (351 V, 736 F, input frame 0..1000) mapped to the dataset frame x' = SC x + TR."""
import json, os, shutil, sys
import numpy as np

root, run = sys.argv[1:3]
BUD = "/groups/czhang/axk230084/NQMAT/experiments/ngf_budget_20261221"
EXP = "/groups/czhang/axk230084/NQMAT/experiments/ngf_budget_20261221/export_ovf_" + run
EVAL = BUD + "/eval/eval_ovf_" + run + ".json"
C2F = "/groups/xguo/axk230084/src/Neural-QMAT/Experiments/01_00040093_6f8f50d16c8a4ef7abda5aea_trimesh_000/n1m_20261207/c2f"
COARSE = C2F + "/simplified_01_00040093_6f8f50d16c8a4ef7abda5aea_trimesh_000_mat_initial.obj"
SC = 0.0013136979292434888
TR = np.array([-0.6693892302205326, -0.4847133627928164, -0.4196833893220581])


def obj_vertices(p):
    return np.array([l.split()[1:4] for l in open(p) if l.startswith("v ")], float)


gt = obj_vertices(os.path.join(root, "original_ds.obj"))
v, f, l = [], [], []
for line in open(COARSE):
    t = line.split()
    if not t:
        continue
    if t[0] == "v":
        v.append([float(x) for x in t[1:4]])
    elif t[0] == "f":
        f.append([int(x.split("/")[0]) - 1 for x in t[1:4]])
    elif t[0] == "l":
        l.append([int(x) - 1 for x in t[1:3]])
V, F = np.array(v), np.array(f)
assert len(V) == 351 and len(F) == 736, (len(V), len(F))  # counts printed by the run's eval.log
Vd = V * SC + TR
slack = 1e-3
assert (Vd.min(0) >= gt.min(0) - slack).all() and (Vd.max(0) <= gt.max(0) + slack).all(), ("coarse mesh outside the original bbox", Vd.min(0), Vd.max(0), gt.min(0), gt.max(0))
surf = obj_vertices(EXP + "/output_surface.obj")
assert np.abs(surf.min(0) - gt.min(0)).max() < 0.02 and np.abs(surf.max(0) - gt.max(0)).max() < 0.02, ("reconstruction not in the dataset frame", surf.min(0), surf.max(0))
E = {tuple(sorted((int(a), int(b)))) for tri in F for a, b in ((tri[0], tri[1]), (tri[1], tri[2]), (tri[2], tri[0]))} | {tuple(sorted(map(int, e))) for e in l}
out = os.path.join(root, "recon_ours", "ours__nqmat")
if os.path.exists(out):
    raise SystemExit("already staged: " + out)
os.makedirs(os.path.join(out, "original_mat"))
with open(os.path.join(out, "original_mat", "mat_dsframe.ma"), "w") as fo:
    fo.write("%d %d %d\n" % (len(V), len(E), len(F)))
    for p in Vd:
        fo.write("v %.17g %.17g %.17g 0\n" % tuple(p))  # radius not available in the simplified obj (render only needs V, F)
    for a, b in sorted(E):
        fo.write("e %d %d\n" % (a, b))
    for tri in F:
        fo.write("f %d %d %d\n" % tuple(tri))
os.symlink(EXP + "/output_surface.obj", os.path.join(out, "original_mat", "output_surface.obj"))
shutil.copy(EVAL, os.path.join(out, "original_eval.json"))
open(os.path.join(out, "original_mat", "stage_note.txt"), "w").write(
    "ours = %s\ncoarse medial mesh: %s (351 V, 736 F, mapped to the dataset frame, radii set to 0: not in the obj)\n"
    "reconstruction: %s/output_surface.obj (from the 200,011-vertex neural subdivision), eval: %s\n" % (run, COARSE, EXP, EVAL))
print("staged", out, "V", len(V), "E", len(E), "F", len(F), "bbox", Vd.min(0).round(4), Vd.max(0).round(4))

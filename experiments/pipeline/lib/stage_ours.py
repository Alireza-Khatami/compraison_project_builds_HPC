"""Stage our neural result for one pipeline shape so make_manifest.py can add it as the last panel ("Ours").
usage: stage_ours.py ROOT [RUN]   RUN default ovf_top20_L3F6W49_pe8_w30_lr4x_s2p (same config as the 0093 figure)
reads  ngf_budget_nn_run_top_20_shapes/<shape>/{coarse_<shape>.npz, export_ovf_<RUN>/output_surface.obj, eval/eval_ovf_<RUN>.json}
writes ROOT/ours/{mat_dsframe.ma, output_surface.obj (symlink), original_eval.json (copy), ours.json, stage_note.txt}
Nothing is recomputed: surface + eval are the existing neural-run outputs; radii of the coarse .ma are 0 (not in the npz; rendering needs only V,F)."""
import json, os, shutil, sys
import numpy as np
root = sys.argv[1]; run = sys.argv[2] if len(sys.argv) > 2 else "ovf_top20_L3F6W49_pe8_w30_lr4x_s2p"
S = json.load(open(root + "/shape.json"))
N = "/groups/czhang/axk230084/NQMAT/experiments/ngf_budget_nn_run_top_20_shapes"
cand = [x for x in os.listdir(N) if x.startswith(S["name"][:11])]
assert len(cand) == 1, ("expected exactly one neural-run folder", S["name"], cand)
sh = cand[0]; D = f"{N}/{sh}"
npz, surf, ev = f"{D}/coarse_{sh}.npz", f"{D}/export_{run}/output_surface.obj", f"{D}/eval/eval_{run}.json"
for p in (npz, surf, ev):
    assert os.path.isfile(p), ("missing", p)
def objv(p): return np.array([l.split()[1:4] for l in open(p) if l.startswith("v ")], float)
z = np.load(npz, allow_pickle=True); V, F = z["points"].astype(float), z["faces"].astype(int)
assert len(V) == S["TV"] and len(F) == S["TF"], ("coarse mesh does not match the target", len(V), len(F), S["TV"], S["TF"])
gt = objv(S["gt_ds"])
slack = 0.02 * np.linalg.norm(gt.max(0) - gt.min(0))  # 2% of the bbox diagonal (user-approved; a few simplified vertices overshoot by up to 1.6%)
assert (V.min(0) >= gt.min(0) - slack).all() and (V.max(0) <= gt.max(0) + slack).all(), ("coarse mesh outside the input bbox (frame?)", V.min(0), V.max(0), gt.min(0), gt.max(0))
sv = objv(surf)
assert np.abs(sv.min(0) - gt.min(0)).max() < 0.02 and np.abs(sv.max(0) - gt.max(0)).max() < 0.02, ("reconstruction not in the dataset frame", sv.min(0), sv.max(0))
j = json.load(open(ev)); r = j["reconstruction_vs_original_surface"]
assert j.get("normalized") and j["units"].startswith("dataset frame") and "metro_chamfer_rel" in r, "eval json not in the dataset frame / no metro_chamfer_rel"
E = sorted({tuple(sorted((int(a), int(b)))) for t in F for a, b in ((t[0], t[1]), (t[1], t[2]), (t[2], t[0]))})
out = root + "/ours"
assert not os.path.exists(out), ("already staged", out)
os.makedirs(out)
with open(out + "/mat_dsframe.ma", "w") as fo:
    fo.write("%d %d %d\n" % (len(V), len(E), len(F)))
    for p in V: fo.write("v %.9g %.9g %.9g 0\n" % tuple(p))
    for a, b in E: fo.write("e %d %d\n" % (a, b))
    for t in F: fo.write("f %d %d %d\n" % tuple(t))
os.symlink(surf, out + "/output_surface.obj"); shutil.copy(ev, out + "/original_eval.json")
json.dump(dict(run=run, shape=sh, V=len(V), E=len(E), F=len(F), surface=surf, eval=ev, npz=npz), open(out + "/ours.json", "w"), indent=1)
open(out + "/stage_note.txt", "w").write(f"ours = {run}\ncoarse medial mesh: {npz} (dataset frame, radii 0)\nsurface: {surf}\neval (copied, not recomputed, 5M Metro samples like the other methods): {ev}\n")
print("staged", out, "V", len(V), "E", len(E), "F", len(F), "metro_chamfer_rel %.4g" % r["metro_chamfer_rel"])

"""Variant of ref_metrics.original_row WITHOUT the equal-area subdivision (the raw Power Crust MAT is non-manifold: equal_area_refine refuses it).
Same normalisation, same remesh_ma_to_surface.py call minus --equal_area_samples, same surface_stats (Metro) / tangency.
  eval_recon_metro_nosub.py UTILS SCALED_SF.obj RESULT.ma OUT_DIR SC TR0 TR1 TR2"""
import sys, os, json, subprocess
import numpy as np
utils, mesh, ma, out, sc = sys.argv[1:6]
sc = float(sc); tr = np.array(sys.argv[6:9], float)
sys.path[:0] = [utils, os.path.join(utils, "mat_web_viewer")]
import trimesh, eval_nqmat_run, ref_metrics
from export_viewer_data import read_mesh
eval_nqmat_run.SURFACE_BACKEND = "metro"
norm = (-tr / sc, 1.0 / sc)
gt = eval_nqmat_run.normed(trimesh.load(mesh, force="mesh", process=False), norm)
odir = os.path.join(out, "original_mat"); os.makedirs(odir, exist_ok=False)
nma = os.path.join(odir, "mat_dsframe.ma"); surf = os.path.join(odir, "output_surface.obj")
ref_metrics.normalize_ma(ma, nma, norm)
cmd = [sys.executable, os.path.join(utils, "remesh_ma_to_surface.py"), nma, "--out_surface", surf, "--skip_interior"]
print(" ".join(cmd), flush=True)
with open(os.path.join(odir, "log.txt"), "w") as lf:
    subprocess.run(cmd, check=True, stdout=lf, stderr=subprocess.STDOUT)
s, m = read_mesh(surf), read_mesh(os.path.join(odir, "output_medial_mesh.ply"))
recon = trimesh.Trimesh(np.asarray(s["V"], np.float64), s["F"], process=False)
res = {"reconstruction_vs_original_surface": eval_nqmat_run.surface_stats(recon, gt),
       "sphere_tangency": eval_nqmat_run.tangency(gt, np.asarray(m["V"], np.float64), np.asarray(m["R"], np.float64)),
       "note": "no equal-area subdivision (variant)", "ma": ma}
json.dump(res, open(os.path.join(out, "original_eval.json"), "w"), indent=1)
print(json.dumps(res["reconstruction_vs_original_surface"]), flush=True)

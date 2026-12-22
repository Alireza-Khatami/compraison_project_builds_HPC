"""Reconstruct + Metro-evaluate one result .ma with the project's own functions, called as mat_web_viewer/ref_metrics.py main() does for the original MAT:
  ref_metrics.original_row(gt, ma, odir, out_dir, norm)   -> normalise the MAT to the dataset frame, remesh_ma_to_surface.py (200k equal-area, resolution 256,
                                                             skip_interior), eval_nqmat_run.surface_stats (Metro) + tangency, writes out_dir/original_eval.json
  eval_recon_metro.py UTILS SCALED_SF.obj RESULT.ma OUT_DIR SC TR0 TR1 TR2
Dataset frame x' = SC*x + TR of the *_scaled_sf.obj frame, i.e. norm = (centroid, scale) = (-TR/SC, 1/SC) in ref_metrics' (x - c)/s."""
import sys, os
import numpy as np

utils, mesh, ma, out, sc = sys.argv[1:6]
sc = float(sc); tr = np.array(sys.argv[6:9], float)
sys.path[:0] = [utils, os.path.join(utils, "mat_web_viewer")]
import trimesh
import eval_nqmat_run
import ref_metrics

eval_nqmat_run.SURFACE_BACKEND = "metro"
norm = (-tr / sc, 1.0 / sc)
gt = eval_nqmat_run.normed(trimesh.load(mesh, force="mesh", process=False), norm)
os.makedirs(out, exist_ok=False)
ref_metrics.original_row(gt, ma, os.path.join(out, "original_mat"), out, norm)

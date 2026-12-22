#!/bin/bash
# usage (from /groups/czhang/axk230084/source/_build): [ERRMAX=0.003] bash ../experiments/0093/figure/submit_figure_err.sh <ERR_DIR_FIGURE e.g. figure_err1> <name suffix>
# Reconstruction grid coloured by the per-vertex error (distance to the input surface / bbox diagonal), 2 camera styles (persp FOV 14, ortho).
# Needs $R/<ERR_DIR_FIGURE>/err/*.npy from prep_err.sbatch + err_figure.sbatch. New folder per call; old figures are kept.
F=/groups/czhang/axk230084/source/experiments/0093/figure
R=/groups/czhang/axk230084/NQMAT/experiments/mat_methods_0093_20261221
ERRDIR=$R/$1/err; SUF=${2:-1}
export ERRMAX=${ERRMAX:-0.003} SRC=$R/figure_ours_persp/runs.json ERRDIR
export NOTE="Colour: distance of each vertex of the reconstructed surface to the input shape, divided by the input bbox diagonal. Same scale for all panels. V, F: medial mesh; Chamfer: rel. Metro Chamfer (Ours: coarse medial mesh, reconstruction from the network's 200k-vertex prediction)."
for PR in persp ortho; do
  export OUT=$R/figure_err_${PR}$SUF PROJ=$PR PANELS=$R/figure_err_${PR}$SUF/panels FOV=14 LIGHT=0.4
  P=$(sbatch --parsable --export=ALL $F/prep_err.sbatch)
  A=$(sbatch --parsable --export=ALL --dependency=afterok:$P --array=0-15 $F/render_figure.sbatch)
  C=$(NAME=mat_recon_err_0093 KIND=surface NCOLS=8 CAMREF=$R/figure_ours_$PR/panels/camera.json sbatch --parsable --export=ALL --dependency=afterok:$A $F/compose_figure.sbatch)
  echo "$PR: out=$OUT prep=$P render=$A compose=$C"
done

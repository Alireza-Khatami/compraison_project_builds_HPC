#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH -J matgalcomp
#SBATCH -c 2
#SBATCH --mem=8G
#SBATCH -t 00:20:00
# env: ROOTS_LIST; array task k = shape k. Re-composes the medial / reconstruction / error-map grids with 6 columns (page-shaped) into $ROOT/figure_gallery/. Needs figure/ and figure_plain/ panels. Nothing existing is touched.
set -ex
R=$(sed -n "${SLURM_ARRAY_TASK_ID}p" $ROOTS_LIST); F=/groups/czhang/axk230084/source/experiments/0093/figure; PY="/groups/xguo/axk230084/conda/envs/nqmat/bin/python -I $F/compose_figure.py"
O=$R/figure_gallery; test ! -e $O; mkdir -p $O
NOTE="Results are renormalised (except Ours, which is already in the input frame): the whole MAT is uniformly scaled + shifted to the input bbox (a diagnostic, not part of any method); Chamfer = Metro, relative to the input bbox diagonal."
$PY --runs $R/figure/runs.json --ncols 6 --kind medial --img_dir $R/figure/panels --out $O/mat_medial --note "$NOTE"
$PY --runs $R/figure/runs.json --ncols 6 --kind surface --img_dir $R/figure/panels --out $O/mat_recon_errmap --note "$NOTE Error colour: distance to the input surface / bbox diagonal." --err_max 0.003
$PY --runs $R/figure_plain/runs.json --ncols 6 --kind surface --img_dir $R/figure_plain/panels --out $O/mat_recon --note "$NOTE"

#!/bin/bash
#SBATCH -p gpu-preempt
#SBATCH --gres=gpu:1
#SBATCH --exclude=g-08-[02-04]
#SBATCH -J matfig
#SBATCH -c 4
#SBATCH --mem=32G
#SBATCH -t 01:00:00
#SBATCH -o /groups/czhang/axk230084/source/_build/logs/matfig_%A_%a.log
# ARRAY task = one entry of runs.json (index = SLURM_ARRAY_TASK_ID). env: OUT (figure dir), AZ, EL, MARGIN, LIGHT, PROJ (ortho|persp), FOV
set -ex
R=/groups/czhang/axk230084/NQMAT/experiments/mat_methods_0093_20261221
F=/groups/czhang/axk230084/source/experiments/0093/figure
export LD_LIBRARY_PATH=/groups/czhang/axk230084/conda/envs/blender/lib:$LD_LIBRARY_PATH
/groups/czhang/axk230084/conda/envs/blender/bin/python $F/render_mat_blender.py --runs $OUT/runs.json --gt $R/original_ds.obj --out_dir ${PANELS:-$OUT/panels} \
  --index $SLURM_ARRAY_TASK_ID --az ${AZ:-35} --el ${EL:-25} --margin ${MARGIN:-1.12} --light ${LIGHT:-1.0} --proj ${PROJ:-ortho} --fov ${FOV:-14} ${ERRMAX:+--err_max $ERRMAX}

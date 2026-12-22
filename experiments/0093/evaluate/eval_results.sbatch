#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH -J eval0093
#SBATCH -c 4
#SBATCH --mem=16G
#SBATCH -t 00:30:00
#SBATCH -o /groups/czhang/axk230084/source/_build/logs/eval0093_%j.log
set -x
R=/groups/czhang/axk230084/NQMAT/experiments/mat_methods_0093_20261221
M="/groups/xguo/axk230084/data/abc_full_10k/ABC_input(use scaled_sf.obj)/01_00040093_6f8f50d16c8a4ef7abda5aea_trimesh_000/01_00040093_6f8f50d16c8a4ef7abda5aea_trimesh_000_scaled_sf.obj"
/groups/czhang/axk230084/conda/envs/cmp_qmdf/bin/python -I /groups/czhang/axk230084/source/experiments/0093/evaluate/eval_results.py "$M" $R $R/eval_$(date +%H%M%S)

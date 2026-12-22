#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH -J materr
#SBATCH -c 4
#SBATCH --mem=16G
#SBATCH -t 01:00:00
#SBATCH -o /groups/czhang/axk230084/source/_build/logs/materr_%A_%a.log
# ARRAY task = index among the surface-kind runs of $OUT/runs.json. env: OUT
set -ex
R=/groups/czhang/axk230084/NQMAT/experiments/mat_methods_0093_20261221
F=/groups/czhang/axk230084/source/experiments/0093/figure
/groups/xguo/axk230084/conda/envs/nqmat/bin/python -I $F/compute_err.py --runs $OUT/runs.json --gt $R/original_ds.obj --out $OUT/err --index $SLURM_ARRAY_TASK_ID

#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH -J renormruns
#SBATCH -c 1
#SBATCH --mem=2G
#SBATCH -t 00:10:00
#SBATCH -o /groups/czhang/axk230084/source/_build/logs/renormruns_%j.log
# env: OUT
set -ex
R=/groups/czhang/axk230084/NQMAT/experiments/mat_methods_0093_20261221
/groups/xguo/axk230084/conda/envs/nqmat/bin/python -I /groups/czhang/axk230084/source/experiments/0093/figure/make_renorm_runs.py $R $OUT

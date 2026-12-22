#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH -J materrprep
#SBATCH -c 1
#SBATCH --mem=2G
#SBATCH -t 00:10:00
#SBATCH -o /groups/czhang/axk230084/source/_build/logs/materrprep_%j.log
# env: SRC (runs.json with surface entries, e.g. an earlier figure_*/runs.json), OUT, ERRDIR (optional, default OUT/err)
set -ex
/groups/xguo/axk230084/conda/envs/nqmat/bin/python -I /groups/czhang/axk230084/source/experiments/0093/figure/prep_err.py $SRC $OUT $ERRDIR

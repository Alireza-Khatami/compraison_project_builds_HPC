#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH -J matfigprep
#SBATCH -c 1
#SBATCH --mem=4G
#SBATCH -t 00:10:00
#SBATCH -o /groups/czhang/axk230084/source/_build/logs/matfigprep_%j.log
# builds runs.json (V/E/F, Chamfer per run) for the figure; usage: OUT=<dir> [VARIANTS=1] sbatch prep_figure.sbatch
set -ex
R=/groups/czhang/axk230084/NQMAT/experiments/mat_methods_0093_20261221
mkdir -p $OUT
/groups/xguo/axk230084/conda/envs/nqmat/bin/python -I /groups/czhang/axk230084/source/experiments/0093/figure/make_runs.py $R $OUT/runs.json ${VARIANTS:+--variants} ${SURF:+--surfaces}

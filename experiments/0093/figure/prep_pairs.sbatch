#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH -J matpairprep
#SBATCH -c 1
#SBATCH --mem=4G
#SBATCH -t 00:10:00
#SBATCH -o /groups/czhang/axk230084/source/_build/logs/matpairprep_%j.log
# env: OUT, SRCPANELS (panels of an earlier figure with the same camera)
set -ex
R=/groups/czhang/axk230084/NQMAT/experiments/mat_methods_0093_20261221
/groups/xguo/axk230084/conda/envs/nqmat/bin/python -I /groups/czhang/axk230084/source/experiments/0093/figure/make_pairs.py $R $OUT $SRCPANELS ${SURF:+--surfaces}

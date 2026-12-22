#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH -J stageours
#SBATCH -c 1
#SBATCH --mem=4G
#SBATCH -t 00:10:00
#SBATCH -o /groups/czhang/axk230084/source/_build/logs/stageours_%j.log
set -ex
R=/groups/czhang/axk230084/NQMAT/experiments/mat_methods_0093_20261221
/groups/xguo/axk230084/conda/envs/nqmat/bin/python -I /groups/czhang/axk230084/source/experiments/0093/figure/stage_ours.py $R ${RUN:-bud_L3F6W49_pe8_omega30_lr4x_s2p}

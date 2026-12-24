#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH -J pl_ours
#SBATCH -c 1
#SBATCH --mem=4G
#SBATCH -t 00:10:00
# env: ROOTS_LIST (one shape root per line); array task k = line k
R=$(sed -n "${SLURM_ARRAY_TASK_ID}p" $ROOTS_LIST)
/groups/xguo/axk230084/conda/envs/nqmat/bin/python -I /groups/czhang/axk230084/source/experiments/pipeline/lib/stage_ours.py $R

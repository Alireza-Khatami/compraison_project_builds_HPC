#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH -J pl_plainprep
#SBATCH -c 1
#SBATCH --mem=2G
#SBATCH -t 00:05:00
/groups/xguo/axk230084/conda/envs/nqmat/bin/python -I /groups/czhang/axk230084/source/experiments/pipeline/lib/plain_prep.py $ROOTS_LIST $TASKS

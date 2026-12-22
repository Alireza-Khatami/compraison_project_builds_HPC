#!/bin/bash
#SBATCH -p gpu-preempt
#SBATCH --gres=gpu:1
#SBATCH --exclude=g-08-[02-04]
#SBATCH -J ms_c40v60
#SBATCH --time=02:00:00
#SBATCH --cpus-per-task=4
#SBATCH --mem=32G
#SBATCH -o /groups/czhang/axk230084/source/_build/logs/matstruct_cc_%A_%a.log
# MATStruct with the project settings --convex 40 --concave 60, Poisson sweep p in P (array task = index). New tags c40v60_p<P>; the earlier default-threshold runs (55/60) are kept.
P=(5 10 15 20 40)
p=${P[$SLURM_ARRAY_TASK_ID]}
bash /groups/czhang/axk230084/source/experiments/0093/matstruct/run_matstruct.sbatch c40v60_p$p -p $p --convex 40 --concave 60

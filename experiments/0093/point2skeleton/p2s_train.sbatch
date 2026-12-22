#!/bin/bash
#SBATCH -J p2s_train351
#SBATCH --partition=gpu-preempt
#SBATCH --gres=gpu:1
#SBATCH --exclude=g-08-[02-04]
#SBATCH --cpus-per-task=4
#SBATCH --mem=24G
#SBATCH --time=2-00:00:00
#SBATCH --requeue
# Point2Skeleton README training command with --skelpoint_num 351 (all else default). Code unchanged. No resume upstream: a preemption restarts from scratch.
source /groups/czhang/axk230084/source/_build/scripts/common.sh
use_cuda; activate cmp_point2skeleton
T=/groups/czhang/axk230084/NQMAT/experiments/mat_methods_0093_20261221/point2skeleton/train_n${NS:-351}
mkdir -p $T/weights $T/tb $T/log
cd $S/Point2Skeleton/src
echo "start $(date) job $SLURM_JOB_ID node $(hostname)"; nvidia-smi -L
python -u train.py --pc_list_file ../data/data-split/all-train.txt --data_root ../data/pointclouds/ --point_num 2000 --skelpoint_num ${NS:-351} --gpu 0 --save_net_path $T/weights/ --save_log_path $T/tb/ --save_result_path $T/log/ --save_result_iter 20000
rc=$?; echo "end $(date) rc $rc"; exit $rc

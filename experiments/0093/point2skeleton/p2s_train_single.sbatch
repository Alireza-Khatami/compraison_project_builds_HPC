#!/bin/bash
#SBATCH -J p2s_single351
#SBATCH --partition=gpu-preempt
#SBATCH --gres=gpu:1
#SBATCH --exclude=g-08-[02-04]
#SBATCH --cpus-per-task=4
#SBATCH --mem=24G
#SBATCH --time=12:00:00
#SBATCH --requeue
# Point2Skeleton overfit on ONE shape (0093): README train command, --skelpoint_num 351, list = the same id REP times
# (train.py uses batch 4 + drop_last, so >=4 entries are needed; iterations = 80 epochs * REP/4). Code unchanged.
source /groups/czhang/axk230084/source/_build/scripts/common.sh
use_cuda; activate cmp_point2skeleton
REP=${REP:-800}; NS=${NS:-351}
B=/groups/czhang/axk230084/NQMAT/experiments/mat_methods_0093_20261221/point2skeleton
PC=$B/run_4342715/pc
T=$B/train_single_n${NS}_rep$REP
mkdir -p $T/weights $T/tb $T/log
need test -f $PC/m0093.ply
for i in $(seq $REP); do echo m0093; done > $T/list.txt
cd $S/Point2Skeleton/src
echo "start $(date) job $SLURM_JOB_ID node $(hostname) iters=$((80*REP/4))"; nvidia-smi -L
python -u train.py --pc_list_file $T/list.txt --data_root $PC/ --point_num 2000 --skelpoint_num $NS --gpu 0 --save_net_path $T/weights/ --save_log_path $T/tb/ --save_result_path $T/log/ --save_result_iter 2000
rc=$?; echo "end $(date) rc $rc"; exit $rc

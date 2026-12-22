#!/bin/bash
#SBATCH -J p2s_train
#SBATCH --partition=gpu-preempt
#SBATCH --gres=gpu:1
#SBATCH --exclude=g-08-[02-04],g-03-06
#SBATCH --cpus-per-task=4
#SBATCH --mem=24G
#SBATCH --time=12:00:00
#SBATCH --requeue
# Overfit Point2Skeleton on ONE shape: README train command, --skelpoint_num TV, list = the shape REP times (batch 4 + drop_last; iterations = 80*REP/4).
# No resume upstream: a preemption restarts from scratch. Code unchanged.
source /groups/czhang/axk230084/source/_build/scripts/common.sh
use_cuda; activate cmp_point2skeleton
A=$S/experiments/pipeline/adapters/point2skeleton; G=$S/experiments/0093
jget() { python -c "import json,sys;print(json.load(open(sys.argv[1]))[sys.argv[2]])" "$SHAPE_JSON" "$1"; }
IN=$(jget input_obj); NS=$TV; REP=${REP:-800}
[ "$NS" -le 2000 ] || { echo "STEP FAILED: TV=$NS > point_num 2000 (skelpoint_num cannot exceed the point count)"; exit 1; }
W=$ROOT/point2skeleton/work; T=$W/train_n$NS; PC=$W/pc
PYC=$CONDA_ROOT/envs/cmp_coverage_axis/bin/python
rm -rf $T; mkdir -p $T/weights $T/tb $T/log $PC
need $PYC $G/point2skeleton/p2s_prep.py "$IN" $PC shape
for i in $(seq $REP); do echo shape; done > $T/list.txt
cd $S/Point2Skeleton/src
echo "start $(date) job $SLURM_JOB_ID node $(hostname) skelpoint_num=$NS iters=$((80*REP/4))"; nvidia-smi -L
python -u train.py --pc_list_file $T/list.txt --data_root $PC/ --point_num 2000 --skelpoint_num $NS --gpu 0 --save_net_path $T/weights/ --save_log_path $T/tb/ --save_result_path $T/log/ --save_result_iter 2000
rc=$?; echo "end $(date) rc $rc"
[ $rc -eq 0 ] || exit $rc
need test -s $T/weights/weights-skelpoint.pth; need test -s $T/weights/weights-gae.pth

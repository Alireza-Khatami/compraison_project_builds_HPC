#!/bin/bash
#SBATCH -J p2s_infer
#SBATCH --partition=gpu-preempt
#SBATCH --gres=gpu:1
#SBATCH --exclude=g-08-[02-04],g-03-06
#SBATCH --cpus-per-task=4
#SBATCH --mem=16G
#SBATCH --time=00:40:00
#SBATCH --requeue
# Inference with the per-shape weights, .ma conversion, map back to the input frame, candidate files.
source /groups/czhang/axk230084/source/_build/scripts/common.sh
use_cuda; activate cmp_point2skeleton
A=$S/experiments/pipeline/adapters/point2skeleton; G=$S/experiments/0093
jget() { python -c "import json,sys;print(json.load(open(sys.argv[1]))[sys.argv[2]])" "$SHAPE_JSON" "$1"; }
IN=$(jget input_obj); NS=$TV; REP=${REP:-800}
W=$ROOT/point2skeleton/work; T=$W/train_n$NS; PC=$W/pc; RS=$W/infer_n$NS; C=$ROOT/point2skeleton/cand/n$NS
PYC=$CONDA_ROOT/envs/cmp_coverage_axis/bin/python
need test -f $T/weights/weights-skelpoint.pth; need test -f $T/weights/weights-gae.pth; need test -f $PC/shape.ply
rm -rf $RS $C; mkdir -p $RS $C
cd $S/Point2Skeleton/src
need python test.py --pc_list_file $PC/list.txt --data_root $PC/ --point_num 2000 --skelpoint_num $NS --gpu 0 --load_skelnet_path $T/weights/weights-skelpoint.pth --load_gae_path $T/weights/weights-gae.pth --save_result_path $RS/
ls $RS
need test -f $RS/0_center.off
need $PYC $G/point2skeleton/p2s_to_ma.py $RS 0 $RS/norm.ma
need $PYC $G/common/maback.py $RS/norm.ma $PC/xform.json $C/result.ma
need $PYC $A/write_json.py $C/result.ma "$IN" "$SHAPE_JSON" \
  "python train.py --pc_list_file <shape x$REP> --point_num 2000 --skelpoint_num $NS (README defaults, $((80*REP/4)) iterations) ; python test.py --skelpoint_num $NS with those weights ; p2s_to_ma.py + maback.py" \
  "Per-shape Point2Skeleton overfit (input = 2000-point surface sample, bbox-centred, max half-extent 1; seed 0). Radii = mean sphere radius from Point2Skeleton. Mapped back to the input frame. Edges = standalone links + face edges."
head -n 1 $C/result.ma; cat $C/result.json

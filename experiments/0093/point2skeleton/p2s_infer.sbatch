#!/bin/bash
#SBATCH -J p2s_infer351
#SBATCH --partition=gpu-preempt
#SBATCH --gres=gpu:1
#SBATCH --exclude=g-08-[02-04]
#SBATCH --cpus-per-task=4
#SBATCH --mem=16G
#SBATCH --time=00:40:00
# Point2Skeleton with the weights trained at --skelpoint_num $NS on a 2000-point sample of 0093 -> result_n$NS.ma
source /groups/czhang/axk230084/source/_build/scripts/common.sh
use_cuda; activate cmp_point2skeleton
NS=${NS:-351}
G=$S/experiments/0093
B=/groups/czhang/axk230084/NQMAT/experiments/mat_methods_0093_20261221/point2skeleton
T=${TRAIN_DIR:-$B/train_n$NS}; R=$B/infer_n${NS}_${SLURM_JOB_ID}
IN="/groups/xguo/axk230084/data/abc_full_10k/ABC_input(use scaled_sf.obj)/01_00040093_6f8f50d16c8a4ef7abda5aea_trimesh_000/01_00040093_6f8f50d16c8a4ef7abda5aea_trimesh_000_scaled_sf.obj"
PYC=$CONDA_ROOT/envs/cmp_coverage_axis/bin/python
need test -f $T/weights/weights-skelpoint.pth; need test -f $T/weights/weights-gae.pth
mkdir -p $R/pc; cd $R
need $PYC $G/point2skeleton/p2s_prep.py "$IN" $R/pc m0093
cd $S/Point2Skeleton/src
need python test.py --pc_list_file $R/pc/list.txt --data_root $R/pc/ --point_num 2000 --skelpoint_num $NS --gpu 0 --load_skelnet_path $T/weights/weights-skelpoint.pth --load_gae_path $T/weights/weights-gae.pth --save_result_path $R/res/
ls $R/res
need test -f $R/res/0_center.off
need $PYC $G/point2skeleton/p2s_to_ma.py $R/res 0 $R/res/norm.ma
need $PYC $G/common/maback.py $R/res/norm.ma $R/pc/xform.json $R/result_n$NS.ma
head -n 1 $R/result_n$NS.ma

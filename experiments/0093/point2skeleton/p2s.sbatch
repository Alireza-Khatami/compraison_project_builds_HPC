#!/bin/bash
#SBATCH -J p2s0093
#SBATCH --partition=gpu-preempt
#SBATCH --gres=gpu:1
#SBATCH --cpus-per-task=4
#SBATCH --mem=16G
#SBATCH --time=00:40:00
# Point2Skeleton (pretrained weights) on a 2000-point sample of 0093; skelpoint_num sweep. Code unchanged.
source /groups/czhang/axk230084/source/_build/scripts/common.sh
use_cuda; activate cmp_point2skeleton
G=$S/experiments/0093
R=/groups/czhang/axk230084/NQMAT/experiments/mat_methods_0093_20261221/point2skeleton/run_${SLURM_JOB_ID}
IN="/groups/xguo/axk230084/data/abc_full_10k/ABC_input(use scaled_sf.obj)/01_00040093_6f8f50d16c8a4ef7abda5aea_trimesh_000/01_00040093_6f8f50d16c8a4ef7abda5aea_trimesh_000_scaled_sf.obj"
PYC=$CONDA_ROOT/envs/cmp_coverage_axis/bin/python
mkdir -p $R/pc; cd $R
need $PYC $G/point2skeleton/p2s_prep.py "$IN" $R/pc m0093
cd $S/Point2Skeleton/src
for N in ${NS:-100 351 350 200}; do
  echo "##### skelpoint_num $N"
  python test.py --pc_list_file $R/pc/list.txt --data_root $R/pc/ --point_num 2000 --skelpoint_num $N --gpu 0 --load_skelnet_path ../weights/weights-skelpoint.pth --load_gae_path ../weights/weights-gae.pth --save_result_path $R/res_$N/ 2>&1 | tail -n 8
  ls $R/res_$N | head -8
  [ -f $R/res_$N/0_center.off ] && $PYC $G/point2skeleton/p2s_to_ma.py $R/res_$N 0 $R/res_$N/norm.ma && $PYC $G/common/maback.py $R/res_$N/norm.ma $R/pc/xform.json $R/res_$N/result.ma
done

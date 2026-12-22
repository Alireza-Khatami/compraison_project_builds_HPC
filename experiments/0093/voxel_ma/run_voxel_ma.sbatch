#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH --time=02:00:00
#SBATCH --cpus-per-task=4
#SBATCH --mem=32G
# usage: sbatch run_voxel_ma.sbatch TAG MESH.off N TT_LIST   (outputs <root>/voxel_ma/<TAG>/)
source /groups/czhang/axk230084/source/_build/scripts/common.sh
TAG=$1; MESH=$2; N=$3; TT=$4
R=/groups/czhang/axk230084/NQMAT/experiments/mat_methods_0093_20261221
O=$R/voxel_ma/$TAG; mkdir -p $O; cd $O
E=/groups/czhang/axk230084/source/experiments/0093/voxel_ma
activate cmp_coverage_axis
python -I $E/voxelize_mrc.py $MESH vol.mrc $N
conda deactivate
VC=/groups/czhang/axk230084/source/voxel_ma/bazel-bin/main_voroUtility
cp /groups/czhang/axk230084/source/voxel_ma/cycle8.txt . || exit 3
set -x
time $VC -md=vol2ma vol.mrc $O/vc.ply -tt=$TT -fullOrPruned=0 -outToDotma=true
ls -la

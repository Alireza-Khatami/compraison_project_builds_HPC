#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH --time=02:00:00
#SBATCH --cpus-per-task=4
#SBATCH --mem=32G
# usage: sbatch run_qmat.sbatch TAG MESH.off TARGET   (outputs in <root>/qmat/<TAG>/)
source /groups/czhang/axk230084/source/_build/scripts/common.sh
TAG=$1; MESH=$2; TARGET=$3
R=/groups/czhang/axk230084/NQMAT/experiments/mat_methods_0093_20261221
O=$R/qmat/$TAG; mkdir -p $O; cd $O
cp $MESH mesh.off
CLI=/groups/czhang/axk230084/source/non_github/qmat_build/qmat_cli
set -x
time $CLI mesh.off --target $TARGET
ls -la

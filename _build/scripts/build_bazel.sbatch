#!/bin/bash
#SBATCH --time=03:00:00
#SBATCH --cpus-per-task=8
#SBATCH --mem=32G
source /groups/czhang/axk230084/source/_build/scripts/common.sh
use_gcc9; activate cmp_bazel
cd $S/voxel_ma || exit 1
git rev-parse HEAD; git submodule status
set -x
need bazel build -c opt --spawn_strategy=local //:main_voroUtility
ls -la bazel-bin/ | head
echo "BUILD voxel_ma OK"

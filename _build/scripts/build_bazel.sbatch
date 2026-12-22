#!/bin/bash
#SBATCH --time=03:00:00
#SBATCH --cpus-per-task=8
#SBATCH --mem=32G
source /groups/czhang/axk230084/source/_build/scripts/common.sh
use_gcc9; activate cmp_bazel
cd $S/voxel_ma || exit 1
git rev-parse HEAD; git submodule status
set -x
need bazel --install_base=/groups/czhang/axk230084/bazel_install --output_user_root=/groups/czhang/axk230084/bazel_out clean
need bazel --install_base=/groups/czhang/axk230084/bazel_install --output_user_root=/groups/czhang/axk230084/bazel_out build -c opt --repo_env=CC=$S/_build/shims/gcc-no-framework --repo_env=CPATH=$S/_build/compat_gl --noexperimental_collect_local_action_metrics --jobs=4 --copt=-fpermissive --action_env=CPATH=$S/_build/compat_gl --action_env=LIBRARY_PATH=$CONDA_ROOT/envs/cmp_cxx/lib --linkopt=-Wl,-rpath,$CONDA_ROOT/envs/cmp_cxx/lib --incompatible_use_platforms_repo_for_constraints=false --distdir=/groups/czhang/axk230084/bazel_distdir --keep_going --spawn_strategy=local //:main_voroUtility
ls -la bazel-bin/ | head
echo "BUILD voxel_ma OK"

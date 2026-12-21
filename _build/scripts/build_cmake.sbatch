#!/bin/bash
#SBATCH --time=04:00:00
#SBATCH --cpus-per-task=8
#SBATCH --mem=32G
# usage: sbatch -p <cpu-preempt|gpu-preempt [--gres=gpu:1]> -o logs/build_NAME_%j.log build_cmake.sbatch NAME ENV [cuda]
source /groups/czhang/axk230084/source/_build/scripts/common.sh
P=$1; E=$2; CUDA=${3:-}
use_gcc9; [ "$CUDA" = cuda ] && use_cuda
activate $E
echo "cmake: $(cmake --version | head -1)  gcc: $($CC --version | head -1)  CONDA_PREFIX=$CONDA_PREFIX"
export CMAKE_PREFIX_PATH=$CONDA_PREFIX
export LIBRARY_PATH=$CONDA_PREFIX/lib:${LIBRARY_PATH:-}
export LD_LIBRARY_PATH=$CONDA_PREFIX/lib:$LD_LIBRARY_PATH
cd $S/$P || exit 1
git rev-parse HEAD; git status --short | head
mkdir -p build && cd build
set -x
EXTRA=""
[ "$CUDA" = cuda ] && EXTRA="-DCMAKE_CUDA_HOST_COMPILER=$CC"
need cmake .. -DCMAKE_PREFIX_PATH=$CONDA_PREFIX -DCMAKE_C_COMPILER=$CC -DCMAKE_CXX_COMPILER=$CXX $EXTRA
need make -j${SLURM_CPUS_PER_TASK:-8}
set +x
echo "--- built binaries"; find . -maxdepth 3 -type f -perm -u+x ! -name "*.so*" ! -name "*.sh" ! -name "*.pl" ! -path "./CMakeFiles/*" ! -path "./_deps/*" -newer ../CMakeLists.txt | head -20
git -C $S/$P status --short | head -20
echo "BUILD $P OK"

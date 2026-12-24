#!/bin/bash
#SBATCH --time=02:00:00
#SBATCH --cpus-per-task=8
#SBATCH --mem=32G
source /groups/czhang/axk230084/source/_build/scripts/common.sh
use_gcc9; activate cmp_qmat
CG=$CONDA_ROOT/envs/cmp_cgal413
export CMAKE_PREFIX_PATH=$CG:$CONDA_PREFIX CPATH=$CG/include:$CONDA_PREFIX/include/eigen3 LIBRARY_PATH=$CG/lib:$CONDA_PREFIX/lib LD_LIBRARY_PATH=$CG/lib:$CONDA_PREFIX/lib:$LD_LIBRARY_PATH
B=$S/non_github/qmat_build_split; rm -rf $B; mkdir -p $B && cd $B
set -x
need cmake $S/_build/extra/qmat -DQSRC=$S/non_github/qmat_src/qmat_x64/qmat -DCOMPAT=$S/_build/compat -DCMAKE_BUILD_TYPE=Release -DCMAKE_EXE_LINKER_FLAGS="-L$CONDA_PREFIX/lib -Wl,-rpath,$CONDA_PREFIX/lib -Wl,-rpath,$CG/lib" -DCMAKE_CXX_FLAGS="-DTRUE=1 -DFALSE=0" -DCMAKE_C_COMPILER=$CC -DCMAKE_CXX_COMPILER=$CXX
need make -j8 qmat_split_cli
ls -la qmat_split_cli
echo "BUILD qmat_cli OK"

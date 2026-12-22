#!/bin/bash
#SBATCH --time=01:30:00
#SBATCH --cpus-per-task=8
#SBATCH --mem=32G
source /groups/czhang/axk230084/source/_build/scripts/common.sh
use_gcc9; activate cmp_coverage_axis
set -x
need pip install -r $S/Coverage_Axis/requirements.txt
python -c "import torch,trimesh,scipy;print(torch.__version__,torch.cuda.is_available())"
# QMAT submodule (C++) with the shared cxx env
conda deactivate; activate cmp_cxx
export CMAKE_PREFIX_PATH=$CONDA_PREFIX LIBRARY_PATH=$CONDA_PREFIX/lib CPATH=$CONDA_PREFIX/include:$CONDA_PREFIX/include/eigen3 LD_LIBRARY_PATH=$CONDA_PREFIX/lib:${LD_LIBRARY_PATH:-}
cd $S/Coverage_Axis/skel_connection/QMAT && mkdir -p build && cd build
need cmake -DCMAKE_BUILD_TYPE=Release -DCMAKE_PREFIX_PATH=$CONDA_PREFIX -DCMAKE_C_COMPILER=$CC -DCMAKE_CXX_COMPILER=$CXX ..
need make -j8
ls -la QMAT
git -C $S/Coverage_Axis status --short | head
echo "BUILD Coverage_Axis OK"

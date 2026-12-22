#!/bin/bash
#SBATCH --time=04:00:00
#SBATCH --cpus-per-task=8
#SBATCH --mem=32G
source /groups/czhang/axk230084/source/_build/scripts/common.sh
use_gcc9; use_cuda; activate cmp_qmdf
set -x
pip show torch 2>/dev/null | grep -q "^Version: 2.2.0" || need pip install torch==2.2.0 torchvision==0.17.0 --index-url https://download.pytorch.org/whl/cu118
need pip install -r $S/_build/envs/qmdf_requirements_clean.txt
# no prebuilt wheel reachable (fbaipublicfiles index returns 403, not on PyPI): build the pinned tag from source
export CXX=$S/_build/shims/g++-c17 NVCC_FLAGS="-std=c++17" FORCE_CUDA=1 TORCH_CUDA_ARCH_LIST="7.5;8.0;8.6" MAX_JOBS=8
need pip install --no-build-isolation "git+https://github.com/facebookresearch/pytorch3d.git@v0.7.4"
export CMAKE_PREFIX_PATH=$CONDA_PREFIX LD_LIBRARY_PATH=$CONDA_PREFIX/lib:$LD_LIBRARY_PATH
cd $S/QMDF/DCUDF/PowerDiagram && mkdir -p build && cd build
need cmake .. -DCMAKE_PREFIX_PATH=$CONDA_PREFIX -DCMAKE_C_COMPILER=$CC -DCMAKE_CXX_COMPILER=$CXX
need make -j8
python -c "import torch;print(torch.__version__,torch.cuda.is_available())"
git -C $S/QMDF status --short | head
echo "BUILD QMDF OK"

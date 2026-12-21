#!/bin/bash
#SBATCH --time=02:00:00
#SBATCH --cpus-per-task=8
#SBATCH --mem=32G
source /groups/czhang/axk230084/source/_build/scripts/common.sh
use_gcc9; use_cuda; activate cmp_qmdf
set -x
need pip install torch==2.2.0 torchvision==0.17.0 --index-url https://download.pytorch.org/whl/cu118
need pip install -r $S/_build/envs/qmdf_requirements_clean.txt
need pip install pytorch3d==0.7.4 -f https://dl.fbaipublicfiles.com/pytorch3d/packaging/wheels/py39_cu118_pyt220/download.html
export CMAKE_PREFIX_PATH=$CONDA_PREFIX LD_LIBRARY_PATH=$CONDA_PREFIX/lib:$LD_LIBRARY_PATH
cd $S/QMDF/DCUDF/PowerDiagram && mkdir -p build && cd build
need cmake .. -DCMAKE_PREFIX_PATH=$CONDA_PREFIX -DCMAKE_C_COMPILER=$CC -DCMAKE_CXX_COMPILER=$CXX
need make -j8
python -c "import torch;print(torch.__version__,torch.cuda.is_available())"
git -C $S/QMDF status --short | head
echo "BUILD QMDF OK"

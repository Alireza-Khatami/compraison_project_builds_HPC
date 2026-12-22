#!/bin/bash
#SBATCH --time=02:00:00
#SBATCH --cpus-per-task=8
#SBATCH --mem=32G
source /groups/czhang/axk230084/source/_build/scripts/common.sh
use_gcc9; use_cuda; activate cmp_point2skeleton
set -x
python -V
need pip install -r $S/Point2Skeleton/requirements.txt
python -c "import torch;print(torch.__version__, torch.version.cuda, torch.cuda.is_available())"
export TORCH_CUDA_ARCH_LIST="7.0+PTX"
cd $S/Point2Skeleton/src/pointnet2
need python setup.py build_ext --inplace
ls -la *.so build 2>&1 | head
git -C $S/Point2Skeleton status --short | head
echo "BUILD Point2Skeleton OK"

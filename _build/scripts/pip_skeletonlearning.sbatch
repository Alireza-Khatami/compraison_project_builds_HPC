#!/bin/bash
#SBATCH --time=01:30:00
#SBATCH --cpus-per-task=4
#SBATCH --mem=16G
source /groups/czhang/axk230084/source/_build/scripts/common.sh
activate cmp_skeletonlearning
set -x
need pip install bpy gudhi matplotlib numpy PyGEL3D scipy tabulate
need pip install torch torchvision torchaudio --index-url https://download.pytorch.org/whl/cu118
python -c "import torch,gudhi,scipy,tabulate,bpy;from PyGEL3D import gel;print(\"torch\",torch.__version__,\"cuda avail\",torch.cuda.is_available())"
cd $S/SkeletonLearning && git status --short | head
echo "BUILD SkeletonLearning OK"

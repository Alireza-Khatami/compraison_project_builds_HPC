#!/bin/bash
#SBATCH --time=00:45:00
#SBATCH --cpus-per-task=4
#SBATCH --mem=24G
# Smoke test: pretrained weights on the shipped test list (README: cd src; python test.py with defaults)
source /groups/czhang/axk230084/source/_build/scripts/common.sh
use_gcc9; use_cuda; activate cmp_point2skeleton
export LD_LIBRARY_PATH=$CUDA_HOME/lib64:$LD_LIBRARY_PATH
cd $S/Point2Skeleton/src
set -x
python -c "import torch;print(torch.__version__, torch.cuda.is_available())"
python test.py --gpu 0 --save_result_path ../results_smoke_$SLURM_JOB_ID/ 2>&1 | tail -n 40
ls ../results_smoke_$SLURM_JOB_ID | head

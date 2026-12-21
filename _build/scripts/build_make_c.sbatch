#!/bin/bash
#SBATCH --time=00:30:00
#SBATCH --cpus-per-task=2
#SBATCH --mem=4G
source /groups/czhang/axk230084/source/_build/scripts/common.sh
use_gcc9
cd $S/non_github/powercrust_src || exit 1
set -x
need make
ls -la powercrust simplify orient
echo "BUILD powercrust OK"

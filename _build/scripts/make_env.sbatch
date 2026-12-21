#!/bin/bash
#SBATCH --time=02:00:00
#SBATCH --cpus-per-task=4
#SBATCH --mem=16G
# usage: sbatch -p cpu-preempt -o logs/env_NAME_%j.log make_env.sbatch NAME
source /groups/czhang/axk230084/source/_build/scripts/common.sh
N=$1
Y=$S/_build/envs/$N.yml
set -x
if [ -d $CONDA_ROOT/envs/$N ]; then echo "env exists, updating"; need $CONDA_ROOT/bin/mamba env update -y -p $CONDA_ROOT/envs/$N -f $Y --prune; else need $CONDA_ROOT/bin/mamba env create -y -p $CONDA_ROOT/envs/$N -f $Y; fi
conda activate $CONDA_ROOT/envs/$N; conda list | head -80
echo "ENV $N OK"

#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH -J sc_prep
#SBATCH -c 1
#SBATCH --mem=4G
#SBATCH -t 00:20:00
# env: ROOT. Picks every generator's densest candidate as the input of the simplifiers (prepare_inputs.py).
source /groups/czhang/axk230084/source/experiments/simplify_compare/common_min.sh
set -ex
/groups/xguo/axk230084/conda/envs/nqmat/bin/python -I /groups/czhang/axk230084/source/experiments/simplify_compare/prepare_inputs.py $ROOT

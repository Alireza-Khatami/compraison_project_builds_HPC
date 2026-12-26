#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH --time=00:10:00
#SBATCH -c 1
#SBATCH --mem=4G
source /groups/czhang/axk230084/source/experiments/simplify_compare/best_input/common_bi.sh
need $PYJ -I $HERE/select_best_input.py $ROOT

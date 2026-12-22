#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH --time=00:20:00
#SBATCH --cpus-per-task=2
#SBATCH --mem=8G
source /groups/czhang/axk230084/source/_build/scripts/common.sh
activate cmp_skeletonlearning
python -I /groups/czhang/axk230084/source/experiments/0093/common/prep_inputs_A.py /groups/czhang/axk230084/NQMAT/experiments/mat_methods_0093_20261221/_inputs_A

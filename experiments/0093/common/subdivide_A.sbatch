#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH --time=00:20:00
#SBATCH --mem=8G
source /groups/czhang/axk230084/source/_build/scripts/common.sh
activate cmp_coverage_axis
I=/groups/czhang/axk230084/NQMAT/experiments/mat_methods_0093_20261221/_inputs_A
for k in 2 3; do python -I /groups/czhang/axk230084/source/experiments/0093/common/subdivide_off.py $I/sf.off $I/sf_sub$k.off $k; done

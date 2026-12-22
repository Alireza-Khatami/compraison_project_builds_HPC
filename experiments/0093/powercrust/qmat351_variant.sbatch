#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH --time=01:00:00
#SBATCH --mem=32G
# NOT part of Power Crust: Q-MAT (qmat_cli --target 351) applied to the native power shape, to compare at equal budget.
source /groups/czhang/axk230084/source/_build/scripts/common.sh
R=/groups/czhang/axk230084/NQMAT/experiments/mat_methods_0093_20261221
O=$R/powercrust/qmat351_variant; mkdir -p $O; cd $O
cp $R/_inputs_A/sf.off mesh.off; cp $R/powercrust/poisson_pipe2/native.ma mesh.ma
set -x
/groups/czhang/axk230084/source/non_github/qmat_build/qmat_cli mesh.off --target 351
ls -la

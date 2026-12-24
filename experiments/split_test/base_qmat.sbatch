#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH -J split_base_qm
#SBATCH -c 4
#SBATCH --mem=64G
#SBATCH -t 08:00:00
# Baseline: the UNMODIFIED combined qmat_cli (computes the initial .ma, then simplifies), run twice per shape.
# array task k: shape = k/2, repeat = k%2. env: WORK
source /groups/czhang/axk230084/source/_build/scripts/common.sh
set -ex
T=/groups/czhang/axk230084/source/experiments/split_test
K=$SLURM_ARRAY_TASK_ID; L=$((K/2+1)); R=$((K%2))
IFS=$'\t' read -r ID KIND IN TV FLAG < <(sed -n "${L}p" $T/shapes.tsv)
O=$WORK/base/qmat/$ID/run$R; rm -rf $O; mkdir -p $O; cd $O
/groups/xguo/axk230084/conda/envs/nqmat/bin/python -I $T/obj_to_off.py "$IN" $O/mesh.off
$S/non_github/qmat_build/qmat_cli mesh.off --target $TV 2>&1 | tee run.log | tail -n 5
ls $O; md5sum $O/mesh.ma $O/mesh.ma___v_*.ma

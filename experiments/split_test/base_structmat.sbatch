#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH -J split_base_sm
#SBATCH -c 8
#SBATCH --mem=48G
#SBATCH -t 06:00:00
# Baseline: the UNMODIFIED combined Structural MAT binary, run twice per shape, to see whether its output is byte-reproducible.
# array task k: shape = k/2 (line of shapes.tsv), repeat = k%2. env: WORK (output root)
set -ex
T=/groups/czhang/axk230084/source/experiments/split_test
K=$SLURM_ARRAY_TASK_ID; L=$((K/2+1)); R=$((K%2))
IFS=$'\t' read -r ID KIND IN TV FLAG < <(sed -n "${L}p" $T/shapes.tsv)
O=$WORK/base/structmat/$ID/run$R; rm -rf $O; mkdir -p $O
export OMP_NUM_THREADS=8
/groups/xguo/axk230084/src/structural-mat/build-headless/structural_mat --input "$IN" --output $O/out.obj $FLAG --target-vertices $TV 2>&1 | tee $O/run.log | tail -n 5
test -s $O/out.obj; md5sum $O/out.obj

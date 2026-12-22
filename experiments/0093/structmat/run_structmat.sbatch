#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH -J structmat
#SBATCH -c 8
#SBATCH --mem=32G
#SBATCH -t 04:00:00
#SBATCH -o /groups/czhang/axk230084/source/_build/logs/structmat_%j.log
# usage: sbatch run_structmat.sbatch INPUT_SURFACE.obj TARGET_VERTICES OUT_DIR
# Structural MAT (the user fork /groups/xguo/axk230084/src/structural-mat, headless build), defaults otherwise (--cad, 50000 samples, sigma 45). Output -> OUT_DIR/result.ma in the input frame.
set -ex
IN=$1; NV=$2; OUT=$3; mkdir -p $OUT
BIN=/groups/xguo/axk230084/src/structural-mat/build-headless/structural_mat
export OMP_NUM_THREADS=8
$BIN --input "$IN" --output $OUT/structmat_raw.obj --target-vertices $NV 2>&1 | tail -n 40
test -s $OUT/structmat_raw.obj
/groups/xguo/axk230084/conda/envs/nqmat/bin/python -I /groups/czhang/axk230084/source/experiments/0093/structmat/structmat_to_ma.py $OUT/structmat_raw.obj "$IN" $OUT/result.ma $OUT/result.json

#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH -J pl_structmat
#SBATCH -c 8
#SBATCH --mem=32G
#SBATCH -t 04:00:00
# env: SHAPE_JSON ROOT TV. Output frame = input frame (obj is normalised: bbox centred, longest side 1); radius = distance to the input surface.
set -ex
PYJ=/groups/xguo/axk230084/conda/envs/nqmat/bin/python
IN=$($PYJ -I -c "import json;print(json.load(open('$SHAPE_JSON'))['input_obj'])")
OUT=$ROOT/structmat/cand/tv$TV; mkdir -p $OUT
BIN=/groups/xguo/axk230084/src/structural-mat/build-headless/structural_mat
export OMP_NUM_THREADS=8
$BIN --input "$IN" --output $OUT/structmat_raw.obj --target-vertices $TV 2>&1 | tail -n 40
test -s $OUT/structmat_raw.obj
$PYJ -I /groups/czhang/axk230084/source/experiments/pipeline/adapters/structmat/structmat_to_ma.py $OUT/structmat_raw.obj "$IN" $OUT/result.ma $OUT/result.json

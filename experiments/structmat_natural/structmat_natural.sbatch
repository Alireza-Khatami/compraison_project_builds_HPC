#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH -J structmat_nat
#SBATCH -c 8
#SBATCH --mem=48G
#SBATCH -t 06:00:00
# Structural MAT on the natural shapes, simplified to TV vertices (default 4000). One array task per shape.
# usage: sbatch --array=0-12 -o <log>_%A_%a.log structmat_natural.sbatch    env: OUT (new output root), TV (default 4000)
set -ex
SHAPES=(bear bug chair dolphin fertility hand neptune pig plane seahorse spider teapot venus)
SH=${SHAPES[$SLURM_ARRAY_TASK_ID]}; TV=${TV:-4000}
: "${OUT:?}"
IN=/scratch/ganymede2/axk230084/nqmat/voronoi_prune/vrelax_20261216/$SH/data/$SH/${SH}_scaled_sf.obj
test -s "$IN"
PYJ=/groups/xguo/axk230084/conda/envs/nqmat/bin/python
BIN=/groups/xguo/axk230084/src/structural-mat/build-headless/structural_mat
CONV=/groups/czhang/axk230084/source/experiments/pipeline/adapters/structmat/structmat_to_ma.py
D=$OUT/$SH; mkdir -p $D
export OMP_NUM_THREADS=8
$BIN --input "$IN" --output $D/structmat_raw.obj --organic --target-vertices $TV 2>&1 | tee $D/structmat.log | tail -n 30
test -s $D/structmat_raw.obj
$PYJ -I $CONV $D/structmat_raw.obj "$IN" $D/result.ma $D/result.json
head -n 1 $D/result.ma

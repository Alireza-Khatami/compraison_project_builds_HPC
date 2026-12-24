#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH -J ours_simp_nc
#SBATCH -c 8
#SBATCH --mem=64G
#SBATCH -t 06:00:00
# Our pipeline's simplification (stage 1: c2f_preprocess.run_collapse_viz = collapse_viz_bin, validity checks OFF (face flip, skinny triangle, UV) and no struct gate) on the Structural MAT results.
# usage: sbatch --array=0-12 -o <log>_%A_%a.log simplify_ours.sbatch    env: OUT (structmat_natural root)
set -ex
SHAPES=(bear bug chair dolphin fertility hand neptune pig plane seahorse spider teapot venus)
SH=${SHAPES[$SLURM_ARRAY_TASK_ID]}; : "${OUT:?}"
PYJ=/groups/xguo/axk230084/conda/envs/nqmat/bin/python
U=/groups/xguo/axk230084/src/Neural-QMAT/utils
D=$OUT/$SH/ours_simplify_nocheck; test ! -e $D || { echo "exists: $D"; exit 2; }
mkdir -p $D
# Structural MAT obj (normalised = input frame) -> v/f only (the collapse binary works on the triangle mesh; wire edges are dropped)
awk '$1=="v"||$1=="f"' $OUT/$SH/structmat_raw.obj > $D/${SH}_structmat4000.obj
head -n 3 $D/${SH}_structmat4000.obj; grep -c "^v " $D/${SH}_structmat4000.obj; grep -c "^f " $D/${SH}_structmat4000.obj
$PYJ - <<PY
import sys; sys.path.insert(0, "$U")
import c2f_preprocess as C
b = C.run_collapse_viz(mesh_path="$D/${SH}_structmat4000.obj", output_dir="$D/c2f", matstruct_path=None, validity_checks=False, mat_struct_check=False)
print("bundle", b)
PY
ls $D/c2f

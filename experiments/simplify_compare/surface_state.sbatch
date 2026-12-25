#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH -J sc_surf
#SBATCH -c 8
#SBATCH --mem=48G
#SBATCH -t 04:00:00
# env: ROOT (STRUCTMAT_FLAG optional: --organic for natural shapes; default is the program's cad default). Runs the UNMODIFIED Structural MAT generate stage once per shape:
# its samples, surface Voronoi regions and feature flags are what make_state.py reuses for every generator's mesh (they belong to the surface).
source /groups/czhang/axk230084/source/experiments/simplify_compare/common.sh
set -ex
O=$SC/_structmat_surface; mkdir -p $O
export OMP_NUM_THREADS=8
$SMSPLIT --stage generate --state $O/surface.state --input "$IN" ${STRUCTMAT_FLAG:-} > $O/generate.log 2>&1 || { tail -n 30 $O/generate.log; exit 1; }
ls -la $O/surface.state; tail -n 3 $O/generate.log

#!/bin/bash
# usage: bash run_shape.sh SHAPE_ROOT      (SHAPE_ROOT = .../cad17_20261222/<shape>_V<TV>_F<TF>; login node: only sbatch)
# Whole simplification comparison for one shape: inputs -> surface state -> Q-MAT and Structural MAT arrays -> evaluation -> figures (chain.sbatch / chain2.sbatch / chain3.sbatch submit the dependent steps with exact array sizes).
# env STRUCTMAT_FLAG: --organic for natural shapes (default: the program's cad default).
set -e; H=/groups/czhang/axk230084/source/experiments/simplify_compare; L=/groups/czhang/axk230084/source/_build/logs
export ROOT=${1%/}; test -f $ROOT/shape.json || { echo "no shape.json in $ROOT"; exit 1; }
mkdir -p $ROOT/${SC_NAME:-simplify_compare}   # env SC_NAME / USE_BEST_INPUT=1 pass through (sbatch --export=ALL)
P=$(sbatch --parsable --export=ALL -o $L/sc_prep_%j.log $H/prepare_inputs.sbatch)
G=$(sbatch --parsable --export=ALL --dependency=afterok:$P -o $L/sc_surf_%j.log $H/surface_state.sbatch)
C=$(sbatch --parsable --export=ALL --dependency=afterok:$P:$G -o $L/sc_chain_%j.log $H/chain.sbatch)
echo "$(basename $ROOT): prep=$P surface=$G chain=$C"

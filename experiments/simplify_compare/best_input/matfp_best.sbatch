#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH --time=04:00:00
#SBATCH --cpus-per-task=4
#SBATCH --mem=32G
# MATFP at the paper/README sampling: --ds 0.1 (README, ABC) and r-mode r <= 0.6 / the code default 0.9 (the pipeline sweep used r 1.5 to 9). Thinning 0.3 as before.
# Task k = line k of $BI/matfp_items.txt: "<ds|r> <value>". Same calls as adapters/matfp/run_matfp.sbatch.
source /groups/czhang/axk230084/source/experiments/simplify_compare/best_input/common_bi.sh
use_gcc9; activate cmp_cxx
export LD_LIBRARY_PATH=/opt/ohpc/pub/compiler/gcc/9.4.0/lib64:$LD_LIBRARY_PATH ASAN_OPTIONS=detect_leaks=0
PY=$CONDA_ROOT/envs/cmp_coverage_axis/bin/python
read KIND VAL <<<$(line $BI/matfp_items.txt); TAG=${KIND}${VAL}
N=$(basename "$IN" .obj)
C=$BI/matfp/cand/$TAG; rm -rf $C; W=$C/work; mkdir -p $W/build $W/out/mesh $W/out/mat $W/out/input_scaled; cd $W/build
cp "$IN" $W/$N.obj
set -x
$S/MATFP/build/MATFP_PRE $W/$N.obj --sub 0 --save 1 --show 0 || exit 1
$S/MATFP/build_cli/matfp_cli $W/out/mesh/mesh_$N.geogram --$KIND $VAL --thinning 0.3 || exit 1
MA=$(ls -t $W/out/mat/mat_*.ma 2>/dev/null | head -n 1); [ -n "$MA" ] || { echo "no .ma written"; exit 1; }
$PY -I $AD/matfp/finalize_cand.py --method matfp --ma "$MA" --out $C --shape "$SHAPE_JSON" --frame matfp10 \
  --params "MATFP_PRE <input_obj> --sub 0 --save 1 --show 0 ; matfp_cli mesh_$N.geogram --$KIND $VAL --thinning 0.3" \
  --notes "best-input sweep. MATFP_PRE normalises to [-5,5]; converted back with its inverse. Radii from MATFP." || exit 1

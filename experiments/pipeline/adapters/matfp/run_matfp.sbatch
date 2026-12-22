#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH --time=04:00:00
#SBATCH --cpus-per-task=4
#SBATCH --mem=32G
# array task i -> i-th value of $RS (set by submit.sh); env: SHAPE_JSON ROOT TV TF RS
source /groups/czhang/axk230084/source/_build/scripts/common.sh
use_gcc9; activate cmp_cxx
export LD_LIBRARY_PATH=/opt/ohpc/pub/compiler/gcc/9.4.0/lib64:$LD_LIBRARY_PATH ASAN_OPTIONS=detect_leaks=0
HERE=/groups/czhang/axk230084/source/experiments/pipeline/adapters/matfp
PY=$CONDA_ROOT/envs/cmp_coverage_axis/bin/python
RA=($RS); R=${RA[$SLURM_ARRAY_TASK_ID]}; TAG=r$R
INPUT=$($PY -I -c "import json,sys;print(json.load(open(sys.argv[1]))[\"input_obj\"])" "$SHAPE_JSON") || exit 1
N=$(basename "$INPUT" .obj)
C=$ROOT/matfp/cand/$TAG; rm -rf $C; W=$C/work; mkdir -p $W/build $W/out/mesh $W/out/mat $W/out/input_scaled; cd $W/build
cp "$INPUT" $W/$N.obj
set -x
$S/MATFP/build/MATFP_PRE $W/$N.obj --sub 0 --save 1 --show 0 || exit 1
$S/MATFP/build_cli/matfp_cli $W/out/mesh/mesh_$N.geogram --r $R --thinning 0.3 || exit 1
MA=$(ls -t $W/out/mat/mat_*.ma 2>/dev/null | head -n 1); [ -n "$MA" ] || { echo "no .ma written"; exit 1; }
$PY -I $HERE/finalize_cand.py --method matfp --ma "$MA" --out $C --shape "$SHAPE_JSON" --frame matfp10 \
  --params "MATFP_PRE <input_obj> --sub 0 --save 1 --show 0 ; matfp_cli mesh_$N.geogram --r $R --thinning 0.3" \
  --notes "MATFP_PRE normalises to [-5,5]; converted back with its inverse. Radii from MATFP. Seeds random: counts vary between runs." || exit 1

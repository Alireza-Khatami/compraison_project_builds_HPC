#!/bin/bash
#SBATCH --time=04:00:00
#SBATCH --cpus-per-task=4
#SBATCH --mem=32G
# usage: sbatch -p cpu-preempt run_matfp.sbatch TAG SUB "MATFP_CLI ARGS (e.g. --r 0.9 --thinning 0.3)"
source /groups/czhang/axk230084/source/_build/scripts/common.sh
use_gcc9; activate cmp_cxx
export LD_LIBRARY_PATH=/opt/ohpc/pub/compiler/gcc/9.4.0/lib64:$LD_LIBRARY_PATH
export ASAN_OPTIONS=detect_leaks=0
R=/groups/czhang/axk230084/NQMAT/experiments/mat_methods_0093_20261221
TAG=$1; SUB=$2; ARGS=$3
N=01_00040093_6f8f50d16c8a4ef7abda5aea_trimesh_000_scaled_sf
W=$R/matfp/$TAG/work; mkdir -p $W/build $W/out/mesh $W/out/mat $W/out/input_scaled; cd $W/build
set -x
$S/MATFP/build/MATFP_PRE $R/input/$N.obj --sub $SUB --save 1 --show 0 || exit 1
ls -la $W/out/mesh
$S/MATFP/build_cli/matfp_cli $W/out/mesh/mesh_$N.geogram $ARGS || exit 1
MA=$(ls -t $W/out/mat/mat_*.ma | head -n 1); echo "MA=$MA"; head -n 1 $MA
python $S/experiments/0093/groupB/finalize_b.py --method matfp --ma $MA --out $R/matfp/$TAG --frame matfp10 \
  --cmd "MATFP_PRE <scaled_sf.obj> --sub $SUB --save 1 --show 0 ; matfp_cli mesh_$N.geogram $ARGS" --jobs "slurm $SLURM_JOB_ID" \
  --notes "MATFP_PRE normalises to [-5,5]; converted back to the dataset frame by the inverse of its normalisation. matfp_cli = headless driver replicating the GUI Stage1-4 + Thinning + save .ma."

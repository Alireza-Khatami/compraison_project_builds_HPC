#!/bin/bash
#SBATCH --time=01:00:00
#SBATCH --cpus-per-task=4
#SBATCH --mem=24G
# usage: sbatch -p gpu-preempt --gres=gpu:1 run_mattopo.sbatch TAG NSPHERES [THINNING]
source /groups/czhang/axk230084/source/_build/scripts/common.sh
use_gcc9; use_cuda; activate cmp_cxx
S=$S; R=/groups/czhang/axk230084/NQMAT/experiments/mat_methods_0093_20261221
TAG=$1; NS=$2; TH=${3:-}
N=01_00040093_6f8f50d16c8a4ef7abda5aea_trimesh_000
W=$R/mattopo/$TAG/work; mkdir -p $W/build; cd $W/build
cp $R/input/$N.obj_.msh $W/; mkdir -p $W/out/mat $W/out/sph $W/out/rpd $W/out/mmesh_itr   # upstream does not create these
nvidia-smi -L
set -x
$S/experiments/0093/groupB/gui_capture_b.sh "$W/out/mat/mat_*.ply" 15 3000 -- $S/MATTopo/build/bin/MATTOPO $W/$N.obj_.msh $NS cad $TH
ls -la $W/out/mat
MA=$(ls -t $W/out/mat/mat_*.ma 2>/dev/null | head -n 1); echo "MA=$MA"
[ -n "$MA" ] && python $S/experiments/0093/groupB/finalize_b.py --method mattopo --ma $MA --out $R/mattopo/$TAG --frame tool1000 \
  --cmd "MATTOPO $N.obj_.msh $NS cad $TH" --jobs "slurm $SLURM_JOB_ID" \
  --notes "Output .ma is in libmat's [0,1000] tet frame (v-bbmin)*1000/maxside; converted to the dataset frame. Run under Xvfb because the program ends in polyscope::show(); stopped after the .ma/.ply were written."

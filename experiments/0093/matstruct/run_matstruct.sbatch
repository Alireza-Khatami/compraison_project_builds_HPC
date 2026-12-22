#!/bin/bash
#SBATCH --time=02:00:00
#SBATCH --cpus-per-task=4
#SBATCH --mem=32G
# usage: sbatch -p gpu-preempt --gres=gpu:1 run_matstruct.sbatch TAG [MATSTRUCT ARGS e.g. -p 40]
source /groups/czhang/axk230084/source/_build/scripts/common.sh
use_gcc9; use_cuda; activate cmp_cxx
S=$S; R=/groups/czhang/axk230084/NQMAT/experiments/mat_methods_0093_20261221
TAG=$1; shift
N=01_00040093_6f8f50d16c8a4ef7abda5aea_trimesh_000
W=$R/matstruct/$TAG/work; mkdir -p $W/build; cd $W/build
cp $R/input/$N.obj_.msh $W/; for d in mat rpd mmesh_itr mstruct input sph_itr; do mkdir -p $W/out/$N.obj_/$d; done   # upstream does not create these
nvidia-smi -L
set -x
$S/experiments/0093/groupB/gui_capture_b.sh "$W/out/$N.obj_/mat/mat_junctions_*" 20 6000 -- $S/MATStruct/build/bin/VolumeVoronoiGPU -i $W/$N.obj_.msh "$@"
find $W/out -type f | head -30
MA=$(ls -t $W/out/$N.obj_/mat/mat_*.ma 2>/dev/null | head -n 1); echo "MA=$MA"
[ -n "$MA" ] && python $S/experiments/0093/groupB/finalize_b.py --method matstruct --ma $MA --out $R/matstruct/$TAG --frame tool1000 \
  --cmd "VolumeVoronoiGPU -i $N.obj_.msh $*" --jobs "slurm $SLURM_JOB_ID" \
  --notes "Output .ma is in libmat's [0,1000] tet frame (v-bbmin)*1000/maxside; converted to the dataset frame. Run under Xvfb because the program ends in polyscope::show(); stopped after the .ma was written."

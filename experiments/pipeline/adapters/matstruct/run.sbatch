#!/bin/bash
#SBATCH -p gpu-preempt
#SBATCH --gres=gpu:1
#SBATCH --exclude=g-08-[02-04],g-03-06
#SBATCH -J pl_matstruct
#SBATCH --time=02:00:00
#SBATCH --cpus-per-task=4
#SBATCH --mem=32G
# array task = index of P (Poisson density). env: SHAPE_JSON ROOT. P100 nodes lack GPU code in the binary (no kernel image) -> excluded.
source /groups/czhang/axk230084/source/_build/scripts/common.sh
use_gcc9; use_cuda; activate cmp_cxx
PYJ=/groups/xguo/axk230084/conda/envs/nqmat/bin/python
j() { $PYJ -I -c "import json,sys;print(json.load(open('$SHAPE_JSON'))[sys.argv[1]])" $1; }
N=$(j name); MSH=$(j msh)
P=(5 10 15 20 40); p=${P[$SLURM_ARRAY_TASK_ID]}
OUT=$ROOT/matstruct/cand/p$p; W=$OUT/work; mkdir -p $W/build; cd $W/build
cp "$MSH" $W/$N.obj_.msh; for d in mat rpd mmesh_itr mstruct input sph_itr; do mkdir -p $W/out/$N.obj_/$d; done
nvidia-smi -L
set -x
PIPE=$S/experiments/pipeline
$PIPE/lib/gui_capture.sh "$W/out/$N.obj_/mat/mat_junctions_*" 20 6000 -- $S/MATStruct/build/bin/VolumeVoronoiGPU -i $W/$N.obj_.msh -p $p --convex 40 --concave 60
MA=$(ls -t $W/out/$N.obj_/mat/mat_*.ma 2>/dev/null | head -n 1); echo "MA=$MA"
[ -n "$MA" ] || { echo "MATStruct wrote no .ma (see the gui_capture result above)"; exit 1; }
$PYJ -I $PIPE/lib/finalize_generic.py --method matstruct --ma $MA --out $OUT --frame tool1000 --cmd "VolumeVoronoiGPU -i $N.obj_.msh -p $p --convex 40 --concave 60" --jobs "slurm $SLURM_JOB_ID" \
  --notes "libmat [0,1000] tet frame converted to the input frame. Run under Xvfb (program ends in polyscope::show()), stopped after the .ma was written."

#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH --time=02:00:00
#SBATCH --cpus-per-task=8
#SBATCH --mem=32G
# array task i -> i-th value of $NV (max sphere count, set by submit.sh); env: SHAPE_JSON ROOT TV TF NV
source /groups/czhang/axk230084/source/_build/scripts/common.sh
use_gcc9; activate cmp_cxx
HERE=/groups/czhang/axk230084/source/experiments/pipeline/adapters/vmas
PY=$CONDA_ROOT/envs/cmp_coverage_axis/bin/python
NA=($NV); N=${NA[$SLURM_ARRAY_TASK_ID]}; TAG=n$N
C=$ROOT/vmas/cand/$TAG; rm -rf $C; W=$C/work; mkdir -p $W; cd $W
set -x
$PY -I $HERE/prep_mesh.py "$SHAPE_JSON" $W/mesh.off 30000 || exit 1
$S/_build/scripts/xvfb_run.sh $S/VMAS-code/build_cli/vmas_cli mesh.off --out $W/vmas --auto-stop --max-iterations 5000 --max-nb-spheres $N --frame original --slow-down 0 --sphere-correction 0 2>&1 | tail -n 25
[ -f $W/vmas.ma ] || { echo "no vmas.ma written"; exit 1; }
$PY -I $HERE/finalize_cand.py --method vmas --ma $W/vmas.ma --out $C --shape "$SHAPE_JSON" --frame none \
  --params "vmas_cli mesh.off --auto-stop --max-iterations 5000 --max-nb-spheres $N --frame original --slow-down 0 --sphere-correction 0 (mesh = input_obj midpoint-subdivided to >=30000 faces)" \
  --notes "sphere correction off: with it on the sphere update blows up on flat-faced CAD meshes; VMAS needs a dense mesh. Radii from VMAS." || exit 1

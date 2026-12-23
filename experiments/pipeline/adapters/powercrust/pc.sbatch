#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH --time=01:00:00
#SBATCH --cpus-per-task=2
#SBATCH --mem=16G
# Power Crust on the shape's Poisson samples (-m 100), the package's own simplify -n N -r R, then powercrust -p; inner poles -> .ma.
# env: SHAPE_JSON ROOT ; array index selects N from NS
source /groups/czhang/axk230084/source/_build/scripts/common.sh
E=$S/experiments/pipeline/adapters/powercrust
PY=$CONDA_ROOT/envs/cmp_coverage_axis/bin/python   # not activated: the env LD_LIBRARY_PATH breaks powercrust
sj() { $PY -I -c "import json;print(json.load(open('$SHAPE_JSON'))['$1'])"; }
NS=(${NS_LIST:-native 300 350 375 400 425 450 475 500}); N=${NS[$SLURM_ARRAY_TASK_ID]}; RR=${RR:-0.5}; M=${MULT:-100}
if [ "$N" = native ]; then TAG=native; else TAG=n${N}_r${RR}; fi; O=$ROOT/powercrust/work/$TAG; C=$ROOT/powercrust/cand/$TAG
rm -rf $O $C; mkdir -p $O $C; cd $O
PC=$S/non_github/powercrust_src
pc_try() {  # powercrust aborts at random (upstream heap bug, time-based seed): retry with a fresh seed
  for t in 1 2 3 4 5 6 7 8 9 10 11 12; do
    rm -f poleinfo axis.off axisface.off
    $PC/powercrust "$@" > run.log 2>&1 && [ -s poleinfo ] && { echo "[powercrust ok after $t try(ies)]"; return 0; }
    sleep 1
  done; echo "[powercrust FAILED 12 times]"; return 1; }
IN=$(sj poisson_xyz)
awk '{print $1,$2,$3}' "$IN" > pts.xyz   # powercrust reads 3 columns
[ -s pts.xyz ] || { echo "EMPTY POINTS $IN"; exit 3; }
echo "powercrust -i pts.xyz -m $M"; pc_try -i pts.xyz -m $M || exit 4
if [ "$N" = native ]; then
  $PY -I $E/pc_to_ma.py poleinfo $C/result.ma || exit 7
  $PY -I $E/fin.py $C/result.ma $C/result.json powercrust "powercrust -i pts.xyz -m $M (native: inner poles of the first run, no simplify)" "$IN (first 3 columns)" "native power shape of the inner poles; radius = pole radius; no simplify step" || exit 8
  exit 0
fi
$PC/simplify -i poleinfo -o simp -n $N -r $RR -p 0 > simplify.log 2>&1 || { echo "simplify failed"; cat simplify.log; exit 5; }
pc_try -p -i simp -m $M || exit 6
$PY -I $E/pc_to_ma.py poleinfo $C/result.ma || exit 7
$PY -I $E/fin.py $C/result.ma $C/result.json powercrust "powercrust -i pts.xyz -m $M ; simplify -i poleinfo -o simp -n $N -r $RR -p 0 ; powercrust -p -i simp -m $M (inner poles of the power shape)" "$IN (first 3 columns)" "power shape of inner poles; radius = pole radius; native Power Crust cannot reach a face budget (power-shape triangles)" || exit 8

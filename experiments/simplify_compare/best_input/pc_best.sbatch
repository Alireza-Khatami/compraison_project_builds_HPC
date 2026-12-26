#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH --time=02:00:00
#SBATCH --cpus-per-task=2
#SBATCH --mem=32G
# Power Crust, native inner poles (no simplify), on the shape's own Poisson file ("orig") or on K denser blue-noise samples of the input surface; "B" adds -B
# (sharp corners, paper Sec. 6.2; -R stays at its default 0.6, below 1). Task k = line k of $BI/pc_items.txt: "<orig|K> <plain|B>". Same calls as adapters/powercrust/pc.sbatch.
source /groups/czhang/axk230084/source/experiments/simplify_compare/best_input/common_bi.sh
PY=$CONDA_ROOT/envs/cmp_coverage_axis/bin/python   # not activated: the env LD_LIBRARY_PATH breaks powercrust
read K FL <<<$(line $BI/pc_items.txt); M=100
TAG=s${K}_${FL}; O=$BI/powercrust/work/$TAG; C=$BI/powercrust/cand/$TAG; rm -rf $O $C; mkdir -p $O $C; cd $O
PC=$S/non_github/powercrust_src
pc_try() {  # powercrust aborts at random (upstream heap bug, time-based seed): retry with a fresh seed
  for t in 1 2 3 4 5 6 7 8 9 10 11 12; do
    rm -f poleinfo axis.off axisface.off
    $PC/powercrust "$@" > run.log 2>&1 && [ -s poleinfo ] && { echo "[powercrust ok after $t try(ies)]"; return 0; }
    sleep 1
  done; echo "[powercrust FAILED 12 times]"; return 1; }
if [ "$K" = orig ]; then SRC=$(sjv poisson_xyz); awk '{print $1,$2,$3}' "$SRC" > pts.xyz
else SRC="$K blue-noise samples of $IN"; need $PYJ -I $HERE/make_samples.py "$IN" $K pts.xyz 0; fi
[ -s pts.xyz ] || { echo "EMPTY POINTS"; exit 3; }
FLAGS=""; [ "$FL" = B ] && FLAGS="-B"
echo "powercrust -i pts.xyz -m $M $FLAGS ($(wc -l < pts.xyz) points)"; pc_try -i pts.xyz -m $M $FLAGS || exit 4
need $PY -I $AD/powercrust/pc_to_ma.py poleinfo $C/result.ma
need $PY -I $AD/powercrust/fin.py $C/result.ma $C/result.json powercrust "powercrust -i pts.xyz -m $M $FLAGS (native inner poles, no simplify; samples: $K)" "$SRC" "best-input sweep: denser samples / -B; radius = pole radius"

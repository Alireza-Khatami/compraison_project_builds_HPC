#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH --time=01:00:00
#SBATCH --cpus-per-task=2
#SBATCH --mem=16G
# Power Crust on the Poisson sample, native result + the package's own 'simplify' (noise -n, redundancy -r) then powercrust -p
# usage: sbatch pc_pipeline.sbatch TAG POINTS.xyz MULT "N1 N2 ..." "R1 R2 ..."
source /groups/czhang/axk230084/source/_build/scripts/common.sh
TAG=$1; P=$2; M=$3; NS=$4; RS=$5
R=/groups/czhang/axk230084/NQMAT/experiments/mat_methods_0093_20261221
O=$R/powercrust/$TAG; mkdir -p $O/native; cd $O/native
PC=/groups/czhang/axk230084/source/non_github/powercrust_src
E=/groups/czhang/axk230084/source/experiments/0093/powercrust
# powercrust shuffles with a time-based seed and sometimes aborts (glibc "malloc(): corrupted top size", upstream heap bug);
# retry with a fresh seed until it exits 0 and writes poleinfo. Number of tries is logged.
pc_try() {  # args: powercrust args
  for t in 1 2 3 4 5 6 7 8 9 10 11 12; do
    rm -f poleinfo axis.off axisface.off
    $PC/powercrust "$@" > run.log 2>&1 && [ -s poleinfo ] && { echo "[powercrust ok after $t try(ies)]"; return 0; }
    sleep 1
  done; echo "[powercrust FAILED 12 times]"; return 1; }
PY=/groups/czhang/axk230084/conda/envs/cmp_coverage_axis/bin/python  # not activated: the env LD_LIBRARY_PATH breaks powercrust
awk '{print $1,$2,$3}' $P > pts.xyz   # the .xyz has a 4th column (id); powercrust reads 3
echo "NATIVE: powercrust -i pts.xyz -m $M"; pc_try -i pts.xyz -m $M || exit 4
echo -n "native inner poles/edges/faces: "; $PY -I $E/pc_to_ma.py poleinfo native.ma
cp native.ma ../native.ma
for n in $NS; do for r in $RS; do
  D=$O/simp_n${n}_r${r}; mkdir -p $D; cd $D
  cp $O/native/poleinfo .
  $PC/simplify -i poleinfo -o simp -n $n -r $r -p 0 > simplify.log 2>&1
  pc_try -p -i simp -m $M
  echo -n "simplify n=$n r=$r -> "; $PY -I $E/pc_to_ma.py poleinfo simp.ma || echo FAILED
done; done

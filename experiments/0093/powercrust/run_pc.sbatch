#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH --time=01:00:00
#SBATCH --cpus-per-task=2
#SBATCH --mem=16G
# usage: sbatch run_pc.sbatch TAG POINTS(.xyz or .off) [powercrust flags]
source /groups/czhang/axk230084/source/_build/scripts/common.sh
TAG=$1; P=$2; shift 2
R=/groups/czhang/axk230084/NQMAT/experiments/mat_methods_0093_20261221
O=$R/powercrust/$TAG; mkdir -p $O; cd $O
case $P in
  *.off) awk 'NR==2{n=$1} NR>2&&NR<=2+n{print $1,$2,$3}' "$P" > pts.xyz;;
  *) awk '{print $1,$2,$3}' "$P" > pts.xyz;;
esac
wc -l pts.xyz; [ -s pts.xyz ] || { echo EMPTY INPUT; exit 3; }
PC=/groups/czhang/axk230084/source/non_github/powercrust_src
set -x
time $PC/powercrust -i pts.xyz "$@"
ls -la; wc -l axis.off axisface.off pc.off poleinfo 2>/dev/null; head -3 axis.off poleinfo inpball

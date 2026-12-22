#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH --time=02:00:00
#SBATCH --cpus-per-task=8
#SBATCH --mem=32G
# usage: sbatch run_vmas.sbatch TAG MESH.off NSPHERES [extra vmas_cli flags]
source /groups/czhang/axk230084/source/_build/scripts/common.sh
use_gcc9; activate cmp_cxx
TAG=$1; MESH=$2; N=$3; shift 3
R=/groups/czhang/axk230084/NQMAT/experiments/mat_methods_0093_20261221
O=$R/vmas/$TAG; mkdir -p $O; cd $O
cp $MESH mesh.off
S=/groups/czhang/axk230084/source
set -x
time $S/_build/scripts/xvfb_run.sh $S/VMAS-code/build_cli/vmas_cli mesh.off --out $O/vmas --auto-stop --max-iterations 5000 --max-nb-spheres $N --frame original "$@" 2>&1 | tail -n 25
ls -la; head -1 vmas.ma

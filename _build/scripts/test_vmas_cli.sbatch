#!/bin/bash
#SBATCH --time=01:00:00
#SBATCH --cpus-per-task=8
#SBATCH --mem=32G
source /groups/czhang/axk230084/source/_build/scripts/common.sh
use_gcc9; activate cmp_cxx
S=/groups/czhang/axk230084/source
T=$S/../tmp/vmas_test; mkdir -p $T; cd $T
CLI=$S/VMAS-code/build_cli/vmas_cli
set -x
cp $S/VMAS-code/data/bear.off .
$S/_build/scripts/xvfb_run.sh $CLI bear.off --out $T/bear_default --auto-stop --max-iterations 3000 --slow-down 0 2>&1 | tail -n 15
head -2 $T/bear_default.ma
echo "TEST VMAS DONE"

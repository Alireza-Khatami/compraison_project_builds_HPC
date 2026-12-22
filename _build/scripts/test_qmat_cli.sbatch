#!/bin/bash
#SBATCH --time=01:00:00
#SBATCH --cpus-per-task=4
#SBATCH --mem=16G
source /groups/czhang/axk230084/source/_build/scripts/common.sh
S=/groups/czhang/axk230084/source
T=$S/../tmp/qmat_test
CLI=$S/non_github/qmat_build/qmat_cli
set -x
rm -rf $T/A $T/B; mkdir -p $T/A $T/B
cp $S/VMAS-code/data/bear.off $T/A/; cp $S/VMAS-code/data/bear.off $T/B/; cp $T/ref/bear.ma $T/B/
# A: compute the .ma, compare size with the stored reference
( cd $T/A && time $CLI bear.off --target 50 ) ; ls -la $T/A; head -1 $T/A/bear.ma; head -1 $T/ref/bear.ma
# B: reference .ma -> simplify to 50
( cd $T/B && time $CLI bear.off --target 50 ) ; ls -la $T/B
for f in $T/B/*___v_50___*.ma; do cmp $f $T/ref/bear___v_50___e_95___f_46.ma && echo "IDENTICAL to reference"; head -1 $f; done
echo "TEST DONE"

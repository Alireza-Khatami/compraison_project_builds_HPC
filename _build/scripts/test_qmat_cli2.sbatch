#!/bin/bash
#SBATCH --time=01:00:00
#SBATCH --cpus-per-task=4
#SBATCH --mem=16G
source /groups/czhang/axk230084/source/_build/scripts/common.sh
S=/groups/czhang/axk230084/source
T=$S/../tmp/qmat_test
CLI=$S/non_github/qmat_build/qmat_cli
set -x
cd $T/B
rm -f bear.ma___v_*
for i in 1 2 3; do $CLI bear.off --target 50 --out-prefix $T/B/rep$i | tail -n 1; done
md5sum $T/B/rep*___v_*.ma
$CLI bear.off --target 2000 --target 500 --target 100 --out-prefix $T/B/multi | tail -n 4
ls $T/B | grep multi
$CLI bear.off --target 300 --k 0.001 --out-prefix $T/B/k1e3 | tail -n 1
$CLI bear.off --target 300 --out-prefix $T/B/k1e5 | tail -n 1
md5sum $T/B/k1e*___v_*.ma
$CLI bear.off --target 300 --determine-vertex-type --out-prefix $T/B/dvt | tail -n 1
$CLI bear.off --target 0 ; echo "exit=$?"
$CLI bear.off --k 2 ; echo "exit=$?"
$CLI nofile.off ; echo "exit=$?"
echo TEST2 DONE

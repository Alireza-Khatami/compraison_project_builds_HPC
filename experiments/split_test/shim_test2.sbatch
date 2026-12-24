#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH -J split_shim2
#SBATCH -c 8
#SBATCH --mem=48G
#SBATCH -t 01:00:00
# Which stage is non-deterministic under a pinned seed? Compare the initial MAT (--export-initial, after sampling + Voronoi) and the final result of 3 shimmed runs.
set -x
T=/groups/czhang/axk230084/source/experiments/split_test
IFS=$'\t' read -r ID KIND IN TV FLAG < <(sed -n "1p" $T/shapes.tsv)
O=$WORK/shim2/$ID; rm -rf $O; mkdir -p $O
gcc -shared -fPIC -O2 -o $O/fixed_random_device.so $T/fixed_random_device.c
export OMP_NUM_THREADS=8 FIXED_RD_SEED=111
B=/groups/xguo/axk230084/src/structural-mat/build-headless/structural_mat
# 1) which object does random_device::_M_getval bind to?
LD_DEBUG=bindings LD_PRELOAD=$O/fixed_random_device.so $B --input "$IN" --output $O/dbg.obj $FLAG --target-vertices $TV 2>&1 | grep -a "_M_getval" | head -n 3
for N in 1 2 3; do LD_PRELOAD=$O/fixed_random_device.so $B --input "$IN" --output $O/r$N.obj --export-initial $O/r$N.init.ply $FLAG --target-vertices $TV > $O/r$N.log 2>&1; done
for N in 2 3; do cmp $O/r1.init.ply $O/r$N.init.ply && echo "run $N: INITIAL MAT identical to run 1"; cmp $O/r1.obj $O/r$N.obj && echo "run $N: FINAL identical to run 1"; done
grep -c "^" $O/r1.init.ply $O/r2.init.ply $O/r3.init.ply

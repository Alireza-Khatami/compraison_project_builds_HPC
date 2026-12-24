#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH -J split_shim
#SBATCH -c 8
#SBATCH --mem=48G
#SBATCH -t 02:00:00
# Does LD_PRELOAD=fixed_random_device.so make the unmodified combined binary reproducible? seed A twice, seed B once. array: line of shapes.tsv. env: WORK
set -ex
T=/groups/czhang/axk230084/source/experiments/split_test
L=$((SLURM_ARRAY_TASK_ID+1)); IFS=$'\t' read -r ID KIND IN TV FLAG < <(sed -n "${L}p" $T/shapes.tsv)
O=$WORK/shim/$ID; rm -rf $O; mkdir -p $O
gcc -shared -fPIC -O2 -o $O/fixed_random_device.so $T/fixed_random_device.c
export OMP_NUM_THREADS=8
B=/groups/xguo/axk230084/src/structural-mat/build-headless/structural_mat
for R in A1:111 A2:111 B:222; do N=${R%%:*}; SD=${R##*:}
  FIXED_RD_SEED=$SD LD_PRELOAD=$O/fixed_random_device.so $B --input "$IN" --output $O/$N.obj $FLAG --target-vertices $TV > $O/$N.log 2>&1
done
cmp $O/A1.obj $O/A2.obj && echo "SAME SEED: IDENTICAL"
cmp -s $O/A1.obj $O/B.obj && echo "DIFFERENT SEED: identical (shim not effective?)" || echo "DIFFERENT SEED: differs (as expected)"

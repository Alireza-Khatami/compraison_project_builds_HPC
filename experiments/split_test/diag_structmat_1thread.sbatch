#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH -J split_sm_diag3
#SBATCH -c 8
#SBATCH --mem=48G
#SBATCH -t 02:00:00
# Same as diag_structmat.sbatch but one OpenMP thread (OMP_THREAD_LIMIT=1 also caps the hard-coded num_threads(8) pragmas of the Voronoi code).
# array task k = line k+1 of shapes.tsv. env: WORK
set -x
T=/groups/czhang/axk230084/source/experiments/split_test; SP=/groups/czhang/axk230084/source/structural-mat-split
PY=/groups/xguo/axk230084/conda/envs/nqmat/bin/python
L=$((SLURM_ARRAY_TASK_ID+1)); IFS=$'\t' read -r ID KIND IN TV FLAG < <(sed -n "${L}p" $T/shapes.tsv)
O=$WORK/diag_1thread/$ID; rm -rf $O; mkdir -p $O
gcc -shared -fPIC -O2 -o $O/fixed_random_device.so $T/fixed_random_device.c
export OMP_NUM_THREADS=1 OMP_THREAD_LIMIT=1
for R in 1:111 2:111 3:222; do N=${R%%:*}; SD=${R##*:}
  FIXED_RD_SEED=$SD LD_PRELOAD=$O/fixed_random_device.so $SP/build-headless/structural_mat --stage generate --state $O/g$N.state --input "$IN" $FLAG > $O/g$N.log 2>&1 || { tail -n 20 $O/g$N.log; exit 1; }
done
echo "=== same seed (111 vs 111)"; $PY -I $T/state_diff.py $O/g1.state $O/g2.state
echo "=== different seed (111 vs 222)"; $PY -I $T/state_diff.py $O/g1.state $O/g3.state

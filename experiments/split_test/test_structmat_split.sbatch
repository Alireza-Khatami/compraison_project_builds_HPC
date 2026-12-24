#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH -J split_sm_test
#SBATCH -c 8
#SBATCH --mem=48G
#SBATCH -t 06:00:00
# Structural MAT split test. The combined program seeds its sampler from std::random_device, so every comparison starts from one dumped state:
#  REF   combined run (--stage all) that also dumps the state before the simplifier starts           -> ref.obj, ref.init.ply
#  S2a/b stage 2 (--stage simplify) from that state, twice                                            -> must equal REF byte for byte, and each other
#  S1    stage 1 (--stage generate) with the same pinned seed as REF                                  -> its state vs ref.state
#  ORIG  the original, unmodified binary vs the new binary with no new flags, same pinned seed (informational: needs a reproducible sampler)
# array task k = line k+1 of shapes.tsv. env: WORK
set -x
T=/groups/czhang/axk230084/source/experiments/split_test; SP=/groups/czhang/axk230084/source/structural-mat-split
PY=/groups/xguo/axk230084/conda/envs/nqmat/bin/python
NEW=$SP/build-headless/structural_mat; ORIG=/groups/xguo/axk230084/src/structural-mat/build-headless/structural_mat
L=$((SLURM_ARRAY_TASK_ID+1)); IFS=$'\t' read -r ID KIND IN TV FLAG < <(sed -n "${L}p" $T/shapes.tsv)
O=$WORK/split/structmat/$ID; rm -rf $O; mkdir -p $O
gcc -shared -fPIC -O2 -o $O/fixed_random_device.so $T/fixed_random_device.c
export OMP_NUM_THREADS=8
cmpf() { if cmp -s "$2" "$3"; then echo "RESULT $ID $1: IDENTICAL"; else echo "RESULT $ID $1: DIFFERENT"; fi; }
run_pinned() { FIXED_RD_SEED=111 LD_PRELOAD=$O/fixed_random_device.so "$@"; }
run_pinned $NEW --stage all --state $O/ref.state --input "$IN" --output $O/ref.obj --export-initial $O/ref.init.ply $FLAG --target-vertices $TV > $O/ref.log 2>&1 || { tail -n 20 $O/ref.log; exit 1; }
for N in a b; do
  $NEW --stage simplify --state $O/ref.state --input "$IN" --output $O/s2$N.obj --export-initial $O/s2$N.init.ply --target-vertices $TV > $O/s2$N.log 2>&1 || { tail -n 20 $O/s2$N.log; exit 1; }
done
cmpf "REF vs stage2 (final obj)" $O/ref.obj $O/s2a.obj
cmpf "REF vs stage2 (initial MAT ply)" $O/ref.init.ply $O/s2a.init.ply
cmpf "stage2 run a vs b (final obj)" $O/s2a.obj $O/s2b.obj
run_pinned $NEW --stage generate --state $O/s1.state --input "$IN" $FLAG > $O/s1.log 2>&1 || { tail -n 20 $O/s1.log; exit 1; }
cmpf "stage1 state vs REF state" $O/ref.state $O/s1.state
$PY -I $T/state_diff.py $O/ref.state $O/s1.state
run_pinned $ORIG --input "$IN" --output $O/orig.obj $FLAG --target-vertices $TV > $O/orig.log 2>&1 || { tail -n 20 $O/orig.log; exit 1; }
run_pinned $NEW --input "$IN" --output $O/newall.obj $FLAG --target-vertices $TV > $O/newall.log 2>&1 || { tail -n 20 $O/newall.log; exit 1; }
cmpf "ORIGINAL binary vs new binary without new flags (pinned seed)" $O/orig.obj $O/newall.obj
echo "sizes: $(grep -c '^v ' $O/ref.obj) vertices"

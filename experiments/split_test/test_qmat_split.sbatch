#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH -J split_qm_test
#SBATCH -c 4
#SBATCH --mem=64G
#SBATCH -t 08:00:00
# Q-MAT split test. Reference = the baseline run of the ORIGINAL qmat_cli (WORK/base/qmat/<shape>/run0: initial mesh.ma + simplified mesh.ma___v_*.ma; run1 was byte-identical to it).
#  A: qmat_split_cli without the new flags (must equal the original)
#  B: stage 1  --generate-only                      -> initial .ma must equal the original's
#  C: stage 2  --ma <stage-1 file under another name> --out-prefix  -> simplified .ma must equal the original's
# array task k = line k+1 of shapes.tsv. env: WORK
source /groups/czhang/axk230084/source/_build/scripts/common.sh
set -x
T=/groups/czhang/axk230084/source/experiments/split_test
L=$((SLURM_ARRAY_TASK_ID+1)); IFS=$'\t' read -r ID KIND IN TV FLAG < <(sed -n "${L}p" $T/shapes.tsv)
BIN=$S/non_github/qmat_build_split/qmat_split_cli
REF=$WORK/base/qmat/$ID/run0; RINIT=$REF/mesh.ma; RSIMP=$(ls $REF/mesh.ma___v_*.ma)
O=$WORK/split/qmat/$ID; rm -rf $O; mkdir -p $O/A $O/B $O/C
for d in A B C; do cp $REF/mesh.off $O/$d/mesh.off; done
cmpf() { if cmp -s "$2" "$3"; then echo "RESULT $ID $1: IDENTICAL"; else echo "RESULT $ID $1: DIFFERENT"; fi; }
( cd $O/A && $BIN mesh.off --target $TV > run.log 2>&1 )
cmpf "A combined, initial.ma" $RINIT $O/A/mesh.ma
cmpf "A combined, simplified.ma" $RSIMP $(ls $O/A/mesh.ma___v_*.ma)
( cd $O/B && $BIN mesh.off --generate-only > run.log 2>&1 )
cmpf "B stage1, initial.ma" $RINIT $O/B/mesh.ma
cp $O/B/mesh.ma $O/C/stage1_initial.ma      # stage-1 output, handed over under a different name
( cd $O/C && $BIN mesh.off --ma $O/C/stage1_initial.ma --target $TV --out-prefix $O/C/out > run.log 2>&1 )
ls $O/C
cmpf "C stage2, simplified.ma" $RSIMP $(ls $O/C/out___v_*.ma)
ls $O/C/mesh.ma 2>/dev/null && echo "RESULT $ID C: stage 2 created mesh.ma (it computed the initial mesh itself!)" || true

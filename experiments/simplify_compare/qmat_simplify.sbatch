#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH -J sc_qmat
#SBATCH -c 4
#SBATCH --mem=48G
#SBATCH -t 04:00:00
# env: ROOT. array task k = generator k of items.txt. Q-MAT stage 2 (qmat_split_cli --ma) on the generator's densest result, target = TV vertices (Ours' count).
# Output: SC/<gen>--qmat/final/result.ma|json  (labelled: NOT the generator itself; runaway vertices removed as in the pipeline's Q-MAT variants, original kept).
source /groups/czhang/axk230084/source/experiments/simplify_compare/common.sh
set -ex
GEN=$(item); [ -n "$GEN" ] || { echo "no item $SLURM_ARRAY_TASK_ID"; exit 0; }
activate cmp_cxx
O=$SC/${GEN}--qmat/final; rm -rf $O; W=$O/qmat_work; mkdir -p $W; cd $W
$PYJ -I - <<PY
V=[];F=[]
for l in open("$IN"):
    t=l.split()
    if t and t[0]=="v": V.append(t[1:4])
    elif t and t[0]=="f": F.append([int(x.split("/")[0])-1 for x in t[1:4]])
open("m.off","w").write("OFF\n%d %d 0\n"%(len(V),len(F))+"".join(" ".join(v)+"\n" for v in V)+"".join("3 %d %d %d\n"%tuple(f) for f in F))
PY
cp $SC/${GEN}--input/final/result.ma in.ma
$QSPLIT m.off --ma in.ma --target $TV --out-prefix out
OUT=$(ls -t out___v_*.ma | head -n 1); echo OUT=$OUT
$PYJ -I $PIPE/lib/finalize_generic.py --method ${GEN}_qmat --ma $OUT --out $O --frame none --result-name result \
  --cmd "qmat_split_cli m.off --ma in.ma --target $TV (in.ma = $GEN densest result)" --jobs "slurm $SLURM_JOB_ID" \
  --notes "NOT the generator: its densest result simplified to $TV vertices by the official Q-MAT (stage 2 of the split driver)."
$PYJ -I $PIPE/lib/drop_runaway.py $O result

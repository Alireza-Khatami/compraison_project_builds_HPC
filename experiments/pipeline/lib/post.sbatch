#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH -J pl_post
#SBATCH -c 4
#SBATCH --mem=16G
#SBATCH -t 02:00:00
# usage: sbatch post.sbatch METHOD   (env SHAPE_JSON ROOT). Select the best candidate; if it is over budget, also make the labelled Q-MAT variant final/result_qmat.ma
# (NOT part of the method: the official Q-MAT, qmat_cli, simplifies the native result to TV vertices).
source /groups/czhang/axk230084/source/_build/scripts/common.sh
PYJ=/groups/xguo/axk230084/conda/envs/nqmat/bin/python
set -ex
M=$1; PIPE=$S/experiments/pipeline
PREF=closest; [ -f $PIPE/adapters/$M/prefer ] && PREF=$(cat $PIPE/adapters/$M/prefer)
$PYJ -I $PIPE/lib/select_best.py $ROOT $M $PREF
$PYJ -I $PIPE/lib/drop_runaway.py $ROOT/$M/final result --check-only   # the method own result is never edited: fail loud
OVER=$($PYJ -I -c "import json;print(int(json.load(open('$ROOT/$M/final/result.json'))['over_budget']))")
TV=$($PYJ -I -c "import json;print(json.load(open('$SHAPE_JSON'))['TV'])")
[ "$OVER" = "1" ] || { echo "within budget: no Q-MAT variant"; exit 0; }
[ "$M" = "qmat" ] && { echo "qmat itself: no variant"; exit 0; }
activate cmp_cxx
IN=$($PYJ -I -c "import json;print(json.load(open('$SHAPE_JSON'))['input_obj'])")
O=$ROOT/$M/final/qmat_work; mkdir -p $O; cd $O
$PYJ -I - <<PY
V=[];F=[]
for l in open("$IN"):
    t=l.split()
    if t and t[0]=="v": V.append(t[1:4])
    elif t and t[0]=="f": F.append([int(x.split("/")[0])-1 for x in t[1:4]])
open("m.off","w").write("OFF\n%d %d 0\n"%(len(V),len(F))+"".join(" ".join(v)+"\n" for v in V)+"".join("3 %d %d %d\n"%tuple(f) for f in F))
PY
cp $ROOT/$M/final/result.ma m.ma
$S/non_github/qmat_build/qmat_cli m.off --ma-if-missing fail --target $TV
OUT=$(ls -t m.ma___v_*.ma | head -n 1); echo OUT=$OUT
$PYJ -I $PIPE/lib/finalize_generic.py --method ${M}_qmat --ma $OUT --out $ROOT/$M/final --frame none --result-name result_qmat \
  --cmd "qmat_cli m.off --ma-if-missing fail --target $TV (input: $M/final/result.ma)" --jobs "slurm $SLURM_JOB_ID" \
  --notes "NOT the method itself: the over-budget method result simplified to $TV vertices by the official Q-MAT (qmat_cli driver)."
$PYJ -I $PIPE/lib/drop_runaway.py $ROOT/$M/final result_qmat   # labelled Q-MAT variant only: remove runaway vertices + their edges/faces (original kept as .with_runaway.ma)

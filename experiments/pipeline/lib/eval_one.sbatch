#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH -J pl_eval
#SBATCH -c 8
#SBATCH --mem=48G
#SBATCH -t 03:00:00
# array task k (1-based) = line k of ROOT/eval_list.txt (or of $EVAL_LIST) (tasks beyond the list exit). env: SHAPE_JSON ROOT.
# Per result: (1) reconstruction + Metro of the raw result, (2) the same after renormalising the whole MAT to the input bbox (renorm_ma.py: uniform scale + shift; a diagnostic, not part of the method).
# The project's equal-area refine refuses non-manifold MATs (RefineError): then the labelled no-subdivision reconstruction is used (nosub.flag); the same for a MAT with no faces.
source /groups/czhang/axk230084/source/_build/scripts/common.sh
PY=/groups/xguo/axk230084/conda/envs/nqmat/bin/python
set -x
MA=$(sed -n "${SLURM_ARRAY_TASK_ID}p" ${EVAL_LIST:-$ROOT/eval_list.txt}); [ -n "$MA" ] || { echo "no task $SLURM_ARRAY_TASK_ID"; exit 0; }
M=$(echo $MA | sed "s#$ROOT/##; s#/final/.*##"); B=$(basename $MA .ma); NAME=${M}__${B}
O=$ROOT/eval/$NAME; mkdir -p $O
UTILS=/groups/xguo/axk230084/src/Neural-QMAT/utils; PIPE=$S/experiments/pipeline
export METRO_BIN=/groups/czhang/dal863969/JQEM/BaseMeshConstructor/build/metro
IN=$($PY -I -c "import json;print(json.load(open('$SHAPE_JSON'))['input_obj'])")   # the dataset folder name contains a space
read SC T0 T1 T2 <<<$($PY -I -c "import json;f=json.load(open('$SHAPE_JSON'))['frame'];print(f['SC'],*f['TR'])")
$PY -I $PIPE/lib/renorm_ma.py $MA "$IN" $O/${B}_renorm.ma $O/renorm.json
for V in raw renorm; do
  SRC=$MA; [ $V = renorm ] && SRC=$O/${B}_renorm.ma
  rm -rf $O/$V
  NF=$(head -n 1 $SRC | cut -d" " -f3)   # no faces (edge-only MAT, e.g. Voxel Cores on a tubular shape): equal_area_refine cannot run
  if [ "$NF" = "0" ]; then
    $PY -I $S/experiments/0093/evaluate/eval_recon_metro_nosub.py $UTILS "$IN" $SRC $O/$V $SC $T0 $T1 $T2 > $O/${V}_nosub.log 2>&1 || { tail -n 20 $O/${V}_nosub.log; exit 1; }
    touch $O/$V.nosub.flag; continue
  fi
  if ! $PY -I $S/experiments/0093/evaluate/eval_recon_metro.py $UTILS "$IN" $SRC $O/$V $SC $T0 $T1 $T2 > $O/$V.log 2>&1; then
    grep -q RefineError $O/$V.log $O/$V/original_mat/log.txt || { echo "FAILED $V (not a RefineError), see $O/$V.log"; tail -n 20 $O/$V.log; exit 1; }
    rm -rf $O/$V; $PY -I $S/experiments/0093/evaluate/eval_recon_metro_nosub.py $UTILS "$IN" $SRC $O/$V $SC $T0 $T1 $T2 > $O/${V}_nosub.log 2>&1 || { tail -n 20 $O/${V}_nosub.log; exit 1; }
    touch $O/$V.nosub.flag
  fi
done
ls $O/*/original_eval.json

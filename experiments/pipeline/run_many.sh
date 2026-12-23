#!/bin/bash
# usage: bash run_many.sh LIST_FILE OUT_BASE [--methods a,b,c]
# LIST_FILE lines: SHAPE_PREFIX TARGET_VERTICES TARGET_FACES. One run_all.sh per line into OUT_BASE/<prefix>_V<TV>_F<TF>. Only submits (sbatch) -- login-node safe.
set -u
LIST=$1; BASE=$2; shift 2
mkdir -p $BASE
while read -r SH TV TF; do
  [ -n "$SH" ] || continue
  echo "=== $SH V=$TV F=$TF"
  bash /groups/czhang/axk230084/source/experiments/pipeline/run_all.sh $SH $TV $TF --out $BASE/${SH}_V${TV}_F${TF} "$@" || echo "SUBMIT FAILED $SH"
done < $LIST

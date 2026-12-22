#!/bin/bash
# usage (login node, only submits): bash run_all.sh SHAPE TARGET_VERTICES TARGET_FACES [--methods a,b,c] [--out ROOT]
# SHAPE = dataset folder name or unique prefix (e.g. 01_00040093). Runs every available adapter (best flags, MATStruct 40/60), selects the candidate closest to the budget,
# reconstructs, renormalises to the input size, evaluates with Metro, and builds the figures (medial grid + error-map grid) and summary.csv/.md. Everything is sbatch.
set -e
S=/groups/czhang/axk230084/source; PIPE=$S/experiments/pipeline
PYJ=/groups/xguo/axk230084/conda/envs/nqmat/bin/python
SHAPE=$1; TV=$2; TF=$3; shift 3
METHODS=""; ROOT=""
while [ $# -gt 0 ]; do case $1 in --methods) METHODS=$2; shift 2;; --out) ROOT=$2; shift 2;; *) echo "unknown arg $1"; exit 2;; esac; done
[ -n "$ROOT" ] || ROOT=/groups/czhang/axk230084/NQMAT/experiments/pipeline/${SHAPE:0:11}_V${TV}_F${TF}_$(date +%Y%m%d_%H%M%S)
[ ! -e $ROOT/shape.json ] || { echo "$ROOT exists; give a new --out"; exit 2; }
mkdir -p $ROOT/logs
sbatch --wait -p cpu-preempt -c 1 --mem=4G -t 00:10:00 -J pl_prep -o $ROOT/logs/prep.log --wrap="$PYJ -I $PIPE/prep_shape.py $SHAPE $ROOT $TV $TF"
test -f $ROOT/shape.json || { echo "prep failed, see $ROOT/logs/prep.log"; exit 1; }
export SHAPE_JSON=$ROOT/shape.json ROOT TV TF
ALL="powercrust voxel_ma matfp mattopo matstruct structmat qmat vmas coverage_axis point2skeleton skeletonlearning qmdf"
[ -n "$METHODS" ] && ALL=$(echo $METHODS | tr ',' ' ')
POSTS=""; MISSING=""
for m in $ALL; do
  if [ ! -f $PIPE/adapters/$m/submit.sh ]; then MISSING="$MISSING $m"; continue; fi
  L=$(bash $PIPE/adapters/$m/submit.sh | tee $ROOT/logs/submit_$m.txt | grep '^LASTJOB=' | tail -n 1 | cut -d= -f2)
  [ -n "$L" ] || { echo "adapter $m did not print LASTJOB"; exit 1; }
  P=$(sbatch --parsable --export=ALL --dependency=afterany:$L -o $S/_build/logs/pl_post_${m}_%j.log $PIPE/lib/post.sbatch $m)
  POSTS="$POSTS:$P"; echo "$m: adapter jobs $L -> post $P"
done
[ -z "$MISSING" ] || echo "WARNING no adapter for:$MISSING (skipped)"
C=$(sbatch --parsable --export=ALL --dependency=afterany${POSTS} -o $S/_build/logs/pl_evalchain_%j.log $PIPE/lib/post_chain.sbatch)
echo "root=$ROOT"; echo "chain job $C (waits for all post jobs; then evaluation array + figures)"

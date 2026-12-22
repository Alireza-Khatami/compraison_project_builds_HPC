#!/bin/bash
# usage: SHAPE_JSON=<ROOT>/shape.json ROOT=<ROOT> TV=.. TF=.. bash submit.sh   (sbatch only; last line LASTJOB=<id>)
set -e
: "${SHAPE_JSON:?}" "${ROOT:?}" "${TV:?}" "${TF:?}"
D=$(cd "$(dirname "$0")" && pwd)
mkdir -p $ROOT/skeletonlearning/cand /groups/czhang/axk230084/source/_build/logs
DELTAS=(${DELTAS:-0.1 0.125 0.15 0.175 0.2 0.225 0.25 0.3})
export SHAPE_JSON ROOT TV TF DELTAS="${DELTAS[*]}"
J=$(sbatch --parsable --array=0-$((${#DELTAS[@]}-1)) -J sk_cand -o /groups/czhang/axk230084/source/_build/logs/skeletonlearning_%A_%a.log $D/sk.sbatch)
echo "LASTJOB=$J"

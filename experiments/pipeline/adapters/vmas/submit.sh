#!/bin/bash
# SHAPE_JSON=<ROOT>/shape.json ROOT=<ROOT> TV=<n> TF=<n> bash submit.sh
set -eu
: "${SHAPE_JSON:?}" "${ROOT:?}" "${TV:?}" "${TF:?}"
HERE=$(cd "$(dirname "$0")" && pwd); LOGD=/groups/czhang/axk230084/source/_build/logs; mkdir -p $LOGD $ROOT/vmas/cand
NV="${NV:-$TV $((TV*9/10))}"
export SHAPE_JSON ROOT TV TF NV
n=$(echo $NV | wc -w)
J=$(sbatch --parsable --array=0-$((n-1)) -o $LOGD/vmas_%A_%a.log -J pl_vmas $HERE/run_vmas.sbatch)
echo "submitted vmas array $J (max-nb-spheres = $NV)"
echo "LASTJOB=$J"

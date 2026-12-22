#!/bin/bash
# SHAPE_JSON=<ROOT>/shape.json ROOT=<ROOT> TV=<n> TF=<n> bash submit.sh
set -eu
: "${SHAPE_JSON:?}" "${ROOT:?}" "${TV:?}" "${TF:?}"
HERE=$(cd "$(dirname "$0")" && pwd); LOGD=/groups/czhang/axk230084/source/_build/logs; mkdir -p $LOGD $ROOT/matfp/cand
export SHAPE_JSON ROOT TV TF RS="${RS:-1.5 2.0 2.2 2.4 2.6 3.0 5.0 9.0}"
n=$(echo $RS | wc -w)
J=$(sbatch --parsable --array=0-$((n-1)) -o $LOGD/matfp_%A_%a.log -J pl_matfp $HERE/run_matfp.sbatch)
echo "submitted matfp array $J (r = $RS)"
echo "LASTJOB=$J"

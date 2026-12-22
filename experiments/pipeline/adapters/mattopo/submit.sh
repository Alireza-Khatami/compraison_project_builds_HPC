#!/bin/bash
# SHAPE_JSON=<ROOT>/shape.json ROOT=<ROOT> TV=<n> TF=<n> bash submit.sh
set -eu
: "${SHAPE_JSON:?}" "${ROOT:?}" "${TV:?}" "${TF:?}"
HERE=$(cd "$(dirname "$0")" && pwd); LOGD=/groups/czhang/axk230084/source/_build/logs; mkdir -p $LOGD $ROOT/mattopo/cand
NS="${NS:-10 20 50 100 150 $TV}"; NS=$(echo $NS | tr " " "\n" | sort -nu | tr "\n" " ")
export SHAPE_JSON ROOT TV TF NS
n=$(echo $NS | wc -w)
J=$(sbatch --parsable --array=0-$((n-1)) -o $LOGD/mattopo_%A_%a.log -J pl_mattopo $HERE/run_mattopo.sbatch)
echo "submitted mattopo array $J (nb_spheres = $NS)"
echo "LASTJOB=$J"

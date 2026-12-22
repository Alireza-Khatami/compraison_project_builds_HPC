#!/bin/bash
# usage: SHAPE_JSON=<ROOT>/shape.json ROOT=<ROOT> TV=.. TF=.. bash submit.sh   (sbatch only; last line LASTJOB=<id>)
set -e
: "${SHAPE_JSON:?}" "${ROOT:?}" "${TV:?}" "${TF:?}"
D=$(cd "$(dirname "$0")" && pwd)
mkdir -p $ROOT/coverage_axis/cand /groups/czhang/axk230084/source/_build/logs
DILS=(${DILS:-0.002 0.005 0.0075 0.01 0.015 0.02})
export SHAPE_JSON ROOT TV TF DILS="${DILS[*]}"
J=$(sbatch --parsable --array=0-$((${#DILS[@]}-1)) -J ca_cand -o /groups/czhang/axk230084/source/_build/logs/coverage_axis_%A_%a.log $D/ca.sbatch)
echo "LASTJOB=$J"

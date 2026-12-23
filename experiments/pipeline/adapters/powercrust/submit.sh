#!/bin/bash
# usage: SHAPE_JSON=<ROOT>/shape.json ROOT=<ROOT> TV=.. TF=.. bash submit.sh   (sbatch only; last line LASTJOB=<id>)
set -e
: "${SHAPE_JSON:?}" "${ROOT:?}" "${TV:?}" "${TF:?}"
D=$(cd "$(dirname "$0")" && pwd)
mkdir -p $ROOT/powercrust/cand /groups/czhang/axk230084/source/_build/logs
NS=(${NS:-native 300 350 375 400 425 450 475 500})
NS_LIST="${NS[*]}"; export SHAPE_JSON ROOT TV TF NS_LIST   # bash cannot export arrays: pass a string
J=$(sbatch --parsable --array=0-$((${#NS[@]}-1)) -J pc_cand -o /groups/czhang/axk230084/source/_build/logs/powercrust_%A_%a.log $D/pc.sbatch)
echo "LASTJOB=$J"

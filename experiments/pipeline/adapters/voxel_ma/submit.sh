#!/bin/bash
# usage: SHAPE_JSON=<ROOT>/shape.json ROOT=<ROOT> TV=.. TF=.. bash submit.sh   (sbatch only; last line LASTJOB=<id>)
set -e
: "${SHAPE_JSON:?}" "${ROOT:?}" "${TV:?}" "${TF:?}"
D=$(cd "$(dirname "$0")" && pwd)
mkdir -p $ROOT/voxel_ma/cand /groups/czhang/axk230084/source/_build/logs
NVOX=(${NVOX:-64 96 128}); TTS=${TTS:-0.47 0.49 0.51}
export SHAPE_JSON ROOT TV TF NVOX="${NVOX[*]}" TTS
J=$(sbatch --parsable --array=0-$((${#NVOX[@]}-1)) -J vc_cand -o /groups/czhang/axk230084/source/_build/logs/voxel_ma_%A_%a.log $D/vc.sbatch)
echo "LASTJOB=$J"

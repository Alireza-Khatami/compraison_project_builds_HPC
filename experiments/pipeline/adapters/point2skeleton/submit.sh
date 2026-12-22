#!/bin/bash
# Point2Skeleton adapter: per-shape training (skelpoint_num = TV) -> inference -> .ma in the input frame. Knobs: REP (default 800 = 16000 iterations).
# usage: SHAPE_JSON=<ROOT>/shape.json ROOT=<ROOT> TV=<n> TF=<n> bash submit.sh
set -euo pipefail
: "${SHAPE_JSON:?}" "${ROOT:?}" "${TV:?}"
D=$(cd "$(dirname "$0")" && pwd); L=/groups/czhang/axk230084/source/_build/logs
export SHAPE_JSON ROOT TV REP=${REP:-800}
J1=$(sbatch --parsable --kill-on-invalid-dep=yes --open-mode=append -o $L/point2skeleton_train_%A.log $D/p2s_train.sbatch)
J2=$(sbatch --parsable --kill-on-invalid-dep=yes --open-mode=append --dependency=afterok:$J1 -o $L/point2skeleton_infer_%A.log $D/p2s_infer.sbatch)
echo "train=$J1 infer=$J2"
echo "LASTJOB=$J2"

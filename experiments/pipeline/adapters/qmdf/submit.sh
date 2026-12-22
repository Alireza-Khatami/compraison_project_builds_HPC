#!/bin/bash
# Q-MDF adapter: per-shape training -> DCUDF mesh extraction -> .ma (tag native; tag qmat<TV> = official Q-MAT simplification of it when native has > TV vertices).
# Knobs: QMDF_ITERS (default 910000 = README default, last checkpoint 900000; ~6.2 h on GPU in 0093 = ~24 ms/it), QMDF_CKPT_PERIOD (default 100000, or ITERS/3 if ITERS<=100000), QMDF_MAXB (eval max_batch, default 20000).
# Extraction took ~20 min, conversion + Q-MAT ~10 min (native mesh ~600k vertices on 0093).
# usage: SHAPE_JSON=<ROOT>/shape.json ROOT=<ROOT> TV=<n> TF=<n> bash submit.sh
set -euo pipefail
: "${SHAPE_JSON:?}" "${ROOT:?}" "${TV:?}"
D=$(cd "$(dirname "$0")" && pwd); L=/groups/czhang/axk230084/source/_build/logs
export SHAPE_JSON ROOT TV
export QMDF_ITERS=${QMDF_ITERS:-910000}
if [ -z "${QMDF_CKPT_PERIOD:-}" ]; then if [ "$QMDF_ITERS" -gt 100000 ]; then QMDF_CKPT_PERIOD=100000; else QMDF_CKPT_PERIOD=$((QMDF_ITERS/3)); fi; fi
[ "$QMDF_CKPT_PERIOD" -ge 1 ] && [ "$QMDF_CKPT_PERIOD" -lt "$QMDF_ITERS" ] || { echo "bad QMDF_CKPT_PERIOD=$QMDF_CKPT_PERIOD for QMDF_ITERS=$QMDF_ITERS"; exit 1; }
export QMDF_CKPT_PERIOD QMDF_MAXB=${QMDF_MAXB:-20000}
TIME=2-00:00:00; [ "$QMDF_ITERS" -le 100000 ] && TIME=06:00:00
O="--parsable --kill-on-invalid-dep=yes --open-mode=append"
J1=$(sbatch $O --time=$TIME -o $L/qmdf_train_%A.log $D/qmdf_train.sbatch)
J2=$(sbatch $O --dependency=afterok:$J1 -o $L/qmdf_eval_%A.log $D/qmdf_eval.sbatch)
J3=$(sbatch $O --dependency=afterok:$J2 -o $L/qmdf_finish_%A.log $D/qmdf_finish.sbatch)
echo "train=$J1 eval=$J2 finish=$J3 iters=$QMDF_ITERS ckpt_period=$QMDF_CKPT_PERIOD"
echo "LASTJOB=$J3"

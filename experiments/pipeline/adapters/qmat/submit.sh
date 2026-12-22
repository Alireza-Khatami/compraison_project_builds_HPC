#!/bin/bash
# SHAPE_JSON=<ROOT>/shape.json ROOT=<ROOT> TV=<n> TF=<n> bash submit.sh   (HIRES=0 disables the raw_obj variant)
set -eu
: "${SHAPE_JSON:?}" "${ROOT:?}" "${TV:?}" "${TF:?}"
HERE=$(cd "$(dirname "$0")" && pwd); LOGD=/groups/czhang/axk230084/source/_build/logs; mkdir -p $LOGD $ROOT/qmat/cand
RAW=$(sed -n "s/.*\"raw_obj\": \"\(.*\)\",/\1/p" "$SHAPE_JSON"); INP=$(sed -n "s/.*\"input_obj\": \"\(.*\)\",/\1/p" "$SHAPE_JSON")
QJ="sf:$TV sf:$((TV*9/10))"
if [ "${HIRES:-1}" = 1 ] && [ -f "$RAW" ] && [ $(grep -c "^f " "$RAW") -ge $((2*$(grep -c "^f " "$INP"))) ]; then QJ="$QJ hires:$TV"; fi
export SHAPE_JSON ROOT TV TF QJ
n=$(echo $QJ | wc -w)
J=$(sbatch --parsable --array=0-$((n-1)) -o $LOGD/qmat_%A_%a.log -J pl_qmat $HERE/run_qmat.sbatch)
echo "submitted qmat array $J ($QJ)"
echo "LASTJOB=$J"

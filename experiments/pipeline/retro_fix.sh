#!/bin/bash
# usage: bash retro_fix.sh ROOT item [item ...]    item = method:name (e.g. voxel_ma:result_qmat). Submit-only (login-node safe).
# For results of a finished shape that failed or were replaced: removes runaway vertices from a Q-MAT variant (original kept), moves the old eval dir aside (eval_prev_<ts>),
# re-evaluates just these items (eval_one.sbatch with EVAL_LIST), then moves figure/ + summary aside (*_prev_<ts>) and reruns the figure chain.
set -e
S=/groups/czhang/axk230084/source; PIPE=$S/experiments/pipeline; PYJ=/groups/xguo/axk230084/conda/envs/nqmat/bin/python
ROOT=$1; shift; TS=$(date +%H%M%S); export ROOT SHAPE_JSON=$ROOT/shape.json
: > $ROOT/eval_retro_list.txt; mkdir -p $ROOT/eval_prev_$TS
for it in "$@"; do m=${it%%:*}; n=${it##*:}
  [ "$n" = result_qmat ] && $PYJ -I $PIPE/lib/drop_runaway.py $ROOT/$m/final $n
  [ -d $ROOT/eval/${m}__$n ] && mv $ROOT/eval/${m}__$n $ROOT/eval_prev_$TS/
  echo $ROOT/$m/final/$n.ma >> $ROOT/eval_retro_list.txt
done
N=$(wc -l < $ROOT/eval_retro_list.txt)
E=$(EVAL_LIST=$ROOT/eval_retro_list.txt sbatch --parsable --export=ALL --array=1-$N -o $S/_build/logs/pl_eval_retro_%A_%a.log $PIPE/lib/eval_one.sbatch)
W=$(sbatch --parsable --export=ALL --dependency=afterany:$E -p cpu-preempt -c 1 --mem=4G -t 00:10:00 -J pl_retrofig -o $S/_build/logs/pl_retrofig_%j.log --wrap="cd $ROOT && mv figure figure_prev_$TS && mv summary.md summary_prev_$TS.md && mv summary.csv summary_prev_$TS.csv && { [ ! -f MISSING_EVAL.txt ] || mv MISSING_EVAL.txt MISSING_EVAL_prev_$TS.txt; } && sbatch --export=ALL $PIPE/lib/figure_chain.sbatch")
echo "$ROOT: eval array $E ($N items) -> refigure job $W"

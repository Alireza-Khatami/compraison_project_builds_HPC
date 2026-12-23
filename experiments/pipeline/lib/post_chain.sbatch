#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH -J pl_evalchain
#SBATCH -c 1
#SBATCH --mem=2G
#SBATCH -t 00:20:00
# env: SHAPE_JSON ROOT (optional ONLY="m1 m2", EVAL_TIME=hh:mm:ss). After all per-method post jobs: list results, submit the evaluation array (exact size), then the figure chain behind it.
source /groups/czhang/axk230084/source/_build/scripts/common.sh
set -ex
PIPE=$S/experiments/pipeline
ls $ROOT/*/final/result.ma $ROOT/*/final/result_qmat.ma 2>/dev/null | sort > $ROOT/eval_list.txt
for m in $(ls -d $ROOT/*/ | xargs -n1 basename | grep -vE "^(logs|eval|figure)$"); do [ -f $ROOT/$m/final/result.ma ] || echo "$m: no valid result (all candidates failed, see logs)" >> $ROOT/MISSING.txt; done
if [ -n "${ONLY:-}" ]; then PAT=$(echo $ONLY | sed "s/ /|/g"); grep -E "/($PAT)/final/" $ROOT/eval_list.txt > $ROOT/eval_list.tmp; mv $ROOT/eval_list.tmp $ROOT/eval_list.txt; fi  # ONLY="m1 m2": evaluate just these methods
N=$(wc -l < $ROOT/eval_list.txt); cat $ROOT/eval_list.txt
E=$(sbatch --parsable --export=ALL --array=1-$N ${EVAL_TIME:+--time=$EVAL_TIME} -o $S/_build/logs/pl_eval_%A_%a.log $PIPE/lib/eval_one.sbatch)
F=$(sbatch --parsable --export=ALL --dependency=afterany:$E -o $S/_build/logs/pl_figchain_%j.log $PIPE/lib/figure_chain.sbatch)
echo "eval array $E (1-$N), figure chain $F" | tee $ROOT/chain_jobs.txt

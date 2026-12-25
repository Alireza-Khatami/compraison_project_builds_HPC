#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH -J sc_chain2
#SBATCH -c 1
#SBATCH --mem=2G
#SBATCH -t 00:10:00
# env: ROOT. After both simplifier arrays (finished or failed): lists what is missing (MISSING_SIMPLIFY.txt, a failed task never hides), evaluates every existing final/result.ma, then chain3.
source /groups/czhang/axk230084/source/experiments/simplify_compare/common.sh
set -ex
: > $SC/MISSING_SIMPLIFY.txt
for g in $(cat $SC/items.txt); do for v in qmat structmat; do [ -s $SC/${g}--$v/final/result.ma ] || echo "${g}--$v" >> $SC/MISSING_SIMPLIFY.txt; done; done
cat $SC/MISSING_SIMPLIFY.txt
find $SC -path '*/final/result.ma' | sort > $SC/eval_list.txt
N=$(wc -l < $SC/eval_list.txt); L=$S/_build/logs
E=$(sbatch --parsable --export=ALL,ROOT=$SC,SHAPE_JSON=$SC/shape.json,EVAL_LIST=$SC/eval_list.txt --array=1-$N -o $L/sc_eval_%A_%a.log $PIPE/lib/eval_one.sbatch)
C=$(sbatch --parsable --export=ALL --dependency=afterany:$E -o $L/sc_chain3_%j.log $HERE/chain3.sbatch)
echo "eval=$E ($N results) chain3=$C"

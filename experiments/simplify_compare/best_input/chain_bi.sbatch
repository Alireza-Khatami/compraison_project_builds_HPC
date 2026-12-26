#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH --time=00:30:00
#SBATCH -c 2
#SBATCH --mem=8G
# After the sweeps: collect candidates, evaluate them (array, exact size), then select. env: ROOT
source /groups/czhang/axk230084/source/experiments/simplify_compare/best_input/common_bi.sh
L=/groups/czhang/axk230084/source/_build/logs
need $PYJ -I $HERE/collect.py $ROOT
N=$(cat $BI/pool/N)
if [ "$N" -ge 1 ]; then
  E=$(sbatch --parsable --export=ALL,ROOT=$BI/pool,SHAPE_JSON=$BI/pool/shape.json,EVAL_LIST=$BI/pool/eval_list.txt --array=1-$N -o $L/bi_eval_%A_%a.log $HERE/eval_cand.sbatch)
  sbatch --parsable --export=ALL --dependency=afterany:$E -o $L/bi_select_%j.log $HERE/select_best_input.sbatch
else echo "no candidate to evaluate"; fi

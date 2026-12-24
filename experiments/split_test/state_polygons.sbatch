#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH -J split_poly
#SBATCH -c 2
#SBATCH --mem=24G
#SBATCH -t 00:30:00
# Compare the stage-1 state (--stage generate) with the state dumped by the combined run (--stage all --state) for every shape, incl. the polygon-level view.
T=/groups/czhang/axk230084/source/experiments/split_test; PY=/groups/xguo/axk230084/conda/envs/nqmat/bin/python
L=$((SLURM_ARRAY_TASK_ID+1)); IFS=$'\t' read -r ID KIND IN TV FLAG < <(sed -n "${L}p" $T/shapes.tsv)
echo "##### $ID"; $PY -I $T/state_diff.py $WORK/split/structmat/$ID/ref.state $WORK/split/structmat/$ID/s1.state

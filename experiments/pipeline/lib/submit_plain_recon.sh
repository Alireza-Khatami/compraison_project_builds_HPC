#!/bin/bash
# usage: bash submit_plain_recon.sh ROOTS_LIST   (plain reconstruction grids for the shapes in the list; fails if figure_plain/ exists)
set -e; S=/groups/czhang/axk230084/source; P=$S/experiments/pipeline/lib; export ROOTS_LIST=$1 TASKS=${1%.txt}_plain_tasks.txt
sbatch --wait --export=ALL -o $S/_build/logs/pl_plainprep_%j.log $P/plain_prep.sbatch
N=$(wc -l < $TASKS); NS=$(wc -l < $ROOTS_LIST)
A=$(sbatch --parsable --export=ALL --array=1-$N%40 -o $S/_build/logs/matplain_%A_%a.log $P/plain_render.sbatch)
C=$(sbatch --parsable --export=ALL --dependency=afterok:$A --array=1-$NS -o $S/_build/logs/matplaincomp_%A_%a.log $P/plain_compose.sbatch)
echo "tasks=$N render=$A compose=$C"

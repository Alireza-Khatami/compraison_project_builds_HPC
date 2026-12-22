#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH -J pl_list
#SBATCH -c 1
#SBATCH --mem=2G
#SBATCH -t 00:10:00
# env: ROOT. Lists every final/result*.ma (native results and Q-MAT variants) -> ROOT/eval_list.txt
set -ex
ls $ROOT/*/final/result.ma $ROOT/*/final/result_qmat.ma 2>/dev/null | sort > $ROOT/eval_list.txt
cat $ROOT/eval_list.txt; wc -l $ROOT/eval_list.txt

#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH -J matplaincomp
#SBATCH -c 2
#SBATCH --mem=8G
#SBATCH -t 00:15:00
# env: ROOTS_LIST; array task k = shape k. Writes $ROOT/figure_plain/mat_recon.{png,pdf} (8 columns like the error-map figure)
set -ex
R=$(sed -n "${SLURM_ARRAY_TASK_ID}p" $ROOTS_LIST); F=/groups/czhang/axk230084/source/experiments/0093/figure
N=$(/groups/xguo/axk230084/conda/envs/nqmat/bin/python -I -c "import json,sys;print(sum(1 for x in json.load(open(sys.argv[1])) if x[\"kind\"]==\"surface\"))" $R/figure_plain/runs.json)
NC=$((N<8?N+1:8))
/groups/xguo/axk230084/conda/envs/nqmat/bin/python -I $F/compose_figure.py --runs $R/figure_plain/runs.json --ncols $NC --kind surface --img_dir $R/figure_plain/panels --out $R/figure_plain/mat_recon \
  --note "Results are renormalised (except Ours, which is already in the input frame): the whole MAT is uniformly scaled + shifted to the input bbox (a diagnostic, not part of any method); Chamfer = Metro, relative to the input bbox diagonal."

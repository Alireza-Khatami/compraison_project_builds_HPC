#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH -J sc_compose
#SBATCH -c 2
#SBATCH --mem=8G
#SBATCH -t 00:15:00
# env: ROOT KIND (medial|surface) PANELS PREFIX [ERRMAX: default 0.003 for surface; empty = no colour bar]
source /groups/czhang/axk230084/source/experiments/simplify_compare/common.sh
set -ex
E=${ERRMAX-0.003}; [ "$KIND" = "medial" ] && E=
$PYJ -I $HERE/compose_matrix.py --sc $SC --runs $SC/figure/runs.json --img_dir $PANELS --kind $KIND --out $PREFIX ${E:+--err_max $E}

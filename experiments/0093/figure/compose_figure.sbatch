#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH -J matfigcomp
#SBATCH -c 2
#SBATCH --mem=8G
#SBATCH -t 00:15:00
#SBATCH -o /groups/czhang/axk230084/source/_build/logs/matfigcomp_%j.log
# env: OUT, NCOLS, NAME (output prefix), KIND (medial|surface), PAIRS=1 (rows from $OUT/pairs.json) or PAIRSFILE=<path>, CAMREF (reference camera.json)
set -ex
P=/groups/xguo/axk230084/conda/envs/nqmat/bin/python
F=/groups/czhang/axk230084/source/experiments/0093/figure
if [ -n "$PAIRSFILE" ]; then SEL="--pairs $PAIRSFILE"; elif [ -n "$PAIRS" ]; then SEL="--pairs $OUT/pairs.json"; else SEL="--runs $OUT/runs.json --ncols ${NCOLS:-7} --kind ${KIND:-medial}"; fi
$P -I $F/compose_figure.py $SEL --img_dir ${PANELS:-$OUT/panels} --out $OUT/${NAME:-mat_methods_0093} ${CAMREF:+--camera_ref $CAMREF} ${NOTE:+--note "$NOTE"} ${ERRMAX:+--err_max $ERRMAX}

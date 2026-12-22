#!/bin/bash
# usage (from /groups/czhang/axk230084/source/_build): [VARIANTS=1] [AZ= EL= MARGIN= LIGHT= PROJ=persp FOV=14] bash ../experiments/0093/figure/submit_figure.sh [name]
# chain: prep (cpu) -> render array (gpu, one task per panel: 14 medial + 14 reconstruction + the input shape) -> 2 compose jobs (medial grid, reconstruction grid).
# New folder per call; old figures are kept.
F=/groups/czhang/axk230084/source/experiments/0093/figure
R=/groups/czhang/axk230084/NQMAT/experiments/mat_methods_0093_20261221
export OUT=$R/figure_${1:-$(date +%m%d_%H%M%S)}
export SURF=1
N=29; [ -n "$VARIANTS" ] && N=37
P=$(sbatch --parsable --export=ALL $F/prep_figure.sbatch)
A=$(sbatch --parsable --export=ALL --dependency=afterok:$P --array=0-$((N-1)) $F/render_figure.sbatch)
C1=$(NAME=mat_medial_0093 KIND=medial NCOLS=7 sbatch --parsable --export=ALL --dependency=afterok:$A $F/compose_figure.sbatch)
C2=$(NAME=mat_recon_0093 KIND=surface NCOLS=8 sbatch --parsable --export=ALL --dependency=afterok:$A $F/compose_figure.sbatch)
echo "out=$OUT prep=$P array=$A (0-$((N-1))) compose medial=$C1 recon=$C2"

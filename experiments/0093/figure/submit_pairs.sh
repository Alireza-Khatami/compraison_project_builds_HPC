#!/bin/bash
# usage (from /groups/czhang/axk230084/source/_build): [RECON_JOB=<jobid of recon_metro_4 array>] [LIGHT=0.4] bash ../experiments/0093/figure/submit_pairs.sh [name]
# chain: (recon array) -> prep (cpu) -> render array (gpu, one task per panel not yet rendered) -> compose (cpu). New folder per call.
F=/groups/czhang/axk230084/source/experiments/0093/figure
R=/groups/czhang/axk230084/NQMAT/experiments/mat_methods_0093_20261221
export OUT=$R/figure_${1:-pairs_$(date +%m%d_%H%M%S)}
export SRCPANELS=${SRCPANELS:-$R/figure_v1/panels}
export LIGHT=${LIGHT:-0.4}
N=6   # panels missing from SRCPANELS: the 2 initial Q-MAT meshes and the 4 Q-MAT 351 variants
D=""; [ -n "$RECON_JOB" ] && D="--dependency=afterok:$RECON_JOB"
P=$(sbatch --parsable --export=ALL $D $F/prep_pairs.sbatch)
A=$(sbatch --parsable --export=ALL --dependency=afterok:$P --array=0-$((N-1)) $F/render_figure.sbatch)
export PAIRS=1 NAME=mat_pairs_0093 CAMREF=$SRCPANELS/camera.json
C=$(sbatch --parsable --export=ALL --dependency=afterok:$A $F/compose_figure.sbatch)
echo "out=$OUT prep=$P array=$A (0-$((N-1))) compose=$C"

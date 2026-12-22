#!/bin/bash
# unsimplified-vs-simplified rows as RECONSTRUCTIONS (output_surface.obj, no wireframe), same camera as the medial pairs figure.
# usage (from /groups/czhang/axk230084/source/_build): [LIGHT=0.4] bash ../experiments/0093/figure/submit_pairs_recon.sh [name]
# chain: prep (cpu) -> render array (gpu, 12 panels minus those already rendered) -> compose (cpu). New folder per call.
F=/groups/czhang/axk230084/source/experiments/0093/figure
R=/groups/czhang/axk230084/NQMAT/experiments/mat_methods_0093_20261221
export OUT=$R/figure_${1:-pairs_recon_$(date +%m%d_%H%M%S)}
export SRCPANELS=${SRCPANELS:-$R/figure_v1/panels}   # camera reference (and any panel of the same camera already rendered)
export LIGHT=${LIGHT:-0.4} SURF=1
N=12
P=$(sbatch --parsable --export=ALL $F/prep_pairs.sbatch)
A=$(sbatch --parsable --export=ALL --dependency=afterok:$P --array=0-$((N-1)) $F/render_figure.sbatch)
export PAIRS=1 NAME=mat_pairs_recon_0093 CAMREF=$SRCPANELS/camera.json NOTE="V, F: medial mesh of the method; Chamfer: reconstruction vs the input shape."
C=$(sbatch --parsable --export=ALL --dependency=afterok:$A $F/compose_figure.sbatch)
echo "out=$OUT prep=$P array=$A (0-$((N-1))) compose=$C"

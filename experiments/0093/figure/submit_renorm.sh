#!/bin/bash
# usage (from /groups/czhang/axk230084/source/_build): bash ../experiments/0093/figure/submit_renorm.sh [name]
# Renormalised variants (uniform scale + shift so the sphere bbox equals the input bbox; NOT part of the methods) for MATStruct 40/60 and MATTopo:
# stage+renorm -> recon + Metro array (recon_metro_5) -> runs.json -> per-vertex error array -> render array -> 2 composes (medial grid, error-map grid). persp FOV 14, same camera as figure_ours_persp.
E=/groups/czhang/axk230084/source/experiments/0093
F=$E/figure
R=/groups/czhang/axk230084/NQMAT/experiments/mat_methods_0093_20261221
export OUT=$R/figure_renorm_${1:-1} PANELS=$R/figure_renorm_${1:-1}/panels ERRMAX=0.003 PROJ=persp FOV=14 LIGHT=0.4
P=$(sbatch --parsable $F/renorm_prep.sbatch)
A=$(sbatch --parsable --dependency=afterok:$P --array=1-3 $E/evaluate/eval_recon_metro.sbatch $R/recon_list_renorm.txt $R/recon_metro_5)
M=$(sbatch --parsable --export=ALL --dependency=afterok:$A $F/prep_renorm_runs.sbatch)
X=$(sbatch --parsable --export=ALL --dependency=afterok:$M --array=0-4 $F/err_figure.sbatch)
D=$(sbatch --parsable --export=ALL --dependency=afterok:$X --array=0-10 $F/render_figure.sbatch)
export NOTE="renorm: uniform scale + shift of the whole MAT so its sphere bounding box equals the input's; a diagnostic, NOT part of the method. 40/60 = --convex 40 --concave 60. Error colour: distance to the input surface / bbox diagonal, same scale for all panels."
C1=$(NAME=mat_renorm_medial KIND=medial NCOLS=5 ERRMAX= CAMREF=$R/figure_ours_persp/panels/camera.json sbatch --parsable --export=ALL --dependency=afterok:$D $F/compose_figure.sbatch)
C2=$(NAME=mat_renorm_errmap KIND=surface NCOLS=6 CAMREF=$R/figure_ours_persp/panels/camera.json sbatch --parsable --export=ALL --dependency=afterok:$D $F/compose_figure.sbatch)
echo "out=$OUT stage=$P recon=$A runs=$M err=$X render=$D compose medial=$C1 errmap=$C2"

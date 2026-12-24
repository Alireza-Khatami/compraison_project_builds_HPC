#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH -J pl_figchain
#SBATCH -c 1
#SBATCH --mem=4G
#SBATCH -t 00:20:00
# env: SHAPE_JSON ROOT (ERRMAX PROJ FOV LIGHT optional). Builds runs.json + summary from the evaluations, then submits (exact sizes) the error-array, the render array and the 2 composes.
source /groups/czhang/axk230084/source/_build/scripts/common.sh
set -ex
PY=/groups/xguo/axk230084/conda/envs/nqmat/bin/python; PIPE=$S/experiments/pipeline; F=$S/experiments/0093/figure
$PY -I $PIPE/lib/make_manifest.py $ROOT
NS=$($PY -I -c "import json;r=json.load(open('$ROOT/figure/runs.json'));print(sum(1 for x in r if x['kind']=='surface'), len(r))")
set -- $NS; NSURF=$1; NALL=$2
export OUT=$ROOT/figure PANELS=$ROOT/figure/panels GT=$ROOT/original_ds.obj ERRMAX=${ERRMAX:-0.003} PROJ=${PROJ:-persp} FOV=${FOV:-14} LIGHT=${LIGHT:-0.4}
# err_figure.sbatch / render_figure.sbatch read OUT/runs.json; ERR files are written to OUT/err
sed "s#--gt \$R/original_ds.obj#--gt \${GT:-\$R/original_ds.obj}#" $F/render_figure.sbatch > $OUT/render_figure.sbatch; grep -q 'GT:-' $OUT/render_figure.sbatch
sed "s#--gt \$R/original_ds.obj#--gt \${GT:-\$R/original_ds.obj}#" $F/err_figure.sbatch > $OUT/err_figure.sbatch; grep -q 'GT:-' $OUT/err_figure.sbatch
X=$(sbatch --parsable --export=ALL --array=0-$((NSURF-1)) $OUT/err_figure.sbatch)
D=$(sbatch --parsable --export=ALL --dependency=afterok:$X --array=0-$((NALL-1)) $OUT/render_figure.sbatch)
NC=$((NSURF<8?NSURF+1:8))
export NOTE="Results are renormalised (except Ours, which is already in the input frame): the whole MAT is uniformly scaled + shifted to the input bbox (a diagnostic, not part of any method); Chamfer = Metro, relative to the input bbox diagonal. Error colour: distance to the input surface / bbox diagonal."
C1=$(NAME=mat_medial KIND=medial NCOLS=$((NSURF<8?NSURF:8)) ERRMAX= sbatch --parsable --export=ALL --dependency=afterok:$D $F/compose_figure.sbatch)
C2=$(NAME=mat_recon_errmap KIND=surface NCOLS=$NC sbatch --parsable --export=ALL --dependency=afterok:$D $F/compose_figure.sbatch)
NP=$($PY -I -c "import json,sys;print(len(json.load(open(sys.argv[1]))))" $ROOT/figure/pairs_medial.json)
if [ "$NP" -gt 0 ]; then
  C3=$(PAIRSFILE=$ROOT/figure/pairs_medial.json NAME=mat_pairs_medial ERRMAX= sbatch --parsable --export=ALL --dependency=afterok:$D $F/compose_figure.sbatch)
  C4=$(PAIRSFILE=$ROOT/figure/pairs_recon.json NAME=mat_pairs_recon sbatch --parsable --export=ALL --dependency=afterok:$D $F/compose_figure.sbatch)
  echo "pairs figures: medial=$C3 recon=$C4 ($NP rows)"
else echo "no Q-MAT variants: no before/after pairs figure"; fi
echo "figure jobs: err=$X render=$D compose medial=$C1 errmap=$C2"

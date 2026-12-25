#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH -J sc_chain3
#SBATCH -c 1
#SBATCH --mem=4G
#SBATCH -t 00:20:00
# env: ROOT. After the evaluations: manifest (summary + runs.json), error maps, renders (medial, error-coloured and plain reconstructions), then the three matrix pages (compose_matrix.py).
# Same camera, light and projection as the pipeline figures (az 35, el 25, margin 1.12, persp fov 14, light 0.4, error scale 0..3e-3).
source /groups/czhang/axk230084/source/experiments/simplify_compare/common.sh
set -ex
F=$S/experiments/0093/figure; L=$S/_build/logs
$PYJ -I $HERE/make_manifest_sc.py $SC
set -- $($PYJ -I -c "import json;r=json.load(open('$SC/figure/runs.json'));print(sum(1 for x in r if x['kind']=='surface'), len(r))"); NSURF=$1; NALL=$2
export GT=$SC/original_ds.obj PROJ=persp FOV=14 LIGHT=0.4 ERRMAX=0.003
OUT=$SC/figure; PL=$SC/figure_plain; mkdir -p $PL/panels
$PYJ -I -c "
import json
r=[dict((k,v) for k,v in x.items() if k!='err') for x in json.load(open('$OUT/runs.json')) if x['kind'] in ('surface','input')]
json.dump(r,open('$PL/runs.json','w'),indent=1); print(len(r))" > $PL/n.txt; NPL=$(cat $PL/n.txt)
for n in render err; do sed "s#--gt \$R/original_ds.obj#--gt \${GT:-\$R/original_ds.obj}#" $F/${n}_figure.sbatch > $OUT/${n}_figure.sbatch; grep -q 'GT:-' $OUT/${n}_figure.sbatch; done
X=$(sbatch --parsable --export=ALL,OUT=$OUT --array=0-$((NSURF-1)) $OUT/err_figure.sbatch)
D=$(sbatch --parsable --export=ALL,OUT=$OUT,PANELS=$OUT/panels --dependency=afterok:$X --array=0-$((NALL-1)) $OUT/render_figure.sbatch)
DP=$(sbatch --parsable --export=ALL,OUT=$PL,PANELS=$PL/panels,ERRMAX= --array=0-$((NPL-1)) $OUT/render_figure.sbatch)
C1=$(sbatch --parsable --export=ALL,KIND=medial,PANELS=$OUT/panels,PREFIX=$OUT/gallery_medial,ERRMAX= --dependency=afterok:$D $HERE/compose_matrix.sbatch)
C2=$(sbatch --parsable --export=ALL,KIND=surface,PANELS=$OUT/panels,PREFIX=$OUT/gallery_recon_errmap --dependency=afterok:$D $HERE/compose_matrix.sbatch)
C3=$(sbatch --parsable --export=ALL,KIND=surface,PANELS=$PL/panels,PREFIX=$PL/gallery_recon,ERRMAX= --dependency=afterok:$DP $HERE/compose_matrix.sbatch)
echo "err=$X render=$D plain=$DP compose medial=$C1 errmap=$C2 recon=$C3"

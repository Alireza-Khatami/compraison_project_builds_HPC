#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH -J recmetro_nosub
#SBATCH -c 8
#SBATCH --mem=48G
#SBATCH -t 03:00:00
#SBATCH -o /groups/czhang/axk230084/source/_build/logs/recmetro_nosub_%A_%a.log
# usage: sbatch --array=1-N eval_recon_metro.sbatch LIST OUTROOT   (LIST: one result.ma path per line)
set -ex
LIST=$1; OUTROOT=$2
MA=$(sed -n "${SLURM_ARRAY_TASK_ID}p" $LIST)
NAME=$(echo "$MA" | sed 's#.*/mat_methods_0093_20261221/##; s#/final/#__#; s#/#__#; s#\.ma$##')
PY=/groups/xguo/axk230084/conda/envs/nqmat/bin/python
UTILS=/groups/xguo/axk230084/src/Neural-QMAT/utils
MESH="/groups/xguo/axk230084/data/abc_full_10k/ABC_input(use scaled_sf.obj)/01_00040093_6f8f50d16c8a4ef7abda5aea_trimesh_000/01_00040093_6f8f50d16c8a4ef7abda5aea_trimesh_000_scaled_sf.obj"
export METRO_BIN=/groups/czhang/dal863969/JQEM/BaseMeshConstructor/build/metro
echo "$MA -> $NAME"
$PY -I /groups/czhang/axk230084/source/experiments/0093/evaluate/eval_recon_metro_nosub.py $UTILS "$MESH" "$MA" $OUTROOT/$NAME 0.0013136979292434888 -0.6693892302205326 -0.4847133627928164 -0.4196833893220581

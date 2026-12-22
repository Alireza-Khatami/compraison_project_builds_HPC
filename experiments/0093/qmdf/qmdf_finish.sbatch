#!/bin/bash
#SBATCH -J qmdffinish
#SBATCH --partition=cpu-preempt
#SBATCH --cpus-per-task=4
#SBATCH --mem=64G
#SBATCH --time=08:00:00
# Q-MDF mesh -> result.ma (native) and result_qmat351.ma (official Q-MAT simplification of it, not part of Q-MDF).
source /groups/czhang/axk230084/source/_build/scripts/common.sh
PY=$CONDA_ROOT/envs/cmp_coverage_axis/bin/python
G=$S/experiments/0093
M=/groups/czhang/axk230084/NQMAT/experiments/mat_methods_0093_20261221/qmdf
QR=$M/work
IN="/groups/xguo/axk230084/data/abc_full_10k/ABC_input(use scaled_sf.obj)/01_00040093_6f8f50d16c8a4ef7abda5aea_trimesh_000/01_00040093_6f8f50d16c8a4ef7abda5aea_trimesh_000_scaled_sf.obj"
PLY=${PLY:-$QR/experiments/m0093/mesh/m0093_0.005_xyz.ply}
M=${OUTM:-$M}; mkdir -p $M
ls -la $QR/experiments/m0093/mesh
need $PY $G/qmdf/qmdf_to_ma.py $PLY "$IN" $M/native.ma
$PY $G/common/finalize.py $M $M/native.ma method="Q-MDF (run_train.py + DCUDF/evaluate.py, confs/normal.conf)" \
  params="python run_train.py -d m0093 -n m0093 (defaults, 910000 it) ; python DCUDF/evaluate.py --conf normal_m0093.conf (README option 1; conf copy with paths+checkpoint_900000) ; input normalised internally to the unit box, mesh mapped back" \
  jobs="train 4342825, eval 4342870" \
  notes="Native Q-MDF output: dense medial surface mesh (resolution 256), no count control and no radii (r = distance to the input surface, added in qmdf_to_ma.py). result_qmat351.ma = qmat_cli --target 351 on that mesh (official Q-MAT, not part of Q-MDF)."
# Q-MAT variant
W=$M/qmat351; rm -rf $W; mkdir -p $W; cd $W
$PY - <<PYEOF
import trimesh; trimesh.load("$IN", process=False).export("m0093.off")
PYEOF
cp $M/native.ma m0093.ma
NV=$(head -n 1 m0093.ma | cut -d' ' -f1); echo "native vertices $NV"
if [ "$NV" -gt 351 ]; then
  need $S/non_github/qmat_build/qmat_cli m0093.off --target 351
  OUT=$(ls m0093.ma___v_351___*.ma | head -n 1); echo "qmat out $OUT"
  $PY $G/common/finalize.py $M $W/$OUT name=result_qmat351.ma method="Q-MDF mesh simplified by official Q-MAT (qmat_cli --target 351)" params="qmat_cli m0093.off --target 351 on native.ma" jobs=$SLURM_JOB_ID notes="Variant, not part of Q-MDF."
fi

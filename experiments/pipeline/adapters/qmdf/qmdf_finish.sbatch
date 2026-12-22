#!/bin/bash
#SBATCH -J qmdf_finish
#SBATCH --partition=cpu-preempt
#SBATCH --cpus-per-task=4
#SBATCH --mem=64G
#SBATCH --time=08:00:00
#SBATCH --requeue
# Q-MDF mesh -> cand/native/result.ma (input frame, r = distance to the input surface); cand/qmat<TV> = qmat_cli --target TV on it if native has more than TV vertices.
source /groups/czhang/axk230084/source/_build/scripts/common.sh
A=$S/experiments/pipeline/adapters/qmdf; G=$S/experiments/0093
PY=$CONDA_ROOT/envs/cmp_coverage_axis/bin/python
jget() { $PY -c "import json,sys;print(json.load(open(sys.argv[1]))[sys.argv[2]])" "$SHAPE_JSON" "$1"; }
IN=$(jget input_obj); QR=$ROOT/qmdf/work; DN=shape; ITERS=${QMDF_ITERS:-910000}; PER=${QMDF_CKPT_PERIOD:-100000}; CK=checkpoint_$(( (ITERS-1)/PER*PER ))
PLY=$QR/experiments/$DN/mesh/${DN}_0.005_xyz.ply; need test -s $PLY
C=$ROOT/qmdf/cand/native; mkdir -p $C
need $PY $G/qmdf/qmdf_to_ma.py $PLY "$IN" $C/result.ma
PRM="python run_train.py -d shape -i $ITERS --checkpoint_period $PER (README defaults otherwise) ; python DCUDF/evaluate.py --conf normal_shape.conf (confs/normal.conf copy, $CK, max_batch ${QMDF_MAXB:-20000}) ; input normalised internally to the unit box, mesh mapped back"
need $PY $A/write_json.py $C/result.ma "$IN" "$SHAPE_JSON" "$PRM" "Native Q-MDF output: dense medial surface mesh (resolution 256), no count control; radius = exact distance to the input surface (qmdf_to_ma.py). $ITERS training iterations."
NV=$(head -n 1 $C/result.ma | cut -d" " -f1); echo "native vertices $NV, TV $TV"
if [ "$NV" -gt "$TV" ]; then
  C2=$ROOT/qmdf/cand/qmat$TV; mkdir -p $C2; W=$ROOT/qmdf/work/qmat_$SLURM_JOB_ID; mkdir -p $W; cd $W
  need $PY -c "import trimesh; trimesh.load(\"$IN\", process=False).export(\"shape.off\")"
  cp $C/result.ma shape.ma
  need $S/non_github/qmat_build/qmat_cli shape.off --target $TV
  OUT=$(ls shape.ma___v_${TV}___*.ma | head -n 1); echo "qmat out $OUT"; need test -n "$OUT"
  cp $OUT $C2/result.ma
  need $PY $A/write_json.py $C2/result.ma "$IN" "$SHAPE_JSON" "qmat_cli shape.off --target $TV on the native Q-MDF .ma" "Q-MDF native mesh simplified by the official Q-MAT (not part of Q-MDF)."
else echo "native has <= TV vertices: no qmat candidate"; fi
ls -R $ROOT/qmdf/cand | head

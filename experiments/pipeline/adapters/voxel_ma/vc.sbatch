#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH --time=02:00:00
#SBATCH --cpus-per-task=4
#SBATCH --mem=32G
# Voxel Cores: solid voxelisation at N voxels on the long side, vol2ma with a list of lambda pruning thresholds tt; one candidate per tt.
# env: SHAPE_JSON ROOT ; array index selects N from NVOX ; TTS = tt list
source /groups/czhang/axk230084/source/_build/scripts/common.sh
E=$S/experiments/pipeline/adapters/voxel_ma
activate cmp_coverage_axis
PY=$CONDA_PREFIX/bin/python
sj() { $PY -I -c "import json;print(json.load(open('$SHAPE_JSON'))['$1'])"; }
NVOX=(${NVOX_LIST:-64 96 128}); N=${NVOX[$SLURM_ARRAY_TASK_ID]}; TTS=(${TTS:-0.47 0.49 0.51})
IN=$(sj input_obj)
O=$ROOT/voxel_ma/work/n$N; rm -rf $O; mkdir -p $O; cd $O
$PY -I $E/voxelize_mrc.py "$IN" vol.mrc $N || exit 3
VC=$S/voxel_ma/bazel-bin/main_voroUtility
cp $S/voxel_ma/cycle8.txt . || exit 3
TTL=$(IFS=,; echo "${TTS[*]}")
echo "$VC -md=vol2ma vol.mrc $O/vc.ply -tt=$TTL -fullOrPruned=0 -outToDotma=true"
$VC -md=vol2ma vol.mrc $O/vc.ply -tt=$TTL -fullOrPruned=0 -outToDotma=true || exit 4
nok=0
for T in "${TTS[@]}"; do
  F=$O/vc_thinned$T.ma
  [ -s $F ] || { echo "MISSING $F"; exit 5; }
  nv=$(head -1 $F | cut -d" " -f1)
  if [ "$nv" -lt 2 ]; then echo "tt=$T gives a degenerate result ($nv vertex): no candidate"; continue; fi
  C=$ROOT/voxel_ma/cand/n${N}_t$T; rm -rf $C; mkdir -p $C
  $PY -I $E/vc_to_ma.py $F vol.mrc.json "$IN" $C/result.ma > $O/map_$T.log || { cat $O/map_$T.log; exit 6; }
  $PY -I $E/fin.py $C/result.ma $C/result.json voxel_ma "volume_voxelized $N voxels; voroUtility -md=vol2ma vol.mrc vc.ply -tt=$TTL -fullOrPruned=0 -outToDotma=true; kept vc_thinned$T.ma" "$IN voxelized solid" "Voxel Cores has no count target; tt (lambda pruning) and voxel count N set the size. Voxel index space mapped back to the input frame" || exit 7
  nok=$((nok+1))
done
[ $nok -ge 1 ] || { echo "no valid candidate for N=$N"; exit 8; }

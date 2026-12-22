#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH --time=00:30:00
#SBATCH --mem=16G
# usage: sbatch finalize_vc.sbatch RUNDIR T OUTNAME   (maps vc_thinned<T>.ma back to the mesh frame, writes <root>/voxel_ma/<OUTNAME>.ma/.json)
source /groups/czhang/axk230084/source/_build/scripts/common.sh
activate cmp_coverage_axis
RD=$1; T=$2; N=$3
R=/groups/czhang/axk230084/NQMAT/experiments/mat_methods_0093_20261221
E=/groups/czhang/axk230084/source/experiments/0093
python -I $E/voxel_ma/vc_to_ma.py $R/voxel_ma/$RD/vc_thinned$T.ma $R/voxel_ma/$RD/vol.mrc.json $R/_inputs_A/sf.off $R/voxel_ma/$N.ma
python -I $E/common/finalize_ma.py $R/voxel_ma/$N.ma $R/voxel_ma/$N.json voxel_ma "volume_voxelized N voxels; voroUtility -md=vol2ma vol.mrc vc.ply -tt=<list> -fullOrPruned=0 -outToDotma=true; kept vc_thinned$T.ma (run $RD)" "sf.off (298 v/592 f) voxelized solid" "Voxel Cores has no count target; lambda pruning threshold tt tuned. Output in voxel index space mapped back to mesh frame" ""

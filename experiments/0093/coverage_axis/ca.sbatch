#!/bin/bash
#SBATCH -J ca0093
#SBATCH --partition=gpu-preempt
#SBATCH --gres=gpu:1
#SBATCH --cpus-per-task=4
#SBATCH --mem=16G
#SBATCH --time=01:00:00
# Coverage Axis++ on 0093: mesh_to_ma -> plusplus selection (dilation sweep) -> QMAT connection. Settings changed only in a copy of the script.
source /groups/czhang/axk230084/source/_build/scripts/common.sh
use_cuda; activate cmp_coverage_axis
G=/groups/czhang/axk230084/source/experiments/0093
R=/groups/czhang/axk230084/NQMAT/experiments/mat_methods_0093_20261221/coverage_axis/run_${SLURM_JOB_ID}
SRC=$S/Coverage_Axis
IN="/groups/xguo/axk230084/data/abc_full_10k/ABC_input(use scaled_sf.obj)/01_00040093_6f8f50d16c8a4ef7abda5aea_trimesh_000/01_00040093_6f8f50d16c8a4ef7abda5aea_trimesh_000_scaled_sf.obj"
mkdir -p $R/input $R/output; cd $R
cp $SRC/{utils.py,mesh_to_ma.py,Coverage_Axis_connection.py,Coverage_Axis_plusplus_mesh.py} .
need python $G/common/prep.py "$IN" $R/input/m0093
# mesh_to_ma.py fails on this CAD mesh (scipy Delaunay: singular circumsphere on coplanar vertices; see notes). Initial MA from the official Q-MAT code instead (CGAL).
( cd input && need $S/non_github/qmat_build/qmat_cli m0093.off > qmat_ma.log 2>&1; tail -n 3 qmat_ma.log; ls; )
grep "^v " input/m0093.ma > input/m0093_VD.txt; head -n 1 input/m0093.ma; wc -l input/m0093_VD.txt
export LD_LIBRARY_PATH=$CONDA_PREFIX/lib:$LD_LIBRARY_PATH
for DIL in ${DILS:-0.01 0.02 0.03 0.04 0.05 0.07 0.1}; do
  echo "##### dilation $DIL"
  sed "s/^real_name = .*/real_name = 'm0093'/; s/^dilation = .*/dilation = $DIL/; s/max_iter=100/max_iter=${MAXIT:-100}/" Coverage_Axis_plusplus_mesh.py > ca_run.py
  grep -E "^(real_name|surface_sample_num|dilation|inner_points) =|max_iter=" ca_run.py | grep -v def
  python ca_run.py 2>&1 | grep -v "it/s\]" | tail -n 5
  mkdir -p try_$DIL; cp output/mesh_selected_inner_points.txt try_$DIL/
  python Coverage_Axis_connection.py --mesh ./input/m0093.off --ma ./input/m0093.ma --selected ./output/mesh_selected_inner_points.txt --qmat $SRC/skel_connection/QMAT/build/QMAT --out try_$DIL/skel 2>&1 | tail -n 6
  head -n 1 try_$DIL/skel.ma | sed "s/^/RESULT dilation=$DIL header: /"
done

#!/bin/bash
#SBATCH --time=00:30:00
#SBATCH --cpus-per-task=4
#SBATCH --mem=16G
# Checks binaries exist, have no missing shared libs, and Python envs import on a GPU node.
source /groups/czhang/axk230084/source/_build/scripts/common.sh
use_gcc9; use_cuda
echo "GPU: $(hostname) $(echo $CUDA_VISIBLE_DEVICES)"
chk() { # label env path
  activate $2 >/dev/null; export LD_LIBRARY_PATH=$CONDA_PREFIX/lib:$LD_LIBRARY_PATH
  if [ -x "$3" ]; then echo "[bin ok ] $1 $3 missing-libs: $(ldd $3 2>&1 | grep -c 'not found')"; ldd $3 2>&1 | grep "not found" | head -5; else echo "[bin MISSING] $1 $3"; fi
}
chk MATFP cmp_cxx $S/MATFP/build/MATFP
chk MATFP_PRE cmp_cxx $S/MATFP/build/MATFP_PRE
chk MATTOPO cmp_cxx $S/MATTopo/build/bin/MATTOPO
chk MATStruct cmp_cxx $S/MATStruct/build/bin/VolumeVoronoiGPU
chk VMAS cmp_cxx $S/VMAS-code/build/stage/bin/vmas
chk CA_QMAT cmp_cxx $S/Coverage_Axis/skel_connection/QMAT/build/QMAT
chk powercrust cmp_cxx $S/non_github/powercrust_src/powercrust
chk simplify cmp_cxx $S/non_github/powercrust_src/simplify
chk orient cmp_cxx $S/non_github/powercrust_src/orient
chk qmat_official cmp_qmat $S/non_github/qmat_build/qmat
ls -la $S/voxel_ma/bazel-bin/main_voroUtility 2>&1 | head -2
py() { activate $1 >/dev/null; shift; echo "--- python $*"; (cd $S && python -I -c "$@" 2>&1 | tail -n 6); }
activate cmp_point2skeleton >/dev/null; echo "--- Point2Skeleton"; (cd $S/Point2Skeleton/src/pointnet2 && python -c "import torch;print('torch',torch.__version__,'cuda',torch.cuda.is_available());import _ext;print('_ext import OK')" 2>&1 | tail -n 5)
activate cmp_skeletonlearning >/dev/null; echo "--- SkeletonLearning"; python -c "import torch,gudhi,scipy,tabulate,bpy;from pygel3d import hmesh;print('torch',torch.__version__,'cuda',torch.cuda.is_available(),'imports OK')" 2>&1 | tail -n 4
activate cmp_coverage_axis >/dev/null; echo "--- Coverage_Axis"; python -c "import torch,trimesh,scipy;print('torch',torch.__version__,'cuda',torch.cuda.is_available(),'imports OK')" 2>&1 | tail -n 4
activate cmp_qmdf >/dev/null; echo "--- QMDF"; python -c "import torch,jax,flax,open3d,pytorch3d;print('torch',torch.__version__,'cuda',torch.cuda.is_available(),'imports OK')" 2>&1 | tail -n 4

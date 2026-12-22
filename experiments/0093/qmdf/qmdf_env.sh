# sourced by the QMDF jobs: cmp_qmdf + CUDA jaxlib from the side dir (cmp_qmdf itself holds the CPU jaxlib)
source /groups/czhang/axk230084/source/_build/scripts/common.sh
use_cuda; activate cmp_qmdf
export JAXSITE=/groups/czhang/axk230084/jax_cuda_site
NV=$CONDA_PREFIX/lib/python3.10/site-packages/nvidia
export LD_LIBRARY_PATH=$(ls -d $NV/*/lib | tr '\n' ':')$LD_LIBRARY_PATH
export PYTHONPATH=$JAXSITE:$S/QMDF:${PYTHONPATH:-}
export XLA_PYTHON_CLIENT_PREALLOCATE=false
export QR=/groups/czhang/axk230084/NQMAT/experiments/mat_methods_0093_20261221/qmdf/work
export IN="/groups/xguo/axk230084/data/abc_full_10k/ABC_input(use scaled_sf.obj)/01_00040093_6f8f50d16c8a4ef7abda5aea_trimesh_000/01_00040093_6f8f50d16c8a4ef7abda5aea_trimesh_000_scaled_sf.obj"

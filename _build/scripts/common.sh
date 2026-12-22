# Sourced by every build job. Logs go to stdout (Slurm -o file).
set -uo pipefail
export S=/groups/czhang/axk230084/source
export CONDA_ROOT=/groups/czhang/axk230084/conda
source $CONDA_ROOT/etc/profile.d/conda.sh
source /etc/profile.d/lmod.sh 2>/dev/null
# xguo conda pkgs cache hit "Disk quota exceeded"; use czhang
export CONDA_PKGS_DIRS=$CONDA_ROOT/pkgs PIP_CACHE_DIR=$CONDA_ROOT/pip_cache TMPDIR=${TMPDIR:-/groups/czhang/axk230084/tmp}
mkdir -p $TMPDIR $PIP_CACHE_DIR
# some CMake deps clone git@github.com:...; no ssh key for that, use https (env-only, no gitconfig change)
export GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=url.https://github.com/.insteadOf GIT_CONFIG_VALUE_0=git@github.com:
echo "=== $(date) node=$(hostname) job=${SLURM_JOB_ID:-none} part=${SLURM_JOB_PARTITION:-none}"
use_gcc9() {
  export GCC9=/opt/ohpc/pub/compiler/gcc/9.4.0/bin
  export PATH=$GCC9:$PATH CC=$GCC9/gcc CXX=$GCC9/g++
}
use_cuda() { export CUDA_HOME=/opt/ohpc/pub/unpackaged/apps/cuda/11.7.0 CUDAToolkit_ROOT=/opt/ohpc/pub/unpackaged/apps/cuda/11.7.0; export PATH=$CUDA_HOME/bin:$PATH LD_LIBRARY_PATH=$CUDA_HOME/lib64:${LD_LIBRARY_PATH:-}; echo "nvcc: $(which nvcc)"; nvcc --version | tail -n 2; }
activate() {
  conda activate $CONDA_ROOT/envs/$1 || { echo "ACTIVATE FAILED $1"; exit 2; }
  # user PATH has ~/bin and base conda ahead of the env; put the env first
  export PATH=$CONDA_PREFIX/bin:$PATH
  export LD_LIBRARY_PATH=$CONDA_PREFIX/lib:${LD_LIBRARY_PATH:-}
  echo "python: $(which python)  pip: $(which pip)  cmake: $(which cmake 2>/dev/null)"
}
need() { "$@" || { echo "STEP FAILED: $*"; exit 1; }; }

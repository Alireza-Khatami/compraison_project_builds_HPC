# Sourced by every build job. Logs go to stdout (Slurm -o file).
set -uo pipefail
export S=/groups/czhang/axk230084/source
export CONDA_ROOT=/groups/czhang/axk230084/conda
source $CONDA_ROOT/etc/profile.d/conda.sh
echo "=== $(date) node=$(hostname) job=${SLURM_JOB_ID:-none} part=${SLURM_JOB_PARTITION:-none}"
use_gcc9() {
  export GCC9=/opt/ohpc/pub/compiler/gcc/9.4.0/bin
  export PATH=$GCC9:$PATH CC=$GCC9/gcc CXX=$GCC9/g++
  export LD_LIBRARY_PATH=/opt/ohpc/pub/compiler/gcc/9.4.0/lib64:${LD_LIBRARY_PATH:-}
}
use_cuda() { module load cuda/11.7.0; echo "nvcc: $(which nvcc)"; nvcc --version | tail -2; }
activate() { conda activate $CONDA_ROOT/envs/$1 || { echo "ACTIVATE FAILED $1"; exit 2; }; }
need() { "$@" || { echo "STEP FAILED: $*"; exit 1; }; }

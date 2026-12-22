#!/bin/bash
#SBATCH -J f_jaxlib
#SBATCH --partition=cpu-preempt
#SBATCH --cpus-per-task=4
#SBATCH --time=00:30:00
source /groups/czhang/axk230084/source/_build/scripts/common.sh
activate cmp_qmdf
set -x
need pip install jaxlib==0.4.13 -f https://storage.googleapis.com/jax-releases/jax_releases.html
python -c "import jax,jaxlib,flax,optax;print(jax.__version__,jaxlib.__version__,jax.devices())"
echo "FIX jaxlib OK"

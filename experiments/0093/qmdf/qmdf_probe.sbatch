#!/bin/bash
#SBATCH -J qmdfprobe
#SBATCH --partition=gpu-preempt
#SBATCH --gres=gpu:1
#SBATCH --cpus-per-task=4
#SBATCH --mem=16G
#SBATCH --time=00:30:00
# Is a CUDA jaxlib needed for QMDF training? Install jaxlib 0.4.13+cuda11 into a side dir (cmp_qmdf untouched) and time it.
source /groups/czhang/axk230084/source/_build/scripts/common.sh
use_cuda; activate cmp_qmdf
J=/groups/czhang/axk230084/jax_cuda_site; mkdir -p $J
nvidia-smi -L
echo "--- CPU jaxlib:"; python -c "import jax; print(jax.devices())"
pip install --no-deps --target $J "jaxlib==0.4.13+cuda11.cudnn86" -f https://storage.googleapis.com/jax-releases/jax_cuda_releases.html 2>&1 | tail -n 4
NV=$CONDA_PREFIX/lib/python3.10/site-packages/nvidia
export LD_LIBRARY_PATH=$(ls -d $NV/*/lib | tr '\n' ':')$LD_LIBRARY_PATH
echo "--- CUDA jaxlib:"
PYTHONPATH=$J python - <<PY
import time, jax, jax.numpy as jnp
print(jax.__version__, jax.devices())
x = jnp.ones((8192, 256)); w = jnp.ones((256, 256))
f = jax.jit(lambda x, w: jnp.tanh(x @ w).sum()); g = jax.jit(jax.grad(lambda w, x: jnp.tanh(x @ w).sum()))
g(w, x).block_until_ready(); t = time.time()
for _ in range(100): g(w, x).block_until_ready()
print("100 grad steps", time.time() - t)
PY

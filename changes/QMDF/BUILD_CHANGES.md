# Build changes: QMDF (upstream 34fa660)

**Source changes: none.** All deviations are in the Python env (`cmp_qmdf`, Python 3.10, because the pinned Pillow 12.2.0 needs >=3.10). Script: `_build/scripts/pip_qmdf.sbatch`, requirements: `_build/qmdf_requirements_clean.txt`.
- `plyfile==1.0.3` (upstream list resolves to 1.1.4, which needs numpy>=2, but numpy==1.22.4 is pinned).
- `tensorboard==2.12.3` (tensorflow_cpu 2.12.0 needs <2.13).
- `skimage` -> `scikit-image` (PyPI name); duplicate PyYAML lines collapsed.
- `jaxlib==0.4.13` from the JAX wheel index (`scripts/fix_qmdf_jaxlib.sbatch`): upstream pins `jax==0.4.13` only, pip chose jaxlib 0.4.30 (incompatible), PyPI has no jaxlib below 0.4.18. This is the CPU build (no GPU for jax).
- torch 2.2.0+cu118; pytorch3d v0.7.4 built from source on gpu-preempt (no wheel on PyPI, Meta wheel index 403): CUDA 11.7 nvcc, `NVCC_FLAGS=-std=c++17`, `FORCE_CUDA=1`, `TORCH_CUDA_ARCH_LIST="7.5;8.0;8.6"`, host compiler wrapper `_build/shims/g++-c17` (rewrites pytorch3d's hardcoded `-std=c++14` to `c++17`, required by torch 2.2 headers).
- `DCUDF/PowerDiagram` built with cmake from the same env.

## Run-time environment changes for the 0093 experiment (2026-12-21; no source change)
- Training (`run_train.py`) is jax: the CPU `jaxlib==0.4.13` in `cmp_qmdf` runs it on CPU only. The CUDA build `jaxlib==0.4.13+cuda11.cudnn86` (JAX wheel index) is installed with `pip --target /groups/czhang/axk230084/jax_cuda_site` and put first on `PYTHONPATH` in the QMDF jobs (`experiments/0093/qmdf/qmdf_env.sh`); the CUDA libraries come from torch's pip `nvidia/*` packages on `LD_LIBRARY_PATH`. `cmp_qmdf` itself is unchanged. `XLA_PYTHON_CLIENT_PREALLOCATE=false` so torch (DCUDF) can share the GPU.
- Jobs exclude the Blackwell nodes `g-08-[02-04]` (CC 12.0): jax 0.4.13 / CUDA 11.7 fails there with `CUDA_ERROR_INVALID_IMAGE`.
- `DCUDF/evaluate.py` reads `base_exp_dir`, `data_dir` and the checkpoint name from the conf; a copy of `confs/normal.conf` with those three values set (diff in the job log) is used, the upstream conf is untouched.

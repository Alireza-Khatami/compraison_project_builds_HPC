# Build changes: SkeletonLearning (upstream e572c36)

**Source changes: none.** Env `cmp_skeletonlearning` with Python 3.11 (the pinned `bpy` has no wheel for older Pythons); pip install of the project requirements (`_build/scripts/pip_skeletonlearning.sbatch`). BlenderToolbox submodule initialised via https.

## Run-time environment changes for the 0093 experiment (2026-12-21; no source change)
- `gudhi==3.9.0` in `cmp_skeletonlearning` (pip, replacing 3.13.0): `skeleton.py:122` calls `gudhi.alpha_complex.AlphaComplex`, a module that gudhi >= 3.10 no longer provides.
- `TORCH_FORCE_NO_WEIGHTS_ONLY_LOAD=1` in the job: torch >= 2.6 defaults `torch.load(weights_only=True)`, which cannot unpickle the shipped `Pretrained/*.net` (whole-model pickles).
- `main.py` hardcodes `delta` (0.03) and `time_limit` (100 s). The driver `experiments/0093/skeletonlearning/sk_run.py` makes the same calls as `main.py` (sample_mesh, build_neural_skeleton with the same arguments, to_obj) and takes `delta` from the command line; seeds numpy/torch with 0. `main.py` itself is untouched.

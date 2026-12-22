# Build changes: Point2Skeleton (upstream 95bffc2)

**Source changes: none.**
- Env `cmp_point2skeleton` (Python 3.7, torch 1.1.0), CUDA extension built with `TORCH_CUDA_ARCH_LIST="7.0+PTX" python setup.py build_ext --inplace` on gpu-preempt.
- `data.zip` and `weights.zip` (OneDrive links, not downloadable from the cluster) were downloaded in a browser, copied from the laptop and unzipped into `data/` and `weights/`. `src/test.py` default paths (`../data`, `../weights`) already match.
- Smoke test (job 4342140): `test.py --gpu 0` wrote 418 shapes before the job time limit.

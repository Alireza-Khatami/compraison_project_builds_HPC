# Adapter contract (all-methods pipeline)

Every method has `experiments/pipeline/adapters/<method>/submit.sh`. The orchestrator runs it on the login node (it only calls sbatch, no compute):

    SHAPE_JSON=<ROOT>/shape.json ROOT=<ROOT> TV=<target vertices> TF=<target faces> bash submit.sh

* Read everything about the shape from `shape.json` (name, dir, input_obj = `<name>_scaled_sf.obj` in the 0..1000 frame, sf_obj = `.obj__sf.obj` ([-0.5,0.5] frame), msh = tet mesh, poisson_xyz, geogram, raw_obj, TV, TF, frame{SC,TR,...}). No hard-coded shape names or paths from the 0093 experiments.
* Submit sbatch jobs: a sweep over the method's size parameter(s) as ONE `--array` job (and a dependent chain when a step needs a previous one, e.g. train -> infer). Parameter lists must be small (<= ~8 candidates) and chosen from what worked on 0093 (see the existing scripts in `experiments/0093/<method>/`, `experiments/0093/groupB/`, `results_groupB.md`, `GROUP_A.md`). Use the best flags found there (MATStruct: `--convex 40 --concave 60`).
* Every sbatch writes its log to `/groups/czhang/axk230084/source/_build/logs/<method>_%A_%a.log`. Partition: gpu-preempt (+ `--gres=gpu:1 --exclude=g-08-[02-04],g-03-06`) only for CUDA methods, cpu-preempt otherwise. Never run compute on the login node.
* Output per candidate: `$ROOT/<method>/cand/<tag>/result.ma` and `result.json`.
  - `.ma`: header `nV nE nF`, lines `v x y z r`, `e a b`, `f a b c` (0-based), in the INPUT frame (same frame as `input_obj`), radii in the same units. Vertices not used by any face are allowed (counted in nV).
  - `result.json`: at least `ok` (true), `n_vertices`, `n_edges`, `n_faces`, `params` (the exact command / settings), `notes`.
  - A candidate that fails must exit non-zero with the real cause in its log (fail loud), never write a fake result.
* The LAST line printed by `submit.sh` must be `LASTJOB=<jobid>[:<jobid>...]`; `--dependency=afterok:<that>` must mean "all candidates exist".
* DO NOT change method source code. If a source change is unavoidable: write a patch under `patches/<project>/`, an entry in `changes/<project>/BUILD_CHANGES.md`, and tell the orchestrator. Env/flags/include-path changes are fine.
* Generic radii: if a method outputs no radii, radius = exact distance to the input surface (trimesh `ProximityQuery`), say so in `notes`.
* Do not `git commit`/`git push` (the orchestrator commits). New files only inside `experiments/pipeline/adapters/<method>/`.
* Validate on 0093 (TV 351, TF 738): the candidates must reproduce the earlier results (`$R/<method>/final/result.ma`, R=/groups/czhang/axk230084/NQMAT/experiments/mat_methods_0093_20261221) in vertex/face count to within the method's own run-to-run variation, and the `.ma` must be in the same frame (compare bounding boxes with `$R/<method>/final/result.ma`).

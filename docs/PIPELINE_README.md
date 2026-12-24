# MAT-methods comparison: how to run everything (2026-12-24)

One README for the whole comparison: build, run each method, select, reconstruct, evaluate, render, compose, tables, PDF galleries, the three.js viewer. Every command below was read from the scripts on disk; where a value is a default that a script can override, the override is named.

Companion notes (details and history, not repeated here):
- `md_files/mat_repos_2026-12-21/mat_repos.md` (repo list), `build_flags_and_usage.md` (compile flags, CLI), `best_params.md` (paper-best settings per method)
- `md_files/mat_pipeline_2026-12-22/mat_pipeline.md` (pipeline log, fixes, per-shape findings)
- `md_files/mat_tables_2026-12-24/` (`make_tables.py`, `make_galleries.py`)

## 0. Where things live

| What | Where |
|---|---|
| Official method repos, builds, pipeline code | HPC `/groups/czhang/axk230084/source` = GitHub `Alireza-Khatami/compraison_project_builds_HPC` (branch `main`) |
| Pipeline | `source/experiments/pipeline/` (`run_all.sh`, `run_many.sh`, `prep_shape.py`, `adapters/<method>/`, `lib/`, `CONTRACT.md`) |
| Figure scripts (Blender render, compose, error) | `source/experiments/0093/figure/` |
| Eval scripts | `source/experiments/0093/evaluate/` (`eval_recon_metro.py`, `eval_recon_metro_nosub.py`); copies in `md_files/mat_pipeline_2026-12-22/` |
| Project metric code (not in the HPC repo) | `/groups/xguo/axk230084/src/Neural-QMAT/utils/` (`eval_nqmat_run.py`, `mat_web_viewer/ref_metrics.py`, `remesh_ma_to_surface.py`) |
| Job logs | `source/_build/logs/` (`<method>_%A_%a.log`, `pl_*`, `matfig*`) |
| Run outputs (CAD-17) | `/groups/czhang/axk230084/NQMAT/experiments/pipeline/cad17_20261222/<shape>_V<TV>_F<TF>/` (list: `roots_list.txt` there) |
| Ours (per-shape network) | `/groups/czhang/axk230084/NQMAT/experiments/ngf_budget_nn_run_top_20_shapes/<shape>/` |
| Local results | `D:\projects\Neural_QMAT\cad17_20261222\` (tables, galleries, per-shape downloads), `D:\projects\Neural_QMAT\mat_cad17_viewer_data_20261224\` (viewer data) |

Conda environments (HPC): `/groups/xguo/axk230084/conda/envs/nqmat` (pipeline Python, trimesh, scipy; used with `python -I`); under `/groups/czhang/axk230084/conda/envs/` (`CONDA_ROOT` in `_build/scripts/common.sh`): `cmp_cxx` (C++ methods + `qmat_cli`), `cmp_coverage_axis` (Coverage Axis++, Point2Skeleton) and `blender` (renders). Each method's own env/flags: `build_flags_and_usage.md`.

Ground rules that apply to every step:
- **No method source is changed.** A change that cannot be avoided goes to `patches/<project>/` plus `changes/<project>/BUILD_CHANGES.md` first. Flags, env and include paths are fine.
- **Nothing runs on the login node.** Scripts either only call `sbatch`, or are submitted. GPU methods use `gpu-preempt` (`--gres=gpu:1`, exclude `g-08-[02-04]`, CUDA binaries also `g-03-06`); the rest `cpu-preempt`. Batches are `--array` jobs.
- **Fail loud.** A failed candidate exits non-zero with the cause in its log; no fake results.
- Put `--array`, `-o`, `--dependency` **before** the script path in `sbatch`.

## 1. The comparison rule

Target = our simplified medial mesh: `TV` vertices, `TF` faces (per shape). A competitor result **meets the target when V >= TV** (more vertices is fine, fewer is not). Among candidates that meet it the smallest V (then F) is selected; if none does, the largest V is taken and flagged `meets_target = false` (grey italic in the tables, never ranked). If the selected result has more than `TV` vertices (`over_budget`), a second, labelled result "**+ Q-MAT**" is made by running the official Q-MAT (`qmat_cli --target TV`) on it. That step is not part of the competitor method and is always labelled.

MATStruct always runs with `--convex 40 --concave 60`.

## 2. Run the whole pipeline for one shape

Login node, submits only:

```bash
cd /groups/czhang/axk230084/source/experiments/pipeline
bash run_all.sh SHAPE TV TF [--methods a,b,c] [--out ROOT]
```

- `SHAPE` = dataset folder name or a unique prefix, e.g. `01_00040093` (dataset: `/groups/xguo/axk230084/data/abc_full_10k/ABC_input(use scaled_sf.obj)`; the folder name contains a space).
- `--out` must be a new folder (the script refuses an existing `shape.json`). Default `.../pipeline/<prefix>_V<TV>_F<TF>_<timestamp>`.
- Default methods: `powercrust voxel_ma matfp mattopo matstruct structmat qmat vmas coverage_axis point2skeleton skeletonlearning qmdf` (a method without an adapter is skipped with a warning). The CAD-17 runs used the first ten; Point2Skeleton and Q-MDF have adapters but were not part of the 17-shape run.
- Many shapes: `bash run_many.sh LIST OUT_BASE [--methods ...]` where each LIST line is `SHAPE_PREFIX TV TF`; it calls `run_all.sh` once per line into `OUT_BASE/<prefix>_V<TV>_F<TF>`.

What it does, in order (all `sbatch`, dependency-chained):

1. `prep_shape.py` writes `ROOT/shape.json` and `ROOT/original_ds.obj`. It also defines the **dataset frame** used by every metric: `x' = (x - c)/s`, `c` = mean of the input's vertices, `s` = max distance from `c` (so `SC = 1/s`, `TR = -c/s`). Inputs it needs: `<name>_scaled_sf.obj` (0..1000 frame), `<name>.obj__sf.obj`, `<name>.obj_.msh`, the Poisson `.xyz`, `.geogram`, raw obj. It asserts each file exists.
2. Each adapter's `submit.sh` submits that method's candidate sweep as one array and prints `LASTJOB=<id>` last.
3. After each method, `lib/post.sbatch`: `select_best.py` (rule above) -> `ROOT/<method>/final/{result.ma,result.json,selection.json}`; `drop_runaway.py --check-only` (a method's own result is never edited); if over budget, the "+ Q-MAT" result `result_qmat.ma`, from which `drop_runaway.py` removes runaway vertices with their edges and faces (original kept as `result_qmat.with_runaway.*`).
4. `lib/post_chain.sbatch` lists every `final/result*.ma` into `ROOT/eval_list.txt` and submits the evaluation array (`eval_one.sbatch`, one task per line), then the figure chain behind it. Methods with no valid result are written to `ROOT/MISSING.txt`.
5. `lib/figure_chain.sbatch` builds `runs.json` + `summary.csv/.md` and submits error arrays, render arrays and composes (section 5).

`.ma` format used everywhere: header `nV nE nF`, lines `v x y z r`, `e a b`, `f a b c` (0-based), in the **input frame**. Per-candidate output: `ROOT/<method>/cand/<tag>/result.ma` + `result.json` (`ok`, `n_vertices`, `n_edges`, `n_faces`, `params` = the exact command, `notes`). If a method outputs no radii, radius = exact distance to the input surface.

## 3. Run each method on its own

Every adapter reads `shape.json` and needs the env `SHAPE_JSON ROOT TV TF`:

```bash
SHAPE_JSON=ROOT/shape.json ROOT=ROOT TV=351 TF=738 bash adapters/<method>/submit.sh
```

Settings below are the adapter defaults (override by env var where named). Paper-best settings and their sources are in `best_params.md`.

| Method (adapter) | Partition | Candidate sweep (array) | Command per candidate |
|---|---|---|---|
| Power Crust (`powercrust`) | cpu | `NS=native 300 350 375 400 425 450 475 500` poles kept | `powercrust -i pts.xyz -m 100`, then `simplify -i poleinfo -o simp -n N -r 0.5 -p 0`, then `powercrust -p -i simp -m 100`; inner poles |
| Voxel Cores (`voxel_ma`) | cpu | voxels `NVOX=64 96 128`, thresholds `TTS=0.15 0.3 0.47 0.49 0.51` | voxelise to `.mrc`, `voroUtility -md=vol2ma vol.mrc vc.ply -tt=<TT> -fullOrPruned=0 -outToDotma=true` |
| MATFP (`matfp`) | cpu | `RS=1.5 2.0 2.2 2.4 2.6 3.0 5.0 9.0` | `MATFP_PRE <obj> --sub 0 --save 1 --show 0`, then `matfp_cli mesh_<name>.geogram --r R --thinning 0.3` (CLI driver added by us; the GUI-only sigma is not settable) |
| MATTopo (`mattopo`) | gpu | initial spheres `NS=10 20 50 100 150 TV` | `MATTOPO <tet mesh> N cad` under Xvfb (`gui_capture.sh` stops it once the `.ma`/`.ply` are written) |
| MATStruct (`matstruct`) | gpu | Poisson density `-p 5 10 15 20 40` | `VolumeVoronoiGPU -i <name>.obj_.msh -p P --convex 40 --concave 60` under Xvfb |
| Structural MAT (`structmat`) | cpu | single run | headless build of the user's fork: `--input <obj> --output <obj> --target-vertices TV` |
| Q-MAT, official (`qmat`) | cpu | `sf:TV`, `sf:0.9*TV`, plus `hires:TV` when the raw obj has >= 2x the input faces (`HIRES=0` disables) | `qmat_cli mesh.off --target T` (CLI driver we wrote; k = 1e-5 default) |
| VMAS (`vmas`) | cpu | `NV = TV, 0.9*TV` | `vmas_cli mesh.off --auto-stop --max-iterations 5000 --max-nb-spheres N --frame original --sphere-correction 0` under Xvfb (CLI driver we wrote) |
| Coverage Axis++ (`coverage_axis`) | gpu | dilation `0.002 0.005 0.0075 0.01 0.015 0.02` | `Coverage_Axis_plusplus_mesh.py` copy with `dilation=D, max_iter=TV, surface_sample_num=1500`, then `Coverage_Axis_connection.py` (Q-MAT based connection) |
| Neural Skeleton (`skeletonlearning`) | gpu | delta `0.1 0.125 0.15 0.175 0.2 0.225 0.25 0.3` | `sk_run.py shape.obj skel.obj DELTA` (main.py settings: 10000 learning points, time_limit 100, 64 x 6 Sine) |
| Point2Skeleton (`point2skeleton`) | gpu | per-shape **training** (overfit one shape), `skelpoint_num = TV` (must be <= 2000), `REP=800` -> 16000 iterations, then inference | README train command with `--point_num 2000`; chain train -> infer -> `.ma` |
| Q-MDF (`qmdf`) | gpu | per-shape training `QMDF_ITERS=910000` (about 6 h) -> DCUDF mesh -> `.ma`; if native has more than TV vertices, a `qmat<TV>` candidate via `qmat_cli` | `run_train.py -d <shape> -i ITERS --checkpoint_period P`, then `DCUDF/evaluate.py` |

Notes:
- GUI-only methods (MATTopo, MATStruct, VMAS in their upstream form) are run headless. VMAS and MATFP use CLI drivers we wrote on top of the unmodified sources (`md_files/mat_cli_drivers_2026-12-21/`).
- Seeds are random in several methods; counts vary between runs.
- MATStruct has no count parameter, hence the density sweep; Voxel Cores has none either, hence voxel resolution x threshold. The tool default `-tt 0.04` gives many more vertices than our sweep's 0.15 (01_00047054's Voxel Cores result at 0.15 covers only 27% of the bar; see `mat_pipeline.md`).

## 4. Reconstruction and evaluation (the metric)

`lib/eval_one.sbatch` (array task k = line k of `ROOT/eval_list.txt`; 8 CPUs, 48 GB, 3 h) does, per result `.ma`:

1. `renorm_ma.py`: uniformly scale and shift the whole MAT so its sphere bounding box (centre +- radius) matches the input's bounding box (one scale from the input's longest axis, boxes centred on each other). **A diagnostic, not part of any method**; both versions are always evaluated and reported (`raw_*` and `renorm_*` columns). Written to `eval/<name>/<name>_renorm.ma` with `renorm.json` (scale, shift, residuals).
2. For `raw` and `renorm`: `eval_recon_metro.py` calls the project's own functions as `ref_metrics.original_row` does: normalise to the dataset frame, `remesh_ma_to_surface.py` (equal-area refine to 200k vertices, resolution 256, interior skipped), then `eval_nqmat_run.surface_stats` with the Metro backend (5M samples per direction, binary `metro` from `/groups/czhang/dal863969/JQEM/BaseMeshConstructor/build/metro`) plus sphere tangency. Output `eval/<name>/<raw|renorm>/original_eval.json` and `original_mat/output_surface.obj`.
3. **Fallback**: a MAT with no faces (edge-only), or one the equal-area refine rejects (`RefineError`, non-manifold), is reconstructed without subdivision via `eval_recon_metro_nosub.py`; `raw.nosub.flag` / `renorm.nosub.flag` is written and the result is marked **†** everywhere. Any other failure stops the task.

Metric definitions (`eval_nqmat_run.surface_stats`, dataset frame, input bbox diagonal as the unit where "relative"):

| Column | Meaning |
|---|---|
| `metro_chamfer_rel` (**"Chamfer" in all tables/figures**, shown x1e-3) | (mean of recon->input mean distance + input->recon mean distance) / 2, divided by the input bbox diagonal. Metro, 5M samples. |
| `hausdorff` (x1e-3) | max of the two Metro maxima, dataset-frame units |
| `chamfer_l1` | recon->gt mean + gt->recon mean, dataset units (the `--cd l1` option of the compose script plots this instead) |
| `rms`, `chamfer_l2` | Metro RMS-based |
| `normal_rms_deg`, `pairs_over_20deg_pct` | adjacent-face normal angle roughness of the reconstruction |
| `tangency_pct` | sphere tangency (`eval_nqmat_run.tangency`, `within_tol_pct`): percent of MAT spheres with `|r - d| < 0.002` (dataset frame, `TANGENT_TOL`), where `d` = distance from the sphere centre to the input surface. The json also has the median / p95 of `|r - d|` and the share of spheres poking out by more than 1% / 5% of `r`. |
| `p95`, `p99` | 1M-sample KD-tree percentiles (Metro has none) |

`summary.csv` per shape has: `result, V, E, F, meets_target, nosub_recon, renorm_scale, raw_*` and `renorm_*` versions of hausdorff / chamfer_l1 / metro_chamfer_rel / tangency_pct, plus `renorm_normal_rms_deg`. `summary.md` is the same as a table.

Resubmit just some evaluations (slow Voxel Cores ones, after a fix): `ONLY="m1 m2"` and `EVAL_TIME=hh:mm:ss` in the environment of `post_chain.sbatch`; move the old `eval/<name>` to `eval_prev_*` first (never overwrite).

## 5. Figures (render, error map, compose)

`lib/figure_chain.sbatch` runs after the evaluations. Defaults: `ERRMAX=0.003`, `PROJ=persp`, `FOV=14`, `LIGHT=0.4`.

1. `lib/make_manifest.py ROOT` -> `ROOT/figure/runs.json` (one entry per result: id, label, kind `medial`/`surface`, mesh paths, V/F, metrics), `pairs_medial.json` / `pairs_recon.json` (native vs "+ Q-MAT", for every method that needed the Q-MAT step), and `summary.csv/.md`. Everything uses the **renormalised** results. Ours is appended last when `ROOT/ours/ours.json` exists (section 6).
2. **Error map** (`0093/figure/err_figure.sbatch` -> `compute_err.py`, array over the surface-kind runs): for every vertex of the renormalised reconstruction, the exact point-to-triangle distance to the input surface (trimesh `ProximityQuery`) divided by the input bbox diagonal. Saved as `ROOT/figure/err/<id>.npy` (float32, vertex order of the obj) with `<id>.json` (mean, median, p95, p99, max). It is **per-vertex distance to the input**, not the Metro sample statistics; the colour map is shown 0..`ERRMAX` (3e-3) with turbo (`errcmap.py`), the **same scale for every panel and every shape**.
3. **Render** (`0093/figure/render_figure.sbatch` -> `render_mat_blender.py`, gpu, array over `runs.json`, 1 h each; first render on a new GPU type can take ~9 min for kernel compilation). Blender comes from the `blender` env and the toolbox in `Blender/blender_toolbox/blendertoolbox`; the existing renderers are untouched. One PNG per run. The camera is fixed from the **input** shape: `--az 35 --el 25 --margin 1.12 --proj persp --fov 14 --light 0.4` (`--proj ortho` is available). Medial panels draw faces plus any edge on no face as a cylinder (radius 1.5x the wire thickness), so edge-only results are not blank. Surface panels are coloured by the error array when `--err_max` is given, plain otherwise.
4. **Compose** (`0093/figure/compose_figure.sbatch` -> `compose_figure.py`, cpu, ~10 s): crops every panel with one common box and writes PNG + PDF. All captions live in this file: the method name under each panel, the `V .. F ..` line, the `Chamfer .. x1e-3` line and the **†** mark, the † footnote, the "Unsimplified"/"Simplified" headers and row labels. `--cd rel|l1` picks the Chamfer shown, `--ncols N` the grid width, `--kind medial|surface`, `--err_max` adds the colour bar, `--pairs FILE` makes the before/after rows, `--note` an extra footer line. Method display names: `make_runs.py` and `make_pairs.py`.

Outputs per shape in `ROOT/figure/`: `mat_medial` (medial meshes), `mat_recon_errmap` (reconstructions coloured by error), `mat_pairs_medial` and `mat_pairs_recon` (before/after, only if a Q-MAT variant exists). Re-running writes new folders; old ones are kept as `figure_prev_<timestamp>`.

Plain reconstruction renders (no error colour, for the reconstruction gallery): `lib/submit_plain_recon.sh ROOTS_LIST` (login node) -> `plain_prep` / `plain_render` / `plain_compose` into `ROOT/figure_plain/` (`mat_recon.png`).

6-column versions used by the galleries: `lib/gallery_compose.sbatch` (array over `ROOTS_LIST`, 1..17) writes `ROOT/figure_gallery/{mat_medial,mat_recon,mat_recon_errmap}.png`.

## 6. Ours (the neural method)

Each shape has its own trained network (overfit to that shape): run `ovf_top20_L3F6W49_pe8_w30_lr4x_s2p`, checkpoint `two_stage_sup_train_both_nqmat_model_999.pt`.

`lib/stage_ours.py ROOT [RUN]` (array wrapper `stage_ours.sbatch`) stages `ROOT/ours/{mat_dsframe.ma, output_surface.obj, original_eval.json, ours.json, stage_note.txt}`:
- **Medial panel = `coarse_<shape>.npz`**, the coarse medial mesh from our simplification stage (V and F equal `TV`/`TF`, asserted; no radii, set to 0 for rendering). It is the network's **input**, not its output.
- **Reconstruction and metrics = the network's output**: `export_<run>/output_surface.obj` and `eval/eval_<run>.json`, **copied, not recomputed**. The Metro sample count (5M) matches the other methods; whether the remesh settings match theirs has not been checked.
- Ours is already in the dataset frame, so raw == renorm and scale = 1.
- Checks (raise on failure): coarse V/F equal the targets; coarse vertices inside the input bbox with a slack of 0.02 x bbox diagonal (approved once; worst case seen 1.59%); surface in the dataset frame; eval json has `metro_chamfer_rel`.

State this in the paper: Ours is trained per shape, which the competitors are not (Point2Skeleton and Q-MDF are the other per-shape trained ones).

## 7. Tables, PDF galleries

**Tables** (`md_files/mat_tables_2026-12-24/make_tables.py`):

```bash
python make_tables.py CSV_DIR tables.tex   # CSV_DIR = the per-shape summary.csv files named <shape>_V<TV>_F<TF>.csv
pdflatex tables.tex                        # MiKTeX on the laptop
```

Four landscape tables: renormalised Chamfer, renormalised Hausdorff, raw Chamfer, raw Hausdorff. Rows = methods (native and "+ Q-MAT"), Ours last; columns = shapes (last five digits of the id) plus a "Target V" row. Per column best = gold + bold, second = silver, third = bronze. Only results that meet the target are ranked; below-target results are grey italic; **†** = no-subdivision reconstruction (Structural MAT† takes many medals this way, read those with care); "--" = no result. Current copy: `D:\projects\Neural_QMAT\cad17_20261222\tables\` (`tables.pdf`, `tables.tex`, `csv/`).

**Galleries** (`make_galleries.py`):

```bash
python make_galleries.py SRC_DIR OUT_DIR [medial recon recon_errmap]
# SRC_DIR/<shape>_V<TV>_F<TF>/{mat_medial.png, mat_recon.png, mat_recon_errmap.png}  (the 6-column figures from figure_gallery/)
pdflatex gallery_medial.tex gallery_recon.tex gallery_recon_errmap.tex   # one run each
```

Each PDF: a title page, then one landscape page per shape (`width=\linewidth, height=0.93\textheight`, keep aspect), bookmarked by shape id. Images are downscaled to 3200 px into `OUT_DIR/img/`. Current: `D:\projects\Neural_QMAT\cad17_20261222\galleries_6col\` (18 pages each; sources in `galleries_6col\src`). Download the 6-column figures first:

```bash
bash md_files/mat_pipeline_2026-12-22/download_cad17.sh [SHAPE ...]   # per-shape figures, summary, finals, eval jsons to D:\projects\Neural_QMAT\cad17_20261222\
```

(The reconstruction surfaces are about 850 MB per shape and stay on the cluster.)

## 8. Interactive viewer (three.js + MeshLab)

`utils/mat_web_viewer/mat_cad17_viewer/`:

```bash
python build_data.py [SRC] [OUT] [--shapes 01_00040119 ...] [--web_faces 60000] [--jobs 6] [--force]
bash D:/projects/Neural_QMAT/run_mat_cad17_viewer.sh [port]     # default http://localhost:8795/index.html
```

- `SRC` = `D:\projects\Neural_QMAT\cad17_20261222\viewer_src` (a tar of the run: per shape `shape.json`, `summary.csv`, `original_ds.obj`, `figure/runs.json`, `figure/err/*.npy`, `eval/<result>/renorm/original_mat/{mat_dsframe.ma,output_surface.obj}`, `ours/`). `OUT` = `D:\projects\Neural_QMAT\mat_cad17_viewer_data_20261224` (2.3 GB for 17 shapes).
- Panels: input + every method + Ours in one view with a shared camera; dropdowns for shape (17), view (medial mesh / reconstruction / error map) and columns; missing results stay blank; the metric tables (per shape and all shapes, raw and renormalised, with the medals) are on the page; the MeshLab button on each panel opens the **full-resolution** file (`meshlab/<id>.recon.ply` has the error as vertex colour and scalar; `<id>.medial.ply` has the radius as quality and the face-less edges as an edge element). `serve.py` launches `C:\Program Files\VCG\MeshLab\meshlab.exe`; a browser alone cannot.
- Web copies of reconstructions above 60,000 faces are thinned by vertex clustering (mean error per cluster) and labelled "(thinned)". The data files are `.mesh`, not `.bin`, because IDM captures `.bin` downloads.
- Port 8795 was chosen because 8783 is used by another viewer; Windows lets two servers bind the same port silently, so check before choosing another.

## 9. Typical session

```bash
# 1. one shape (HPC login node)
cd /groups/czhang/axk230084/source/experiments/pipeline
bash run_all.sh 01_00040119 139 241 --out /groups/czhang/axk230084/NQMAT/experiments/pipeline/<new_folder>
# 2. watch: squeue -u $USER ; logs in source/_build/logs ; ROOT/MISSING.txt lists methods with no valid result
# 3. Ours + figures with Ours
sbatch --array=1-N -o ... lib/stage_ours.sbatch     # ROOTS_LIST env; then re-run the figure chain
# 4. laptop
bash md_files/mat_pipeline_2026-12-22/download_cad17.sh 01_00040119
python md_files/mat_tables_2026-12-24/make_tables.py D:/.../tables/csv D:/.../tables/tables.tex
python md_files/mat_tables_2026-12-24/make_galleries.py D:/.../galleries_6col/src D:/.../galleries_6col
python utils/mat_web_viewer/mat_cad17_viewer/build_data.py --shapes 01_00040119
```

## 10. Known gaps and cautions

- VMAS has no result on 12 of the 17 CAD shapes (all candidates fail); Voxel Cores has none on 01_00040381 and 01_00041772. Point2Skeleton and Q-MDF were not run on the 17 shapes.
- 01_00047054 Voxel Cores: the Metro / KD step did not finish in 3 h on a reconstruction that covers only part of the shape, so that row is missing (`MISSING_EVAL.txt`). A rerun at `-tt=0.04` / `0.02` has not been done.
- The Q-MAT variant of a method is not the method; the pipeline removes runaway vertices (with their edges and faces) from it and records what was removed. A few results (01_00040085 Voxel Cores + Q-MAT: 363 vertices) end below the target after that and are shown as not meeting it.
- Three CAD shapes (01_00041119, 01_00040049, 01_00040640) are waiting for targets and were not run.
- Renormalised numbers are a diagnostic: the whole MAT is rescaled to the input's bounding box. Raw numbers are in the raw tables.
- Ours' metrics are the earlier neural-run evaluations, not re-run through `eval_recon_metro` with the others.
- The three.js viewer was tested headlessly on one shape; MeshLab launching and the other 16 shapes were not exercised in a browser.

# Q-MAT and Structural MAT split into "generate the initial medial mesh" and "simplify" (2026-12-24)

Goal: run the simplification of Q-MAT and of Structural MAT on their own, so it can be compared with our method on a given initial medial mesh. The split must not change what either method computes.

Result in one paragraph:
- **Q-MAT:** split done and **byte-identical to the original on all 10 shapes** (initial and simplified `.ma`, in all three arrangements tested). Stage 2 accepts any `.ma` file.
- **Structural MAT:** split done. **Stage 2 reproduces the combined run byte for byte on all 10 shapes** (30 of 30 checks). **Stage 1 cannot be compared with an earlier run byte for byte, because the original program itself is not reproducible** (two runs of the unmodified binary differ on all 10 shapes). Stage 1 was instead shown to give the same initial medial mesh as the combined run on all 10 shapes (same samples, same Voronoi vertices with the same defining sites, same polygons, same 2D regions), differing only in numbering and face order, as any two runs of the original do.
- **Limit for comparing with our method:** Structural MAT's stage 2 needs more than a medial mesh (see section 5).

## 1. What was changed (no method source touched)

| Method | New code | Original kept as reference |
|---|---|---|
| Q-MAT | `_build/extra/qmat/qmat_split_cli.cpp` = `qmat_cli.cpp` + two flags; new CMake target `qmat_split_cli`; built into `non_github/qmat_build_split/` | `non_github/qmat_build/qmat_cli` (unchanged binary) |
| Structural MAT | `patches/structural_mat/make_split_patch.py` edits only the headless driver (`src/main.cpp`) in a **copy** `source/structural-mat-split/`; diff in `patches/structural_mat/structural_mat_split_stage.patch` | `/groups/xguo/axk230084/src/structural-mat/build-headless/structural_mat` (unchanged binary and repo) |

Q-MAT upstream files (`Mesh.cpp`, `SlabMesh.cpp`, `ThreeDimensionalShape.cpp`, ...) and Structural MAT's `RobustMeshSimplification.*`, `medial_simplification.h`, `extern/*` are not edited. Same compiler (conda-forge gcc 15.2.0 for Structural MAT; the existing `cmp_qmat` build environment for Q-MAT) and the same flags as the original builds.

## 2. How to run

### Q-MAT

```bash
Q=/groups/czhang/axk230084/source/non_github/qmat_build_split/qmat_split_cli
$Q mesh.off --generate-only                         # stage 1: writes mesh.ma (the initial medial mesh), nothing else
$Q mesh.off --ma any_initial.ma --target N [--out-prefix P]   # stage 2: simplify the given .ma against mesh.off
$Q mesh.off --target N                              # no new flag: exactly the original qmat_cli
```

- `--generate-only` always recomputes and overwrites `<mesh>.ma`; `--ma FILE` never computes anything (it fails if the file is missing) and the two cannot be combined.
- `.ma` format: header `nV nE nF`, lines `v x y z r`, `e a b`, `f a b c`. Stage 2 also needs the surface (`mesh.off`), because Q-MAT measures its error against the input vertices; so any initial medial mesh in this format and in the same frame as the surface can be simplified.
- The original `qmat_cli` already wrote `<mesh>.ma` to disk and read it back before simplifying, so the split uses the same code path as before.

### Structural MAT

```bash
B=/groups/czhang/axk230084/source/structural-mat-split/build-headless/structural_mat
$B --stage generate --state S.state --input mesh.obj [--cad|--organic --sigma .. --samples ..]
$B --stage simplify --state S.state --input mesh.obj --output out.obj --target-vertices N [--w-triangle .. --w-stable-ratio .. --no-boundary-preserve --export-initial init.ply]
$B --input mesh.obj --output out.obj --target-vertices N     # no --stage: exactly the original program
$B --stage all --state S.state ...                           # original program that also dumps the state before simplifying
```

- The state file (`SMATST01`, raw doubles/ints) holds what `runInitQueue()` reads: the initial MAT (`voronoi_res`: vertices, faces, face sites, the four defining sites of each vertex), the 2D Voronoi regions, the surface samples and the per-site feature flags. Written after `run3DVoronoi()`, i.e. exactly where the original program continues with the simplifier.
- Stage 2 needs the same input mesh: its hash (after the program's own normalisation) is stored in the state and a mismatch stops with an error. The generation flags (`--cad`, `--organic`, `--sigma`, `--samples`, blue-noise flags) belong to stage 1; giving them in stage 2 is an error. The simplification parameters (`--target-vertices`, `--w-triangle`, `--w-stable-ratio`, `--no-boundary-preserve`) are stage-2 arguments, so one state can be simplified with several settings.
- `--help` of the new binary does not list `--stage`/`--state` (the usage text was not edited, to avoid a rebuild after testing).

## 3. Test design

10 shapes: CAD `01_00040119` (target V 139), `01_00040177` (221), `01_00040276` (218), `01_00040950` (374), `01_00042185` (365) (CAD flags, Structural MAT `--cad`); natural `bear`, `dolphin`, `teapot`, `spider`, `hand` (target 4000, Structural MAT `--organic`). Inputs are the `*_scaled_sf.obj` files of the pipeline (`shapes.tsv`). Files: `files/` here, on the cluster `experiments/split_test/`; outputs under `/groups/czhang/axk230084/NQMAT/experiments/split_test_20261224/`.

## 4. Results

### Does the original reproduce itself? (baseline: 2 runs of the unmodified binary per shape; jobs 4369608 / 4369609)

| Method | Result |
|---|---|
| Q-MAT `qmat_cli` | initial `.ma` and simplified `.ma` **byte-identical between the two runs on 10/10 shapes** |
| Structural MAT `structural_mat` | output **different on 10/10 shapes** (same vertex count; on 01_00040119 the two outputs' vertices are up to 0.11 apart, bbox about 1, so this is not a rounding difference) |

### Q-MAT split vs original (job 4369750): 40 of 40 identical

For each shape: A = new binary without the new flags, B = stage 1, C = stage 2 on the stage-1 file (handed over under another name, with `--ma` and `--out-prefix`), each compared by `cmp` with the original's `mesh.ma` / `mesh.ma___v_*.ma` (the baseline run).

| Check | Identical |
|---|---|
| A: combined, initial `.ma` | 10 / 10 |
| A: combined, simplified `.ma` | 10 / 10 |
| B: stage 1 initial `.ma` | 10 / 10 |
| C: stage 2 simplified `.ma` (from the stage-1 file) | 10 / 10 |

Stage 2 never created `mesh.ma` (it did not compute anything).

### Structural MAT split (job 4369918): stage 2 is exact

Because the original is not reproducible, every comparison starts from one dumped state: REF = `--stage all --state S` (the original sequence, plus the dump before the simplifier starts), then stage 2 from `S`.

| Check | Identical |
|---|---|
| REF final `.obj` vs stage 2 final `.obj` | 10 / 10 |
| REF initial MAT (`--export-initial` ply) vs stage 2's | 10 / 10 |
| stage 2 run a vs run b from the same state | 10 / 10 |

### Structural MAT stage 1 vs the combined run (same pinned seed; job 4369962)

Byte comparison of the state files is **DIFFERENT on 10/10 shapes**, and it is not a split artefact: the unmodified program differs from itself in the same way. With the vertices matched by their coordinates, **everything else is identical on 10/10 shapes**:

| Compared with the combined run's state | Result |
|---|---|
| surface samples | identical |
| Voronoi vertices as a set of coordinates | identical |
| each vertex with its four defining sites | identical |
| Voronoi polygons (vertex set per site pair, i.e. the medial mesh as a polyhedral complex) | identical (135,768 to 156,389 polygons per shape) |
| 2D Voronoi regions (as point sets) | identical |
| per-site feature flags | identical (also byte-identical) |
| vertex numbering, face order, fan triangulation of each polygon | differ |

### Original binary vs the new binary without flags
Cannot be compared byte for byte (same reason). The default path is the original sequence of calls, the diff is additive (section 1), and the stage-2 results above start from a state the default path produced.

## 5. What is and is not reproducible in Structural MAT (findings)

- Sampling (`std::mt19937` seeded from `std::random_device`, in `sampleOnMesh.cpp`) is random every run. For tests an `LD_PRELOAD` shim (`files/fixed_random_device.c`: replaces `std::random_device::_M_getval` with a seeded stream and pins the wall clock) makes the **samples identical** between runs; no source is touched.
- Even with that, a pinned wall clock, one OpenMP thread (`OMP_THREAD_LIMIT=1`; the Voronoi code hard-codes `num_threads(8)`) and address randomisation off (`setarch -R`, checked to work), the **order of the Voronoi vertices and the fan triangulation of the polygons still vary between runs**, and the simplifier's result depends on them. The cause was not found; it is in the 3D Voronoi step (`extern/spaceVoronoi/src/VoronoiComputation.cpp`, which enumerates CGAL Delaunay edges and cells). Nothing was changed there.
- The simplification stage is deterministic: two stage-2 runs from the same state gave identical bytes on all 10 shapes.

**Consequence for comparing with our method:** stage 2 of Structural MAT starts from the state file, not from a bare medial mesh. It needs, for every medial vertex, the four surface samples that define it, and the 2D Voronoi regions of those samples on the surface ("explicit surface correspondence"). A medial mesh from another method (ours) has none of that unless it is built with the same correspondence; Q-MAT's stage 2, in contrast, takes any `.ma`. Whether and how to produce the correspondence for our initial mesh is not decided here.

## 6. Files

In `files/` (copies of the cluster files; also in the HPC repo):
- `qmat_split_cli.cpp`, `build_qmat_split_cli.sbatch`: Q-MAT driver and its build.
- `make_split_patch.py`, `structural_mat_split_stage.patch`, `build_structmat_split.sbatch`: Structural MAT driver patch and build (log `_build/logs/build_sm_split_*.log`).
- `shapes.tsv`, `obj_to_off.py`, `base_*.sbatch`, `test_qmat_split.sbatch`, `test_structmat_split.sbatch`, `state_diff.py`, `state_polygons.sbatch`, `diag_structmat*.sbatch`, `fixed_random_device.c`: the tests and the determinism diagnosis.

Reproduce: from `experiments/split_test/` on the cluster, `sbatch --export=ALL,WORK=<dir> --array=0-19 base_qmat.sbatch` (and `base_structmat.sbatch`) first (Q-MAT's test compares with its `run0`), then `--array=0-9 test_qmat_split.sbatch`, `--array=0-9 test_structmat_split.sbatch`, `--array=0-9 state_polygons.sbatch`.

## 7. Summary of the outcome (2026-12-24)

| | Q-MAT | Structural MAT |
|---|---|---|
| Split done without touching method source | yes (driver only) | yes (headless driver only) |
| Original reproduces itself byte for byte | yes, 10/10 shapes | **no**, 0/10 shapes |
| Stage 1 vs original | byte-identical, 10/10 | same medial mesh up to numbering and face order, 10/10 (byte comparison impossible) |
| Stage 2 vs original | byte-identical, 10/10 | byte-identical to the combined run from the same state, 10/10 |
| Stage 2 accepts a medial mesh from another method | yes, any `.ma` in the surface's frame | no: needs the defining surface samples and 2D Voronoi regions (section 5) |

Open: how to give Structural MAT's stage 2 the correspondence data for our initial medial mesh; `structural_mat --help` does not list `--stage` / `--state`.

Commits: HPC repo `4aac6fd` (`docs/SPLIT_STAGES.md`, `experiments/split_test/`, `patches/structural_mat/`, `_build/extra/qmat/qmat_split_cli.cpp`); laptop repo `eeb76e3`.

## 8. Next step: simplification of the other methods' medial meshes (planned, not started)

Request (2026-12-25): apply the Q-MAT and Structural MAT edge simplification to the medial mesh of every other method, with Ours' vertex and face count as the target, and compare them against Ours in a separate gallery for all 17 CAD shapes.

### 8.1 What is to be built
- **Inputs:** each comparison method's own medial mesh on the 17 CAD shapes (Power Crust, Voxel Cores, MATFP, MATTopo, Coverage Axis++, MATStruct and every other method that produced a result).
- **Simplification:** Q-MAT stage 2 (`qmat_split_cli --ma FILE --target N`) and Structural MAT stage 2 (`structural_mat --stage simplify --state S`), target = Ours' V (F follows, it is not controlled).
- **Output location:** a separate folder from the methods' own results.
- **Evaluation:** reconstruction, rescaling to the input, Metro, as for the other methods (V below Ours' V is ranked out).
- **Gallery:** Ours vs Q-MAT simplification vs Structural MAT simplification, per generator, for every shape, with V, F and Chamfer under each panel.

### 8.2 Limit (from the split test)
Structural MAT stage 2 needs, for every medial vertex, its four defining surface samples (`vertex_sites`), the surface samples, and the 2D Voronoi regions of the samples on the surface. A medial mesh from another method has none of that. Q-MAT stage 2 accepts any `.ma` in the surface's frame.

### 8.3 Decision 1 (answered): generate the missing data with a Python script
The original code is not changed. A Python script produces the missing data (sites per medial vertex, samples, regions) for a foreign medial mesh and writes it as a Structural MAT state file, and the script becomes a stage of the pipeline. Open point to record: the script's data is not produced by Structural MAT's own generation, so the Structural MAT simplification result on a foreign mesh must be labelled as using externally built correspondence data in every table and figure.

### 8.4 Decision 2 (not settled): which "Ours" goes in the comparison
Two options were named:
- the existing Ours panel, one per shape (the neural result, already staged in the 17 shapes), or
- our simplification run on each generator's mesh (needs a new run, since Ours has only been run from the surface so far).

The reply was cut off after the options ("does t"), so which one is meant is not recorded yet.

### 8.5 Open points
- Which medial mesh of each generator to start from: the pipeline's selected result is the smallest candidate with at least the target vertices (often already near the target); the densest or default output would make the simplification comparison more meaningful.
- Q-MAT is driven by a vertex target, so the face count lands wherever it lands.
- Results without faces (Voxel Cores edge-only) can be simplified but reconstruct with the labelled no-subdivision fallback (†).
- Size: about 17 shapes x 9 generators x 2 simplifiers, run as Slurm arrays.

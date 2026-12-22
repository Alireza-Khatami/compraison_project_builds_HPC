# 0093 comparison, group B: MATFP, MATTopo, MATStruct

Shape 01_00040093 (CAD, 298 v / 592 f). Our final simplification: 351 vertices, 738 faces (budget: <= ~351 v and <= 738 f, fewer is fine).
Input surface: `input/01_00040093_..._scaled_sf.obj` (dataset frame, bbox [0.998,999.002] x [0.998,747.423] x [0.998,740.884]).
Tet mesh for MATTopo/MATStruct: the dataset's `.obj_.msh` (fTetWild of `.obj__sf.obj`, 579 nodes; the same surface in the [-0.5,0.5] frame).
All results are converted to the dataset frame (`groupB/finalize_b.py`; the frames are derived from the input files).
Output root: `/groups/czhang/axk230084/NQMAT/experiments/mat_methods_0093_20261221/<method>/` (the chosen run is copied to `<method>/final/`).

## What was run, and the source changes

- **MATTopo** `MATTOPO <msh> <nb_spheres> cad [thinning]`: no source change. It ends in a blocking `polyscope::show()`, so it runs under Xvfb (`groupB/gui_capture_b.sh`) and our own process is stopped after the .ma/.ply exist. Upstream does not create `out/mat`; the script creates it.
- **MATStruct** `VolumeVoronoiGPU -i <msh> -p <poisson>`: no source change; same Xvfb/stop handling; the script creates `out/<name>/mat`.
- **MATFP** is GUI-only. Driver `matfp/matfp_cli.cpp` (new file) repeats the GUI buttons Stage1..Stage4, Thinning and save .ma with the same calls in the same order (display calls left out). `MATFP_PRE ... --show 0` is already headless.
  - **One upstream source change** (`patches/MATFP/add_missing_return.patch`, `changes/MATFP/BUILD_CHANGES.md`): `bool add_or_delete_for_se(...)` has no `return`; GCC 9 at -O3 runs past the end and Stage 3 aborts (ASan heap-use-after-free, jobs 4342755/4342756). I added `return true;`; both callers ignore the value.
  - The driver ends with `_exit(0)` after the .ma is written, because `~GuiWindow()` does `delete args` on a stack object (upstream bug, crash at exit).

## All runs (dataset-frame .ma)


### mattopo

| run | V | E | F | V<=351 | F<=738 | centres outside mesh (with r>1e-3) |
|---|---|---|---|---|---|---|
| n10 | 398 | 958 | 561 | no | yes | 0 (0) |
| n10_th1.0 | 398 | 938 | 541 | no | yes | 0 (0) |
| n20 | 407 | 981 | 575 | no | yes | 0 (0) |
| n50 | 454 | 1159 | 706 | no | yes | 0 (0) |
| n150 | 563 | 1529 | 967 | no | no | 0 (0) |
| n100 | 675 | 1889 | 1215 | no | no | 0 (0) |
| n351_th0.5 | 788 | 2136 | 1349 | no | no | 0 (0) |
| n351 | 820 | 2394 | 1575 | no | no | 0 (0) |

### matstruct

| run | V | E | F | V<=351 | F<=738 | centres outside mesh (with r>1e-3) |
|---|---|---|---|---|---|---|
| p10 | 923 | 2541 | 1619 | no | no | 0 (0) |
| p15 | 1085 | 3050 | 1966 | no | no | 0 (0) |
| p5 | 1162 | 3275 | 2114 | no | no | 0 (0) |
| p20 | 1237 | 3504 | 2268 | no | no | 0 (0) |
| p40 | 2986 | 8824 | 5839 | no | no | 0 (0) |

### matfp

| run | V | E | F | V<=351 | F<=738 | centres outside mesh (with r>1e-3) |
|---|---|---|---|---|---|---|
| sub0_r9 | 243 | 741 | 499 | yes | yes | 27 (0) |
| sub0_r3 | 262 | 798 | 537 | yes | yes | 30 (0) |
| sub0_r2.5 | 280 | 828 | 549 | yes | yes | 32 (0) |
| sub0_r2.5_th1 | 280 | 826 | 547 | yes | yes | 32 (0) |
| sub0_r2.4 | 304 | 917 | 614 | yes | yes | 32 (0) |
| sub0_r2.3 | 324 | 980 | 657 | yes | yes | 32 (0) |
| sub0_r2.2 | 330 | 991 | 662 | yes | yes | 32 (0) |
| sub1_r3 | 375 | 1102 | 728 | no | yes | 49 (0) |
| sub0_r2 | 417 | 1255 | 839 | no | no | 39 (0) |
| sub0_ds0.1 | 572 | 1650 | 1079 | no | no | 68 (0) |
| sub0_r1.5 | 587 | 1758 | 1172 | no | no | 50 (0) |
| sub0_ds0.3 | 698 | 2017 | 1320 | no | no | 68 (0) |
| sub0_r0.9_th1 | 1260 | 3764 | 2505 | no | no | 68 (0) |
| sub0_r0.9 | 1267 | 3807 | 2541 | no | no | 68 (0) |

## Parameter notes
- MATTopo: `nb_spheres` is only the initial count; the CAD pipeline adds feature spheres, so the result stays above 351 (floor 398 at nb_spheres=10; nb_spheres=351 gives 820). Thinning threshold 0.1 (default) vs 1.0 changes faces only.
- MATStruct: no count parameter. `-p` (Poisson density) is the only knob and counts are not monotone in it (p5 1162, p10 923, p15 1085, p20 1237, p40 2986). p<=3 aborts in `init_and_shrink_given_pins` (assertion, too few samples).
- MATFP: no count parameter. `--r` (r-sample, larger = sparser) controls it: r0.9 1267, r1.5 587, r2 417, r2.2 330, r2.5 280, r3 262, r9 243. `--ds 0.1/0.3` (fraction of triangle centroids) gives 572/698. Seeds are random, so counts vary between runs; the thinning threshold barely matters. MATFP_PRE `--sub 1` gives more spheres at the same r.
- MATFP centres counted as 'outside the mesh' are the zero-radius (1e-10) spheres on sharp edges and corners, which lie on the surface. None has a radius above 1e-3.

## Chosen results

- **matfp** (method alone): 330 V / 991 E / 662 F (330 vertices used by faces) -> `matfp/final/result.ma`
- **mattopo** (method alone): 398 V / 958 E / 561 F (398 vertices used by faces) -> `mattopo/final/result.ma`
- **mattopo** (+ Q-MAT to 351, NOT the method): 351 V / 810 E / 460 F (350 vertices used by faces) -> `mattopo/final/result_qmat351.ma`
- **matstruct** (method alone): 923 V / 2541 E / 1619 F (923 vertices used by faces) -> `matstruct/final/result.ma`
- **matstruct** (+ Q-MAT to 351, NOT the method): 351 V / 814 E / 464 F (349 vertices used by faces) -> `matstruct/final/result_qmat351.ma`

The '+ Q-MAT' lines are a separate variant: the method's own result was simplified to 351 vertices by the official Q-MAT (our qmat_cli driver, `groupB/post_qmat351_b.sbatch`), because the method cannot reach the budget with its own parameters.

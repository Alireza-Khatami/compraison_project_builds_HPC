# Built projects: compile flags and run parameters (2026-12-21)

Location on Ganymede: `/groups/czhang/axk230084/source/<project>`. Sources are the unmodified upstream clones unless noted. Flags below were read from each build directory's `flags.make` / `CMakeCache.txt` and from each project's README and `main` source.

Built so far: Power Crust, VMAS, MATFP, MATTopo, SkeletonLearning, Point2Skeleton (extension compiled, import not yet tested). Addendum at the end: CLI drivers for official Q-MAT and VMAS.
Not covered here yet: MATStruct, QMDF, Coverage_Axis, voxel_ma, official Q-MAT (still building or failing).

## 1. Compile flags actually used

All C/C++ builds used gcc/g++ 9.4.0 (`/opt/ohpc/pub/compiler/gcc/9.4.0`), CMake 3.31 from the `cmp_cxx` env, and `CMAKE_BUILD_TYPE` left empty (the README default `cmake ..`).

| Project | Host C++ flags | Optimisation | Notes |
|---|---|---|---|
| Power Crust | `-g -Wall` (Makefile `CFLAGS`) | none | `simplify` / `orient` built with `-fpermissive -w -include cstring -include cstdlib -include iostream.h -include fstream.h` and shim headers in `_build/compat` |
| MATFP | `-std=c++14 -Wall -Wextra -g3 -pthread -fsanitize=address` plus warning suppressions, `-O3` | `-O3` | upstream CMake hardcodes `-g3 -fsanitize=address`, so the binary runs with AddressSanitizer (slower, more memory). Defines `-DCGAL_DISABLE_GMP=1 -DCGAL_USE_CORE=1` |
| MATTopo | `-fPIC -std=gnu++17 -frounding-math` | none | no `-O` flag anywhere: its CMake never sets a build type. CUDA part: `-std=c++17 --generate-code=arch=compute_61/sm_61 and compute_75/sm_75 --generate-line-info --use_fast_math` (device code is optimised by nvcc by default) |
| VMAS | `-O3 -DNDEBUG -std=gnu++17 -fPIE -flto -pthread` | `-O3`, LTO | built with `-D_FORTIFY_SOURCE=2`; needs OpenGL/GLFW (GUI) |
| SkeletonLearning | none (pure Python) | | env `cmp_skeletonlearning`: Python 3.11 (3.10 in the README, but `bpy` only exists for 3.11+), torch cu118 |
| Point2Skeleton | `pointnet2` extension via `python setup.py build_ext --inplace`, `TORCH_CUDA_ARCH_LIST="7.0+PTX"`, nvcc 11.7, torch 1.1.0 | `-O2` (from its `setup.py`) | env `cmp_point2skeleton`: Python 3.7. Not yet imported or run |

**Fairness flag:** MATTopo (and the `libmat` it builds) is compiled without any `-O` level, and MATFP carries AddressSanitizer. If runtimes are compared between methods, rebuild MATTopo with `-DCMAKE_BUILD_TYPE=Release` and MATFP without sanitizer (the latter needs a CMake edit). I did not change either, to keep upstream behaviour.

## 2. How to run each method and what parameters matter

### Power Crust (`non_github/powercrust_src/powercrust`)
Input: a point set (`.pts`, one `x y z` per line; example `hotdogs.pts`). Output: power crust surface and power shape (approximate medial axis), mostly OFF files. Options (from the bundled README):
- `-t <cos(pi-alpha)>` default 0.4. Angle of "deep" intersecting balls used to propagate inside/outside labels. The authors say they never needed to change it.
- `-R <r>` default 0.6. Sampling density estimate; 1.0 or larger turns it off. Use a value of 1 or more on clean inputs without sharp corners for sparser samples; use a small value for dense but noisy samples.
- `-B` throw away both poles for cells that are not long and skinny. Use on noise-free input with sharp corners, with `-R` below 1.
- `-D` no propagation for the first pole of cells that are not long and skinny. Use for surfaces with boundaries.
- `-w <value>` default 0.3. Same as `-t` for the second pass that labels leftover poles; lower it if you see many "unlabeled pole" messages.
- Helper programs: `simplify` (power shape simplification), `orient` (face orientation).

### MATFP (`MATFP/build/MATFP_PRE`, `MATFP/build/MATFP`)
Two steps. Both use CLI11 and open a polyscope window.
1. `MATFP_PRE input.{off,obj,stl,ply} [options]` detects sharp/concave edges and saves a `.geogram`:
   - `--sub <int>` subdivisions for sparse input (default 0)
   - `--concave <float>` concave-edge threshold, default 0.18, smaller is more sensitive
   - `--convex <float>` sharp-edge threshold, default 30, smaller is more sensitive
   - `--save <0/1>` save the preprocessed model (to `input/mesh/mesh_<name>.geogram`)
   - `--scaled <0/1>` also save the scaled input as `.ply`; `--log <file>`; `--show`
   - Models are normalised to `[0, 10]`.
   - README example: `./MATFP_PRE ../models/69058.stl --sub=1 --concave=0.18 --convex=30 --save=1`
2. `MATFP input.geogram [options]`:
   - `--ds <float>` fraction of triangle centroids used as surface seeds, for dense meshes; larger is denser. README uses `--ds=0.1` for most ABC models. Overrides `--r`.
   - `--r <float>` r-sample (default 0.9) for sparse meshes; smaller is denser. Seeds are random each run, so results are not reproducible.
   - `--cc <float>` concave-line pin spacing, default 0.03 on the `[0,10]` scale; smaller preserves concave lines better but is slower (`cc_normal_eps` = 10 degrees is fixed in `Args.h`).
   - `--ma <file.ma>` load an existing MAT; `--level <0-6>` log level.
   - Models with no sharp edges on the MAT boundary: the README sets a thinning threshold (0.1 in its example).
   - Denser seeds take longer.

### MATTopo (`MATTopo/build/bin/MATTOPO`, needs a CUDA GPU)
Input: a tetrahedral mesh in `.msh` (the README suggests fTetWild). Positional arguments only:
`./bin/MATTOPO <tet_mesh.msh> <nb_spheres> <cad|non_cad> [thinning_threshold]`
- `nb_spheres`: initial number of medial spheres.
- `cad` for models with pre-detected sharp edges/corners; `non_cad` for organic models.
- `thinning_threshold` default 0.1; larger means more aggressive thinning.
- Output goes to `out/mat/` as `.ma` and `.ply`; a polyscope GUI opens at the end. Open `.ply` in Blender, not MeshLab (MeshLab does not show the 1D curves).
- A fixed random seed (`RAN_SEED`) is set in the code.

### VMAS (`VMAS-code/build/stage/bin/vmas`, GUI)
Run `./stage/bin/vmas <mesh.off>` from `build/` (the README writes `Release/vmas.exe`, the Linux binary is `vmas`). No command-line parameters; everything is set in the GUI:
- `Nb Spheres`: number of medial spheres to fit.
- `Start spheres update` / `Stop spheres update`: run the optimisation until the result stops changing.
- GUI sliders seen in `cgogn/geometry/ui_modules/vmas.h`: `Threshold` (auto-split error, 0 to 1), `update lambda` and `clustering lambda` (0 to 2, with a `Sync lambda` checkbox), `Sphere correction step`, `Error as color`, `Transparency`.
- Keys: `S` split a sphere, `D` delete a sphere.
- Save via `Mesh Provider (IncidenceGraph)` then `Save mesh`, choose the skeleton mesh, `.ply`, attribute `position`.
- Because it is a GUI program, batch runs on the cluster need a display or a code change.

### SkeletonLearning / Neural Skeleton (`SkeletonLearning/main.py`)
`python main.py <input.obj|input.xyz> <output.obj>` (input mesh is sampled to 100000 points; `.xyz` must hold points with normals). Parameters are hardcoded in `main.py`, not on the command line:
- `activation="Sine"`, TV regularisation on, network 64 units x 6 layers (`npl, dep = 64, 6`), `delta = 0.03`.
- `build_neural_skeleton(..., hints=10000, time_limit=100)`.
- To change them, edit `main.py` (a source change; log it first).
- Other scripts: `pretrain.py` (retrain the networks; pretrained ones are shipped), `reproduce_renderings.py <shape...>` (needs Blender/`bpy`), `reproduce_benchmark.py 0`, `reproduce_cube.py 0`, `reproduce_fertility.py 0`, `reproduce_torus.py 0` (some take hours).

### Point2Skeleton (`Point2Skeleton/src`, extension built, not tested)
Needs the data and weights from the authors' OneDrive links (not downloaded).
- Train: `python train.py --pc_list_file ../data/data-split/all-train.txt --data_root ../data/pointclouds/ --point_num 2000 --skelpoint_num 100 --gpu 0` (also `--save_net_path`, `--save_net_iter 1000`, `--save_log_path`, `--save_result_path`, `--save_result_iter 1000`).
- Test: `python test.py --pc_list_file ../data/data-split/all-test.txt --data_root ../data/pointclouds/ --point_num 2000 --skelpoint_num 100 --gpu 0 --load_skelnet_path ../weights/weights-skelpoint.pth --load_gae_path ../weights/weights-gae.pth --save_result_path ../results/`.
- Parameters that matter: `--point_num` (input points, 2000) and `--skelpoint_num` (number of skeletal points, 100).

## 3. Open points
- MATTopo and MATFP flags above are the upstream defaults; see the fairness flag.
- VMAS and Q-MAT are GUI-only upstream (CLI drivers in the addendum); MATFP, MATTopo and Point2Skeleton results should be checked on a real input before using them for comparison.


---

# Addendum: command-line drivers for the GUI-only programs (official Q-MAT, VMAS)

Both programs are GUI-only upstream. The drivers below call the same functions, in the same order, as the GUI actions; upstream method code is unmodified. The sections that follow are the full GUI-to-flag mapping, test evidence and caveats.



Both programs are GUI-only upstream. The drivers below call the **same functions, in the same order**, as the GUI actions. No method code was changed or re-implemented; upstream source files are used unmodified (the three Q-MAT build patches in `patches/non_github` are unrelated to the drivers). Driver sources live outside the upstream trees, in `_build/extra/`.

| | Q-MAT `qmat_cli` | VMAS `vmas_cli` |
|---|---|---|
| source | `_build/extra/qmat/qmat_cli.cpp` | `_build/extra/vmas/vmas_cli.cpp` |
| build | `sbatch -p cpu-preempt _build/scripts/build_qmat_cli.sbatch` | `sbatch -p cpu-preempt _build/scripts/build_vmas_cli.sbatch` |
| binary | `non_github/qmat_build/qmat_cli` | `VMAS-code/build_cli/vmas_cli` |
| run | `qmat_cli MESH.off [options]` | `_build/scripts/xvfb_run.sh vmas_cli MESH.off --out PREFIX [options]` |
| tests | `_build/scripts/test_qmat_cli*.sbatch` | `_build/scripts/test_vmas_cli*.sbatch` |

### Q-MAT

Code path (medialaxissimplification3d.cpp): `openmeshfile2` ("Load Model") -> `importMA(prefix)` -> `computeMA` (only if `<mesh>.ma` is missing; the GUI asks "Generate .ma file?") -> `LoadInputNMM` -> `slab_mesh.k = k; initialize(); LoadSlabMesh()` -> `simplifySlab` (CleanIsolatedVertices, `Simplify(numVertices - target)`, ComputeFacesNormal, ComputeVerticesNormal, ComputeEdgesCone, ComputeFacesSimpleTriangles) -> `exportSimplifiedMA`.

| GUI | CLI |
|---|---|
| File / toolbar **Load Model** | positional `MESH.off`; loads `MESH.ma` next to it, else computes it (CGAL Delaunay + `markpoles`) and writes it |
| "Generate .ma file?" question | `--ma-if-missing compute\|fail` (default compute = the GUI's default answer Yes) |
| toolbar **Set k value** (0..1, 8 decimals; takes effect at next load) | `--k X`, default 0.00001, rounded to 8 decimals like the dialog |
| toolbar **Simplify Medial Mesh** ("Target number of vertice", 1..V, default min(10000, V/2)) | `--target N`, repeatable (successive Simplify steps); default = the GUI default |
| Export Medial Axis (`exportSimplifiedMA`; action exists but is on no menu) | automatic after every target: `<mesh>.ma___v_V___e_E___f_F.ma`; `--out-prefix P` changes the prefix |
| Determine Vertex Type (`DistinguishVertexType` + `initBoundaryCollapseQueue`; in the .ui, on no menu/toolbar) | `--determine-vertex-type` (off by default; it switches Simplify to the boundary queue and is much slower) |
| `initialize()` settings that are commented out in this GUI build (hardcoded values) | `--preserve-boundary-method` (0), `--hyperbolic-weight-type` (3), `--boundary-compute-scale` (0), `--compute-hausdorff` (off), `--prevent-inversion` (off): defaults equal the hardcoded values, other values are untested |

Not in the CLI, no effect on results (verified: GLWidget only reads the slab mesh and calls no Compute/Simplify/Export): Mesh/MAT Display toggles, render options, viewpoint load/save, Save PNG, mouse camera, `config.ini` (its loader is commented out).

Checks (bear.off, cpu-preempt): output identical over 3 runs; `--k` changes the result; several `--target` values write one export each; invalid input exits with code 2. **Not verified:** bit-equality with the GUI (it cannot be scripted). The repo's old `ma_files/bear___v_50___e_95___f_46.ma` has 95 edges, our run 93-97 depending on whether the `.ma` was recomputed here (34,702 vs 34,703 medial vertices, CGAL version difference) or loaded from that old file (93).

Upstream caveat: `SlabMesh::initial_boundary_preserve` (read by `Simplify` when <= 100 vertices) and several slab vertex/edge flags are never initialised. The GUI has the same behaviour; the runs above were reproducible.

### VMAS

Code path: `apps/vmas.cpp` (App, three MeshProviders, `VMAS` module, load, `init_surface_data`, `init_spheres(*s, 1)`) then the buttons of `VMAS::left_panel`. `cgogn::ui::App` creates an OpenGL 3.3 window in its constructor, so the CLI needs a display: `_build/scripts/xvfb_run.sh` starts Xvfb (env `cmp_xvfb`) with the system Mesa llvmpipe (OpenGL 4.5 core). The rendering modules are not created. The module's parameters are private, so the driver includes `vmas.h` once with `#define class struct / private public / protected public`; nothing in VMAS is edited.

| GUI | CLI |
|---|---|
| mesh path argument (rescaled to [0,1] by `load_surface_from_file`) | positional `MESH`; `--frame original` (default) maps the output back with v = v'*maxRange + bbMin (checked to 4e-15), `--frame normalized` keeps VMAS's frame |
| **Init spheres** + *Init nb spheres* | `--do init-spheres`, `--init-nb-spheres N` (1) |
| *Init dilation factor* (1..4) | `--dilation F` (3) |
| **Auto split**, *Error threshold* / *Max nb sphere*, *Threshold* (0..1), *Nb spheres* | `--auto-split 0\|1` (1), `--split-mode error\|max-nb` (max-nb), `--split-threshold F` (0.00025), `--max-nb-spheres N` (50) |
| **Start / Stop spheres update** | `--do start`; "Stop" = `--max-iterations N`; *Auto stop* = `--auto-stop`. One of them is required (the GUI loop otherwise runs until the button is pressed) |
| *Slow down*, *Update rate* (1..1000) | `--slow-down 0\|1` (1), `--update-rate N` (1000); pacing only |
| *Point cloud mode* | `--point-cloud` |
| *Sync lambda* (default on), *update lambda*, *clustering lambda* (0..2) | `--lambda X` sets both (0.2); `--update-lambda X` / `--clustering-lambda X` set one alone |
| *Sphere correction step*, *Always* / *On split* | `--sphere-correction 0\|1` (1), `--correction-mode always\|on-split` (always) |
| **Update spheres**, **Compute clusters**, **Correct spheres**, **Split max error sphere** | `--do update`, `--do clusters`, `--do correct`, `--do split-max-error` |
| *Noise factor* (0..0.1), **Add noise**, **Restore position** | `--noise F` (0.01), `--do add-noise`, `--do restore-position` |
| keys **S** / **D** (split / delete the sphere under the mouse) | `--do split-sphere=I`, `--do delete-sphere=I` (I = index in sphere order; the mouse pick is replaced by the index) |
| `use_sqem_term_` (checkbox commented out) | `--use-sqem-term 0\|1` (1) |
| key **U** / timer (rebuild skeleton) | done once after `--do start` and before the export |

Actions run in the order given; the default is `--do start`. Several can be chained, e.g. `--do init-spheres --do start --do add-noise --do start`.

Output: the GUI has no export, so the driver writes `PREFIX.ma` in the Q-MAT format (`nV nE nF`, then `v x y z r`, `e a b`, `f a b c`): spheres + skeleton edges and triangles from `compute_skeleton`. It also prints iteration count, time, total/max error.

Not in the CLI (display only): *Error as color*, *Transparency*, camera, colours, mesh display toggles. Not in the GUI either, so not exposed: `filter_radius_threshold_`, `filter_angle_threshold_`, `k` (kNN = 6, compile-time constant).

Checks (bear.off): 50 spheres / 112 edges / 74 faces in 92 iterations (default auto-stop at 50 spheres); every option above runs; invalid values exit with code 2. The module is multi-threaded; with identical settings 2 of 3 runs were bit-identical and the third differed in a low digit (floating-point summation order inside upstream's `parallel_foreach_cell`). **Not verified:** bit-equality with the GUI, whose stop moment depends on the user and the timer thread; the final skeleton comes from one `update_render_data` after the last iteration, which the GUI would only do on key U.

### Summary of results and caveats
- Pushed: HPC repo `22816b5` (drivers, xvfb env, tests, `docs/cli_drivers.md`); laptop `b15bfd4`.
- Not exposed because they cannot change results: display toggles, camera, PNG saving, mouse pick (replaced by sphere index). GLWidget only reads the slab mesh.
- Q-MAT, own computed `.ma`: 34,702 medial vertices vs 34,703 in the repo's old `bear.ma` (probably CGAL version). With the repo's `.ma` and target 50: 93 edges vs 95 in the old output file (its provenance is unknown).
- Q-MAT upstream has uninitialised members (e.g. `initial_boundary_preserve`, read when 100 or fewer vertices); left as upstream so the driver matches the GUI. Runs were reproducible.
- VMAS: 2 of 3 identical-setting runs were bit-identical, the third differed in a low digit (multithreaded float summation order in upstream code). The skeleton is rebuilt once after the last iteration (GUI: key U). Original-frame mapping needs `.off` input.
- The GUIs themselves could not be run, so equivalence rests on source reading plus the tests above, not on a side-by-side comparison.
- This file still lacks flag sections for MATStruct, Coverage_Axis, QMDF and voxel_ma.

---

# Addendum 2: all methods on CAD shape 01_00040093 (run 2026-12-21)

Target: a medial mesh with at most 351 vertices and 738 faces (our final simplification: 351 vertices, 736/738 faces); fewer is fine, more is bad. Input: `.../ABC_input(use scaled_sf.obj)/01_00040093_6f8f50d16c8a4ef7abda5aea_trimesh_000/..._scaled_sf.obj` (298 v / 592 f), the mesh the NGF run used. Only run parameters were tuned, no method source was changed. Outputs: `/groups/czhang/axk230084/NQMAT/experiments/mat_methods_0093_20261221/<method>/result*.ma` (+ `result.json`); scripts: `experiments/0093/<method>/` in the HPC repo (group A pushed as `5176999`); evaluator: `experiments/0093/evaluate/` (not yet run).

Status: groups A, B, C all done. Q-MDF's final run (checkpoint_900000) finished on 22 Dec, see the Q-MDF final run section.

## Group A results (vertices / edges / faces)
| Method | Result file | Counts | In budget |
|---|---|---|---|
| Q-MAT | `qmat/result.ma` | 351 / 974 / 624 | yes (spheres touch the surface poorly: median radius error 12%) |
| Q-MAT, original 26,666-v mesh | `qmat/result_hires.ma` | 351 / 778 / 428 | yes (median radius error 2.4%; better) |
| VMAS | `vmas/result.ma` | 351 / 918 / 636 | yes |
| Voxel Cores | `voxel_ma/result.ma` | 341 / 940 / 600 | yes |
| Power Crust (own `simplify -n 400 -r 0.5`) | `powercrust/result.ma` | 336 / 1701 / 4348 | vertices only; faces far over (native: 1990 / 9552 / 23570) |
| Power Crust + Q-MAT `--target 351` (variant, not part of Power Crust) | `powercrust/result_qmat351.ma` | 351 / 1151 / 915 | faces still over 738 |

Agent reported all centres inside the mesh in every file it checked; nothing was looked at visually yet.

## Parameters that worked
- **Q-MAT:** `qmat_cli --target 351`.
- **VMAS:** `--sphere-correction 0 --max-nb-spheres 351` on a mesh subdivided 3 times (18,946 v, same surface).
- **Voxel Cores:** 64 voxels on the long side, pruning `-tt=0.47` (alt: 96 voxels, `-tt=0.51` gives 329 / 916 / 588, `result_alt_n96_t051.ma`).
- **Power Crust:** points only (first 3 columns of the Poisson `.xyz`; the 4th id column makes it abort), `-m 100` (`-m 1000` overflows the robust predicates), then `simplify -n 400 -r 0.5`.

## Findings and caveats
- VMAS with sphere correction on (the default) blows up on this flat-faced CAD mesh (errors 1e22 to 1e30, 1 to 2 spheres, or segfault), on the 298-v and the 2x/3x subdivided meshes. Cause not confirmed.
- VMAS with correction off: 8 spheres on the 298-v mesh; the 2x subdivided mesh stalls at 183 to 201; only 3x subdivided reaches 351.
- The original 26,666-v mesh is not watertight (6 holes, 1,384 boundary edges); VMAS segfaults on it after hole closing. The 298-v mesh is clean.
- Voxel Cores has no count control: counts jump with the threshold, so 341 is what tuning reached. It needs a volume; a small voxelizer was written for it.
- Power Crust faces stay far over budget even after simplification (about 13 triangles per pole).
- `_build/extra/vmas/vmas_cli.cpp` got a `VMAS_CLI_TRACE` debug print (driver only).

## Group B results (vertices / faces; files in `<method>/final/`, HPC commit `a86e475`)
| Method | Settings | V / F | Budget (351 V, 738 F) |
|---|---|---|---|
| MATFP | `MATFP_PRE --sub 0`, then `matfp_cli --r 2.2 --thinning 0.3` | 330 / 662 | within |
| MATTopo | `MATTOPO <msh> 10 cad` | 398 / 561 | over on vertices (`nb_spheres` cannot go lower) |
| MATTopo + Q-MAT 351 (variant, not the method's output) | Q-MAT on the MATTopo result | 351 / 460 | within |
| MATStruct | `VolumeVoronoiGPU -p 10` | 923 / 1619 | over on both |
| MATStruct + Q-MAT 351 (variant, not the method's output) | Q-MAT on the MATStruct result | 351 / 464 | within |

- **MATTopo:** `nb_spheres` is only the starting count; the CAD pipeline adds feature spheres afterwards (asking 351 gives 820, floor about 398 at 10).
- **MATStruct:** `-p` is the only knob and is not monotone: p5 1162, p10 923, p15 1085, p20 1237, p40 2986; p2 and p3 abort in `init_and_shrink_given_pins` on an assertion. All runs: `results_groupB.md`.
- **MATFP:** `--r` sets the count (r0.9 1267, r2.2 330, r3 262); seeds are random so counts vary between runs. Next size up, `sub1_r3`, is 375 V / 728 F (over on vertices).
- **Checks:** no NaN, no non-positive radii; no centres outside the mesh for MATTopo and MATStruct. MATFP has 32 centres outside with radius 1e-10 (zero-radius spheres on the surface; none above 1e-3).
- **One upstream source change (MATFP):** `add_or_delete_for_se` is declared `bool` but has no `return`; GCC 9.4 at `-O3` ran past the end and Stage 3 aborted with an ASan heap-use-after-free. Added `return true;` (both callers ignore the value). Written up first in `patches/MATFP/add_missing_return.patch` and `changes/MATFP/BUILD_CHANGES.md`.
- **MATFP is GUI-only:** headless driver `experiments/0093/matfp/matfp_cli.cpp` repeats the GUI's Stage 1 to 4, Thinning and save with the same calls in the same order, no other MATFP source edited; ends with `_exit(0)` after the `.ma` is written because upstream's destructor deletes a stack object. GUI not run for comparison.
- **MATTopo and MATStruct** end in a blocking GUI window; they run under a virtual display and only that process is stopped once the `.ma` is written. Neither creates its output folder, so the scripts do.
- **Known problem in the HPC repo:** `experiments/0093/common/finalize_job.sbatch` and `post_qmat351.sbatch` call a `finalize.py` that another agent overwrote, so they break if re-run. Group B's own helpers are in `experiments/0093/groupB/`.

## Group C results (vertices / faces; HPC commits `09c8e5d`, `81d356e`, `2b0d046`, `9595280`)
| Method | Settings | V / F | Budget (351 V, 738 F) |
|---|---|---|---|
| Coverage Axis++ | `dilation=0.005`, `max_iter=351` | 351 / 623 | within |
| Point2Skeleton | pretrained weights, `--skelpoint_num 100` | 100 / 203 | within (fewer is fine) |
| Neural Skeleton | `delta=0.2` | 343 / 1818 | vertices within, faces over |
| Q-MDF | native 598,708 / 1,197,412 (final checkpoint_900000); Q-MAT variant 351 / 665 | no count control; `run_train.py` 910k iterations, `DCUDF/evaluate.py` resolution 256, `max_batch` 20000 | native far over |

- **Coverage Axis++:** `mesh_to_ma.py` crashes on this CAD mesh (`LinAlgError`, singular matrix from degenerate tetrahedra), so the initial medial axis and the 815 candidate points came from the official Q-MAT (`qmat_cli`). The script hardcodes `max_iter=100`; set to 351 in a copy, upstream untouched. `dilation` 0.005 and 0.002 both hit the cap at 99.87% coverage; 0.01 reaches 100% coverage with 120 points (120 / 158).
- **Point2Skeleton:** the pretrained weights are fixed at 100 skeletal points; `--skelpoint_num` 351, 350 and 200 fail at `load_state_dict` (size mismatch). 351 would need retraining with `train.py` (not done). Input: 2000-point surface sample, normalised like its data, mapped back to the input frame.
- **Neural Skeleton:** `delta` is the only size control: 0.03, 0.05, 0.07, 0.1, 0.15, 0.2 gave 1352, 692, 505, 478, 419, 343 vertices; 0.3 and 0.4 collapse to 9 and 8. It always outputs the whole alpha-complex triangle set, so faces exceed 738 even on budget. No radii: one per vertex was added as its distance to the input surface. Env fixes (in `changes/SkeletonLearning`): `gudhi==3.9.0` (newer removed `gudhi.alpha_complex`), `TORCH_FORCE_NO_WEIGHTS_ONLY_LOAD=1`.
- **Q-MDF:** no count control; the native output is a dense surface mesh with no radii (distance to the surface used). `result_qmat351.ma` = that mesh simplified with `qmat_cli --target 351` (variant, not Q-MDF). Jobs: train 4342825, eval 4342870, convert + Q-MAT 4342941; the preempt queue may requeue training (resumes from checkpoint). Jax avoids the Blackwell nodes (`CUDA_ERROR_INVALID_IMAGE`). Final `qmdf/result.ma`, `result.json` and `result_qmat351.ma` exist now (see the Q-MDF final run section).
- No centres outside the mesh and no NaNs reported by the agent for groups A and C.

## Evaluator results (`experiments/0093/evaluate/eval_results.py`, job 4343086; table at `.../mat_methods_0093_20261221/eval_234358.md`)
Errors are divided by the bounding-box diagonal. "tangent err" = |distance from sphere centre to the surface minus the radius| (is each sphere touching the surface); "surface->spheres" = per surface sample, the nearest sphere boundary (is the surface covered by sphere boundaries). Inside test = 3-direction ray parity on the 298-v input.

| run | V | E | F | inside | tangent err med / p95 | surface->spheres mean / p99 |
|---|---|---|---|---|---|---|
| coverage_axis | 351 | 973 | 623 | 1.000 | 1.13e-02 / 4.72e-02 | 4.68e-03 / 2.40e-02 |
| matfp | 330 | 991 | 662 | 0.706 | 4.08e-04 / 1.79e-03 | 1.17e-02 / 4.53e-02 |
| matstruct | 923 | 2541 | 1619 | 1.000 | 6.87e-04 / 1.52e-03 | 5.22e-03 / 1.95e-02 |
| matstruct + Q-MAT 351 | 351 | 814 | 464 | 1.000 | 8.26e-04 / 1.72e-03 | 3.73e-02 / 1.50e-01 |
| mattopo | 398 | 958 | 561 | 1.000 | 7.83e-04 / 1.80e-03 | 2.86e-02 / 1.20e-01 |
| mattopo + Q-MAT 351 | 351 | 810 | 460 | 1.000 | 8.34e-04 / 1.80e-03 | 3.19e-02 / 1.32e-01 |
| point2skeleton | 100 | 295 | 203 | 1.000 | 7.51e-03 / 1.42e-02 | 2.76e-02 / 7.95e-02 |
| powercrust (simplified) | 336 | 1701 | 4348 | 1.000 | 7.78e-04 / 1.28e-03 | 3.68e-02 / 1.18e-01 |
| powercrust native | 1990 | 9552 | 23570 | 1.000 | 1.64e-03 / 4.25e-03 | 6.25e-03 / 2.78e-02 |
| powercrust + Q-MAT 351 | 351 | 1151 | 915 | 1.000 | 1.52e-03 / 3.91e-03 | 6.06e-03 / 2.83e-02 |
| qmat (298-v input) | 351 | 974 | 624 | 1.000 | 1.26e-02 / 4.58e-02 | 3.73e-03 / 2.20e-02 |
| qmat (26,666-v input) | 351 | 778 | 428 | 1.000 | 4.24e-04 / 8.87e-04 | 1.56e-02 / 7.85e-02 |
| skeletonlearning | 343 | 1476 | 1818 | 1.000 | 3.92e-06 / 1.65e-05 | 1.70e-02 / 6.23e-02 |
| vmas | 351 | 918 | 636 | 1.000 | 1.75e-05 / 4.88e-05 | 5.83e-03 / 2.44e-02 |
| voxel_ma | 341 | 940 | 600 | 1.000 | 6.25e-03 / 1.08e-02 | 4.45e-02 / 1.35e-01 |
| voxel_ma (alt n96) | 329 | 916 | 588 | 1.000 | 4.33e-03 / 4.38e-03 | 5.59e-02 / 1.52e-01 |

All 16 files load, are finite, have valid indices and positive radii. Reading the table:
- **Neural Skeleton and VMAS tangent errors are near zero partly by construction:** Neural Skeleton has no radii, so its radius is the distance to the surface; VMAS fits radii to the surface.
- **MATFP "inside" 0.706:** the agent found 32 centres outside, all zero-radius spheres on the surface; the ray-parity test is unreliable for points lying on the surface, so this number is not a real failure. Not re-checked separately.
- **Q-MAT on the 298-v input:** spheres touch the surface poorly (tangent error 1.3e-2) but the surface is well covered; on the 26,666-v input the reverse (touching well, covered less).
- Metrics are a sanity proxy, not the Metro / ref_metrics numbers used elsewhere; single run per method.

## Summary: all methods on 01_00040093 (budget 351 V / 738 F)
| Method | Setting | V / F | Within budget |
|---|---|---|---|
| Q-MAT | `--target 351` (298-v input; `result_hires`: 26,666-v input) | 351 / 624 (hires 351 / 428) | yes |
| VMAS | `--sphere-correction 0 --max-nb-spheres 351`, 3x subdivided input | 351 / 636 | yes |
| Voxel Cores | 64 voxels, `-tt=0.47` | 341 / 600 | yes |
| MATFP | `--sub 0`, `--r 2.2 --thinning 0.3` | 330 / 662 | yes |
| Coverage Axis++ | `dilation=0.005`, `max_iter=351` | 351 / 623 | yes |
| Point2Skeleton | pretrained, `--skelpoint_num 100` (fixed by the weights) | 100 / 203 | yes |
| Neural Skeleton | `delta=0.2` | 343 / 1818 | vertices yes, faces over |
| MATTopo | `nb_spheres=10` (floor) | 398 / 561 | vertices over |
| MATStruct | `-p 10` | 923 / 1619 | over |
| Power Crust | `-m 100`, own `simplify -n 400 -r 0.5` | 336 / 4348 | vertices yes, faces far over |
| Q-MDF | final checkpoint_900000, no count control | native 598,708 vertices / 1,197,412 faces | far over; Q-MAT variant 351 / 665 within budget |
Variants (Q-MAT `--target 351` applied to the method's output, not the method): MATTopo 351 / 460, MATStruct 351 / 464, Power Crust 351 / 915 (faces still over).

## Reconstruction and Metro (2026-12-22)
Functions called as in `mat_web_viewer/ref_metrics.py`: `original_row` (normalise the MAT to the dataset frame, `remesh_ma_to_surface.py --equal_area_samples 200000 --skip_interior`, resolution 256) then `eval_nqmat_run.surface_stats` (Metro, 5M samples, `/groups/czhang/dal863969/.../metro`) and `tangency`. GT = the `_scaled_sf.obj` surface in the dataset frame (x' = 0.0013137 x + (-0.66939, -0.48471, -0.41968), fitted on the 298 shared vertices, residual 6e-9). Wrapper: `experiments/0093/evaluate/eval_recon_metro.py` (+ `.sbatch`, `collect_recon_table.py`). Outputs: `.../mat_methods_0093_20261221/recon_metro_2/<run>/original_eval.json` and `original_mat/output_surface.obj`. Distances are in the dataset frame; `metro_chamfer_rel` = mean of the two Metro means / GT bbox diagonal (Dr. Zhang's Chamfer). Tangency tolerance 0.002 (dataset frame).

| run | Metro Hausdorff | Metro RMS | Chamfer L1 | Metro chamfer rel | tangent within 0.002 (%) | median abs(r-d) | recon faces |
|---|---|---|---|---|---|---|---|
| coverage_axis__result | 1.144e-01 | 3.128e-02 | 5.159e-02 | 1.355e-02 | 0.3 | 2.09e-02 | 610910 |
| matfp__result | 3.867e-03 | 4.313e-04 | 4.436e-04 | 1.165e-04 | 99.1 | 1.48e-04 | 532868 |
| matstruct__result | 1.091e-02 | 1.069e-03 | 2.009e-03 | 5.275e-04 | 100.0 | 6.49e-04 | 532176 |
| matstruct__result_qmat351 | 1.082e-01 | 1.045e-02 | 8.431e-03 | 2.214e-03 | 84.2 | 1.19e-03 | 596582 |
| mattopo__result | 5.613e-03 | 1.209e-03 | 2.060e-03 | 5.410e-04 | 96.8 | 6.13e-04 | 535248 |
| mattopo__result_qmat351 | 9.518e-02 | 5.852e-03 | 3.949e-03 | 1.037e-03 | 96.6 | 6.49e-04 | 536952 |
| point2skeleton__result | 1.802e-01 | 4.311e-02 | 5.283e-02 | 1.387e-02 | 9.7 | 1.03e-02 | 929520 |
| powercrust__result | no result | | | | | | |
| powercrust__result_native | no result | | | | | | |
| powercrust__result_qmat351 | 6.810e-02 | 1.124e-02 | 1.279e-02 | 3.358e-03 | 38.5 | 2.32e-03 | 554032 |
| qmat__result | 1.147e-01 | 2.999e-02 | 4.852e-02 | 1.274e-02 | 0.0 | 2.03e-02 | 586180 |
| qmat__result_hires | 4.397e-02 | 2.651e-03 | 1.961e-03 | 5.150e-04 | 99.8 | 3.54e-04 | 539056 |
| qmdf__result (native, 598,708 V, over budget) | 1.168e-02 | 1.686e-03 | 1.765e-03 | 4.635e-04 | 100.0 | 7.72e-09 | 533852 |
| qmdf__result_qmat351 (variant, not the method) | 8.116e-02 | 8.318e-03 | 7.189e-03 | 1.888e-03 | 99.9 | 1.55e-05 | 546232 |
| skeletonlearning__result | 1.484e-01 | 3.254e-02 | 4.096e-02 | 1.076e-02 | 78.5 | 5.67e-04 | 540850 |
| vmas__result | 2.727e-02 | 2.243e-03 | 1.335e-03 | 3.505e-04 | 97.2 | 4.76e-05 | 535952 |
| voxel_ma__result | 2.779e-01 | 8.291e-02 | 1.263e-01 | 3.316e-02 | 0.0 | 1.19e-02 | 470044 |
| voxel_ma__result_alt_n96_t051 | 3.097e-01 | 1.003e-01 | 1.584e-01 | 4.159e-02 | 0.0 | 8.24e-03 | 452420 |
| powercrust__result (no subdivision) | 2.555e-01 | 7.100e-02 | 1.041e-01 | 2.733e-02 | 81.0 | 1.49e-03 | 484972 |
| powercrust__result_native (no subdivision) | 6.118e-02 | 7.190e-03 | 9.851e-03 | 2.587e-03 | 24.9 | 3.13e-03 | 552156 |

- **Power Crust raw results** (`result`, `result_native`) fail in `equal_area_refine` ("faces around edge disagree on its midpoint"): the raw power-shape MAT is non-manifold, and the project's check refuses it (not loosened). The two "(no subdivision)" rows are a variant I wrote (`eval_recon_metro_nosub.py`: same normalisation, same remesh call minus `--equal_area_samples`, same Metro and tangency); they are not comparable to the subdivided rows.
- **Voxel Cores:** the two runs took about 45 and 54 min in the remesh step (large voxel spheres). Both are the worst reconstructions of the in-budget methods (Metro Hausdorff 0.28 and 0.31).

## Q-MDF final run (checkpoint_900000, 2026-12-22)

| result | V / E / F | within budget | evaluator: inside / tangent err median, p95 (see the evaluator tables) | Metro HD | rel. chamfer | tangent within 0.002 |
|---|---|---|---|---|---|---|
| `qmdf/result.ma` (native) | 598,708 / 1,796,118 / 1,197,412 | no, far over | all finite, centres inside 1.000; 7.09e-06 / 8.87e-05 | 1.168e-02 | 4.635e-04 | 100.0% |
| `qmdf/result_qmat351.ma` (variant) | 351 / 1011 / 665 | yes | all finite, centres inside 1.000; 1.76e-05 / 1.00e-04 | 8.116e-02 | 1.888e-03 | 99.9% |

- **Training:** `run_train.py -d m0093 -n m0093`, defaults, 910,000 iterations, 6h13m on a V100 (job 4342825). Extraction: `DCUDF/evaluate.py` with `confs/normal.conf` (resolution 256) on the final checkpoint.
- **The native result is a surface mesh with no radii:** radius is the distance to the input surface, added by `qmdf_to_ma.py`, so its tangency numbers are about 100% by construction. Its reconstruction is near the original (HD 0.0117, the second best after MATFP) only because 598k spheres describe the surface densely; it is not a compact medial representation.
- **Reconstruction pipeline accepted the 598k-vertex mesh** and finished in about 6.5 min (job 4343990 task 1), with no refusal.
- **`max_batch` was lowered from 100000 to 20000** in the conf copy (`qmdf/work/normal_m0093.conf`). The first evaluation (job 4342870) ran out of GPU memory on a 16 GB P100 (`RESOURCE_EXHAUSTED` in `mesh_extraction_iter.py:587`). The conf comment names `max_batch` as the memory setting, and the chunks are independent, so this changes memory and speed, not the result. I did not change any Q-MDF source.
- **A stale result was caught.** That first eval script ended in `ls`, so Slurm reported COMPLETED and the finish job converted the old checkpoint-100k mesh (md5 identical to `qmdf/test_ckpt100000/result.ma`). I moved those files to `qmdf/stale_ckpt100k_duplicate/` and fixed the script (fails on an `evaluate.py` error, moves old meshes aside). The final files come from eval 4343871 and finish 4343872. HPC commit `3bc94c2`.
- **Not looked at visually.** Viewer: runs `qmdf__result` and `qmdf__result_qmat351` (download script now also scans `recon_metro_3`).
- **Q-MAT variant caveat:** 351 / 1011 / 665 has one more vertex-edge-face set than the checkpoint-100k variant (351 / 1010 / 663), as expected from a different input mesh.

- Single run per row; Metro sampling is random (last digits differ). Results look at the geometry of the reconstruction only; the visual look was not checked.


---

# Figures for 01_00040093 (2026-12-22)

## Where the scripts are
HPC: `/groups/czhang/axk230084/source/experiments/0093/figure/` (HPC repo). Copy on the laptop: `md_files/mat_methods_0093_2026-12-22/figure/`. The existing Blender renderers (`Blender/blender_toolbox`) are untouched; `render_mat_blender.py` only imports the `blendertoolbox` helpers.

**Rendering (Blender)**
- `render_mat_blender.py`: Blender script. Builds the medial and reconstruction panels (`--proj ortho|persp`, `--fov`) with ONE fixed camera taken from the original shape (`original_ds.obj`, not re-centred per mesh), one PNG per run. Medial meshes: faces plus black wireframe (no wire above 30,000 faces, i.e. Q-MDF); reconstructions (`output_surface.obj`): smooth shaded, no wireframe; the coarse input shape is flat shaded.
- `render_figure.sbatch`: Slurm array job for it, one task per panel (gpu-preempt, Blackwell nodes excluded). The first task on a new GPU type spends about 6-9 min compiling Cycles kernels.

**Setup, the numbers behind the captions**
- `make_runs.py`: reads `mat_dsframe.ma` (header V/E/F) and `original_eval.json` of the 14 runs, writes `runs.json` (V, F, Metro chamfer). `--surfaces` adds the reconstruction panels and the input shape, `--variants` the four Q-MAT 351 variants.
- `make_pairs.py`: same for the unsimplified-vs-simplified rows (`pairs.json`), and lists the panels still to render.
- `prep_figure.sbatch`, `prep_pairs.sbatch`: their Slurm wrappers.

**Putting it together, annotations**
- `compose_figure.py`: builds the final figure (PNG + PDF). All annotations are in this file: method names under each panel, the "V ... F ..." line, the "Chamfer ... x10^-3" line and the dagger mark, the dagger footnote, the "Unsimplified" / "Simplified" headers and the row labels. All panels are cropped with one common box, so the shared framing is kept. `--cd rel|l1` switches the Chamfer between relative Metro chamfer and Chamfer L1; `--camera_ref` refuses panels whose camera differs from an earlier figure (relative 1e-9, ignores last-digit float jitter).
- `compose_figure.sbatch`: Slurm wrapper (cpu, about 10 s).
- To change a caption or label edit `compose_figure.py`; method names are in `make_runs.py` / `make_pairs.py`.

**Start a chain** (from `/groups/czhang/axk230084/source/_build`; each call writes a new folder under `.../mat_methods_0093_20261221/`, old figures are kept):
- `PROJ=persp FOV=14 LIGHT=0.4 bash ../experiments/0093/figure/submit_figure.sh <name>`: prep, render array (14 medial + 14 reconstruction + input), two compose jobs (medial grid, reconstruction grid). `VARIANTS=1` adds the four Q-MAT variants. Default is the orthographic camera.
- `bash ../experiments/0093/figure/submit_pairs.sh <name>`: unsimplified vs simplified rows.

## What was made (cluster folders under `.../mat_methods_0093_20261221/`, downloaded to `D:/projects/Neural_QMAT/mat_methods_0093_20261222/figure/`)
- `figure_v1/mat_methods_0093_v2.png|pdf`: 14 medial meshes, orthographic camera (v1 had clipped bottom captions, kept).
- `figure_persp1/mat_medial_0093.png|pdf`, `mat_recon_0093_v2.png|pdf`: medial meshes and reconstructions (no wireframe, input shape first), low-perspective camera (fov 14 degrees, same viewing angle). `mat_recon_0093.png` is the first version with the input shape smooth shaded.
- `figure_pairs2/mat_pairs_0093.png|pdf`: unsimplified (left column) vs simplified (right column).
- `figure_pairs_recon1/mat_pairs_recon_0093.png|pdf`: the same six rows as reconstructions (`output_surface.obj`, no wireframe), same orthographic camera as the medial pairs figure so the rows line up. Captions: V, F of the medial mesh and Chamfer of the reconstruction vs the input (footer note says so). Made with `submit_pairs_recon.sh` (`make_pairs.py --surfaces`, `compose_figure.py --note`). Reading: the simplified rows deviate visibly at corners and edges for MATTopo, MATStruct and Q-MDF; Power Crust native and its Q-MAT 351 variant look alike.
- **Ours added to the 14-method figures** (`figure_ours_persp/`, `figure_ours_ortho/`; `mat_medial_0093` and `mat_recon_0093`, 8 columns, Ours is the 15th panel): Ours = `ngf_budget_20261221/export_ovf_bud_L3F6W49_pe8_omega30_lr4x_s2p`, eval at `ngf_budget_20261221/eval/eval_ovf_bud_L3F6W49_pe8_omega30_lr4x_s2p.json`. The export folder only holds the 200,011-vertex subdivided MAT, so the medial panel uses the coarse mesh (351 V / 736 F) from the c2f bundle `simplified_*_mat_initial.obj`. `stage_ours.py` stages it into `recon_ours/ours__nqmat/` (radii of the staged coarse `.ma` set to 0; frame and bbox asserted). Numbers: Metro HD 6.04e-3, chamfer_l1 5.26e-4, rel. Chamfer 0.138e-3, tangency 99.99%. Only MATFP (0.12e-3) has a lower rel. Chamfer among the 14. `submit_figure.sh` needs LF line endings.
- **Chamfer metric in the figures and how it relates to the neural-run table.** Every caption uses `metro_chamfer_rel` (mean of the two Metro means / GT bbox diagonal, shown as x1e-3) for all 15 runs, so the comparison is like for like. The neural-run sessions report the absolute `chamfer_l1` instead; for Ours (omega30, lr 4x) the eval JSON has chamfer_l1 5.255e-4, Hausdorff 6.04e-3, normal RMS 3.81 deg and metro_chamfer_rel 1.38e-4 (= 0.14e-3 in the figures). These are the same run measured two ways, not a mismatch. `compose_figure.py --cd l1` switches the captions to `chamfer_l1`.
- **Provenance of Ours (not recomputed).** The surface is the existing `output_surface.obj` from the export (network queried at 200,000 subdivided points, checkpoint `two_stage_sup_train_both_nqmat_model_999.pt`, `remesh_mat_standalone` at resolution 256, eval JSON has `reconstructed_now: true`), and the eval JSON was copied from `ngf_budget_20261221/eval/`. It was not re-run through `eval_recon_metro` like the other 14 methods; whether the remesh settings match is unchecked. Medial panel = the coarse 351 V / 736 F mesh that is the pipeline's input, not network output.
- **Reconstruction figure with an error colour map** (`figure_err_persp1/`, `figure_err_ortho1/`: `mat_recon_err_0093.png/.pdf`, same 16 panels, camera and lights as `figure_ours_*`; files `err_persp_*` / `err_ortho_*` in the download folder). Colour = per-vertex error on the reconstructed surface: exact point-to-triangle distance of every vertex of `output_surface.obj` to the input surface (`original_ds.obj`, trimesh `ProximityQuery`), divided by the input bbox diagonal (1.904 in dataset units); one fixed scale 0 to 3e-3 (turbo, clipped) for all panels, colour bar under the grid. The per-vertex means agree with the Metro rel. Chamfer in the captions (Ours 1.47e-4 vs 1.38e-4, MATFP 1.23e-4 vs 1.2e-4); it is a vertex-based one-sided distance, not Metro's 5M-sample estimate. Power Crust uses the no-subdivision reconstructions (dagger). Input shape stays plain teal. Pipeline (all sbatch arrays): `prep_err.sbatch` (runs.json) -> `err_figure.sbatch` (cpu array, `compute_err.py`, 15 tasks, ~20 s each, writes `figure_err1/err/<id>.npy` + stats json) -> `submit_figure_err.sh figure_err1 <suffix>` (prep, render array of 16 with `--err_max`, compose with the colour bar). Shared colormap in `errcmap.py`; `ERRMAX` env changes the scale.
- **MATStruct must run with `--convex 40 --concave 60` (project setting), and the scale question.** The first 0093 MATStruct runs used the defaults (`thres_convex 55, thres_concave 60`); rerun as array 4348487 (`experiments/0093/matstruct/run_matstruct_cc_array.sbatch`, tags `matstruct/c40v60_p{5,10,15,20,40}`, logs print `thres_convex 40, thres_concave 60`): V 1248/918/1054/1227/3015, none within the 351 budget; c40v60_p10 (918 V / 1625 F) is the closest and is used as `matstruct_cc/final/result.ma`. Task p10 first failed on a P100 node (`g-03-06`, 'no kernel image is available for execution on the device': the binary has no code for sm_60) and was rerun on another node (4348571). The old default-threshold runs are kept.
  - Scale check: the tet mesh bbox equals the input surface bbox exactly, libmat normalises with `scale_max*(v-min)/maxside` into [0,1000]^3 (`io.cxx`), and `finalize_b.py` inverts exactly that, so the conversion is not the cause. The raw MATStruct spheres (tool frame) span only 0.88 to 999.19 on x (centres start at exactly 1.0 on every axis): the MAT is about 0.17% smaller than the surface, near-uniformly (ext ratios 0.9983/0.9984/0.9988 for 55/60 and 40/60 alike), i.e. it sits slightly INSIDE the input, not outside (0 centres outside). MATTopo, MATFP and VMAS are the ones that exceed the box (up to +1% on z). This inward offset is why MATStruct has a flat error (median 6.7e-4 of the bbox diagonal).
- **Renormalised variants (diagnostic, NOT method output)** (`figure_renorm_1/`: `mat_renorm_medial_v2` and `mat_renorm_errmap`, png+pdf; recon + Metro in `recon_metro_5`): `renorm_ma.py` applies ONE uniform scale + shift to the whole MAT (centres and radii) so the sphere bbox matches the input bbox (scale from the longest axis, boxes centred). MATStruct 40/60: scale 1.0017, residual after: 0 on x, 0.30 on y, 0.03 on z (of ~1000). MATTopo: scale 0.9988, residual up to 2.77 on z, because its overshoot is not a uniform scale. Results (same metrics as the table above):

| run | V | F | Hausdorff | Chamfer L1 | Metro Chamfer rel (x1e-3) | tangency 0.002 | median vertex error |
|---|---|---|---|---|---|---|---|
| MATTopo | 398 | 561 | 5.61e-3 | 2.06e-3 | 0.541 | 96.78% | 6.0e-4 |
| MATTopo + renorm | 398 | 561 | 6.87e-3 | 3.02e-3 | 0.794 | 84.70% | 9.2e-4 |
| MATStruct 55/60 (default, old) | 923 | 1619 | 1.09e-2 | 2.01e-3 | 0.527 | 99.96% | 6.7e-4 |
| MATStruct 40/60 | 918 | 1625 | 1.17e-2 | 2.01e-3 | 0.528 | 100% | 6.7e-4 |
| MATStruct 40/60 + renorm | 918 | 1625 | 1.03e-2 | 3.16e-4 | 0.083 | 100% | 8.3e-5 |

  Renormalising cuts MATStruct's Chamfer from 0.53 to 0.083 x1e-3 (better than MATFP's 0.12), but makes MATTopo worse (0.54 to 0.79). Hausdorff stays about 1e-2 for MATStruct (sharp edges). The error maps use the same scale (0 to 3e-3) as `figure_err_*`. Pipeline: `submit_renorm.sh` = `renorm_prep.sbatch` (stage + renorm) -> `eval_recon_metro.sbatch` array (recon_metro_5) -> `prep_renorm_runs.sbatch` (`make_renorm_runs.py`) -> `err_figure.sbatch` array -> `render_figure.sbatch` array (11 panels) -> 2 `compose_figure.sbatch` jobs.
- **Point2Skeleton with about 351 skeletal points (overfit on this one shape)** (budget flip: more vertices are fine, fewer are bad). The pretrained weights are fixed at 100 points, so the network was trained from scratch with the README command and `--skelpoint_num 351`, but on this shape only: `experiments/0093/point2skeleton/p2s_train_single.sbatch` (list = the 2000-point sample `m0093` repeated 800 times, because `train.py` uses batch 4 + `drop_last`; 80 epochs x 200 iterations = 16,000 iterations, 1 h 18 min on a V100, job 4345175; weights in `point2skeleton/train_single_n351_rep800/weights/`), then `p2s_infer.sbatch` (`TRAIN_DIR` env; job 4345176, 3.5 min) -> `infer_n351_4345176/result_n351.ma`, staged as `point2skeleton_n351/final/result.ma`. Code unchanged; `tensorboardX` 2.6.2.2 was pip-installed into the `cmp_point2skeleton` env only. The first attempt (full 5,903-shape training set, about 14 h) was cancelled.
  - Result: 351 V / 1127 E / 1285 F (18 edges on no face). The reconstruction's equal-area subdivision refuses the mesh ('midpoint on a coarse vertex in coarse face 13', as for raw Power Crust), so it was reconstructed WITHOUT subdivision (`eval_recon_metro_nosub`, `recon_metro_6_nosub/`; label with the dagger): Hausdorff 0.166, Chamfer L1 0.0817, Metro rel. Chamfer 21.45e-3, normal RMS 3.9 deg, tangency 0.0%. That is worse than the pretrained 100-point result (13.87e-3), so single-shape overfitting for 16,000 iterations did not give a good 351-point skeleton.
- Chamfer in all captions = Metro chamfer relative to the original bounding-box diagonal, x10^-3. The two Power Crust raw results carry a dagger: reconstructed without equal-area subdivision (non-manifold mesh).

## Why Voxel Cores and the simplified Power Crust are small
This is how they reach the vertex budget, not a frame error (the centres are inside the shape and the evaluator agrees).
- **Voxel Cores** has no vertex-count setting; the pruning threshold `tt` keeps only the central part. 64 voxels: tt 0.54 gives 1 vertex, 0.51 gives 101, 0.49 gives 209, 0.47 gives 341, 0.46 gives 497, growing outward. At 341 vertices the bounding box is 327-670 on a 1-999 shape and the radii are 335-382, about the largest inscribed sphere.
- **Power Crust `simplify`** drops small spheres first: native (1,990 V) spans 53-946; 742 V spans 190-801; 532 V spans 225-775; 336 V spans 272-736 (radii 264-371). Power Crust native is full size. The Power Crust + Q-MAT 351 variant keeps the full extent.
- Other methods merge vertices and keep the extent. The reconstructions show the effect: Voxel Cores and simplified Power Crust come out as rounded blobs.

## Unsimplified vs simplified (Chamfer x10^-3, V / F)
| Row | Unsimplified | Simplified |
|---|---|---|
| Q-MAT, 298-v input | initial medial mesh 815 / 1,502: 15.45 | `--target 351`, 351 / 624: 12.74 |
| Q-MAT, 26,666-v input | initial 81,196 / 161,424: 0.43 | `--target 351`, 351 / 428: 0.52 |
| Power Crust | native 1,990 / 23,570: 2.59 (dagger) | + Q-MAT `--target 351`, 351 / 915: 3.36 |
| MATTopo | native 398 / 561: 0.54 | + Q-MAT, 351 / 460: 1.04 |
| MATStruct | native 923 / 1,619: 0.53 | + Q-MAT, 351 / 464: 2.21 |
| Q-MDF | native 598,708 / 1,197,412: 0.46 | + Q-MAT, 351 / 665: 1.89 |

- No unsimplified output was saved for VMAS, MATFP, Voxel Cores, Point2Skeleton and Neural Skeleton (only parameter sweeps for MATFP and Neural Skeleton), so they have no pair row.
- Coverage Axis++'s 815-vertex input is the Q-MAT initial medial mesh in a unit-box frame, so it is covered by the Q-MAT row and not rendered separately.
- The Q-MAT initial meshes were reconstructed with `eval_recon_metro.sbatch` into `recon_metro_4`. That script replaces only the first `/` of the result path, so the folders are nested (`recon_metro_4/qmat__sf/mesh`); `make_pairs.py` knows this.
- Simplifying to 351 costs accuracy for every row except Q-MAT on the 298-v input, whose initial mesh is noisy.

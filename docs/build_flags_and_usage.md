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

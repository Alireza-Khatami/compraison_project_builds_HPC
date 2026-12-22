# Command-line drivers for the official Q-MAT and VMAS (GUI-only programs)

Both programs are GUI-only upstream. The drivers below call the **same functions, in the same order**, as the GUI actions. No method code was changed or re-implemented; upstream source files are used unmodified (the three Q-MAT build patches in `patches/non_github` are unrelated to the drivers). Driver sources live outside the upstream trees, in `_build/extra/`.

| | Q-MAT `qmat_cli` | VMAS `vmas_cli` |
|---|---|---|
| source | `_build/extra/qmat/qmat_cli.cpp` | `_build/extra/vmas/vmas_cli.cpp` |
| build | `sbatch -p cpu-preempt _build/scripts/build_qmat_cli.sbatch` | `sbatch -p cpu-preempt _build/scripts/build_vmas_cli.sbatch` |
| binary | `non_github/qmat_build/qmat_cli` | `VMAS-code/build_cli/vmas_cli` |
| run | `qmat_cli MESH.off [options]` | `_build/scripts/xvfb_run.sh vmas_cli MESH.off --out PREFIX [options]` |
| tests | `_build/scripts/test_qmat_cli*.sbatch` | `_build/scripts/test_vmas_cli*.sbatch` |

## Q-MAT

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

## VMAS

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

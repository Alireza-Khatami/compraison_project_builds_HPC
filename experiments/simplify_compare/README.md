# Simplification comparison (Q-MAT vs Structural MAT vs Ours)

All scripts of this comparison are in this folder. Question it answers: given the medial mesh of another method, how well do Q-MAT's and Structural MAT's
edge simplification reduce it to Ours' vertex count, next to the existing Ours panel (the neural result, one per shape)?

## What is done, per shape
For a shape root `.../cad17_20261222/<shape>_V<TV>_F<TF>/` everything goes to `<root>/simplify_compare/` (the methods' own folders are never touched):

| folder | content |
|---|---|
| `<gen>--input/final/` | the generator's DENSEST finished candidate (most vertices used by faces): the unsimplified reference |
| `<gen>--qmat/final/` | that mesh simplified to TV vertices by the official Q-MAT, stage 2 (`qmat_split_cli --ma`); labelled "not the generator" |
| `<gen>--structmat/final/` | the same by Structural MAT stage 2 (`--stage simplify`), from a state built by `make_state.py` |
| `_structmat_surface/surface.state` | the unmodified Structural MAT generate stage on the input surface (samples, surface Voronoi regions, feature flags) |
| `eval/<gen>--<variant>__result/` | reconstruction + Metro (raw and renormalised), same code as the pipeline (`lib/eval_one.sbatch`) |
| `summary.md/.csv`, `inputs.json`, `MISSING_*.txt` | numbers, per-generator status, anything that failed |
| `figure/gallery_medial`, `figure/gallery_recon_errmap`, `figure_plain/gallery_recon` (.png, .pdf) | one page per shape: rows = generators, columns = own mesh / + Q-MAT / + Structural MAT, Ours first |

Generators = every method folder of the shape root that has candidates, except `qmat` and `structmat` (the simplifiers). Status per generator in `inputs.json`:
`ok` (simplified), `no_reduction_needed` (V used by faces <= TV: nothing to simplify; only the own mesh is shown), `no_faces` (edge-only result), `no_candidate`.
Rule as everywhere: a result with fewer vertices than Ours does not count; target = Ours' vertex count (faces follow, they cannot be set).

## Run
    bash run_shape.sh <shape root>            # one shape; env STRUCTMAT_FLAG=--organic for natural shapes
Login node only submits. Chain: `prepare_inputs.sbatch` -> `surface_state.sbatch` -> `chain.sbatch` (arrays `qmat_simplify.sbatch` and `structmat_simplify.sbatch`, one task per generator)
-> `chain2.sbatch` (lists what is missing, evaluates with `pipeline/lib/eval_one.sbatch`) -> `chain3.sbatch` (`make_manifest_sc.py`, error maps, renders with the pipeline's Blender scripts,
`compose_matrix.sbatch`). Logs: `/groups/czhang/axk230084/source/_build/logs/sc_*.log`.

## Files
- `common.sh` env and helpers; `prepare_inputs.py` input choice; `qmat_simplify.sbatch`; `surface_state.sbatch`; `make_state.py`; `structmat_simplify.sbatch`
- `make_manifest_sc.py` summary and `runs.json` (same record format as `pipeline/lib/make_manifest.py`); `compose_matrix.py` the page (cropping, captions, colour bar as in `0093/figure/compose_figure.py`)
- `common_min.sh`, `chain*.sbatch`, `run_shape.sh`, `compose_matrix.sbatch` plumbing

## Structural MAT on a foreign mesh: what is an adaptation
No Structural MAT code is changed. Its simplifier needs, besides the medial mesh, four surface samples ("sites") per medial vertex and the samples' surface Voronoi regions.
`make_state.py` copies the surface part byte for byte from the unmodified generate stage and replaces only the medial part: vertices and faces of the foreign mesh in Structural MAT's frame
(x' = (x - bbox centre) / longest side; vertices on no face dropped), and per vertex 4 sites = the sample nearest to the sphere centre plus three more among the samples within a shell of
1.15 / 1.3 / 1.6 / 2.0 x that distance (first shell holding 4), each chosen farthest in direction from those already chosen; else the 4 nearest samples (count in `state_report.json`).
`face_sites` is never read by the simplifier. The foreign radii are not stored (the program derives radii from the surface); output radii = distance to the input surface, as for every Structural MAT result.
This is not Structural MAT's own generation, so every such result is labelled in its `result.json` ("notes", "state_report") and in the figure footnote.
The state check fails loud if the surface samples are not on the input surface in the assumed frame, if the mesh has no faces or degenerate faces, or if the state layout differs.

## Other points
- Q-MAT variants get the pipeline's runaway-vertex removal (`pipeline/lib/drop_runaway.py`, original kept as `result.with_runaway.*`).
- Reconstruction falls back to the labelled no-subdivision variant (dagger) when the equal-area refine refuses the mesh (non-manifold or no faces), exactly as in the pipeline.
- Structural MAT's generate stage is not reproducible run to run (random_device); the saved `surface.state` makes the comparison reproducible.

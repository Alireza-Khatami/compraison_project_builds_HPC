# Build changes: Coverage_Axis (upstream f6fe33d)

**Source changes: none.**
- Python env `cmp_coverage_axis` from the project's own `ca.yml` (python 3.8, boost-cpp 1.73) + pip.
- Submodule `skel_connection/QMAT` (initialised via https) built with env `cmp_cxx`; `LIBRARY_PATH` and `CPATH` point to the conda lib/include so `-lgmp` resolves. Script: `_build/scripts/pip_coverage_axis.sbatch`.

## 0093 experiment (2026-12-21; upstream source untouched)
- `mesh_to_ma.py` (scipy Delaunay of the 298 mesh vertices) fails on the CAD mesh: `LinAlgError: Singular matrix` in `circumspheres` (coplanar vertices give degenerate tetrahedra). The initial medial axis and the Voronoi candidate points (`*_VD.txt`, 815 points) were taken from the official Q-MAT (`qmat_cli`, CGAL) instead; the `.ma` is the input of `Coverage_Axis_connection.py` as in the README.
- `Coverage_Axis_plusplus_mesh.py` has `max_iter=100` hardcoded in the `heuristic_alg` call, which caps the number of selected inner points at 100. The README says settings are edited in the script; a COPY (`sed` in `experiments/0093/coverage_axis/ca.sbatch`) sets `dilation` and `max_iter=351` (the vertex budget). The upstream file is not edited.

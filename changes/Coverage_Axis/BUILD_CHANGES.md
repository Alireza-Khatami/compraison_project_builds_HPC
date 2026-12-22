# Build changes: Coverage_Axis (upstream f6fe33d)

**Source changes: none.**
- Python env `cmp_coverage_axis` from the project's own `ca.yml` (python 3.8, boost-cpp 1.73) + pip.
- Submodule `skel_connection/QMAT` (initialised via https) built with env `cmp_cxx`; `LIBRARY_PATH` and `CPATH` point to the conda lib/include so `-lgmp` resolves. Script: `_build/scripts/pip_coverage_axis.sbatch`.

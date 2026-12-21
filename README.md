# compraison_project_builds_HPC
## Layout
- `_build/envs/` conda env specs, `_build/scripts/` Slurm build scripts, `_build/logs/` job logs (not tracked).
- `changes/<project>/BUILD_CHANGES.md` records any change made to that project source (goal: none); it is symlinked to `<project>/BUILD_CHANGES.md`. Patch files go in `patches/<project>/`.
- `MANIFEST.md` lists the upstream commit of every project. The upstream clones themselves are not tracked.

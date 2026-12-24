# Structural MAT: split-stage driver (2026-12-24)

No upstream method file is changed. `patches/structural_mat/make_split_patch.py` edits only the headless driver `src/main.cpp` of a copy of the user's fork
(`structural-mat-split/`, built next to the original `build-headless`, same compiler gcc 15.2.0 and flags, see `experiments/split_test/build_structmat_split.sbatch`):
new flags `--stage all|generate|simplify` and `--state FILE`, the state file writer/reader (`split_state`), and a gate in the headless `main()`.
Without `--stage` the program runs the original sequence of calls. Diff: `patches/structural_mat/structural_mat_split_stage.patch`.
Tests and findings: `docs/SPLIT_STAGES.md`.

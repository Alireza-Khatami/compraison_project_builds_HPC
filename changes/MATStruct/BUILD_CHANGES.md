# Build changes: MATStruct (upstream ba5c6db)

**Source changes: none.**
- Env `cmp_cxx`, gcc 9.4, CUDA 11.7, gpu-preempt, `CLEAN=1`.
- libmat is cloned by CMake over SSH from `ningnawang/libmat` `main`. Handled with env vars only: `GIT_CONFIG_COUNT/KEY/VALUE` rewrite `git@github.com:` to https, and the libmat URL to a local bare mirror `_build/mirrors/libmat.git` whose `main` is the tag `v1.1.0` (9eaecbd, 2026-11-01). Reason: libmat `main` was rewritten on 2026-11-02 and no longer matches MATStruct (Apr 2026; `common.h` not found in `dist2meshAABBTree.cu`). `extern/.cache/libmat` is cleared before configure.
- Result: `MATStruct/build/bin/VolumeVoronoiGPU`.

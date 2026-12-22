# Build changes: MATTopo (upstream 747245a)

**Source changes: none.**
- Env `cmp_cxx`, gcc 9.4 host, CUDA 11.7 (set directly; `module load` does not work in jobs), gpu-preempt, `CLEAN=1` (stale build dir gave "No known features for CXX compiler").
- `CPATH` includes conda include + `_build/compat_assert`: `io_api.cxx` includes `thinning.h` (which includes `assert.h`) inside a function body; glibc 2.28 breaks on that. `_build/compat_assert/assert.h` is an include-guarded `#include_next` wrapper, outside the source tree.
- Upstream sets no CMAKE_BUILD_TYPE (no -O). Left unchanged: rebuild with Release before comparing run times.
- Result: `MATTopo/build/bin/MATTOPO`.

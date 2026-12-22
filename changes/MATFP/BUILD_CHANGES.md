# Build changes: MATFP (upstream 1f1ec5b)

**Source changes: none.**
- Env `cmp_cxx` (cmake 3.31, CGAL 5.6.1, eigen, boost, gmp/mpfr, GL/X11 libs), gcc 9.4, `_build/scripts/build_cmake.sbatch MATFP cmp_cxx` on cpu-preempt.
- `CPATH=$CONDA_PREFIX/include` so `GL/gl.h` is found (no source edit).
- Upstream CMake hardcodes `-g3 -fsanitize=address ... -O3`; left as is (binary runs under ASan).
- Result: `MATFP/build/MATFP`, `MATFP/build/MATFP_PRE`.

Run-time note: the ASan runtime lives in gcc 9.4; run with `LD_LIBRARY_PATH=/opt/ohpc/pub/compiler/gcc/9.4.0/lib64:$LD_LIBRARY_PATH` (not baked into the binary, to keep upstream build flags).

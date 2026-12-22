# Build changes: VMAS-code (upstream b3bfd51)

**Source changes: none.** Env `cmp_cxx`, gcc 9.4, `_build/scripts/build_cmake.sbatch`. Flags from upstream CMake: `-O3 -DNDEBUG -std=gnu++17 -flto`. Result: `VMAS-code/build/stage/bin/vmas` (GUI program).

## CLI driver (new file, no upstream source touched)
`vmas` is an ImGui viewer. `_build/extra/vmas/vmas_cli.cpp` includes `ui_modules/vmas.h` unmodified (with `#define class struct / private public / protected public` around the include to reach the private `SurfaceParameters`) and calls the same module functions the buttons call. No render modules. Needs a virtual display (App creates a GL window): `_build/scripts/xvfb_run.sh` (env `cmp_xvfb`, Mesa llvmpipe). Built by `_build/scripts/build_vmas_cli.sbatch`, reusing the compile/link lines of the `vmas` target with `-fpermissive -w`. Binary: `VMAS-code/build_cli/vmas_cli`. GUI-to-flag table and tests: `docs/cli_drivers.md`.

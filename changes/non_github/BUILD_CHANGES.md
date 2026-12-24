# Build changes: non_github (Power Crust, official Q-MAT)

## Power Crust (`powercrust.tar.gz`)
- No source change. `simplify` and `orient` use pre-standard headers (`iostream.h`, `fstream.h`, `set.h`, `stack.h`, `vector.h`). Built with shim headers in `_build/compat/` and `make CPLUS="g++ -I_build/compat -fpermissive -w -include cstring -include cstdlib -include iostream.h -include fstream.h"`.
- Script: `_build/scripts/build_make_c.sbatch`.

## Official Q-MAT (`qmat_x64_sourcecode.rar`, Visual Studio + Qt project)
Built on Linux with an out-of-tree CMake file (`_build/extra/qmat/CMakeLists.txt`), env `cmp_qmat` (Qt 5.15, CGAL, Eigen, gcc 9.4), shim `_build/compat/CGAL/glu.h`, flags `-fpermissive -DTRUE=1 -DFALSE=0`.

Source changes, both behaviour-neutral (patch: `patches/non_github/qmat_linux_gcc.patch`, applied to `non_github/qmat_src`, original `.rar` kept):
1. `SlabMesh.h`: add an rvalue-reference overload of `Contractible(unsigned, unsigned, Vector3d&&)` that forwards to the existing `Vector3d&` version. MSVC accepts binding temporaries to `Vector3d&` (calls at SlabMesh.cpp lines 1222, 1573, 1596); GCC rejects it.
2. `medialaxissimplification3d.cpp:514`: `filename = m_offFileName.toLatin1();` becomes `...toLatin1().constData();`. Qt4 converted QByteArray to std::string implicitly; with Qt5 the assignment is ambiguous.
3. `Mesh.h` line 77 (added after patch 1/2): the cell base `Triangulation_cell_base_with_info_3<CellInfo, K>` gets an explicit base `CGAL::Delaunay_triangulation_cell_base_with_circumcenter_3<K>`, plus its `#include`. Mesh.cpp:1332 calls `cell->circumcenter()` and `Triangulation::dual()` (GLWidget.cpp:1935, ThreeDimensionalShape.cpp:93) needs it too. The 2014-era CGAL used on Windows provided `circumcenter()` on the default Delaunay cell; CGAL 4.13/5.x do not unless this base is used. Same circumcenter computation, no algorithm change. Env: separate `cmp_cgal413` (CGAL 4.13) beside the Qt env `cmp_qmat` (CGAL 4.14 conflicts with Qt/icu). Patch: `patches/non_github/qmat_cgal_circumcenter.patch`.

Link flag (no source effect): `-DCMAKE_EXE_LINKER_FLAGS="-L$CONDA_PREFIX/lib -Wl,-rpath,$CONDA_PREFIX/lib"`, because the conda Qt/icu libs need a newer libstdc++ than gcc 9.4 ships. Result: `non_github/qmat_build/qmat` (built 2026-12-21, job 4342174).
Link flag also adds `-Wl,-rpath,$CG/lib` (env `cmp_cgal413`) so `libCGAL.so.13` resolves at run time without LD_LIBRARY_PATH.

## CLI driver (new file, no upstream source touched)
The official Q-MAT is GUI-only. `_build/extra/qmat/qmat_cli.cpp` is a driver that makes the same calls in the same order as the GUI (load, importMA/computeMA, LoadInputNMM, k, initialize, LoadSlabMesh, CleanIsolatedVertices + Simplify + normals/cones, Export). It links the unmodified Mesh/PrimMesh/SlabMesh/ThreeDimensionalShape/Wm4/NonManifoldMesh sources and no GLWidget (a target appended to `_build/extra/qmat/CMakeLists.txt`). Binary: `non_github/qmat_build/qmat_cli`. GUI-to-flag table and tests: `docs/cli_drivers.md`.

## Two-stage Q-MAT driver (2026-12-24)
`_build/extra/qmat/qmat_split_cli.cpp` = `qmat_cli.cpp` plus `--generate-only` (stage 1: write `<mesh>.ma`, stop) and `--ma FILE` (stage 2: simplify this initial medial mesh, never compute). New CMake target `qmat_split_cli`
(`_build/extra/qmat/CMakeLists.txt`), built into `non_github/qmat_build_split/` by `_build/scripts/build_qmat_split_cli.sbatch`; `qmat_build/qmat_cli` is unchanged. No Q-MAT source touched. Tests: `docs/SPLIT_STAGES.md`.

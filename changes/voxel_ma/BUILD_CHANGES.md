# Build changes: voxel_ma (upstream 145c4a3)

Env `cmp_bazel` (bazel 6.5) + `cmp_cxx` headers. Flags/env (no source effect): `--distdir=/groups/czhang/axk230084/bazel_distdir` (boost_1_76_0.tar.gz; the jfrog URL in WORKSPACE is dead, sha256 matches), `--incompatible_use_platforms_repo_for_constraints=false`, `--repo_env/--action_env CPATH=_build/compat_gl` (GL + KHR headers), `--action_env LIBRARY_PATH`, `--noexperimental_collect_local_action_metrics`, `--jobs=4`, `--copt=-fpermissive`, own `--install_base`/`--output_user_root`. Script: `_build/scripts/build_bazel.sbatch`.

## Source change (2 files, behaviour-neutral; patch `patches/voxel_ma/gcc_namespace_qualification.patch`)
`src/importers.cpp` lines 141 and 171: definitions inside `namespace voxelvoro { ... }` were written as `voxelvoro::readVoroInfo(...)` and `voxelvoro::profileVoroInfoIO(...)`. MSVC accepts the redundant qualification; GCC rejects it ("explicit qualification in declaration", not downgraded by -fpermissive). The `voxelvoro::` prefix is removed from those two names. Same functions, same bodies.
Same fix in `src/graphapp.cpp:15`: `bool graphapp::readGraph(...)` inside `namespace graphapp` becomes `bool readGraph(...)`. Declaration and body untouched.

## Not a source change: macOS linkopts
`3rdparty/trimesh2/{libsrc,gluit}/BUILD` hardcode `-framework GLUT -framework OpenGL` (macOS). Linux link fails ("unrecognized option -framework"). Handled with a compiler wrapper, `_build/shims/gcc-no-framework`, passed to bazel as `--repo_env=CC=...`; it rewrites `-framework GLUT/OpenGL` to `-lglut/-lGL` (from env `cmp_cxx`) and execs gcc 9.4. BUILD files untouched.

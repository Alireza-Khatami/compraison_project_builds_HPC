# Upstream commits (pinned at clone time, 2026-12-21)

| Project | Upstream | Commit |
|---|---|---|
| MATFP | https://github.com/ningnawang/MATFP | 1f1ec5b2a5c0011d078a80cf1e1d3655ce5eb2a5 |
| MATTopo | https://github.com/ningnawang/MATTopo | 747245ad0a5d58c86f4773338fcf14d85811c777 |
| MATStruct | https://github.com/ningnawang/MATStruct | ba5c6db3aa65055ee6d0ffb9b12f09b2a44649d9 |
| voxel_ma | https://github.com/danielyan86129/voxel_ma | 145c4a34d9b7c4014607dd086215363a7109f37a |
| Point2Skeleton | https://github.com/clinplayer/Point2Skeleton | 95bffc29a55d93bb7af79d4f0597587e7f507159 |
| Coverage_Axis | https://github.com/Frank-ZY-Dou/Coverage_Axis | f6fe33d0e324c2046adf3cf76831ba23d5b4d481 |
| VMAS-code | https://github.com/huang46u/VMAS-code | b3bfd51cab3fe2c0ea048cf755a6ccdedcbc75d7 |
| SkeletonLearning | https://github.com/MClemot/SkeletonLearning | e572c36a169a5d9fbb3a714793bcdb3947846690 |
| QMDF | https://github.com/JIAYI-Scarlett/QMDF | 34fa660a231e95e0d6ec773e3627294f78cedfcd |
| non_github/powercrust | https://www.cs.ucdavis.edu/~amenta/powercrust.tar.gz | (tarball) |
| non_github/qmat | https://binwangthss.github.io/qmat/qmat_x64_sourcecode.rar | (rar) |

## Build status (2026-12-21, verified by _build/logs/verify_4342311.log on gpu-preempt)
| Project | Result | Source changes |
|---|---|---|
| Power Crust | powercrust, simplify, orient | none (compat headers in _build/compat) |
| VMAS-code | build/stage/bin/vmas | none |
| MATFP | build/MATFP, MATFP_PRE (needs gcc 9.4 lib64 for ASan at run time) | none |
| MATTopo | build/bin/MATTOPO | none (assert shim) |
| MATStruct | build/bin/VolumeVoronoiGPU | none (libmat pinned to v1.1.0 via mirror) |
| voxel_ma | bazel-bin/main_voroUtility | 2 files, patches/voxel_ma |
| Official Q-MAT | non_github/qmat_build/qmat | 3 files, patches/non_github |
| Coverage_Axis | QMAT submodule built, py env imports | none |
| Point2Skeleton | _ext imports, test.py ran on GPU | none |
| SkeletonLearning | py3.11 env imports | none |
| QMDF | py3.10 env imports, PowerDiagram built | none |

## CLI drivers (GUI-only programs)
- Official Q-MAT: `non_github/qmat_build/qmat_cli` (source `_build/extra/qmat/qmat_cli.cpp`)
- VMAS: `VMAS-code/build_cli/vmas_cli`, run via `_build/scripts/xvfb_run.sh` (source `_build/extra/vmas/vmas_cli.cpp`)
- Flag tables, tests, caveats: `docs/cli_drivers.md`

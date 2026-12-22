# 01_00040093, group A (Q-MAT, VMAS, Power Crust, Voxel Cores): budget 351 vertices / 738 faces

Outputs: /groups/czhang/axk230084/NQMAT/experiments/mat_methods_0093_20261221/<method>/result*.ma (+ .json). Input: scaled_sf.obj (298 v / 592 f, watertight, dataset frame 0..1000). No method source changed; only run parameters and input preparation.

| method | result | V / E / F | what was tuned / notes |
|---|---|---|---|
| Q-MAT | qmat/result.ma | 351 / 974 / 624 | `--target 351` on sf.off (initial MA only 815 v; spheres are not tangent, median rel. |dist-r| 0.12) |
| Q-MAT | qmat/result_hires.ma | 351 / 778 / 428 | same on the 26666-v original CAD mesh (mapped to the dataset frame): tangent (median 0.024). Better MA, same budget |
| VMAS | vmas/result.ma | 351 / 918 / 636 | needs `--sphere-correction 0` and a dense mesh (sf subdivided 3x, 18946 v). With correction ON the sphere update blows up (NaN, 1e22-1e30 errors, then 1-2 spheres or segfault) on this flat-faced mesh; on sf.off (298 v) only 8 spheres even with it off |
| Voxel Cores | voxel_ma/result.ma | 341 / 940 / 600 | solid voxelisation of sf.off at 64 voxels on the long side, lambda pruning `-tt=0.47`. No count control: counts jump with tt (n96 tt 0.51: 329/916/588 in result_alt_n96_t051.ma) |
| Power Crust | powercrust/result.ma | 336 / 1701 / 4348 | on the 2011 Poisson samples, `-m 100`; own `simplify -n 400 -r 0.5` + `powercrust -p`. Native: 1990 / 9552 / 23570. Faces stay far over 738 (power shape triangles) |
| Power Crust + Q-MAT (variant, not the method) | powercrust/result_qmat351.ma | 351 / 1151 / 915 | Q-MAT on the native power shape; faces 915 > 738 |

Quirks: powercrust aborts or is flaky when its input has a 4th column (the .xyz has an id column, only the first 3 are passed) and for `-m 1000` (overflow in the predicates); `-m 100` is stable. The original 26666-v mesh has 1384 boundary edges (6 holes), which makes VMAS segfault after hole closing.

#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH --time=00:40:00
#SBATCH --mem=16G
# Copies each group-A final result to <method>/result*.ma, writes result*.json, adds geometry checks.
source /groups/czhang/axk230084/source/_build/scripts/common.sh
activate cmp_coverage_axis
R=/groups/czhang/axk230084/NQMAT/experiments/mat_methods_0093_20261221
E=/groups/czhang/axk230084/source/experiments/0093/common
SF=$R/_inputs_A/sf.off
fin() { # ma json method cmd input notes jobs
  python -I $E/finalize_ma.py "$@" ; python -I $E/check_ma.py "$1" $SF; }
# Q-MAT
cp $R/qmat/sf/mesh.ma___v_351___e_974___f_624.ma $R/qmat/result.ma
fin $R/qmat/result.ma $R/qmat/result.json qmat "qmat_cli mesh.off --target 351 (k=0.00001 default, GUI defaults)" "sf.off (298 v/592 f); initial MA computed by qmat_cli: 815 v" "official Q-MAT via the GUI-equivalent CLI driver; exact 351 vertices" "4342708"
cp $R/qmat/hires/mesh.ma___v_351___e_778___f_428.ma $R/qmat/result_hires.ma
fin $R/qmat/result_hires.ma $R/qmat/result_hires.json qmat "qmat_cli mesh.off --target 351" "hires_ds.off (26666 v original CAD mesh mapped into the dataset frame; 1384 boundary edges); initial MA 81196 v" "same as result.ma but denser input surface" "4342709"
# VMAS
cp $R/vmas/sub3_nocorr/vmas.ma $R/vmas/result.ma
fin $R/vmas/result.ma $R/vmas/result.json vmas "vmas_cli sf_sub3.off --out vmas --auto-stop --max-iterations 5000 --max-nb-spheres 351 --frame original --slow-down 0 --sphere-correction 0" "sf_sub3.off = sf.off midpoint-subdivided 3x (18946 v, same surface)" "sphere correction OFF (GUI checkbox): with it ON the sphere update blows up (NaN / 1e22-1e30 errors, then 1-2 spheres or a segfault) on this flat-faced CAD mesh, on sf.off (298 v), sub2 and sub3; sub2 with correction off stalls at ~183-201 spheres" "4342813"
# Power Crust
cp $R/powercrust/poisson_pipe2/simp_n400_r0.5/simp.ma $R/powercrust/result.ma
fin $R/powercrust/result.ma $R/powercrust/result.json powercrust "powercrust -i pts.xyz -m 100 ; simplify -i poleinfo -o simp -n 400 -r 0.5 -p 0 ; powercrust -p -i simp -m 100 (inner poles of the power shape)" "scaled_poisson_40.xyz (2011 surface samples, first 3 columns)" "native: 1990 inner poles / 9552 edges / 23570 faces. Vertex budget met only via the package own simplify (-n 400 -r 0.5); faces 4348 stay far above 738 (power shape triangles)" "4342789"
cp $R/powercrust/poisson_pipe2/native.ma $R/powercrust/result_native.ma
fin $R/powercrust/result_native.ma $R/powercrust/result_native.json powercrust "powercrust -i pts.xyz -m 100" "scaled_poisson_40.xyz" "native, unsimplified" "4342789"
Q=$(ls $R/powercrust/qmat351_variant/mesh.ma___v_*.ma)
cp $Q $R/powercrust/result_qmat351.ma
fin $R/powercrust/result_qmat351.ma $R/powercrust/result_qmat351.json "powercrust+qmat351(variant)" "qmat_cli mesh.off --target 351 on the native power shape" "sf.off for the surface" "NOT part of Power Crust: Q-MAT simplification of the native power shape" "4342818"
# voxel_ma already finalized (result.ma)
python -I $E/check_ma.py $R/voxel_ma/result.ma $SF

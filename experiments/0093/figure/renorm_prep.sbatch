#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH -J renorm
#SBATCH -c 1
#SBATCH --mem=4G
#SBATCH -t 00:15:00
#SBATCH -o /groups/czhang/axk230084/source/_build/logs/renorm_%j.log
# Stage the MATStruct 40/60 result (c40v60_p10 = closest to the budget) and make the renormalised variants (MATStruct 40/60, MATTopo); writes recon_list_renorm.txt
set -ex
R=/groups/czhang/axk230084/NQMAT/experiments/mat_methods_0093_20261221
F=/groups/czhang/axk230084/source/experiments/0093/figure
PY=/groups/xguo/axk230084/conda/envs/nqmat/bin/python
MESH="/groups/xguo/axk230084/data/abc_full_10k/ABC_input(use scaled_sf.obj)/01_00040093_6f8f50d16c8a4ef7abda5aea_trimesh_000/01_00040093_6f8f50d16c8a4ef7abda5aea_trimesh_000_scaled_sf.obj"
mkdir -p $R/matstruct_cc/final $R/mattopo_renorm/final
cp $R/matstruct/c40v60_p10/result.ma $R/matstruct/c40v60_p10/result.json $R/matstruct_cc/final/
$PY -I $F/renorm_ma.py $R/matstruct_cc/final/result.ma "$MESH" $R/matstruct_cc/final/result_renorm.ma $R/matstruct_cc/final/result_renorm.json
$PY -I $F/renorm_ma.py $R/mattopo/final/result.ma "$MESH" $R/mattopo_renorm/final/result_renorm.ma $R/mattopo_renorm/final/result_renorm.json
printf "%s\n" $R/matstruct_cc/final/result.ma $R/matstruct_cc/final/result_renorm.ma $R/mattopo_renorm/final/result_renorm.ma > $R/recon_list_renorm.txt
cat $R/recon_list_renorm.txt

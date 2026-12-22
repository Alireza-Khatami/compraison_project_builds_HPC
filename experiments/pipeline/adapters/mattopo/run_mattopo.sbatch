#!/bin/bash
#SBATCH -p gpu-preempt
#SBATCH --gres=gpu:1
#SBATCH --exclude=g-08-[02-04],g-03-06
#SBATCH --time=01:00:00
#SBATCH --cpus-per-task=4
#SBATCH --mem=24G
# array task i -> i-th value of $NS (nb_spheres, set by submit.sh); env: SHAPE_JSON ROOT TV TF NS
source /groups/czhang/axk230084/source/_build/scripts/common.sh
use_gcc9; use_cuda; activate cmp_cxx
HERE=/groups/czhang/axk230084/source/experiments/pipeline/adapters/mattopo
PY=$CONDA_ROOT/envs/cmp_coverage_axis/bin/python
NA=($NS); NSP=${NA[$SLURM_ARRAY_TASK_ID]}; TAG=n$NSP
MSH=$($PY -I -c "import json,sys;print(json.load(open(sys.argv[1]))[\"msh\"])" "$SHAPE_JSON") || exit 1
[ -f "$MSH" ] || { echo "missing tet mesh $MSH"; exit 1; }
M=$(basename "$MSH")
C=$ROOT/mattopo/cand/$TAG; rm -rf $C; W=$C/work; mkdir -p $W/build $W/out/mat $W/out/sph $W/out/rpd $W/out/mmesh_itr; cd $W/build
cp "$MSH" $W/$M
nvidia-smi -L
set -x
bash $HERE/gui_capture.sh "$W/out/mat/mat_*.ply" 15 3000 -- $S/MATTopo/build/bin/MATTOPO $W/$M $NSP cad
MA=$(ls -t $W/out/mat/mat_*.ma 2>/dev/null | head -n 1); [ -n "$MA" ] || { echo "no .ma written"; exit 1; }
$PY -I $HERE/finalize_cand.py --method mattopo --ma "$MA" --out $C --shape "$SHAPE_JSON" --frame tool1000 \
  --params "MATTOPO $M $NSP cad" \
  --notes "nb_spheres is only the initial count (CAD pipeline adds feature spheres). .ma in libmat [0,1000] tet frame, converted to the input frame. Run under Xvfb; process stopped after the .ma/.ply were written." || exit 1

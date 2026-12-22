#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH --time=04:00:00
#SBATCH --cpus-per-task=4
#SBATCH --mem=48G
# array task i -> i-th item "<sf|hires>:<target>" of $QJ (set by submit.sh); env: SHAPE_JSON ROOT TV TF QJ
source /groups/czhang/axk230084/source/_build/scripts/common.sh
HERE=/groups/czhang/axk230084/source/experiments/pipeline/adapters/qmat
PY=$CONDA_ROOT/envs/cmp_coverage_axis/bin/python
QA=($QJ); IT=${QA[$SLURM_ARRAY_TASK_ID]}; KIND=${IT%%:*}; TGT=${IT##*:}; TAG=${KIND}_t$TGT
C=$ROOT/qmat/cand/$TAG; rm -rf $C; W=$C/work; mkdir -p $W; cd $W
set -x
$PY -I $HERE/prep_off.py "$SHAPE_JSON" $KIND $W/mesh.off || exit 1
$S/non_github/qmat_build/qmat_cli mesh.off --target $TGT || exit 1
MA=$(ls -t $W/mesh.ma___v_*.ma 2>/dev/null | head -n 1); [ -n "$MA" ] || { echo "no simplified .ma written"; exit 1; }
$PY -I $HERE/finalize_cand.py --method qmat --ma "$MA" --out $C --shape "$SHAPE_JSON" --frame none \
  --params "qmat_cli mesh.off --target $TGT (k=0.00001 default; mesh = $KIND)" \
  --notes "official Q-MAT via the GUI-equivalent qmat_cli. sf: input_obj; hires: raw_obj mapped to the input frame. Radii from Q-MAT." || exit 1

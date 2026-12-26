# Sourced by the simplify_compare jobs. env: ROOT (a shape root of the pipeline, e.g. .../cad17_20261222/01_00040119_V139_F241)
source /groups/czhang/axk230084/source/_build/scripts/common.sh
HERE=/groups/czhang/axk230084/source/experiments/simplify_compare
PIPE=$S/experiments/pipeline
PYJ=/groups/xguo/axk230084/conda/envs/nqmat/bin/python
QSPLIT=$S/non_github/qmat_build_split/qmat_split_cli
SMSPLIT=$S/structural-mat-split/build-headless/structural_mat
SC=$ROOT/${SC_NAME:-simplify_compare}   # SC_NAME: another output folder (simplify_compare_best)
export SHAPE_JSON=$SC/shape.json
TV=$($PYJ -I -c "import json;print(json.load(open('$SHAPE_JSON'))['TV'])")
IN=$($PYJ -I -c "import json;print(json.load(open('$SHAPE_JSON'))['input_obj'])")   # the dataset folder name contains a space
# a generator of this array: line SLURM_ARRAY_TASK_ID of items.txt
item() { sed -n "${SLURM_ARRAY_TASK_ID}p" $SC/items.txt; }

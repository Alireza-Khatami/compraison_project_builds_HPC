# Sourced by the best-input jobs. env: ROOT (a shape root of the pipeline, e.g. .../cad17_20261222/01_00040119_V139_F241)
source /groups/czhang/axk230084/source/_build/scripts/common.sh
HERE=/groups/czhang/axk230084/source/experiments/simplify_compare/best_input
AD=$S/experiments/pipeline/adapters
PYJ=/groups/xguo/axk230084/conda/envs/nqmat/bin/python
BI=$ROOT/best_input
export SHAPE_JSON=$ROOT/shape.json
sjv() { $PYJ -I -c "import json;print(json.load(open('$SHAPE_JSON'))['$1'])"; }
TV=$(sjv TV); TF=$(sjv TF); IN=$(sjv input_obj)   # the dataset folder name contains a space
line() { sed -n "${SLURM_ARRAY_TASK_ID}p" $1; }      # task k of an array = line k of an items file

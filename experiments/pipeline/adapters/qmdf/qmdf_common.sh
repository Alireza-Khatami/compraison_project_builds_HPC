# sourced by the qmdf adapter jobs
source /groups/czhang/axk230084/source/_build/scripts/common.sh
use_cuda; activate cmp_qmdf
export JAXSITE=/groups/czhang/axk230084/jax_cuda_site
NV=$CONDA_PREFIX/lib/python3.10/site-packages/nvidia
export LD_LIBRARY_PATH=$(ls -d $NV/*/lib | tr "\n" ":")$LD_LIBRARY_PATH
export PYTHONPATH=$JAXSITE:$S/QMDF:${PYTHONPATH:-}
export XLA_PYTHON_CLIENT_PREALLOCATE=false
A=$S/experiments/pipeline/adapters/qmdf; G=$S/experiments/0093
jget() { python -c "import json,sys;print(json.load(open(sys.argv[1]))[sys.argv[2]])" "$SHAPE_JSON" "$1"; }
IN=$(jget input_obj); QR=$ROOT/qmdf/work; DN=shape
ITERS=${QMDF_ITERS:-910000}; PER=${QMDF_CKPT_PERIOD:-100000}
CK=checkpoint_$(( (ITERS-1)/PER*PER ))   # last step saved by training.py (steps < ITERS, multiples of PER)

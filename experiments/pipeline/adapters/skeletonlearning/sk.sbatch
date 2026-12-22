#!/bin/bash
#SBATCH -p gpu-preempt
#SBATCH --gres=gpu:1
#SBATCH --exclude=g-08-[02-04],g-03-06
#SBATCH --cpus-per-task=4
#SBATCH --mem=24G
#SBATCH --time=02:00:00
# Neural Skeleton (SkeletonLearning): delta = coverage radius (hardcoded 0.03 in main.py) sets the point count. Same calls as main.py; code unchanged.
# env: SHAPE_JSON ROOT ; DELTAS ; array index selects delta
source /groups/czhang/axk230084/source/_build/scripts/common.sh
use_cuda; activate cmp_skeletonlearning
E=$S/experiments/pipeline/adapters/skeletonlearning
PYC=$CONDA_ROOT/envs/cmp_coverage_axis/bin/python
sj() { $PYC -I -c "import json;print(json.load(open('$SHAPE_JSON'))['$1'])"; }
DELTAS=(${DELTAS:-0.1 0.125 0.15 0.175 0.2 0.225 0.25 0.3}); DL=${DELTAS[$SLURM_ARRAY_TASK_ID]}
IN=$(sj input_obj)
TAG=delta$DL; W=$ROOT/skeletonlearning/work/$TAG; C=$ROOT/skeletonlearning/cand/$TAG
rm -rf $W $C; mkdir -p $W $C; cd $W
python -c "import gudhi; gudhi.alpha_complex.AlphaComplex" || { echo "gudhi==3.9.0 missing in cmp_skeletonlearning"; exit 3; }
cp "$IN" $W/shape.obj
export TORCH_FORCE_NO_WEIGHTS_ONLY_LOAD=1  # torch>=2.6 weights_only default breaks upstream torch.load of pickled nets
cd $S/SkeletonLearning; export PYTHONPATH=$S/SkeletonLearning:${PYTHONPATH:-}
need python $E/sk_run.py $W/shape.obj $W/skel.obj $DL
[ -s $W/skel.obj ] || { echo "no skel.obj"; exit 4; }
need $PYC -I $E/sk_to_ma.py $W/skel.obj $W/shape.obj $C/result.ma
need $PYC -I $E/fin.py $C/result.ma $C/result.json skeletonlearning "python sk_run.py shape.obj skel.obj $DL (main.py calls: hints=10000 time_limit=100 npl=64 dep=6 Sine tv, sample_mesh 100000, seeds 0)" "$IN" "delta=$DL; whole alpha-complex triangle set, so faces exceed budget even when vertices fit; no radii in method output: r = distance of each vertex to the input surface"

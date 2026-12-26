#!/bin/bash
#SBATCH -p gpu-preempt
#SBATCH --gres=gpu:1
#SBATCH --exclude=g-08-[02-04],g-03-06
#SBATCH --cpus-per-task=4
#SBATCH --mem=24G
#SBATCH --time=04:00:00
# Neural Skeleton, small delta (more points) and the paper's MILP time limit (1000 s; main.py ships 100). Task k = line k of $BI/sk_items.txt: "<delta> <time_limit>". Same calls as adapters/skeletonlearning/sk.sbatch.
source /groups/czhang/axk230084/source/experiments/simplify_compare/best_input/common_bi.sh
use_cuda; activate cmp_skeletonlearning
PYC=$CONDA_ROOT/envs/cmp_coverage_axis/bin/python
read DL TL <<<$(line $BI/sk_items.txt)
TAG=delta${DL}_tl${TL}; W=$BI/skeletonlearning/work/$TAG; C=$BI/skeletonlearning/cand/$TAG
rm -rf $W $C; mkdir -p $W $C; cd $W
python -c "import gudhi; gudhi.alpha_complex.AlphaComplex" || { echo "gudhi==3.9.0 missing in cmp_skeletonlearning"; exit 3; }
cp "$IN" $W/shape.obj
export TORCH_FORCE_NO_WEIGHTS_ONLY_LOAD=1
cd $S/SkeletonLearning; export PYTHONPATH=$S/SkeletonLearning:${PYTHONPATH:-}
need python $AD/skeletonlearning/sk_run.py $W/shape.obj $W/skel.obj $DL $TL
[ -s $W/skel.obj ] || { echo "no skel.obj"; exit 4; }
need $PYC -I $AD/skeletonlearning/sk_to_ma.py $W/skel.obj $W/shape.obj $C/result.ma
need $PYC -I $AD/skeletonlearning/fin.py $C/result.ma $C/result.json skeletonlearning "python sk_run.py shape.obj skel.obj $DL $TL (main.py calls: hints=10000 time_limit=$TL npl=64 dep=6 Sine tv, sample_mesh 100000, seeds 0)" "$IN" "best-input sweep: delta=$DL time_limit=$TL; whole alpha-complex triangle set; no radii in method output: r = distance of each vertex to the input surface"

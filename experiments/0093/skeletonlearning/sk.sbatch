#!/bin/bash
#SBATCH -J sk0093
#SBATCH --partition=gpu-preempt
#SBATCH --gres=gpu:1
#SBATCH --cpus-per-task=4
#SBATCH --mem=24G
#SBATCH --time=02:00:00
# Neural Skeleton (SkeletonLearning) on 0093; delta sweep (coverage radius, hardcoded 0.03 in main.py). Code unchanged.
source /groups/czhang/axk230084/source/_build/scripts/common.sh
use_cuda; activate cmp_skeletonlearning
G=$S/experiments/0093
R=/groups/czhang/axk230084/NQMAT/experiments/mat_methods_0093_20261221/skeletonlearning/run_${SLURM_JOB_ID}
IN="/groups/xguo/axk230084/data/abc_full_10k/ABC_input(use scaled_sf.obj)/01_00040093_6f8f50d16c8a4ef7abda5aea_trimesh_000/01_00040093_6f8f50d16c8a4ef7abda5aea_trimesh_000_scaled_sf.obj"
pip install "gudhi==3.9.0" 2>&1 | tail -n 2   # skeleton.py uses gudhi.alpha_complex (removed in newer gudhi); env change, see BUILD_CHANGES
python -c "import gudhi; print(gudhi.__version__, gudhi.alpha_complex.AlphaComplex)"
PYC=$CONDA_ROOT/envs/cmp_coverage_axis/bin/python
mkdir -p $R; cp "$IN" $R/m0093.obj
export TORCH_FORCE_NO_WEIGHTS_ONLY_LOAD=1  # torch>=2.6 default weights_only=True breaks upstream torch.load of the pickled nets
cd $S/SkeletonLearning; export PYTHONPATH=$S/SkeletonLearning:${PYTHONPATH:-}
for DL in ${DELTAS:-0.03 0.05 0.07 0.1}; do
  echo "##### delta $DL"
  python $G/skeletonlearning/sk_run.py $R/m0093.obj $R/skel_$DL.obj $DL 2>&1 | grep -v "^\s*$" | tail -n 6
  [ -f $R/skel_$DL.obj ] && $PYC $G/skeletonlearning/sk_to_ma.py $R/skel_$DL.obj $R/m0093.obj $R/skel_$DL.ma
done

#!/bin/bash
#SBATCH -J qmdftrain
#SBATCH --partition=gpu-preempt
#SBATCH --gres=gpu:1
#SBATCH --exclude=g-08-[02-04]  # Blackwell (CC 12.0) nodes: jax 0.4.13 + CUDA 11.7 cannot run there (CUDA_ERROR_INVALID_IMAGE)
#SBATCH --cpus-per-task=4
#SBATCH --mem=48G
#SBATCH --time=2-00:00:00
#SBATCH --requeue
# Q-MDF training (run_train.py, README defaults: 910000 iterations, default weights), resumes from the last checkpoint after a preemption.
source /groups/czhang/axk230084/source/experiments/0093/qmdf/qmdf_env.sh
mkdir -p $QR/datasets $QR/experiments; cp "$IN" $QR/datasets/m0093.obj
cd $S/QMDF
python -c "import jax; print(jax.devices())"
python run_train.py -d m0093 -n m0093 --datasets_dir $QR/datasets --experiments_dir $QR/experiments
echo TRAIN DONE; ls $QR/experiments/m0093/checkpoint

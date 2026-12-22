#!/bin/bash
#SBATCH -J qmdf_train
#SBATCH --partition=gpu-preempt
#SBATCH --gres=gpu:1
#SBATCH --exclude=g-08-[02-04],g-03-06
#SBATCH --cpus-per-task=4
#SBATCH --mem=48G
#SBATCH --time=2-00:00:00
#SBATCH --requeue
# Q-MDF training (run_train.py, README defaults except -i/--checkpoint_period); resumes from the last checkpoint after a preemption. Code unchanged.
# g-08-[02-04] are Blackwell: jax 0.4.13 + CUDA 11.7 cannot run there.
source /groups/czhang/axk230084/source/experiments/pipeline/adapters/qmdf/qmdf_common.sh
mkdir -p $QR/datasets $QR/experiments; cp "$IN" $QR/datasets/$DN.obj
cd $S/QMDF
python -c "import jax; print(jax.devices())"
echo "start $(date) iters=$ITERS ckpt_period=$PER -> $CK"
python run_train.py -d $DN -n $DN --datasets_dir $QR/datasets --experiments_dir $QR/experiments -i $ITERS --checkpoint_period $PER
rc=$?; echo "end $(date) rc $rc"; [ $rc -eq 0 ] || exit $rc
need test -e $QR/experiments/$DN/checkpoint/$CK
ls $QR/experiments/$DN/checkpoint

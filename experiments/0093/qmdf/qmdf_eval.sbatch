#!/bin/bash
#SBATCH -J qmdfeval
#SBATCH --partition=gpu-preempt
#SBATCH --gres=gpu:1
#SBATCH --exclude=g-08-[02-04]  # Blackwell (CC 12.0) nodes: jax 0.4.13 + CUDA 11.7 cannot run there (CUDA_ERROR_INVALID_IMAGE)
#SBATCH --cpus-per-task=4
#SBATCH --mem=48G
#SBATCH --time=06:00:00
#SBATCH --requeue
# Q-MDF extraction (DCUDF/evaluate.py with confs/normal.conf, paths and checkpoint name set in a copy of the conf), then .ma conversion.
source /groups/czhang/axk230084/source/experiments/0093/qmdf/qmdf_env.sh
G=$S/experiments/0093
CK=${CKPT:-checkpoint_900000}
sed "s|^\(\s*base_exp_dir\s*=\).*|\1 $QR/experiments/|; s|^\(\s*data_dir\s*=\).*|\1 $QR/datasets|; s|^\(\s*load_ckpt\s*=\).*|\1 $CK|; s|^\(\s*load_mf\s*=\).*|\1 $CK|; s|^\(\s*max_batch\s*=\)\s*[0-9]*|\1 ${MAXB:-100000}|" $S/QMDF/DCUDF/confs/normal.conf > $QR/normal_m0093.conf
diff $S/QMDF/DCUDF/confs/normal.conf $QR/normal_m0093.conf
cd $S/QMDF
# a stale mesh from an earlier checkpoint must not survive a failed run
PLYD=$QR/experiments/m0093/mesh
[ -f $PLYD/m0093_0.005_xyz.ply ] && mv $PLYD/m0093_0.005_xyz.ply $PLYD/stale_before_$SLURM_JOB_ID.ply
python DCUDF/evaluate.py --conf $QR/normal_m0093.conf --gpu 0 --dataname m0093 || { echo "STEP FAILED: evaluate.py"; exit 1; }
[ -f $PLYD/m0093_0.005_xyz.ply ] || { echo "STEP FAILED: no mesh written"; exit 1; }
ls -la $QR/experiments/m0093/mesh

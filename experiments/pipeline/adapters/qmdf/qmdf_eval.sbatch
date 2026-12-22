#!/bin/bash
#SBATCH -J qmdf_eval
#SBATCH --partition=gpu-preempt
#SBATCH --gres=gpu:1
#SBATCH --exclude=g-08-[02-04],g-03-06
#SBATCH --cpus-per-task=4
#SBATCH --mem=48G
#SBATCH --time=06:00:00
#SBATCH --requeue
# Q-MDF extraction: DCUDF/evaluate.py with confs/normal.conf copy (paths, checkpoint, max_batch set). max_batch 20000: 100000 ran out of memory on a 16 GB P100.
source /groups/czhang/axk230084/source/experiments/pipeline/adapters/qmdf/qmdf_common.sh
need test -e $QR/experiments/$DN/checkpoint/$CK
sed "s|^\(\s*base_exp_dir\s*=\).*|\1 $QR/experiments/|; s|^\(\s*data_dir\s*=\).*|\1 $QR/datasets|; s|^\(\s*load_ckpt\s*=\).*|\1 $CK|; s|^\(\s*load_mf\s*=\).*|\1 $CK|; s|^\(\s*max_batch\s*=\)\s*[0-9]*|\1 ${QMDF_MAXB:-20000}|" $S/QMDF/DCUDF/confs/normal.conf > $QR/normal_$DN.conf
diff $S/QMDF/DCUDF/confs/normal.conf $QR/normal_$DN.conf
PLYD=$QR/experiments/$DN/mesh; mkdir -p $PLYD
# a stale mesh must not survive a failed run
[ -f $PLYD/${DN}_0.005_xyz.ply ] && mv $PLYD/${DN}_0.005_xyz.ply $PLYD/stale_before_$SLURM_JOB_ID.ply
cd $S/QMDF
python DCUDF/evaluate.py --conf $QR/normal_$DN.conf --gpu 0 --dataname $DN || { echo "STEP FAILED: evaluate.py"; exit 1; }
[ -s $PLYD/${DN}_0.005_xyz.ply ] || { echo "STEP FAILED: no mesh written"; exit 1; }
ls -la $PLYD

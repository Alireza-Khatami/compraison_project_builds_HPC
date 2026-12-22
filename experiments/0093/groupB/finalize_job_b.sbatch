#!/bin/bash
#SBATCH --time=00:30:00
#SBATCH --cpus-per-task=1
#SBATCH --mem=4G
# usage: sbatch -p cpu-preempt finalize_job.sbatch METHOD TAG FRAME CMD...   (finds the newest .ma under <method>/<tag>/work/out)
source /groups/czhang/axk230084/source/_build/scripts/common.sh
activate cmp_cxx
R=/groups/czhang/axk230084/NQMAT/experiments/mat_methods_0093_20261221
M=$1; T=$2; FR=$3; shift 3
MA=$(find $R/$M/$T/work/out -name "mat_*.ma" -not -name "*wire*" -printf "%T@ %p\n" | sort -n | tail -n 1 | cut -d" " -f2-)
echo "MA=$MA"
python $S/experiments/0093/groupB/finalize_b.py --method $M --ma "$MA" --out $R/$M/$T --frame $FR --cmd "$*" --jobs "slurm $SLURM_JOB_ID (finalize)" --notes "see run log; .ma converted to the dataset frame"

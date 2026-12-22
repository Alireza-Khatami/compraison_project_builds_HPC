#!/bin/bash
#SBATCH --time=01:30:00
#SBATCH --cpus-per-task=1
#SBATCH --mem=4G
# Re-runs finalize_b.py for every <method>/<tag>/work/out of group B (dataset-frame result.ma/result.json).
source /groups/czhang/axk230084/source/_build/scripts/common.sh
activate cmp_cxx
R=/groups/czhang/axk230084/NQMAT/experiments/mat_methods_0093_20261221
for M in mattopo matstruct matfp; do
  FR=tool1000; [ $M = matfp ] && FR=matfp10
  for d in $R/$M/*/work; do
    T=$(basename $(dirname $d)); case $T in *failed*|*nooutdir*|*asan_uaf*|*exitcrash*) continue;; esac
    MA=$(find $d/out -name "mat_*.ma" -not -name "*wire*" -printf "%T@ %p\n" | sort -n | tail -n 1 | cut -d" " -f2-)
    [ -z "$MA" ] && { echo "NO MA in $M/$T"; continue; }
    echo "== $M/$T"; python $S/experiments/0093/groupB/finalize_b.py --method $M --ma "$MA" --out $R/$M/$T --frame $FR --cmd "see $M/logs and tag $T" --jobs "slurm $SLURM_JOB_ID (finalize_all)" --notes "run log: $M/logs; .ma converted to the dataset frame" | grep -E "\"n_(vertices|edges|faces)\"|outside|max_radius"
  done
done

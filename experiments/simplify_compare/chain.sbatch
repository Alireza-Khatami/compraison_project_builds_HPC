#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH -J sc_chain
#SBATCH -c 1
#SBATCH --mem=2G
#SBATCH -t 00:10:00
# env: ROOT. After prepare_inputs + surface_state: submits the Q-MAT and Structural MAT arrays (one task per generator to simplify), then chain2.
source /groups/czhang/axk230084/source/experiments/simplify_compare/common.sh
set -ex
N=$(wc -l < $SC/items.txt); L=$S/_build/logs
if [ "$N" = "0" ]; then echo "nothing to simplify"; exit 0; fi
Q=$(sbatch --parsable --export=ALL --array=1-$N -o $L/sc_qmat_%A_%a.log $HERE/qmat_simplify.sbatch)
M=$(sbatch --parsable --export=ALL --array=1-$N -o $L/sc_smat_%A_%a.log $HERE/structmat_simplify.sbatch)
C=$(sbatch --parsable --export=ALL --dependency=afterany:$Q:$M -o $L/sc_chain2_%j.log $HERE/chain2.sbatch)
echo "qmat=$Q structmat=$M chain2=$C"

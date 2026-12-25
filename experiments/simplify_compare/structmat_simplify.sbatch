#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH -J sc_smat
#SBATCH -c 8
#SBATCH --mem=48G
#SBATCH -t 04:00:00
# env: ROOT. array task k = generator k of items.txt. Structural MAT stage 2 on the generator's densest result, target = TV vertices.
# make_state.py builds the state (surface part from surface_state.sbatch, medial part from the generator's mesh); the program itself is unmodified.
# Output: SC/<gen>--structmat/final/result.ma|json (radius = distance to the input surface, as for every Structural MAT result of the pipeline).
source /groups/czhang/axk230084/source/experiments/simplify_compare/common.sh
set -ex
GEN=$(item); [ -n "$GEN" ] || { echo "no item $SLURM_ARRAY_TASK_ID"; exit 0; }
O=$SC/${GEN}--structmat/final; rm -rf $O; W=$O/structmat_work; mkdir -p $W
export OMP_NUM_THREADS=8
$PYJ -I $HERE/make_state.py --state $SC/_structmat_surface/surface.state --ma $SC/${GEN}--input/final/result.ma --input "$IN" --out $W/foreign.state --report $W/state_report.json
$SMSPLIT --stage simplify --state $W/foreign.state --input "$IN" --output $W/out.obj --target-vertices $TV > $W/simplify.log 2>&1 || { tail -n 30 $W/simplify.log; exit 1; }
test -s $W/out.obj
$PYJ -I $PIPE/adapters/structmat/structmat_to_ma.py $W/out.obj "$IN" $O/result.ma $O/result.json
$PYJ -I - <<PY
import json
p="$O/result.json"; j=json.load(open(p))
j.update(method="${GEN}_structmat", params="structural_mat --stage simplify --state foreign.state --target-vertices $TV",
  notes="NOT the generator and not Structural MAT's own generation: the generator's densest result simplified to $TV vertices by Structural MAT stage 2, from a state whose medial part (vertices, faces, 4 sites per vertex) was built from that mesh by make_state.py; samples, surface regions and flags come from the unmodified generate stage.",
  state_report=json.load(open("$W/state_report.json")))
json.dump(j,open(p,"w"),indent=1)
PY

#!/bin/bash
#SBATCH --time=01:00:00
#SBATCH --cpus-per-task=4
#SBATCH --mem=16G
# Not part of the method: simplifies a method result (dataset frame .ma) to 351 vertices with the official Q-MAT (qmat_cli driver).
# usage: sbatch -p cpu-preempt post_qmat351.sbatch METHOD TAG [TARGET]
source /groups/czhang/axk230084/source/_build/scripts/common.sh
activate cmp_cxx
R=/groups/czhang/axk230084/NQMAT/experiments/mat_methods_0093_20261221
M=$1; T=$2; TG=${3:-351}
N=01_00040093_6f8f50d16c8a4ef7abda5aea_trimesh_000
O=$R/$M/$T/qmat$TG; mkdir -p $O; cd $O
python - <<PY
V=[];F=[]
for l in open("$R/input/${N}_scaled_sf.obj"):
    t=l.split()
    if t and t[0]=="v": V.append(t[1:4])
    elif t and t[0]=="f": F.append([int(x.split("/")[0])-1 for x in t[1:4]])
open("m.off","w").write("OFF\n%d %d 0\n"%(len(V),len(F))+"".join(" ".join(v)+"\n" for v in V)+"".join("3 %d %d %d\n"%tuple(f) for f in F))
PY
cp $R/$M/$T/result.ma m.ma
head -n 1 m.ma
set -x
$S/non_github/qmat_build/qmat_cli m.off --ma-if-missing fail --target $TG
set +x
OUT=$(ls -t m.ma___v_*.ma | head -n 1); echo OUT=$OUT
python $S/experiments/0093/groupB/finalize_b.py --method ${M}_qmat$TG --ma $OUT --out $R/$M/$T --frame none --result-name result_qmat$TG \
  --cmd "qmat_cli m.off --ma-if-missing fail --target $TG  (input: $M/$T/result.ma)" --jobs "slurm $SLURM_JOB_ID" \
  --notes "NOT the method itself: the method result was simplified to $TG vertices by the official Q-MAT (our qmat_cli driver) to match the budget."

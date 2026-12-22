#!/bin/bash
#SBATCH --time=00:30:00
#SBATCH --cpus-per-task=8
#SBATCH --mem=32G
source /groups/czhang/axk230084/source/_build/scripts/common.sh
use_gcc9; activate cmp_cxx
S=/groups/czhang/axk230084/source; T=$S/../tmp/vmas_test; cd $T
X=$S/_build/scripts/xvfb_run.sh; CLI=$S/VMAS-code/build_cli/vmas_cli
$X $CLI bear_scaled.off --out $T/sc_orig --auto-stop --max-iterations 3000 --slow-down 0 2>&1 | grep -E "Nb iter|^spheres"
$X $CLI bear_scaled.off --out $T/sc_norm --auto-stop --max-iterations 3000 --slow-down 0 --frame normalized 2>&1 | grep -E "Nb iter|^spheres"
python3 - <<PY
def rd(f): 
    M=[l.split() for l in open(f).read().split("\n")[1:] if l.startswith("v")]; return [[float(x) for x in m[1:5]] for m in M]
A=rd("$T/sc_orig.ma"); B=rd("$T/sc_norm.ma"); R=rd("$T/rep1.ma")
print("orig frame centers x range", min(a[0] for a in A), max(a[0] for a in A), " (mesh x in [2, 9.64])")
print("max |orig - (norm*7.3+shift)| =", max(abs(a[0]-(b[0]*7.3+2)) for a,b in zip(A,B)), " radius check", max(abs(a[3]-b[3]*7.3) for a,b in zip(A,B)))
print("scaled-run normalized vs unscaled-run:", max(abs(b[0]-r[0]) for b,r in zip(B,R)))
PY

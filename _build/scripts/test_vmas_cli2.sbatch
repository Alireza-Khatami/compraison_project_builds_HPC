#!/bin/bash
#SBATCH --time=01:00:00
#SBATCH --cpus-per-task=8
#SBATCH --mem=32G
source /groups/czhang/axk230084/source/_build/scripts/common.sh
use_gcc9; activate cmp_cxx
S=/groups/czhang/axk230084/source
T=$S/../tmp/vmas_test; cd $T
CLI=$S/VMAS-code/build_cli/vmas_cli
X=$S/_build/scripts/xvfb_run.sh
set -x
for i in 1 2 3; do $X $CLI bear.off --out $T/rep$i --auto-stop --max-iterations 3000 --slow-down 0 2>&1 | grep -E "Nb iter|^spheres"; done
md5sum rep*.ma; cmp rep1.ma rep2.ma; cmp rep1.ma rep3.ma
$X $CLI bear.off --out $T/err --split-mode error --split-threshold 0.0005 --auto-stop --max-iterations 3000 --slow-down 0 2>&1 | grep -E "Nb iter|^spheres"
$X $CLI bear.off --out $T/n200 --max-nb-spheres 200 --auto-stop --max-iterations 5000 --slow-down 0 --lambda 0.1 --sphere-correction 1 --correction-mode on-split 2>&1 | grep -E "Nb iter|^spheres"
$X $CLI bear.off --out $T/seq --init-nb-spheres 5 --do init-spheres --do update --do update --do split-max-error --do correct --do clusters --slow-down 0 2>&1 | grep -E "^spheres|rror"
$X $CLI bear.off --out $T/noise --do add-noise --do restore-position --do start --max-iterations 30 --slow-down 0 2>&1 | grep -E "Nb iter|^spheres"
$X $CLI bear.off --out $T/pc --point-cloud --do start --max-iterations 30 --slow-down 0 2>&1 | grep -E "Nb iter|^spheres"
$X $CLI bear.off --out $T/del --max-iterations 20 --slow-down 0 --do start --do delete-sphere=0 --do split-sphere=1 2>&1 | grep -E "^spheres"
$X $CLI bear.off --out $T/x ; echo "exit=$?"
$X $CLI bear.off --out $T/x --dilation 9 ; echo "exit=$?"
$X $CLI nofile.off --out $T/x ; echo "exit=$?"
# bbox of mesh vs spheres (original frame)
python - <<PY
import numpy as np
v=np.array([[float(x) for x in l.split()[1:4]] for l in open("bear.off").read().split("\n")[2:2+0]] ) if False else None
L=open("bear.off").read().split("\n"); n=int(L[1].split()[0]); P=np.array([[float(x) for x in l.split()] for l in L[2:2+n]])
M=open("$T/rep1.ma").read().split("\n")[1:]; S=np.array([[float(x) for x in l.split()[1:5]] for l in M if l.startswith("v")])
print("mesh bb",P.min(0),P.max(0)); print("sphere centers bb",S[:,:3].min(0),S[:,:3].max(0),"r range",S[:,3].min(),S[:,3].max())
PY
echo TEST2 DONE

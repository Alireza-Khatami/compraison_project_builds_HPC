#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH -J split_faces
#SBATCH -c 2
#SBATCH --mem=16G
#SBATCH -t 00:20:00
T=/groups/czhang/axk230084/source/experiments/split_test; PY=/groups/xguo/axk230084/conda/envs/nqmat/bin/python
for D in diag_1thread_noaslr diag; do for s in 01_00040119 bear; do echo "### $D $s: same seed g1 vs g2"; $PY -I $T/diag_faces.py $WORK/$D/$s/g1.state $WORK/$D/$s/g2.state; done; done
echo "### does setarch -R fix the address space?"
for i in 1 2 3; do setarch x86_64 -R sh -c "grep -m1 heap /proc/self/maps; grep -m1 stack /proc/self/maps" | md5sum; done
for i in 1 2 3; do sh -c "grep -m1 heap /proc/self/maps; grep -m1 stack /proc/self/maps" | md5sum; done

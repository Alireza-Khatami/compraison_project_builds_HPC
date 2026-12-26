#!/bin/bash
# usage: bash submit_sweeps.sh SHAPE_ROOT   (login node: only sbatch)
# Widened (quality-oriented) candidate sweeps for the tunable generators into SHAPE_ROOT/best_input/, then chain_bi.sbatch (collect, evaluate, select).
# Idempotent: only candidates without a valid result are (re)submitted; evaluations that exist are skipped by eval_cand.sbatch.
# The old sweeps in SHAPE_ROOT/<gen>/cand are not touched; collect.py adds them to the pool. Sweep values: see md_files/best_input_2026-12-26/best_input.md.
set -e   # the shared setup (common.sh) is not sourced here: it dies on the login node (set -u with lmod); only what sbatch needs is defined
export ROOT=${1%/}; test -f $ROOT/shape.json || { echo "no shape.json in $ROOT"; exit 1; }
H=/groups/czhang/axk230084/source/experiments/simplify_compare/best_input; L=/groups/czhang/axk230084/source/_build/logs
S=/groups/czhang/axk230084/source; AD=$S/experiments/pipeline/adapters; PYJ=/groups/xguo/axk230084/conda/envs/nqmat/bin/python
BI=$ROOT/best_input; SHAPE_JSON=$ROOT/shape.json
TV=$($PYJ -I -c "import json;print(json.load(open('$SHAPE_JSON'))['TV'])"); TF=$($PYJ -I -c "import json;print(json.load(open('$SHAPE_JSON'))['TF'])")
mkdir -p $BI
printf '%s\n' "orig plain" "orig B" "5000 plain" "20000 plain" "20000 B" > $BI/pc_items.txt   # pilot: -B gave byte-identical poles on one shape; denser samples were worse there, better on others
# delta 0.03 is the shipped default. Pilot (TV 139): Chamfer x1e-3 falls with delta, 0.03: 1.59, 0.02: 1.20, 0.01: 0.71, 0.007: 0.54, 0.005: 0.46 (2386 V), so the grid goes down to 0.003. MILP limit 1000 s as in the paper (83 s at 0.005).
printf '%s\n' "0.003 1000" "0.005 1000" "0.007 1000" "0.01 1000" "0.02 1000" > $BI/sk_items.txt
# CA++ stops at full coverage, so the point count comes from the dilation (smaller = more points; 0.02 is the paper value) and, once coverage cannot be reached, from the cap max_iter.
# The cap is kept near TV (1.5 to 3 x): its connection step (official Q-MAT) crashed when the cap hit at 4 x TV on some shapes.
printf '%s\n' "0.02 $((2*TV)) 1500" "0.01 $((2*TV)) 1500" "0.005 $((3*TV/2)) 1500" "0.005 $((2*TV)) 1500" "0.002 $((3*TV/2)) 1500" "0.002 $((2*TV)) 1500" "0.005 $((3*TV)) 1500" > $BI/ca_items.txt
printf '%s\n' "ds 0.1" "ds 0.2" "r 0.6" "r 0.9" > $BI/matfp_items.txt
M=$($PYJ -I $H/missing_items.py $ROOT)
J=""
for g in pc sk ca matfp; do
  idx=$(echo "$M" | awk -v k=$g '$1==k{print $2}')
  [ -n "$idx" ] || { echo "$g: nothing missing"; continue; }
  EX=""; [ $g = sk ] && EX="--exclude=g-08-[02-04],g-03-06,g-02-04,g-02-05,g-01-04"   # Neural Skeleton: torch.cuda unavailable on these nodes (seen 2026-12-26)
  j=$(sbatch --parsable --export=ALL $EX --array=$idx -o $L/bi_${g}_%A_%a.log $H/${g}_best.sbatch); J="$J:$j"; echo "$g array $j (tasks $idx)"
done
# Voxel Cores through its own adapter submit script (env-driven lists): 96 to 512 voxels, lambda 0.01 / 0.015 / 0.025 (paper). 96 to 224 give meshes below the 100k size cap (shapes with a large surface need the lower resolutions) of select_best_input.py (Q-MAT time explodes on larger ones). Pilot: 512 voxels gives 460k vertices (lowest error, lambda 0.015 best of 0.015/0.025/0.04);
# 1024 voxels had not finished after 75 min in the pilot (512: 12 min) and would give a far larger mesh than the 463k that Q-MAT already struggles with, so the grid stops at 512.
NV=""; for n in 96 112 128 144 160 192 224 256 384 512; do for t in 0.01 0.015 0.025; do [ -s $BI/voxel_ma/cand/n${n}_t$t/result.ma ] || NV="$NV $n"; done; done
NV=$(echo $NV | tr ' ' '\n' | sort -un | tr '\n' ' ' | sed 's/ $//')
if [ -n "$NV" ]; then
  V=$(SBATCH_MEM_PER_NODE=96G SBATCH_TIMELIMIT=06:00:00 SHAPE_JSON=$SHAPE_JSON ROOT=$BI TV=$TV TF=$TF NVOX="$NV" TTS="0.01 0.015 0.025" bash $AD/voxel_ma/submit.sh | sed -n 's/^LASTJOB=//p')
  J="$J:$V"; echo "voxel_ma array $V (voxels: $NV)"
else echo "voxel_ma: nothing missing"; fi
[ "${NO_CHAIN:-0}" = 1 ] && { echo "NO_CHAIN=1: chain not submitted (sbatch --export=ALL,ROOT=$ROOT $H/chain_bi.sbatch when the sweeps and running evaluations are done)"; exit 0; }
DEP=""; [ -n "$J" ] && DEP="--dependency=afterany$J"
C=$(sbatch --parsable --export=ALL $DEP -o $L/bi_chain_%j.log $H/chain_bi.sbatch); echo "chain $C"

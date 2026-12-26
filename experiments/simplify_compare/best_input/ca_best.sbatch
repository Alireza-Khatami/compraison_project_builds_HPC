#!/bin/bash
#SBATCH -p gpu-preempt
#SBATCH --gres=gpu:1
#SBATCH --exclude=g-08-[02-04],g-03-06
#SBATCH --cpus-per-task=4
#SBATCH --mem=24G
#SBATCH --time=03:00:00
# Coverage Axis++ with the paper's delta_r (0.02) and a larger point cap |V| (error falls as |V| grows) and optionally |S| = 5000 surface samples (paper appendix). Task k = line k of $BI/ca_items.txt: "<dilation> <max_iter> <surface_samples>".
# Same calls as adapters/coverage_axis/ca.sbatch; the upstream script is only edited in a COPY (dilation, max_iter, surface_sample_num).
source /groups/czhang/axk230084/source/experiments/simplify_compare/best_input/common_bi.sh
use_cuda; activate cmp_coverage_axis
E=$AD/coverage_axis; SRC=$S/Coverage_Axis
read DIL MAXIT SSN <<<$(line $BI/ca_items.txt)
TAG=d${DIL}_v${MAXIT}_s${SSN}; W=$BI/coverage_axis/work/$TAG; C=$BI/coverage_axis/cand/$TAG
rm -rf $W $C; mkdir -p $W/input $W/output $C; cd $W
cp $SRC/{utils.py,Coverage_Axis_connection.py,Coverage_Axis_plusplus_mesh.py} .; cp -r $SRC/assets .
need python -I $E/prep.py "$IN" $W/input/shape
( cd input && need $S/non_github/qmat_build/qmat_cli shape.off > qmat_ma.log 2>&1; tail -n 3 qmat_ma.log )
[ -s input/shape.ma ] || { echo "qmat_cli produced no shape.ma"; exit 3; }
grep "^v " input/shape.ma > input/shape_VD.txt; head -n 1 input/shape.ma; wc -l input/shape_VD.txt
export LD_LIBRARY_PATH=$CONDA_PREFIX/lib:$LD_LIBRARY_PATH
sed "s/^real_name = .*/real_name = 'shape'/; s/^dilation = .*/dilation = $DIL/; s/^surface_sample_num = .*/surface_sample_num = $SSN/; s/max_iter=100/max_iter=$MAXIT/" Coverage_Axis_plusplus_mesh.py > ca_run.py
grep -E "^(real_name|surface_sample_num|dilation) =|max_iter=" ca_run.py | grep -v def
need python ca_run.py > ca_run.log 2>&1; grep -v "it/s\]" ca_run.log | tail -n 5
[ -s output/mesh_selected_inner_points.txt ] || { echo "no selected points"; exit 4; }
need python Coverage_Axis_connection.py --mesh ./input/shape.off --ma ./input/shape.ma --selected ./output/mesh_selected_inner_points.txt --qmat $SRC/skel_connection/QMAT/build/QMAT --out skel > conn.log 2>&1
tail -n 4 conn.log
[ -s skel.ma ] || { echo "no skel.ma"; exit 5; }
need python -I $E/maback.py skel.ma input/shape_xform.json $C/result.ma
need python -I $E/fin.py $C/result.ma $C/result.json coverage_axis "Coverage_Axis_plusplus_mesh.py (copy: dilation=$DIL, max_iter=$MAXIT, surface_sample_num=$SSN, Voronoi candidates from qmat_cli) ; Coverage_Axis_connection.py --qmat QMAT; mapped back to the input frame" "$IN (normalised to unit box)" "best-input sweep; selected balls connected by the official Q-MAT code; surface samples are random (counts vary slightly run to run)"

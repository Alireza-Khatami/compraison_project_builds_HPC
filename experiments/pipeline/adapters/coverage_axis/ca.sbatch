#!/bin/bash
#SBATCH -p gpu-preempt
#SBATCH --gres=gpu:1
#SBATCH --exclude=g-08-[02-04],g-03-06
#SBATCH --cpus-per-task=4
#SBATCH --mem=16G
#SBATCH --time=01:00:00
# Coverage Axis++: candidates from official Q-MAT (qmat_cli, CGAL; mesh_to_ma.py fails on CAD meshes), plusplus selection with dilation D and
# max_iter=TV (cap on selected points, upstream hardcodes 100; changed in a COPY only), then Coverage_Axis_connection. array index selects D.
# env: SHAPE_JSON ROOT TV ; DILS
source /groups/czhang/axk230084/source/_build/scripts/common.sh
use_cuda; activate cmp_coverage_axis
E=$S/experiments/pipeline/adapters/coverage_axis
SRC=$S/Coverage_Axis
sj() { python -I -c "import json;print(json.load(open('$SHAPE_JSON'))['$1'])"; }
DILS=(${DILS:-0.002 0.005 0.0075 0.01 0.015 0.02}); DIL=${DILS[$SLURM_ARRAY_TASK_ID]}
IN=$(sj input_obj)
TAG=d$DIL; W=$ROOT/coverage_axis/work/$TAG; C=$ROOT/coverage_axis/cand/$TAG
rm -rf $W $C; mkdir -p $W/input $W/output $C; cd $W
cp $SRC/{utils.py,Coverage_Axis_connection.py,Coverage_Axis_plusplus_mesh.py} .; cp -r $SRC/assets .
need python -I $E/prep.py "$IN" $W/input/shape
( cd input && need $S/non_github/qmat_build/qmat_cli shape.off > qmat_ma.log 2>&1; tail -n 3 qmat_ma.log )
[ -s input/shape.ma ] || { echo "qmat_cli produced no shape.ma"; exit 3; }
grep "^v " input/shape.ma > input/shape_VD.txt; head -n 1 input/shape.ma; wc -l input/shape_VD.txt
export LD_LIBRARY_PATH=$CONDA_PREFIX/lib:$LD_LIBRARY_PATH
sed "s/^real_name = .*/real_name = 'shape'/; s/^dilation = .*/dilation = $DIL/; s/max_iter=100/max_iter=$TV/" Coverage_Axis_plusplus_mesh.py > ca_run.py
grep -E "^(real_name|surface_sample_num|dilation) =|max_iter=" ca_run.py | grep -v def
need python ca_run.py > ca_run.log 2>&1; grep -v "it/s\]" ca_run.log | tail -n 5
[ -s output/mesh_selected_inner_points.txt ] || { echo "no selected points"; exit 4; }
need python Coverage_Axis_connection.py --mesh ./input/shape.off --ma ./input/shape.ma --selected ./output/mesh_selected_inner_points.txt --qmat $SRC/skel_connection/QMAT/build/QMAT --out skel > conn.log 2>&1
tail -n 4 conn.log
[ -s skel.ma ] || { echo "no skel.ma"; exit 5; }
need python -I $E/maback.py skel.ma input/shape_xform.json $C/result.ma
need python -I $E/fin.py $C/result.ma $C/result.json coverage_axis "Coverage_Axis_plusplus_mesh.py (copy: dilation=$DIL, max_iter=$TV, surface_sample_num=1500 default, Voronoi candidates from qmat_cli) ; Coverage_Axis_connection.py --qmat QMAT; mapped back to the input frame" "$IN (normalised to unit box)" "selected balls connected by the official Q-MAT code; radii = radii of selected medial balls; surface samples are random (counts vary slightly run to run)"

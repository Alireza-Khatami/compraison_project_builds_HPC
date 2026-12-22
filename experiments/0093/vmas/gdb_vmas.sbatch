#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH --time=00:30:00
#SBATCH --cpus-per-task=4
#SBATCH --mem=32G
# backtrace of the vmas_cli segfault on a mesh: sbatch gdb_vmas.sbatch MESH.off
source /groups/czhang/axk230084/source/_build/scripts/common.sh
use_gcc9; activate cmp_cxx
S=/groups/czhang/axk230084/source
cp $1 /groups/czhang/axk230084/tmp/gdb_mesh.off; cd /groups/czhang/axk230084/tmp
$S/_build/scripts/xvfb_run.sh gdb -batch -ex run -ex bt -ex "thread apply all bt 8" --args $S/VMAS-code/build_cli/vmas_cli gdb_mesh.off --out /groups/czhang/axk230084/tmp/gdb_out --auto-stop --max-iterations 50 --max-nb-spheres 351 --slow-down 0 2>&1 | tail -n 80

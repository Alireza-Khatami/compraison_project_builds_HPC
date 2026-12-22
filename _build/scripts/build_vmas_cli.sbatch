#!/bin/bash
#SBATCH --time=02:00:00
#SBATCH --cpus-per-task=8
#SBATCH --mem=32G
# Builds vmas_cli with the same compile and link lines CMake recorded for the `vmas` target (flags.make / link.txt).
source /groups/czhang/axk230084/source/_build/scripts/common.sh
use_gcc9; activate cmp_cxx
export CPATH=$S/_build/compat_assert:$CONDA_PREFIX/include:$CONDA_PREFIX/include/eigen3
export LIBRARY_PATH=$CONDA_PREFIX/lib:${LIBRARY_PATH:-}
export LD_LIBRARY_PATH=$CONDA_PREFIX/lib:$LD_LIBRARY_PATH
A=$S/VMAS-code/build/cgogn/geometry/apps/CMakeFiles/vmas.dir
O=$S/VMAS-code/build_cli; mkdir -p $O
DEF=$(grep '^CXX_DEFINES' $A/flags.make | sed 's/^CXX_DEFINES = //')
INC=$(grep '^CXX_INCLUDES' $A/flags.make | sed 's/^CXX_INCLUDES = //')
FLG=$(grep '^CXX_FLAGS' $A/flags.make | sed 's/^CXX_FLAGS = //')
LNK=$(cat $A/link.txt | sed -e 's|CMakeFiles/vmas.dir/vmas.cpp.o||' -e 's|-o ../../../stage/bin/vmas||' -e 's|\.\./\.\./\.\./stage/lib64|'$S'/VMAS-code/build/stage/lib64|g' -e "s|^$CXX||")
set -x
need $CXX $DEF $INC $FLG -fpermissive -w -c $S/_build/extra/vmas/vmas_cli.cpp -o $O/vmas_cli.o
need $CXX $O/vmas_cli.o -o $O/vmas_cli $LNK
ls -la $O/vmas_cli
echo "BUILD vmas_cli OK"

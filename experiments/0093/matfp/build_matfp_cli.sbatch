#!/bin/bash
#SBATCH --time=01:00:00
#SBATCH --cpus-per-task=8
#SBATCH --mem=32G
# Builds matfp_cli with the compile and link lines CMake recorded for the MATFP target (flags.make / link.txt).
source /groups/czhang/axk230084/source/_build/scripts/common.sh
use_gcc9; activate cmp_cxx
export CPATH=$S/_build/compat_assert:$CONDA_PREFIX/include:$CONDA_PREFIX/include/eigen3
export LIBRARY_PATH=$CONDA_PREFIX/lib:${LIBRARY_PATH:-}
export LD_LIBRARY_PATH=/opt/ohpc/pub/compiler/gcc/9.4.0/lib64:$CONDA_PREFIX/lib:$LD_LIBRARY_PATH
B=$S/MATFP/build; A=CMakeFiles/MATFP.dir
O=$S/MATFP/build_cli; mkdir -p $O
cd $B
DEF=$(grep '^CXX_DEFINES' $A/flags.make | sed 's/^CXX_DEFINES = //')
INC=$(grep '^CXX_INCLUDES' $A/flags.make | sed 's/^CXX_INCLUDES = //')
FLG=$(grep '^CXX_FLAGS' $A/flags.make | sed 's/^CXX_FLAGS = //')
LNK=$(cat $A/link.txt | sed -e "s|CMakeFiles/MATFP.dir/src/main.cpp.o||" -e "s|-o MATFP |-o $O/matfp_cli |" -e "s|^$CXX||")
set -x
need $CXX $DEF $INC $FLG -fpermissive -w -c $S/experiments/0093/matfp/matfp_cli.cpp -o $O/matfp_cli.o
need $CXX $O/matfp_cli.o $LNK
ls -la $O/matfp_cli
echo "BUILD matfp_cli OK"

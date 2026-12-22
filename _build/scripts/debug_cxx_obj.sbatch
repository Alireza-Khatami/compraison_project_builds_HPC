#!/bin/bash
#SBATCH --time=00:30:00
#SBATCH --cpus-per-task=2
#SBATCH --mem=8G
# usage: debug_cxx_obj.sbatch PROJ ENV OBJTARGET   (serial verbose compile of one object to see the real error)
source /groups/czhang/axk230084/source/_build/scripts/common.sh
use_gcc9; use_cuda; activate $2
export CPATH=$CONDA_PREFIX/include:$CONDA_PREFIX/include/eigen3 LD_LIBRARY_PATH=$CONDA_PREFIX/lib:$LD_LIBRARY_PATH
cd $S/$1/build && make -j1 VERBOSE=1 $3 2>&1 | grep -vE "warning|note:|^\s+[0-9]+ \||^\s+\|" | tail -n 60

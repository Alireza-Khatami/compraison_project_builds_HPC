#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH -J build_sm_split
#SBATCH -c 8
#SBATCH --mem=24G
#SBATCH -t 01:00:00
# Builds the split-stage Structural MAT (patched headless driver) next to, not over, the original build. Same compiler/deps as build-headless.
set -ex
S=/groups/czhang/axk230084/source; SP=$S/structural-mat-split; O=/groups/xguo/axk230084/src/structural-mat
Q=/groups/czhang/axk230084/conda/envs/qndf
export PATH=$Q/bin:$PATH
rm -rf $SP/build-headless
cmake -S $SP -B $SP/build-headless -DCMAKE_BUILD_TYPE=Release -DSTRUCTURAL_MAT_NO_POLYSCOPE=ON -DCMAKE_PREFIX_PATH=$Q \
  -DCMAKE_C_COMPILER=$Q/bin/cc -DCMAKE_CXX_COMPILER=$Q/bin/x86_64-conda-linux-gnu-g++ -DEigen3_DIR=$Q/share/eigen3/cmake -DLIBIGL_INCLUDE_DIR=$O/extern/libigl/include
make -C $SP/build-headless -j8 structural_mat
ls -la $SP/build-headless/structural_mat
echo BUILD_OK

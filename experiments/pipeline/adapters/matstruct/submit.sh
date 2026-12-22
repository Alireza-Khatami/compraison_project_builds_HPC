#!/bin/bash
# MATStruct (VolumeVoronoiGPU) with the project setting --convex 40 --concave 60; sweep of the Poisson density -p (no count parameter upstream).
set -e
S=/groups/czhang/axk230084/source
J=$(sbatch --parsable --array=0-4 --export=ALL -o $S/_build/logs/matstruct_%A_%a.log $S/experiments/pipeline/adapters/matstruct/run.sbatch)
echo "LASTJOB=$J"

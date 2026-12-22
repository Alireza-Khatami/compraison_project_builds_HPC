#!/bin/bash
# Structural MAT (user fork, headless build): --target-vertices TV, defaults otherwise.
set -e
S=/groups/czhang/axk230084/source
J=$(sbatch --parsable --export=ALL -o $S/_build/logs/structmat_%j.log $S/experiments/pipeline/adapters/structmat/run.sbatch)
echo "LASTJOB=$J"

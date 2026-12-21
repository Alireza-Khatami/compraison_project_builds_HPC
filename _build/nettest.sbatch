#!/bin/bash
#SBATCH --time=00:05:00
#SBATCH --cpus-per-task=1
#SBATCH --mem=2G
echo "node=$(hostname) part=$SLURM_JOB_PARTITION"
for u in https://github.com https://conda.anaconda.org/conda-forge/noarch/repodata.json https://pypi.org/simple/ https://gitlab.com; do
  printf "%s -> " $u; curl -s -o /dev/null -m 15 -w "%{http_code}\n" -I $u || echo FAIL
done
git ls-remote https://github.com/ningnawang/libmat HEAD 2>&1 | head -1

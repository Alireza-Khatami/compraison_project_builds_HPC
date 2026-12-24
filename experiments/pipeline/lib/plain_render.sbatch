#!/bin/bash
#SBATCH -p gpu-preempt
#SBATCH --gres=gpu:1
#SBATCH --exclude=g-08-[02-04]
#SBATCH -J matplain
#SBATCH -c 4
#SBATCH --mem=32G
#SBATCH -t 00:20:00
# env: TASKS (lines "ROOT index"); array task k = line k. Same camera/light/projection as figure_chain.sbatch (az 35, el 25, margin 1.12, persp fov 14, light 0.4); no err file => plain colour
set -ex
read R I < <(sed -n "${SLURM_ARRAY_TASK_ID}p" $TASKS)
F=/groups/czhang/axk230084/source/experiments/0093/figure
export LD_LIBRARY_PATH=/groups/czhang/axk230084/conda/envs/blender/lib:$LD_LIBRARY_PATH
/groups/czhang/axk230084/conda/envs/blender/bin/python $F/render_mat_blender.py --runs $R/figure_plain/runs.json --gt $R/original_ds.obj --out_dir $R/figure_plain/panels \
  --index $I --az 35 --el 25 --margin 1.12 --light 0.4 --proj persp --fov 14

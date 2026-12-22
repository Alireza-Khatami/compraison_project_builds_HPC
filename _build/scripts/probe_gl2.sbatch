#!/bin/bash
#SBATCH -J probe_gl2
#SBATCH --partition=gpu-preempt
#SBATCH --gres=gpu:1
#SBATCH --cpus-per-task=2
#SBATCH --time=00:10:00
ls /usr/lib64/xorg/modules/drivers 2>&1 | head; ls /usr/lib64/dri | grep -i -E "swrast|llvm"; ls /usr/lib/xorg/modules/drivers 2>&1 | head -3

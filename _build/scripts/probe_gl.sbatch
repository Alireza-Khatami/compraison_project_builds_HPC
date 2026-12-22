#!/bin/bash
#SBATCH -J probe_gl
#SBATCH --partition=gpu-preempt
#SBATCH --gres=gpu:1
#SBATCH --cpus-per-task=2
#SBATCH --time=00:10:00
hostname
which Xvfb xvfb-run Xorg glxinfo eglinfo 2>&1 | head
ls /usr/lib64/dri 2>&1 | head -5
ldconfig -p | grep -E "libGLX_mesa|libGLX_nvidia|libEGL_nvidia|libOSMesa|libGL\.so|libEGL\.so|libglfw" | head
nvidia-smi -L
echo DISPLAY=$DISPLAY

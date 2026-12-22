#!/bin/bash
#SBATCH --time=01:00:00
#SBATCH --cpus-per-task=2
#SBATCH --mem=8G
# Google Drive ids come from Point2Skeleton/data/README.md and weights/README.md (authors' repo)
source /groups/czhang/axk230084/source/_build/scripts/common.sh
P=$S/Point2Skeleton; T=$TMPDIR/p2s_dl; mkdir -p $T; cd $T
dl() { # name id
  curl -sL -m 1800 -c cj.txt -o $1.zip -w "$1 http=%{http_code} size=%{size_download}\n" "https://drive.usercontent.google.com/download?id=$2&export=download&confirm=t"
  ls -la $1.zip; file $1.zip | cut -c1-120
}
dl data 1sNU1av82qrEMq0mTQVl-e_4eo0mkKXsZ
dl weights 1pPboSALmvZJTEjFLgmKBXm32RNVVR1zt
for n in data weights; do unzip -tq $n.zip >/dev/null 2>&1 && echo "$n.zip is a valid zip" || { echo "$n.zip NOT a zip:"; head -c 300 $n.zip; echo; }; done

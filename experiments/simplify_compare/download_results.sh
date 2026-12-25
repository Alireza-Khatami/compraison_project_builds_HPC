#!/bin/bash
# usage: bash download_results.sh DEST [SHAPE_DIR ...]     (run on the laptop, Git Bash). Downloads, per shape, from .../cad17_20261222/<shape>/simplify_compare/:
# the matrix pages (png + pdf), summary.md/.csv, inputs.json, MISSING*.txt, and every <gen>--<variant>/final/result.ma|json. Not the eval folders and not the panels (large).
set -e; DEST=$1; shift; B=/groups/czhang/axk230084/NQMAT/experiments/pipeline/cad17_20261222
mkdir -p "$DEST"
SHAPES=${*:-$(ssh ganymede "ls -d $B/01_000*_V*_F*/ | xargs -n1 basename")}
for s in $SHAPES; do
  mkdir -p "$DEST/$s"
  ssh ganymede "cd $B/$s/simplify_compare && tar cf - figure/gallery_*.png figure/gallery_*.pdf figure_plain/gallery_*.png figure_plain/gallery_*.pdf summary.md summary.csv inputs.json MISSING*.txt \$(ls -d *--*/final/result.ma *--*/final/result.json 2>/dev/null)" | tar xf - -C "$DEST/$s"
  echo "$s: $(ls "$DEST/$s"/figure/*.png 2>/dev/null | wc -l) figure png, $(ls "$DEST/$s"/*--*/final/result.ma 2>/dev/null | wc -l) .ma"
done

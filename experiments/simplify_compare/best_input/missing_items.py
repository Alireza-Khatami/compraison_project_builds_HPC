#!/usr/bin/env python3
"""usage: missing_items.py ROOT -- for each sweep items file in ROOT/best_input, print "<gen-key> <1-based line numbers whose candidate has no valid result>" (comma-separated; empty if none).
Keys: pc sk ca matfp. The candidate tag of a line is the one the sbatch script writes."""
import json, os, sys
bi = sys.argv[1].rstrip("/") + "/best_input"
TAG = dict(pc=("powercrust", lambda a: f"s{a[0]}_{a[1]}"), sk=("skeletonlearning", lambda a: f"delta{a[0]}_tl{a[1]}"),
           ca=("coverage_axis", lambda a: f"d{a[0]}_v{a[1]}_s{a[2]}"), matfp=("matfp", lambda a: f"{a[0]}{a[1]}"))
def valid(d):
    try: return json.load(open(d + "/result.json")).get("ok") is True and os.path.isfile(d + "/result.ma")
    except (OSError, ValueError): return False
for k, (gen, f) in TAG.items():
    miss = [str(i + 1) for i, l in enumerate(open(f"{bi}/{k}_items.txt").read().split("\n")) if l.strip() and not valid(f"{bi}/{gen}/cand/{f(l.split())}")]
    print(k, ",".join(miss))

"""Build runs.json for the error figure: the surface + input entries of SRC runs.json (same order), each surface entry gets "err" = OUT/err/<id>.npy.
usage: python prep_err.py SRC_RUNS_JSON OUT_DIR"""
import json, os, sys
src, out = sys.argv[1], sys.argv[2]
err_dir = sys.argv[3] if len(sys.argv) > 3 else os.path.join(out, "err")
runs = [dict(r) for r in json.load(open(src)) if r.get("kind") in ("surface", "input")]
for r in runs:
    if r["kind"] == "surface":
        r["err"] = os.path.join(err_dir, r["id"] + ".npy")
os.makedirs(out, exist_ok=True)
json.dump(runs, open(os.path.join(out, "runs.json"), "w"), indent=1)
print(len(runs), "runs,", sum(1 for r in runs if r["kind"] == "surface"), "with err")

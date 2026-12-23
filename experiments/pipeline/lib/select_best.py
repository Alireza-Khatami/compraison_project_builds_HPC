"""Pick the candidate of one method that fits the budget best and copy it to ROOT/<method>/final/result.ma (+ result.json, selection.json).
usage: python select_best.py ROOT METHOD [largest]  (largest: the method's most complete output with V >= TV, from adapters/<method>/prefer)
Rule (shape.json budget_rule): a result meets the target when V >= TV (more vertices is fine, fewer is not); among those the smallest V (then smallest F) is chosen. None meets it -> the largest V and meets_target=false. over_budget=true means V > TV (a labelled Q-MAT variant at TV is then made by post.sbatch)."""
import glob, json, os, shutil, sys
root, method = sys.argv[1:3]
prefer = sys.argv[3] if len(sys.argv) > 3 else "closest"
S = json.load(open(os.path.join(root, "shape.json"))); tv, tf = S["TV"], S["TF"]
rows = []
for d in sorted(glob.glob(f"{root}/{method}/cand/*/")):
    j = os.path.join(d, "result.json")
    if not (os.path.isfile(j) and os.path.isfile(d + "result.ma")):
        rows.append(dict(tag=os.path.basename(d.rstrip("/")), ok=False, why="no result.ma/result.json")); continue
    r = json.load(open(j))
    rows.append(dict(tag=os.path.basename(d.rstrip("/")), ok=bool(r.get("ok", False)), V=r["n_vertices"], E=r["n_edges"], F=r["n_faces"], params=r.get("params", ""), dir=d))
good = [r for r in rows if r["ok"]]
assert good, ("no valid candidate for", method, rows)
inb = [r for r in good if r["V"] >= tv]
if inb:
    best = max(inb, key=lambda r: (r["V"], r["F"])) if prefer == "largest" else min(inb, key=lambda r: (r["V"], r["F"]))
else:
    best = max(good, key=lambda r: (r["V"], r["F"]))
meets = bool(inb); over = best["V"] > tv
out = f"{root}/{method}/final"; os.makedirs(out, exist_ok=True)
shutil.copy(best["dir"] + "result.ma", out + "/result.ma")
res = json.load(open(best["dir"] + "result.json")); res.update(selected_tag=best["tag"], meets_target=meets, over_budget=over, TV=tv, TF=tf)
json.dump(res, open(out + "/result.json", "w"), indent=1)
json.dump(dict(rule=S["budget_rule"], selected=best["tag"], meets_target=meets, over_budget=over, candidates=[{k: v for k, v in r.items() if k != "dir"} for r in rows]), open(out + "/selection.json", "w"), indent=1)
print("%s: selected %s V %d F %d (TV %d TF %d) over_budget=%s meets_target=%s of %d candidates" % (method, best["tag"], best["V"], best["F"], tv, tf, over, meets, len(good)))

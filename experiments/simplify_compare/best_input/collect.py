#!/usr/bin/env python3
"""usage: collect.py ROOT -- gather every candidate of the tunable generators (new sweep in ROOT/best_input/<gen>/cand and the old pipeline sweep in ROOT/<gen>/cand)
into the pool ROOT/best_input/pool/<gen>--<tag>/final/result.ma|json (symlinks), so lib/eval_one-style jobs can score them. Only candidates that can be chosen are
queued for evaluation: faces exist and more vertices (used by faces) than TV. Writes pool/candidates.json (all, with the reason for each exclusion), pool/eval_list.txt, pool/N."""
import glob, json, os, sys
root = sys.argv[1].rstrip("/"); bi = f"{root}/best_input"; pool = f"{bi}/pool"
TV = int(json.load(open(f"{root}/shape.json"))["TV"])
GENS = ["powercrust", "voxel_ma", "skeletonlearning", "coverage_axis", "matfp"]
os.makedirs(pool, exist_ok=True)
if not os.path.lexists(f"{pool}/shape.json"): os.symlink(f"{root}/shape.json", f"{pool}/shape.json")
def counts(ma):
    L = open(ma).read().split("\n"); nv, ne, nf = (int(x) for x in L[0].split()[:3])
    used = set()
    for l in L[1 + nv + ne: 1 + nv + ne + nf]: used.update(int(x) for x in l.split()[1:4])
    return nv, ne, nf, len(used)
rows, evals = [], []
for g in GENS:
    for src, pre in ((f"{bi}/{g}/cand", ""), (f"{root}/{g}/cand", "old_")):
        for d in sorted(glob.glob(src + "/*/")):
            d = d.rstrip("/"); tag = pre + os.path.basename(d); name = f"{g}--{tag}"
            r = dict(gen=g, tag=tag, name=name, source=d)
            try:
                ok = json.load(open(d + "/result.json")).get("ok") is True and os.path.isfile(d + "/result.ma")
            except (OSError, ValueError): ok = False
            if not ok: r["excluded"] = "no valid result.json/result.ma"; rows.append(r); continue
            nv, ne, nf, vu = counts(d + "/result.ma"); r.update(V=nv, E=ne, F=nf, V_used=vu)
            if nf == 0: r["excluded"] = "no faces"
            elif vu <= TV: r["excluded"] = f"V_used {vu} <= TV {TV}"
            else:
                o = f"{pool}/{name}/final"; os.makedirs(o, exist_ok=True)
                for f in ("result.ma", "result.json"):
                    if os.path.lexists(f"{o}/{f}"): os.remove(f"{o}/{f}")
                    os.symlink(f"{d}/{f}", f"{o}/{f}")
                evals.append(f"{pool}/{name}/final/result.ma")
            rows.append(r)
json.dump(dict(TV=TV, candidates=rows), open(f"{pool}/candidates.json", "w"), indent=1)
open(f"{pool}/eval_list.txt", "w").write("".join(e + "\n" for e in evals)); open(f"{pool}/N", "w").write(str(len(evals)))
print(f"TV={TV}: {len(rows)} candidates, {len(evals)} to evaluate; excluded: " + "; ".join(f"{r['name']}: {r['excluded']}" for r in rows if "excluded" in r))

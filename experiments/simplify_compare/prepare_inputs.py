#!/usr/bin/env python3
"""Step 1 of the simplification comparison. For one shape root, pick each generator's input medial mesh and lay out the comparison folder.
usage: prepare_inputs.py ROOT
Input of a generator = its DENSEST finished candidate (most vertices used by faces; ties: more faces). The methods' own results are never touched.
Writes ROOT/simplify_compare/:
  shape.json, original_ds.obj, ours (links to the shape root; so the pipeline's eval and figure tools work on this folder)
  <gen>--input/final/result.ma|json   copy of the densest candidate (the unsimplified reference)
  inputs.json   per generator: status ok | no_faces | no_reduction_needed | no_candidate, counts, source candidate
  items.txt     generators that get simplified (status ok): faces exist and V_used > TV
Qmat and structmat are the simplifiers (not inputs)."""
import glob, json, os, shutil, sys
root = sys.argv[1].rstrip("/")
S = json.load(open(f"{root}/shape.json")); TV = int(S["TV"])
SC = f"{root}/{os.environ.get('SC_NAME', 'simplify_compare')}"; os.makedirs(SC, exist_ok=True)   # SC_NAME: another output folder (e.g. simplify_compare_best)
BEST = {}   # env USE_BEST_INPUT=1: tunable generators start from best_input/best_input.json (lowest renormalised Chamfer, V_used > TV) instead of the densest candidate
if os.environ.get("USE_BEST_INPUT") == "1":
    BEST = {g: v["chosen"] for g, v in json.load(open(f"{root}/best_input/best_input.json"))["generators"].items() if v["chosen"]}
SKIP = {"qmat", "structmat", "ours", "eval", "figure", "figure_gallery", "figure_plain", "simplify_compare", "logs", "best_input"} | {d for d in os.listdir(root) if d.startswith("simplify_compare") or d.startswith("figure")}
def counts(ma):
    L = open(ma).read().split("\n"); nv, ne, nf = (int(x) for x in L[0].split()[:3])
    used = set()
    for l in L[1 + nv + ne: 1 + nv + ne + nf]:
        used.update(int(x) for x in l.split()[1:4])
    return nv, ne, nf, len(used)
gens = sorted(d for d in os.listdir(root) if d not in SKIP and os.path.isdir(f"{root}/{d}/cand") and not d.startswith("figure"))
table, items = {}, []
for g in gens:
    best = None
    cands = sorted(glob.glob(f"{root}/{g}/cand/*/result.ma"))
    if g in BEST: cands = [BEST[g]["source"] + "/result.ma"]   # the chosen best-quality candidate (may live in best_input/ or in the old cand/)
    for c in cands:
        d = os.path.dirname(c)
        try: ok = json.load(open(d + "/result.json")).get("ok") is True
        except (OSError, ValueError): ok = False
        if not ok: continue
        nv, ne, nf, vu = counts(c)
        key = (vu, nf)
        if best is None or key > best[0]: best = (key, c, nv, ne, nf, vu)
    if best is None:
        table[g] = dict(status="no_candidate"); continue
    _, c, nv, ne, nf, vu = best
    out = f"{SC}/{g}--input/final"; os.makedirs(out, exist_ok=True)
    shutil.copy(c, out + "/result.ma")
    j = json.load(open(os.path.dirname(c) + "/result.json")); j.update(source_candidate=os.path.dirname(c), selected_by=("best-input choice: lowest renormalised Metro Chamfer among candidates with V_used > TV" if g in BEST else "densest candidate (most vertices used by faces)"))
    json.dump(j, open(out + "/result.json", "w"), indent=1)
    st = "no_faces" if nf == 0 else ("no_reduction_needed" if vu <= TV else "ok")
    table[g] = dict(status=st, V=nv, E=ne, F=nf, V_used=vu, TV=TV, source=os.path.dirname(c))
    if st == "ok": items.append(g)
json.dump(table, open(f"{SC}/inputs.json", "w"), indent=1)
open(f"{SC}/items.txt", "w").write("".join(g + "\n" for g in items))
for n, src in (("shape.json", None), ("original_ds.obj", None)):
    dst = f"{SC}/{n}"
    if os.path.lexists(dst): os.remove(dst)
    os.symlink(f"{root}/{n}", dst)
if os.path.lexists(f"{SC}/ours"): os.remove(f"{SC}/ours")
if os.path.isdir(f"{root}/ours"): os.symlink(f"{root}/ours", f"{SC}/ours")
print(f"{S['name']} TV={TV}: " + ", ".join(f"{g}={t['status']}({t.get('V_used','-')})" for g, t in table.items()))

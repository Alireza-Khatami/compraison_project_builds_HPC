#!/usr/bin/env python3
"""usage: summarize_best_input.py CAD_ROOT > table.md -- over all shape roots in CAD_ROOT: per tunable generator the chosen best-input candidate
(tag, V used, renormalised Metro Chamfer x1e-3) next to the old pipeline choice (the densest old candidate, as prepare_inputs.py picked it) and the medians."""
import glob, json, os, statistics, sys
root = sys.argv[1].rstrip("/"); GENS = ["powercrust", "voxel_ma", "skeletonlearning", "coverage_axis", "matfp"]
rows = {g: [] for g in GENS}; L = ["# Best input per tunable generator, 17 CAD shapes (renormalised Metro Chamfer x1e-3; V = vertices used by faces)\n"]
for f in sorted(glob.glob(f"{root}/*/best_input/best_input.json")):
    s = f.split("/")[-3]; d = json.load(open(f)); TV = d["TV"]
    for g in GENS:
        v = d["generators"].get(g)
        if not v: continue
        c = v["chosen"]; old = [x for x in v["candidates"] if x["tag"].startswith("old_") and "chamfer_rel" in x]
        o = max(old, key=lambda x: x["V_used"]) if old else None
        rows[g].append((s[:11], TV, c, o))
for g in GENS:
    L.append(f"\n## {g}\n\n| shape | TV | chosen | V | Chamfer | old choice | V | Chamfer |\n|---|---|---|---|---|---|---|---|")
    for s, TV, c, o in rows[g]:
        L.append(f"| {s} | {TV} | " + (f"{c['tag']} | {c['V_used']} | {c['chamfer_rel']*1e3:.2f}" if c else "none | - | -") + " | " + (f"{o['tag']} | {o['V_used']} | {o['chamfer_rel']*1e3:.2f} |" if o else "- | - | - |"))
    pairs = [(c["chamfer_rel"] * 1e3, o["chamfer_rel"] * 1e3) for _, _, c, o in rows[g] if c and o]
    if pairs: L.append(f"\nmedian over {len(pairs)} shapes with both: chosen {statistics.median(p[0] for p in pairs):.3f}, old {statistics.median(p[1] for p in pairs):.3f}; none chosen on {sum(1 for r in rows[g] if not r[2])} shapes.")
print("\n".join(L))

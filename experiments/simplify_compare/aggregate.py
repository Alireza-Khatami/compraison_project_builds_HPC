"""Aggregate the per-shape summary.csv files of the simplification comparison. usage: aggregate.py DEST > aggregate.md
Metro Chamfer rel (x1e-3, renormalised). Only results with V >= target count (rule). Win = lower Chamfer on the same generator and shape."""
import csv, glob, os, sys
import numpy as np
dest = sys.argv[1]
rows = {}
for f in sorted(glob.glob(f"{dest}/01_000*/summary.csv")):
    s = os.path.basename(os.path.dirname(f))
    for r in csv.DictReader(open(f)):
        rows[(s, r["generator"], r["variant"])] = dict(V=int(r["V"]), ok=r["meets_target"] == "1", ch=float(r["renorm_metro_chamfer_rel"]) * 1e3, nosub=r["nosub_recon"] == "1")
shapes = sorted({k[0] for k in rows}); gens = sorted({k[1] for k in rows if k[1] != "ours"})
print(f"# Simplification comparison: aggregate over {len(shapes)} shapes\n")
print("Metro Chamfer rel (x1e-3), renormalised; median over the shapes where the result exists and meets the target (V >= Ours' V). n = shapes.\n")
print("| generator | n simplified | own mesh (median) | + Q-MAT (median) | + Structural MAT (median) | Structural MAT lower than Q-MAT | Ours lower than the better of the two |\n|---|---|---|---|---|---|---|")
def med(v): return "-" if not v else "%.3f" % np.median(v)
for g in gens:
    own, q, m, w, o = [], [], [], [0, 0], [0, 0]; n = 0
    for s in shapes:
        a, b, c, ou = rows.get((s, g, "input")), rows.get((s, g, "qmat")), rows.get((s, g, "structmat")), rows.get((s, "ours", "ours"))
        if a and a["ok"]: own.append(a["ch"])
        if b and c and b["ok"] and c["ok"]:
            n += 1; q.append(b["ch"]); m.append(c["ch"]); w[1] += 1; w[0] += c["ch"] < b["ch"]
            if ou: o[1] += 1; o[0] += ou["ch"] < min(b["ch"], c["ch"])
    print(f"| {g} | {n} | {med(own)} | {med(q)} | {med(m)} | {w[0]} / {w[1]} | {o[0]} / {o[1]} |")
ours = [rows[(s, 'ours', 'ours')]["ch"] for s in shapes if (s, "ours", "ours") in rows]
print(f"\nOurs (the neural result, one per shape): median {np.median(ours):.3f} over {len(ours)} shapes.")
bad = [(k, v["V"]) for k, v in rows.items() if k[1] != "ours" and not v["ok"]]
print(f"\nResults below the vertex target (not counted): {len(bad)}")

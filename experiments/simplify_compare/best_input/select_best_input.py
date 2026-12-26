#!/usr/bin/env python3
"""usage: select_best_input.py ROOT -- per tunable generator, the candidate with the lowest renormalised Metro Chamfer among those with faces and V_used > TV.
Reads best_input/pool/candidates.json and pool/eval/<name>__result/renorm/original_eval.json. Writes best_input/best_input.json (chosen + every candidate's numbers
+ the ones left out and why) and best_input/best_input.md."""
import json, os, sys
root = sys.argv[1].rstrip("/"); bi = f"{root}/best_input"; pool = f"{bi}/pool"
CAP = int(os.environ.get("MAX_VUSED", "100000"))   # size cap on the starting mesh: Q-MAT did not finish 121k and 463k-vertex Voxel Cores meshes of one shape in 45 min / 4 h
C = json.load(open(f"{pool}/candidates.json")); TV = C["TV"]; out = {}
for r in C["candidates"]:
    g = out.setdefault(r["gen"], dict(chosen=None, candidates=[]))
    row = {k: r[k] for k in ("tag", "V", "E", "F", "V_used", "source") if k in r}
    if "excluded" in r: row["excluded"] = r["excluded"]
    else:
        e = f"{pool}/eval/{r['name']}__result/renorm/original_eval.json"
        if not os.path.isfile(e): row["excluded"] = "no evaluation (failed, timed out or not finished)"
        else:
            j = json.load(open(e))["reconstruction_vs_original_surface"]
            row.update(chamfer_rel=j["metro_chamfer_rel"], hausdorff=j["hausdorff"], nosub=os.path.isfile(f"{pool}/eval/{r['name']}__result/renorm.nosub.flag"))
    g["candidates"].append(row)
for gen, g in out.items():
    ok = [c for c in g["candidates"] if "chamfer_rel" in c]
    if ok: g["best_any_size"] = min(ok, key=lambda c: c["chamfer_rel"])
    for c in ok:
        if c["V_used"] > CAP: c["above_cap"] = True
    ok = [c for c in ok if c["V_used"] <= CAP]
    if ok: g["chosen"] = min(ok, key=lambda c: c["chamfer_rel"])
json.dump(dict(TV=TV, rule=f"lowest renormalised Metro Chamfer among candidates with faces and TV < V_used <= {CAP}", generators=out), open(f"{bi}/best_input.json", "w"), indent=1)
L = [f"# best input per generator (TV {TV}); Chamfer = renormalised Metro Chamfer rel x1e-3\n"]
for gen, g in out.items():
    L.append(f"\n## {gen}\n\n| candidate | V | V used | F | Chamfer | Hausdorff | note |\n|---|---|---|---|---|---|---|")
    for c in sorted(g["candidates"], key=lambda c: c.get("chamfer_rel", 9)):
        star = " **chosen**" if g["chosen"] and c["tag"] == g["chosen"]["tag"] else ""
        L.append(f"| {c['tag']} | {c.get('V','-')} | {c.get('V_used','-')} | {c.get('F','-')} | " + (f"{c['chamfer_rel']*1e3:.3f} | {c['hausdorff']:.4f}" if "chamfer_rel" in c else "- | -") + f" | {c.get('excluded','')}{' above size cap' if c.get('above_cap') else ''}{' (no-subdivision recon)' if c.get('nosub') else ''}{star} |")
open(f"{bi}/best_input.md", "w").write("\n".join(L) + "\n")
print(f"{os.path.basename(root)}: " + ", ".join(f"{g}={v['chosen']['tag'] if v['chosen'] else 'NONE'}" for g, v in out.items()))

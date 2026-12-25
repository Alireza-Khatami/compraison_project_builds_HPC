#!/usr/bin/env python3
"""After the evaluations: summary.csv/.md and figure/runs.json of the simplification comparison (same record format as pipeline/lib/make_manifest.py).
usage: make_manifest_sc.py SC     (SC = <shape root>/simplify_compare; evaluations in SC/eval/<gen>--<input|qmat|structmat>__result)
Results are the renormalised ones (the figures' convention). Adds the existing Ours (SC/ours, the shape root's staged neural result) and the input shape."""
import csv, glob, json, os, sys
SC = sys.argv[1].rstrip("/")
S = json.load(open(f"{SC}/shape.json")); TV = S["TV"]
NAMES = dict(powercrust="Power Crust", voxel_ma="Voxel Cores", matfp="MATFP", mattopo="MATTopo", matstruct="MATStruct", vmas="VMAS", coverage_axis="Coverage Axis++",
             point2skeleton="Point2Skeleton", skeletonlearning="Neural Skeleton", qmdf="Q-MDF")
VAR = dict(input="own mesh", qmat="Q-MAT", structmat="Structural MAT")
inputs = json.load(open(f"{SC}/inputs.json"))
def ev(d): j = json.load(open(d + "/original_eval.json")); return j["reconstruction_vs_original_surface"], j.get("sphere_tangency", {})
rows, missing = [], []
for d in sorted(glob.glob(f"{SC}/eval/*/")):
    name = os.path.basename(d.rstrip("/")); gv = name.split("__")[0]; g, v = gv.split("--")
    if not (os.path.isfile(d + "renorm/original_eval.json") and os.path.isfile(d + "raw/original_eval.json")):
        missing.append(name); print("WARNING: no evaluation for", name); continue
    rr, tr = ev(d + "renorm"); rw, tw = ev(d + "raw")
    ma = d + "renorm/original_mat/mat_dsframe.ma"; nv, ne, nf = (int(x) for x in open(ma).readline().split())
    rows.append(dict(id=name, gen=g, variant=v, label=f"{NAMES.get(g, g)} | {VAR[v]}", V=nv, E=ne, F=nf, ma=ma, mesh=d + "renorm/original_mat/output_surface.obj",
                     nosub=os.path.isfile(d + "renorm.nosub.flag"), nosub_raw=os.path.isfile(d + "raw.nosub.flag"),
                     chamfer_rel=rr["metro_chamfer_rel"], chamfer_l1=rr["chamfer_l1"], hausdorff=rr["hausdorff"], tangency=tr.get("within_tol_pct"), normal_rms=rr.get("normal_rms_deg"),
                     raw=dict(chamfer_rel=rw["metro_chamfer_rel"], chamfer_l1=rw["chamfer_l1"], hausdorff=rw["hausdorff"], tangency=tw.get("within_tol_pct"), normal_rms=rw.get("normal_rms_deg")),
                     renorm_scale=json.load(open(d + "renorm.json"))["scale"], params=json.load(open(f"{SC}/{gv}/final/result.json")).get("params", "")))
open(f"{SC}/MISSING_EVAL.txt", "w").write("\n".join(missing) + ("\n" if missing else ""))
order = {g: i for i, g in enumerate(NAMES)}; vo = {"input": 0, "qmat": 1, "structmat": 2}
rows.sort(key=lambda r: (order.get(r["gen"], 99), vo[r["variant"]]))
ours = None
if os.path.isfile(f"{SC}/ours/ours.json"):
    o = json.load(open(f"{SC}/ours/ours.json")); j = json.load(open(f"{SC}/ours/original_eval.json")); rr, tr = j["reconstruction_vs_original_surface"], j.get("sphere_tangency", {})
    ours = dict(id="ours__nqmat", gen="ours", variant="ours", label="Ours", V=o["V"], E=o["E"], F=o["F"], ma=f"{SC}/ours/mat_dsframe.ma", mesh=f"{SC}/ours/output_surface.obj", nosub=False, nosub_raw=False,
                chamfer_rel=rr["metro_chamfer_rel"], chamfer_l1=rr["chamfer_l1"], hausdorff=rr["hausdorff"], tangency=tr.get("within_tol_pct"), normal_rms=rr.get("normal_rms_deg"), renorm_scale=1.0, params=o["run"])
allrows = rows + ([ours] if ours else [])
os.makedirs(f"{SC}/figure", exist_ok=True)
with open(f"{SC}/summary.csv", "w", newline="") as f:
    w = csv.writer(f); w.writerow(["generator", "variant", "V", "E", "F", "meets_target", "nosub_recon", "renorm_hausdorff", "renorm_chamfer_l1", "renorm_metro_chamfer_rel", "renorm_tangency_pct", "input_status"])
    for r in allrows:
        w.writerow([r["gen"], r["variant"], r["V"], r["E"], r["F"], int(r["V"] >= TV), int(r["nosub"]), r["hausdorff"], r["chamfer_l1"], r["chamfer_rel"], r["tangency"], inputs.get(r["gen"], {}).get("status", "")])
with open(f"{SC}/summary.md", "w") as f:
    f.write(f"# {S['name']}: simplification comparison, target {TV} V (Ours: {S['TF']} F). Rule: V >= TV.\n\nEvery generator's densest result simplified by Q-MAT and by Structural MAT (stage 2, see experiments/simplify_compare/README.md). Renormalised results; Metro rel. Chamfer in 1e-3.\n\n")
    f.write("| generator | variant | V | E | F | V >= target | Metro Chamfer rel (1e-3) | Hausdorff | tangency % | note |\n|---|---|---|---|---|---|---|---|---|---|\n")
    for r in allrows:
        st = inputs.get(r["gen"], {}).get("status", "")
        f.write("| %s | %s | %d | %d | %d | %s | %.3f | %.2e | %s | %s |\n" % (NAMES.get(r["gen"], r["gen"]), VAR.get(r["variant"], "Ours"), r["V"], r["E"], r["F"], "yes" if r["V"] >= TV else "NO",
                r["chamfer_rel"] * 1e3, r["hausdorff"], "-" if r["tangency"] is None else "%.2f" % r["tangency"], ("reconstructed without subdivision (non-manifold or no faces)" if r["nosub"] else "") + ("; " if r["nosub"] and st and st != "ok" else "") + ("" if st == "ok" else st)))
runs = []
for r in allrows:
    runs.append(dict(id=r["id"], label=r["label"], gen=r["gen"], variant=r["variant"], ma=r["ma"], V=r["V"], E=r["E"], F=r["F"], flag="nosub" if r["nosub"] else "", kind="medial",
                     chamfer_rel=r["chamfer_rel"], chamfer_l1=r["chamfer_l1"], hausdorff=r["hausdorff"]))
for r in allrows:
    runs.append(dict(id=r["id"] + "__surf", label=r["label"], gen=r["gen"], variant=r["variant"], ma=r["ma"], V=r["V"], E=r["E"], F=r["F"], flag="nosub" if r["nosub"] else "", kind="surface", orig_id=r["id"],
                     mesh=r["mesh"], chamfer_rel=r["chamfer_rel"], chamfer_l1=r["chamfer_l1"], hausdorff=r["hausdorff"], err=f"{SC}/figure/err/{r['id']}__surf.npy"))
runs.append(dict(id="input__orig", label="Input shape", gen="input", variant="input", kind="input", mesh=S["gt_ds"], V=S["n_input_vertices"], E=0, F=S["n_input_faces"], flag="", chamfer_rel=None, chamfer_l1=None, hausdorff=None))
json.dump(runs, open(f"{SC}/figure/runs.json", "w"), indent=1)
print(len(rows), "results +", "Ours" if ours else "no Ours", ";", len(runs), "figure entries;", sum(1 for r in runs if r["kind"] == "surface"), "surface entries")

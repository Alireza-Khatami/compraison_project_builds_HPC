"""After the per-result evaluation: runs.json (medial + surface + input entries of the RENORMALISED results, same format as figure/make_runs.py) and summary.csv/.md (raw and renormalised metrics).
usage: python make_manifest.py ROOT"""
import csv, glob, json, os, sys
root = sys.argv[1]
S = json.load(open(f"{root}/shape.json"))
NAMES = [("powercrust", "Power Crust"), ("voxel_ma", "Voxel Cores"), ("matfp", "MATFP"), ("mattopo", "MATTopo"), ("matstruct", "MATStruct"), ("structmat", "Structural MAT"),
         ("qmat", "Q-MAT"), ("vmas", "VMAS"), ("coverage_axis", "Coverage Axis++"), ("point2skeleton", "Point2Skeleton"), ("skeletonlearning", "Neural Skeleton"), ("qmdf", "Q-MDF")]
order = {m: i for i, (m, _) in enumerate(NAMES)}; label = dict(NAMES)
def ev(d):
    j = json.load(open(d + "/original_eval.json")); return j["reconstruction_vs_original_surface"], j.get("sphere_tangency", {})
rows = []; missing_eval = []
for d in sorted(glob.glob(f"{root}/eval/*/")):
    name = os.path.basename(d.rstrip("/")); m, b = name.split("__", 1)
    if not (os.path.isfile(d + "renorm/original_eval.json") and os.path.isfile(d + "raw/original_eval.json")):
        missing_eval.append(name); print("WARNING: no evaluation for", name, "(left out of the figures; see MISSING_EVAL.txt)"); continue
    rr, tr = ev(d + "renorm"); rw, tw = ev(d + "raw")
    ma = d + "renorm/original_mat/mat_dsframe.ma"; nv, ne, nf = (int(x) for x in open(ma).readline().split())
    sel = json.load(open(f"{root}/{m}/final/selection.json")); fin = json.load(open(f"{root}/{m}/final/{b}.json"))
    var = b.endswith("_qmat")
    rows.append(dict(id=name, method=m, label=label[m] + (" + Q-MAT" if var else ""), variant=var, V=nv, E=ne, F=nf, ma=ma, mesh=d + "renorm/original_mat/output_surface.obj",
                     nosub_raw=os.path.isfile(d + "raw.nosub.flag"), nosub=os.path.isfile(d + "renorm.nosub.flag"), over_budget=bool(sel["over_budget"]) and not var,
                     chamfer_rel=rr["metro_chamfer_rel"], chamfer_l1=rr["chamfer_l1"], hausdorff=rr["hausdorff"], tangency=tr.get("within_tol_pct"), normal_rms=rr.get("normal_rms_deg"),
                     raw=dict(chamfer_rel=rw["metro_chamfer_rel"], chamfer_l1=rw["chamfer_l1"], hausdorff=rw["hausdorff"], tangency=tw.get("within_tol_pct"), normal_rms=rw.get("normal_rms_deg")),
                     renorm_scale=json.load(open(d + "renorm.json"))["scale"], params=fin.get("params", "")))
open(f"{root}/MISSING_EVAL.txt", "w").write("\n".join(missing_eval) + ("\n" if missing_eval else ""))
rows.sort(key=lambda r: (order[r["method"]], r["variant"]))
if os.path.isfile(f"{root}/ours/ours.json"):  # Ours: staged by stage_ours.py, appended as the last panel; already in the dataset frame, so raw == renorm (scale 1)
    o = json.load(open(f"{root}/ours/ours.json")); j = json.load(open(f"{root}/ours/original_eval.json")); rr, tr = j["reconstruction_vs_original_surface"], j.get("sphere_tangency", {})
    m = dict(chamfer_rel=rr["metro_chamfer_rel"], chamfer_l1=rr["chamfer_l1"], hausdorff=rr["hausdorff"], tangency=tr.get("within_tol_pct"), normal_rms=rr.get("normal_rms_deg"))
    rows.append(dict(id="ours__nqmat", method="ours", label="Ours", variant=False, V=o["V"], E=o["E"], F=o["F"], ma=f"{root}/ours/mat_dsframe.ma", mesh=f"{root}/ours/output_surface.obj",
                     nosub_raw=False, nosub=False, over_budget=False, renorm_scale=1.0, params=o["run"], raw=dict(m), **m))
os.makedirs(f"{root}/figure", exist_ok=True)
with open(f"{root}/summary.csv", "w", newline="") as f:
    w = csv.writer(f); w.writerow(["result", "V", "E", "F", "meets_target", "nosub_recon", "renorm_scale", "raw_hausdorff", "raw_chamfer_l1", "raw_metro_chamfer_rel", "raw_tangency_pct", "renorm_hausdorff", "renorm_chamfer_l1", "renorm_metro_chamfer_rel", "renorm_tangency_pct", "renorm_normal_rms_deg"])
    for r in rows:
        ok = r["V"] >= S["TV"]
        w.writerow([r["label"], r["V"], r["E"], r["F"], int(ok), int(r["nosub"]), "%.6f" % r["renorm_scale"], r["raw"]["hausdorff"], r["raw"]["chamfer_l1"], r["raw"]["chamfer_rel"], r["raw"]["tangency"], r["hausdorff"], r["chamfer_l1"], r["chamfer_rel"], r["tangency"], r["normal_rms"]])
with open(f"{root}/summary.md", "w") as f:
    f.write(f"# {S['name']}: target {S['TV']} V / {S['TF']} F (rule: V >= TV; more vertices is fine, fewer is not)\n\nUnits: dataset frame (Hausdorff, Chamfer L1); Metro rel. Chamfer = mean of the two Metro means / input bbox diagonal. `renorm` = the whole MAT uniformly scaled + shifted to the input bbox (diagnostic, not the method). Rows marked with * were reconstructed without equal-area subdivision.\n\n")
    f.write("| result | V | E | F | V >= target | raw Metro Chamfer rel (1e-3) | raw Hausdorff | renorm scale | renorm Metro Chamfer rel (1e-3) | renorm Hausdorff | renorm tangency % |\n|---|---|---|---|---|---|---|---|---|---|---|\n")
    for r in rows:
        ok = r["V"] >= S["TV"]
        f.write("| %s%s | %d | %d | %d | %s | %.3f | %.2e | %.5f | %.3f | %.2e | %s |\n" % (r["label"], "*" if r["nosub"] else "", r["V"], r["E"], r["F"], "yes" if ok else "NO", r["raw"]["chamfer_rel"] * 1e3, r["raw"]["hausdorff"], r["renorm_scale"], r["chamfer_rel"] * 1e3, r["hausdorff"], "%.2f" % r["tangency"] if r["tangency"] is not None else "-"))
runs = []
for r in rows:
    runs.append(dict(id=r["id"], label=r["label"], ma=r["ma"], V=r["V"], E=r["E"], F=r["F"], flag="nosub" if r["nosub"] else "", kind="medial", chamfer_rel=r["chamfer_rel"], chamfer_l1=r["chamfer_l1"], hausdorff=r["hausdorff"]))
for r in rows:
    runs.append(dict(id=r["id"] + "__surf", label=r["label"], ma=r["ma"], V=r["V"], E=r["E"], F=r["F"], flag="nosub" if r["nosub"] else "", kind="surface", orig_id=r["id"], mesh=r["mesh"],
                     chamfer_rel=r["chamfer_rel"], chamfer_l1=r["chamfer_l1"], hausdorff=r["hausdorff"], err=f"{root}/figure/err/{r['id']}__surf.npy"))
runs.append(dict(id="input__orig", label="Input shape", kind="input", mesh=S["gt_ds"], V=S["n_input_vertices"], E=0, F=S["n_input_faces"], flag="", chamfer_rel=None, chamfer_l1=None, hausdorff=None))
json.dump(runs, open(f"{root}/figure/runs.json", "w"), indent=1)
byid = {r["id"]: r for r in runs}
def prec(r, note, sfx):
    d = dict(byid[r["id"] + sfx]); d["note"] = note; return d
pm, pr = [], []
for v in (r for r in rows if r["variant"]):  # before/after rows: native result vs its labelled Q-MAT variant
    nat = [r for r in rows if r["method"] == v["method"] and not r["variant"]]
    if not nat: continue
    n = nat[0]
    for lst, sfx in ((pm, ""), (pr, "__surf")):
        lst.append(dict(label=label[v["method"]], unsimplified=prec(n, "native", sfx), simplified=prec(v, "Q-MAT to %d V" % S["TV"], sfx)))
json.dump(pm, open(f"{root}/figure/pairs_medial.json", "w"), indent=1); json.dump(pr, open(f"{root}/figure/pairs_recon.json", "w"), indent=1)
print(len(pm), "before/after pairs")
print(len(rows), "results;", len(runs), "figure entries;", sum(1 for r in runs if r["kind"] == "surface"), "surface entries")

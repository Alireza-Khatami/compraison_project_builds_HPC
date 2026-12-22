"""Build runs.json for the 01_00040093 medial-mesh figure: per run the MAT file (dataset frame), its V/E/F and the Metro stats.
usage: make_runs.py ROOT OUT.json [--variants]"""
import json, os, sys

# (id, label, subfolder, footnote flag): the 14 results of the methods themselves, in figure order
RUNS = [
    ("powercrust__result_native", "Power Crust (native)", "recon_metro_2_nosub", "nosub"),
    ("powercrust__result", "Power Crust (simplified)", "recon_metro_2_nosub", "nosub"),
    ("voxel_ma__result", "Voxel Cores (64 vox.)", "recon_metro_2", ""),
    ("voxel_ma__result_alt_n96_t051", "Voxel Cores (96 vox.)", "recon_metro_2", ""),
    ("matfp__result", "MATFP", "recon_metro_2", ""),
    ("mattopo__result", "MATTopo", "recon_metro_2", ""),
    ("matstruct__result", "MATStruct", "recon_metro_2", ""),
    ("qmat__result", "Q-MAT (298-v input)", "recon_metro_2", ""),
    ("qmat__result_hires", "Q-MAT (26,666-v input)", "recon_metro_2", ""),
    ("vmas__result", "VMAS", "recon_metro_2", ""),
    ("coverage_axis__result", "Coverage Axis++", "recon_metro_2", ""),
    ("point2skeleton__result", "Point2Skeleton", "recon_metro_2", ""),
    ("skeletonlearning__result", "Neural Skeleton", "recon_metro_2", ""),
    ("qmdf__result", "Q-MDF", "recon_metro_3", ""),
    ("ours__nqmat", "Ours", "recon_ours", ""),  # staged by stage_ours.py (coarse medial mesh + the neural reconstruction)
]
VARIANTS = [
    ("powercrust__result_qmat351", "Power Crust + Q-MAT", "recon_metro_2", ""),
    ("mattopo__result_qmat351", "MATTopo + Q-MAT", "recon_metro_2", ""),
    ("matstruct__result_qmat351", "MATStruct + Q-MAT", "recon_metro_2", ""),
    ("qmdf__result_qmat351", "Q-MDF + Q-MAT", "recon_metro_3", ""),
]

root, out = sys.argv[1], sys.argv[2]
runs = RUNS + (VARIANTS if "--variants" in sys.argv else [])
res = []
for rid, label, sub, flag in runs:
    d = os.path.join(root, sub, rid)
    ma = os.path.join(d, "original_mat", "mat_dsframe.ma")
    ev = os.path.join(d, "original_eval.json")
    if not (os.path.isfile(ma) and os.path.isfile(ev)):
        raise SystemExit("missing result for %s: %s / %s" % (rid, ma, ev))
    with open(ma) as f:
        nv, ne, nf = (int(x) for x in f.readline().split())
    r = json.load(open(ev))["reconstruction_vs_original_surface"]
    res.append(dict(id=rid, label=label, ma=ma, V=nv, E=ne, F=nf, flag=flag,
                    chamfer_rel=r["metro_chamfer_rel"], chamfer_l1=r["chamfer_l1"], hausdorff=r["hausdorff"]))
for x in res:
    x["kind"] = "medial"
if "--surfaces" in sys.argv:  # reconstruction panels (output_surface.obj of each run, no wireframe) + the input shape
    gt = os.path.join(root, "original_ds.obj")
    ng = sum(1 for l in open(gt) if l.startswith("v ")); nf = sum(1 for l in open(gt) if l.startswith("f "))
    sub = {r[0]: r[2] for r in runs}
    srf = [dict(x, id=x["id"] + "__surf", kind="surface", orig_id=x["id"],
                mesh=os.path.join(root, sub[x["id"]], x["id"], "original_mat", "output_surface.obj")) for x in res]
    for x in srf:
        if not os.path.isfile(x["mesh"]):
            raise SystemExit("missing reconstruction for %s: %s" % (x["id"], x["mesh"]))
    res = res + srf + [dict(id="input__orig", label="Input shape", kind="input", mesh=gt, V=ng, E=0, F=nf, flag="", chamfer_rel=None, chamfer_l1=None, hausdorff=None)]
json.dump(res, open(out, "w"), indent=1)
for x in res:
    print("%-36s %-8s V %7d E %8d F %8d  chamfer_rel %s" % (x["id"], x["kind"], x["V"], x["E"], x["F"], "-" if x["chamfer_rel"] is None else "%.3e" % x["chamfer_rel"]))

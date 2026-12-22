"""runs.json for the renormalisation figure: 5 medial + 5 surface(with err) entries + the input. usage: make_renorm_runs.py ROOT OUT_DIR"""
import json, os, sys
root, out = sys.argv[1], sys.argv[2]
RUNS = [
    ("mattopo__result", "MATTopo", "recon_metro_2"),
    ("mattopo_renorm__result_renorm", "MATTopo + renorm", "recon_metro_5"),
    ("matstruct__result", "MATStruct 55/60 (default)", "recon_metro_2"),
    ("matstruct_cc__result", "MATStruct 40/60", "recon_metro_5"),
    ("matstruct_cc__result_renorm", "MATStruct 40/60 + renorm", "recon_metro_5"),
]
res = []
for rid, label, sub in RUNS:
    d = os.path.join(root, sub, rid)
    ma, ev = os.path.join(d, "original_mat", "mat_dsframe.ma"), os.path.join(d, "original_eval.json")
    assert os.path.isfile(ma) and os.path.isfile(ev), (ma, ev)
    nv, ne, nf = (int(x) for x in open(ma).readline().split())
    r = json.load(open(ev))["reconstruction_vs_original_surface"]
    res.append(dict(id=rid, label=label, ma=ma, V=nv, E=ne, F=nf, flag="", kind="medial", chamfer_rel=r["metro_chamfer_rel"], chamfer_l1=r["chamfer_l1"], hausdorff=r["hausdorff"], mesh_dir=d))
srf = []
for x in res:
    m = os.path.join(x["mesh_dir"], "original_mat", "output_surface.obj")
    assert os.path.isfile(m), m
    y = dict(x, id=x["id"] + "__surf", kind="surface", orig_id=x["id"], mesh=m, err=os.path.join(out, "err", x["id"] + "__surf.npy"))
    srf.append(y)
gt = os.path.join(root, "original_ds.obj")
ng = sum(1 for l in open(gt) if l.startswith("v ")); nf = sum(1 for l in open(gt) if l.startswith("f "))
res = res + srf + [dict(id="input__orig", label="Input shape", kind="input", mesh=gt, V=ng, E=0, F=nf, flag="", chamfer_rel=None, chamfer_l1=None, hausdorff=None)]
os.makedirs(out, exist_ok=True)
json.dump(res, open(os.path.join(out, "runs.json"), "w"), indent=1)
for x in res:
    print("%-34s %-8s V %7d F %8d  chamfer_rel %s" % (x["id"], x["kind"], x["V"], x["F"], "-" if x["chamfer_rel"] is None else "%.3e" % x["chamfer_rel"]))

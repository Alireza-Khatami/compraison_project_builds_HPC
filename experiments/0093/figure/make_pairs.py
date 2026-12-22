"""Unsimplified-vs-simplified rows for the 01_00040093 figure.
usage: make_pairs.py ROOT OUT_DIR PANELS_SRC_DIR
writes OUT_DIR/pairs.json (all rows with V/F/Chamfer), OUT_DIR/runs.json (panels still to render) and copies already rendered panels
from PANELS_SRC_DIR (an earlier figure made with the same camera) into OUT_DIR/panels."""
import json, os, shutil, sys

# id -> recon folder
SRC = {
    "qmat__sf__mesh": "recon_metro_4", "qmat__hires__mesh": "recon_metro_4",
    "qmat__result": "recon_metro_2", "qmat__result_hires": "recon_metro_2",
    "powercrust__result_native": "recon_metro_2_nosub", "powercrust__result_qmat351": "recon_metro_2",
    "mattopo__result": "recon_metro_2", "mattopo__result_qmat351": "recon_metro_2",
    "matstruct__result": "recon_metro_2", "matstruct__result_qmat351": "recon_metro_2",
    "qmdf__result": "recon_metro_3", "qmdf__result_qmat351": "recon_metro_3",
}
# eval_recon_metro.sbatch replaces only the first "/" of the result path, so these two are nested folders
NESTED = {"qmat__sf__mesh": "recon_metro_4/qmat__sf/mesh", "qmat__hires__mesh": "recon_metro_4/qmat__hires/mesh"}
# (row label, unsimplified id, note, simplified id, note)
ROWS = [
    ("Q-MAT (298-v input)", "qmat__sf__mesh", "initial medial mesh", "qmat__result", "--target 351"),
    ("Q-MAT (26,666-v input)", "qmat__hires__mesh", "initial medial mesh", "qmat__result_hires", "--target 351"),
    ("Power Crust", "powercrust__result_native", "native output", "powercrust__result_qmat351", "+ Q-MAT --target 351"),
    ("MATTopo", "mattopo__result", "native output", "mattopo__result_qmat351", "+ Q-MAT --target 351"),
    ("MATStruct", "matstruct__result", "native output", "matstruct__result_qmat351", "+ Q-MAT --target 351"),
    ("Q-MDF", "qmdf__result", "native output", "qmdf__result_qmat351", "+ Q-MAT --target 351"),
]
root, out, src_panels = sys.argv[1:4]


def rec(rid, note):
    d = os.path.join(root, NESTED[rid]) if rid in NESTED else os.path.join(root, SRC[rid], rid)
    ma, ev = os.path.join(d, "original_mat", "mat_dsframe.ma"), os.path.join(d, "original_eval.json")
    if not (os.path.isfile(ma) and os.path.isfile(ev)):
        raise SystemExit("missing result for %s: %s / %s" % (rid, ma, ev))
    with open(ma) as f:
        nv, ne, nf = (int(x) for x in f.readline().split())
    r = json.load(open(ev))["reconstruction_vs_original_surface"]
    return dict(id=rid, label=rid, note=note, ma=ma, V=nv, E=ne, F=nf, flag="nosub" if SRC[rid].endswith("nosub") else "",
                chamfer_rel=r["metro_chamfer_rel"], chamfer_l1=r["chamfer_l1"], hausdorff=r["hausdorff"])


def as_surface(r):  # reconstruction panel of the same run (output_surface.obj next to mat_dsframe.ma, no wireframe)
    d = dict(r, id=r["id"] + "__surf", kind="surface", orig_id=r["id"], mesh=os.path.join(os.path.dirname(r["ma"]), "output_surface.obj"))
    if not os.path.isfile(d["mesh"]):
        raise SystemExit("missing reconstruction for %s: %s" % (r["id"], d["mesh"]))
    return d


os.makedirs(os.path.join(out, "panels"), exist_ok=True)
pairs, todo = [], []
for label, u, un, s, sn in ROWS:
    ru, rs = rec(u, un), rec(s, sn)
    if "--surfaces" in sys.argv:
        ru, rs = as_surface(ru), as_surface(rs)
    pairs.append(dict(label=label, unsimplified=ru, simplified=rs))
    for r in (ru, rs):
        png = os.path.join(src_panels, r["id"] + ".png")
        if os.path.isfile(png):
            shutil.copy(png, os.path.join(out, "panels", r["id"] + ".png"))
        elif not any(t["id"] == r["id"] for t in todo):
            todo.append(r)
json.dump(pairs, open(os.path.join(out, "pairs.json"), "w"), indent=1)
json.dump(todo, open(os.path.join(out, "runs.json"), "w"), indent=1)
for p in pairs:
    print("%-24s %-30s V %7d F %8d cd %.3e  ->  %-30s V %4d F %5d cd %.3e" % (p["label"], p["unsimplified"]["id"], p["unsimplified"]["V"], p["unsimplified"]["F"], p["unsimplified"]["chamfer_rel"],
                                                                         p["simplified"]["id"], p["simplified"]["V"], p["simplified"]["F"], p["simplified"]["chamfer_rel"]))
print("to render (%d): %s" % (len(todo), [t["id"] for t in todo]))

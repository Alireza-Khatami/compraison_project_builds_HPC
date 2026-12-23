"""Compose rendered panels into a figure with V / F / Chamfer under each panel (png + pdf). All panels are cropped with ONE common box,
so the shared camera framing is kept.
grid : compose_figure.py --runs runs.json --img_dir DIR --out PREFIX [--ncols 7]
pairs: compose_figure.py --pairs pairs.json --img_dir DIR --out PREFIX    (rows = methods, col 1 unsimplified, col 2 simplified)"""
import argparse, json, os, sys
import numpy as np
from PIL import Image
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import errcmap

ap = argparse.ArgumentParser()
ap.add_argument("--runs")
ap.add_argument("--pairs")
ap.add_argument("--img_dir", required=True)
ap.add_argument("--out", required=True)
ap.add_argument("--ncols", type=int, default=7)
ap.add_argument("--pad", type=int, default=12)
ap.add_argument("--note", help="extra footer line")
ap.add_argument("--kind", choices=["medial", "surface"], default="medial", help="grid mode: which panels (surface also shows the input shape first)")
ap.add_argument("--camera_ref", help="camera.json of an earlier figure; panels must share its camera exactly")
ap.add_argument("--cd", choices=["rel", "l1"], default="rel", help="rel: Metro chamfer / bbox diagonal; l1: Chamfer L1 in dataset-frame units")
ap.add_argument("--err_max", type=float, default=None, help="error-map figure: add a colour bar 0..err_max (relative error, shown x1e-3)")
a = ap.parse_args()


if a.camera_ref:
    c0, c1 = json.load(open(a.camera_ref)), json.load(open(os.path.join(a.img_dir, "camera.json")))
    for k in ("az", "el", "margin", "center", "diag", "ortho_scale", "cam_loc", "target", "res", "rgb"):
        v0, v1 = np.ravel(c0[k]), np.ravel(c1[k])  # last-digit float jitter between nodes is ignored (rel 1e-9)
        assert v0.shape == v1.shape and np.allclose(v0, v1, rtol=1e-9, atol=0), ("camera differs from reference", k, c0[k], c1[k])
    print("camera identical to", a.camera_ref)


def chamfer(r):
    return (r["chamfer_rel"] if a.cd == "rel" else r["chamfer_l1"]) * 1e3


def cap_lines(r):
    if r.get("kind") == "input":
        return ["V %s  F %s" % (format(r["V"], ","), format(r["F"], ","))]
    dag = "$^\\dagger$" if r.get("flag") == "nosub" else ""
    return ["V %s  F %s" % (format(r["V"], ","), format(r["F"], ",")), "Chamfer %.2f$\\times10^{-3}$%s" % (chamfer(r), dag)]


if a.pairs:
    rows = json.load(open(a.pairs))
    cells = []  # (row, col, record, title, subtitle)
    for i, p in enumerate(rows):
        cells.append((i, 0, p["unsimplified"], None, p["unsimplified"]["note"]))
        cells.append((i, 1, p["simplified"], None, p["simplified"]["note"]))
    nr, nc = len(rows), 2
else:
    runs = json.load(open(a.runs))
    runs = [r for r in runs if r.get("kind", "medial") in ((a.kind, "input") if a.kind == "surface" else ("medial",))]
    runs.sort(key=lambda r: r.get("kind") != "input")  # input shape first
    nc = a.ncols
    nr = (len(runs) + nc - 1) // nc
    cells = [(k // nc, k % nc, r, r["label"], None) for k, r in enumerate(runs)]

imgs = {}
box = None
for _, _, r, _, _ in cells:
    im = Image.open(os.path.join(a.img_dir, r["id"] + ".png")).convert("RGBA")
    imgs[r["id"]] = im
    bb = im.getchannel("A").point(lambda x: 255 if x > 8 else 0).getbbox()
    box = bb if box is None else (min(box[0], bb[0]), min(box[1], bb[1]), max(box[2], bb[2]), max(box[3], bb[3]))
W, H = next(iter(imgs.values())).size
box = (max(0, box[0] - a.pad), max(0, box[1] - a.pad), min(W, box[2] + a.pad), min(H, box[3] + a.pad))
pw, ph = box[2] - box[0], box[3] - box[1]

# explicit layout in inches: panel + caption block per cell, margins for row labels / headers / footnote
cell_w = 2.0 if not a.pairs else 2.6
panel_h = cell_w * ph / pw
cap_h = 0.62 if not a.pairs else 0.78
left = 0.0 if not a.pairs else 0.35
top = 0.0 if not a.pairs else 0.3
foot_lines = []
if any(r.get("flag") == "nosub" for _, _, r, _, _ in cells):
    foot_lines.append("$^\\dagger$ reconstructed without equal-area subdivision (the equal-area refine refuses the mesh: non-manifold or no faces).")
if a.note:
    foot_lines.append(a.note)
bar_h = (0.55 if (left + nc * cell_w) >= 8 else 0.72) if a.err_max else 0.0
fig_w = left + nc * cell_w
import textwrap
foot_lines = [w for t in foot_lines for w in textwrap.wrap(t, max(20, int(fig_w * 17)))]
foot = 0.07 + 0.2 * len(foot_lines) + bar_h
row_h = panel_h + cap_h
fig_h = top + nr * row_h + foot
fig = plt.figure(figsize=(fig_w, fig_h))
for (ri, ci, r, title, sub) in cells:
    x0 = (left + ci * cell_w) / fig_w
    y0 = 1 - (top + ri * row_h + panel_h) / fig_h
    ax = fig.add_axes([x0, y0, cell_w / fig_w, panel_h / fig_h])
    ax.axis("off")
    ax.imshow(imgs[r["id"]].crop(box))
    lines = ([title] if title else []) + ([sub] if sub else [])
    y = y0 - 0.06 / fig_h
    if title:
        fig.text(x0 + cell_w / fig_w / 2, y, title, ha="center", va="top", fontsize=8.5, fontweight="bold"); y -= 0.17 / fig_h
    if sub:
        fig.text(x0 + cell_w / fig_w / 2, y, sub, ha="center", va="top", fontsize=7.5, style="italic"); y -= 0.17 / fig_h
    for t in cap_lines(r):
        fig.text(x0 + cell_w / fig_w / 2, y, t, ha="center", va="top", fontsize=7.5); y -= 0.16 / fig_h
if a.pairs:
    for ci, h in enumerate(("Unsimplified", "Simplified")):
        fig.text((left + (ci + 0.5) * cell_w) / fig_w, 1 - 0.04 / fig_h, h, ha="center", va="top", fontsize=10, fontweight="bold")
    for ri, p in enumerate(rows):
        fig.text(0.16 / fig_w, 1 - (top + ri * row_h + panel_h / 2) / fig_h, p["label"], rotation=90, ha="center", va="center", fontsize=9, fontweight="bold")
for k, t in enumerate(foot_lines):
    fig.text(0.005, (foot - bar_h - 0.06 - 0.2 * k) / fig_h, t, fontsize=6.5, va="top")
if a.err_max:  # colour bar under the grid: same colormap as the renders (errcmap), clipped at err_max
    bw, bh = 4.2, 0.14
    bx0, by0 = (fig_w - bw) / 2, foot - 0.06 - bh
    cax = fig.add_axes([bx0 / fig_w, by0 / fig_h, bw / fig_w, bh / fig_h])
    cax.imshow(errcmap.lut(np.linspace(0, 1, 512))[None], aspect="auto", extent=[0, a.err_max * 1e3, 0, 1])
    cax.set_yticks([])
    cax.tick_params(labelsize=7, length=2)
    cax.set_xlabel(("reconstruction error: distance of the reconstructed surface to the input shape / bbox diagonal" + ("\n" if fig_w < 8 else "  ") + "($\\times10^{-3}$, clipped at %g)") % (a.err_max * 1e3), fontsize=7.5)
png, pdf = a.out + ".png", a.out + ".pdf"
fig.savefig(png, dpi=300)
fig.savefig(pdf, dpi=300)
print("wrote", png, pdf, "panel", (pw, ph), "grid", nr, "x", nc, "fig in", round(fig_w, 2), round(fig_h, 2))

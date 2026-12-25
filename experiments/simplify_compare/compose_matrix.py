#!/usr/bin/env python3
"""One shape page of the simplification comparison: rows = generators, columns = own mesh | Q-MAT | Structural MAT, plus Ours (and the input shape) in the first row.
usage: compose_matrix.py --sc SC --runs SC/figure/runs.json --img_dir PANELS --kind medial|surface --out PREFIX [--err_max 0.003] [--cd rel|l1]
All panels are cropped with one common box (same camera). Under each panel: V, F, Metro Chamfer (x1e-3, relative to the input bbox diagonal)."""
import argparse, json, os, sys, textwrap
import numpy as np
from PIL import Image
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
sys.path.insert(0, "/groups/czhang/axk230084/source/experiments/0093/figure")
import errcmap
ap = argparse.ArgumentParser()
for k in ("sc", "runs", "img_dir", "out"): ap.add_argument("--" + k, required=True)
ap.add_argument("--kind", choices=["medial", "surface"], required=True)
ap.add_argument("--err_max", type=float, default=None)
ap.add_argument("--cd", choices=["rel", "l1"], default="rel")
ap.add_argument("--pad", type=int, default=12)
a = ap.parse_args()
S = json.load(open(a.sc + "/shape.json")); inputs = json.load(open(a.sc + "/inputs.json"))
runs = [r for r in json.load(open(a.runs)) if r["kind"] in ((a.kind, "input") if a.kind == "surface" else ("medial",))]
by = {(r["gen"], r["variant"]): r for r in runs}
NAMES = dict(powercrust="Power Crust", voxel_ma="Voxel Cores", matfp="MATFP", mattopo="MATTopo", matstruct="MATStruct", vmas="VMAS", coverage_axis="Coverage Axis++",
             point2skeleton="Point2Skeleton", skeletonlearning="Neural Skeleton", qmdf="Q-MDF")
gens = [g for g in NAMES if g in inputs]
COLS = [("input", "Own mesh (densest result)"), ("qmat", "+ Q-MAT (to Ours' V)"), ("structmat", "+ Structural MAT (to Ours' V)")]
cells = []   # (row, col, record or None, blank text)
top = [by.get(("input", "input")), by.get(("ours", "ours"))] if a.kind == "surface" else [by.get(("ours", "ours"))]
for c, r in enumerate(top):
    if r: cells.append((0, c, r, None))
for i, g in enumerate(gens):
    st = inputs[g]["status"]
    for c, (v, _) in enumerate(COLS):
        r = by.get((g, v))
        txt = None if r else ({"no_reduction_needed": "not simplified:\nV <= target", "no_faces": "no faces: not simplified", "no_candidate": "no result"}.get(st, "no result") if v != "input" else "no result")
        cells.append((i + 1, c, r, txt))
imgs, box = {}, None
for _, _, r, _ in cells:
    if not r: continue
    im = Image.open(os.path.join(a.img_dir, r["id"] + ".png")).convert("RGBA"); imgs[r["id"]] = im
    bb = im.getchannel("A").point(lambda x: 255 if x > 8 else 0).getbbox(); box = bb if box is None else (min(box[0], bb[0]), min(box[1], bb[1]), max(box[2], bb[2]), max(box[3], bb[3]))
W, H = next(iter(imgs.values())).size
box = (max(0, box[0] - a.pad), max(0, box[1] - a.pad), min(W, box[2] + a.pad), min(H, box[3] + a.pad)); pw, ph = box[2] - box[0], box[3] - box[1]
cell_w, cap_h, left, head, hdr = 2.6, 0.62, 0.35, 0.34, 0.3
panel_h = cell_w * ph / pw; row_h = panel_h + cap_h; nr, nc = len(gens) + 1, 3
foot_lines = []
if any(r.get("flag") == "nosub" for _, _, r, _ in cells if r): foot_lines.append("$^\\dagger$ reconstructed without equal-area subdivision (the equal-area refine refuses the mesh: non-manifold or no faces).")
foot_lines.append("Q-MAT: the official Q-MAT, stage 2 on each generator's mesh. Structural MAT: stage 2 from a state built from that mesh by make_state.py (samples and surface regions from the unmodified generate stage; vertex sites assigned by contact points). "
                  "Results are renormalised to the input bbox (a diagnostic, not part of any method; Ours is already in the input frame). Chamfer = Metro, relative to the input bbox diagonal.")
fig_w = left + nc * cell_w
foot_lines = [w for t in foot_lines for w in textwrap.wrap(t, int(fig_w * 17))]
bar_h = 0.6 if a.err_max else 0.0; foot = 0.07 + 0.2 * len(foot_lines) + bar_h
fig_h = head + hdr + nr * row_h + foot
fig = plt.figure(figsize=(fig_w, fig_h))
def rowtop(ri): return head + ri * row_h + (hdr if ri > 0 else 0)
def chamfer(r): return (r["chamfer_rel"] if a.cd == "rel" else r["chamfer_l1"]) * 1e3
for ri, ci, r, txt in cells:
    x0 = (left + ci * cell_w) / fig_w; y0 = 1 - (rowtop(ri) + panel_h) / fig_h
    ax = fig.add_axes([x0, y0, cell_w / fig_w, panel_h / fig_h]); ax.axis("off")
    cx = x0 + cell_w / fig_w / 2
    if r is None:
        fig.text(cx, y0 + panel_h / fig_h / 2, txt, ha="center", va="center", fontsize=8, style="italic", color="0.45"); continue
    ax.imshow(imgs[r["id"]].crop(box)); y = y0 - 0.06 / fig_h
    if ri == 0:
        fig.text(cx, y, r["label"], ha="center", va="top", fontsize=8.5, fontweight="bold"); y -= 0.17 / fig_h
    lines = ["V %s  F %s" % (format(r["V"], ","), format(r["F"], ","))]
    if r.get("kind") != "input": lines.append("Chamfer %.2f$\\times10^{-3}$%s" % (chamfer(r), "$^\\dagger$" if r.get("flag") == "nosub" else ""))
    for t in lines: fig.text(cx, y, t, ha="center", va="top", fontsize=7.5); y -= 0.16 / fig_h
for ci, (_, h) in enumerate(COLS):
    fig.text((left + (ci + 0.5) * cell_w) / fig_w, 1 - (rowtop(1) - 0.04) / fig_h, h, ha="center", va="bottom", fontsize=9.5, fontweight="bold")
for i, g in enumerate(gens):
    fig.text(0.16 / fig_w, 1 - (rowtop(i + 1) + panel_h / 2) / fig_h, NAMES[g], rotation=90, ha="center", va="center", fontsize=9, fontweight="bold")
fig.text(0.005, 1 - 0.04 / fig_h, "%s  |  target %d V / %d F" % (S["name"].split("_")[0] + "_" + S["name"].split("_")[1], S["TV"], S["TF"]), ha="left", va="top", fontsize=10, fontweight="bold")
for k, t in enumerate(foot_lines): fig.text(0.005, (foot - bar_h - 0.06 - 0.2 * k) / fig_h, t, fontsize=6.5, va="top")
if a.err_max:
    bw, bh = 4.2, 0.14; bx0, by0 = (fig_w - bw) / 2, foot - 0.06 - bh
    cax = fig.add_axes([bx0 / fig_w, by0 / fig_h, bw / fig_w, bh / fig_h])
    cax.imshow(errcmap.lut(np.linspace(0, 1, 512))[None], aspect="auto", extent=[0, a.err_max * 1e3, 0, 1]); cax.set_yticks([]); cax.tick_params(labelsize=7, length=2)
    cax.set_xlabel("reconstruction error: distance of the reconstructed surface to the input shape / bbox diagonal ($\\times10^{-3}$, clipped at %g)" % (a.err_max * 1e3), fontsize=7)
fig.savefig(a.out + ".png", dpi=250); fig.savefig(a.out + ".pdf", dpi=250)
print("wrote", a.out, "grid", nr, "x", nc, "fig in", round(fig_w, 2), round(fig_h, 2))

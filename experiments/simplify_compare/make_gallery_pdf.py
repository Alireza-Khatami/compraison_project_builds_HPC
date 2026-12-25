#!/usr/bin/env python3
"""Three LaTeX galleries (one landscape page per shape) from the composed matrix pages of the simplification comparison. Run on the laptop after download_results.sh.
usage: make_gallery_pdf.py SRC_DIR OUT_DIR [KIND ...]     (KIND: medial recon recon_errmap; default all)
SRC_DIR/<shape>/figure/{gallery_medial,gallery_recon_errmap}.png and SRC_DIR/<shape>/figure_plain/gallery_recon.png -> OUT_DIR/gallery_<kind>.tex (+ img/). Build: pdflatex gallery_<kind>.tex (twice for the bookmarks)."""
import os, re, sys
from PIL import Image
src, out = sys.argv[1:3]; want = sys.argv[3:] or ["medial", "recon", "recon_errmap"]
shapes = sorted(d for d in os.listdir(src) if re.match(r"01_000\d{5}_V\d+_F\d+$", d))
os.makedirs(out + "/img", exist_ok=True)
KINDS = [("medial", "gallery_medial", "Simplification comparison: medial meshes"), ("recon", "gallery_recon", "Simplification comparison: reconstructions"),
         ("recon_errmap", "gallery_recon_errmap", "Simplification comparison: reconstruction error maps")]
for kind, stem, title in KINDS:
    if kind not in want: continue
    pages = []
    for s in shapes:
        sub = "figure_plain" if kind == "recon" else "figure"; p = f"{src}/{s}/{sub}/{stem}.png"; assert os.path.isfile(p), ("missing", p)
        im = Image.open(p).convert("RGB"); h = 3400
        if im.height > h: im = im.resize((round(im.width * h / im.height), h), Image.LANCZOS)
        q = f"img/{kind}_{s[:11]}.png"; im.save(f"{out}/{q}", optimize=True)
        m = re.match(r"(01_000\d{5})_V(\d+)_F(\d+)", s)
        pages.append(r"\pdfbookmark[0]{%s}{%s}" % (m.group(1).replace("_", "-"), m.group(1)) + "\n" +
                     r"\begin{center}\includegraphics[height=0.97\textheight,keepaspectratio]{%s}\end{center}" % q + "\n" + r"\newpage")
    doc = [r"\documentclass[10pt]{article}", r"\usepackage[portrait,margin=0.5cm]{geometry}", r"\usepackage{graphicx}", r"\usepackage[bookmarksopen]{hyperref}",
           r"\pagestyle{empty}", r"\setlength{\parindent}{0pt}", r"\begin{document}", r"\pdfbookmark[0]{%s}{top}" % title,
           r"{\Large\textbf{%s}}\par\vspace{2mm}\small %d CAD shapes, one page each. Rows: generators; columns: the generator's own densest mesh, Q-MAT and Structural MAT simplification to Ours' vertex count. Ours (the neural result) is the first panel. Same camera and lights on every panel.\newpage" % (title, len(shapes))]
    open(f"{out}/gallery_{kind}.tex", "w", newline="\n").write("\n".join(doc + pages + [r"\end{document}"]) + "\n")
print(len(shapes), "shapes ->", out)

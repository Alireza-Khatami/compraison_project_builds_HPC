"""Renormalise a MAT (.ma, dataset scaled_sf frame) so its sphere bounding box (centre +- radius) matches the input surface's bounding box:
ONE uniform scale s (centres and radii) + a shift, s taken from the input's longest axis, boxes centred on each other. Not part of any method.
usage: python renorm_ma.py IN.ma INPUT_scaled_sf.obj OUT.ma OUT.json"""
import json, sys
import numpy as np

src, mesh, out, outj = sys.argv[1:5]
L = open(src).read().split("\n")
nv, ne, nf = (int(x) for x in L[0].split())
V = np.array([[float(x) for x in l.split()[1:5]] for l in L[1:1 + nv]])
S = np.array([[float(x) for x in l.split()[1:4]] for l in open(mesh) if l.startswith("v ")])
P, r = V[:, :3], V[:, 3]
lo, hi = (P - r[:, None]).min(0), (P + r[:, None]).max(0)
tlo, thi = S.min(0), S.max(0)
k = int(np.argmax(thi - tlo))
s = float((thi - tlo)[k] / (hi - lo)[k])
t = (tlo + thi) / 2 - s * (lo + hi) / 2
P2, r2 = s * P + t, s * r
lo2, hi2 = (P2 - r2[:, None]).min(0), (P2 + r2[:, None]).max(0)
with open(out, "w") as f:
    f.write(L[0] + "\n")
    for p, rr in zip(P2, r2):
        f.write("v %.9g %.9g %.9g %.9g\n" % (p[0], p[1], p[2], rr))
    f.write("\n".join(l for l in L[1 + nv:] if l.strip()) + "\n")
info = dict(source=src, input=mesh, scale=s, shift=t.tolist(), axis_used=k, sphere_bbox_before=[lo.tolist(), hi.tolist()], sphere_bbox_after=[lo2.tolist(), hi2.tolist()],
            input_bbox=[tlo.tolist(), thi.tolist()], residual_lo=(lo2 - tlo).tolist(), residual_hi=(hi2 - thi).tolist(),
            ratio_before=((hi - lo) / (thi - tlo)).tolist(), note="uniform scale + shift of the whole MAT so the sphere bbox matches the input bbox; not part of the method")
json.dump(info, open(outj, "w"), indent=1)
print("scale %.6f shift %s | ratio before %s | residual lo %s hi %s" % (s, np.round(t, 4), np.round(info["ratio_before"], 5), np.round(lo2 - tlo, 5), np.round(hi2 - thi, 5)))

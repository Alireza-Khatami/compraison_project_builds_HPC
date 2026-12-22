"""usage: vc_to_ma.py vc_thinnedT.ma vol.mrc.json MESH.off OUT.ma
Voxel Cores writes the .ma in voxel index space (the volume was written with spacing 1). Map back:
x_model = origin + (idx + o)*pitch, r_model = r*pitch. The index offset o (0 or +-0.5, voxel centre vs corner) is chosen
by comparing sphere radius with the distance from the centre to the mesh (the ball must touch the surface); all three are logged."""
import sys, json, numpy as np, trimesh
ma, js, mesh, out = sys.argv[1:5]
J = json.load(open(js)); pitch = J["pitch"]; origin = np.array(J["origin"])
L = open(ma).read().split("\n")
nv, ne, nf = map(int, L[0].split())
rows = [l.split() for l in L[1:] if l.strip()]
V = np.array([[float(x) for x in r[1:5]] for r in rows if r[0] == "v"])
rest = [l for l in L[1:] if l.strip() and not l.startswith("v ")]
m = trimesh.load(mesh, process=False)
best = None
for o in (0.0, 0.5, -0.5):
    C = origin + (V[:, :3] + o) * pitch
    d = np.abs(trimesh.proximity.closest_point(m, C)[1] - V[:, 3] * pitch)
    print("offset %+.1f voxel: median |dist-r| = %.3f (%.2f voxels), 90%% = %.3f" % (o, np.median(d), np.median(d) / pitch, np.percentile(d, 90)))
    if best is None or np.median(d) < best[0]: best = (np.median(d), o)
o = best[1]
C = origin + (V[:, :3] + o) * pitch
inside = m.contains(C)
print("chosen offset", o, "| centres inside mesh: %d / %d" % (inside.sum(), len(C)))
with open(out, "w") as f:
    f.write("%d %d %d\n" % (nv, ne, nf))
    for c, r in zip(C, V[:, 3] * pitch): f.write("v %.9g %.9g %.9g %.9g\n" % (c[0], c[1], c[2], r))
    f.write("\n".join(rest) + "\n")

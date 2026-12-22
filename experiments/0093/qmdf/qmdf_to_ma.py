# Q-MDF mesh (.ply, unit-box frame: bbox centred, max extent 1) -> .ma in the input frame. The method outputs no radii: r = distance to the input surface (added here).
# usage: qmdf.ply input.obj out.ma
import sys, numpy as np, trimesh
ply, inp, out = sys.argv[1:4]
m = trimesh.load(inp, process=False); c = (m.bounds[0] + m.bounds[1]) / 2; s = float((m.bounds[1] - m.bounds[0]).max())
q = trimesh.load(ply, process=False)
V = np.asarray(q.vertices) * s + c; F = np.asarray(q.faces)
_, d, _ = trimesh.proximity.closest_point(m, V)
E = sorted({tuple(sorted((int(t[a]), int(t[(a + 1) % 3])))) for t in F for a in range(3)})
with open(out, 'w') as f:
    f.write('%d %d %d\n' % (len(V), len(E), len(F)))
    for p, r in zip(V, d): f.write('v %.9g %.9g %.9g %.9g\n' % (p[0], p[1], p[2], r))
    for e in E: f.write('e %d %d\n' % e)
    for t in F: f.write('f %d %d %d\n' % tuple(int(a) for a in t))
print(len(V), len(E), len(F), 'bounds', V.min(0), V.max(0), 'r', d.min(), d.max())

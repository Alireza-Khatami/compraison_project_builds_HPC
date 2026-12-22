# SkeletonLearning obj (v, l, f) -> .ma. No radii in the method's output: r = distance from the vertex to the input surface (added here). usage: skel.obj mesh.obj out.ma
import sys, numpy as np, trimesh
src, mesh, out = sys.argv[1:4]
V, E, F = [], [], []
for l in open(src):
    p = l.split()
    if not p: continue
    if p[0] == 'v': V.append([float(a) for a in p[1:4]])
    elif p[0] == 'l': E.append([int(a) - 1 for a in p[1:3]])
    elif p[0] == 'f': F.append([int(a.split('/')[0]) - 1 for a in p[1:4]])
V = np.array(V); m = trimesh.load(mesh, process=False)
_, d, _ = trimesh.proximity.closest_point(m, V)
with open(out, 'w') as f:
    f.write('%d %d %d\n' % (len(V), len(E), len(F)))
    for q, r in zip(V, d): f.write('v %.9g %.9g %.9g %.9g\n' % (q[0], q[1], q[2], r))
    for e in E: f.write('e %d %d\n' % tuple(e))
    for t in F: f.write('f %d %d %d\n' % tuple(t))
print(len(V), len(E), len(F), 'bounds', V.min(0), V.max(0), 'r', d.min(), d.max())

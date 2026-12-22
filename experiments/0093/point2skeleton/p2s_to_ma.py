# Point2Skeleton outputs (<id>_center.off, _sphere.obj, _skel_face.obj, _skel_edge.obj) -> .ma (normalised frame). usage: resdir id out.ma
import sys, numpy as np
d, i, out = sys.argv[1:4]
C = [l.split() for l in open('%s/%s_center.off' % (d, i)).read().strip().split('\n')]
n = int(C[1][0]); c = np.array([[float(a) for a in l[:3]] for l in C[2:2 + n]])
sv = np.array([[float(a) for a in l.split()[1:4]] for l in open('%s/%s_sphere.obj' % (d, i)) if l.startswith('v ')])
k = len(sv) // n; r = np.array([np.linalg.norm(sv[j * k:(j + 1) * k] - c[j], axis=1).mean() for j in range(n)])
F = [[int(a) - 1 for a in l.split()[1:4]] for l in open('%s/%s_skel_face.obj' % (d, i)) if l.startswith('f ')]
E = [[int(a) - 1 for a in l.split()[1:3]] for l in open('%s/%s_skel_edge.obj' % (d, i)) if l.startswith('l ')]
# .ma edges = standalone links + every face edge (Q-MAT convention)
E = sorted({tuple(sorted(e)) for e in E} | {tuple(sorted((t[a], t[(a + 1) % 3]))) for t in F for a in range(3)})
with open(out, 'w') as f:
    f.write('%d %d %d\n' % (n, len(E), len(F)))
    for q, rr in zip(c, r): f.write('v %.9g %.9g %.9g %.9g\n' % (q[0], q[1], q[2], rr))
    for e in E: f.write('e %d %d\n' % tuple(e))
    for t in F: f.write('f %d %d %d\n' % tuple(t))
print(n, len(E), len(F), 'r', r.min(), r.max())

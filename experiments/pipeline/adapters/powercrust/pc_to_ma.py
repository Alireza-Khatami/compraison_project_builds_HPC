"""usage: pc_to_ma.py poleinfo OUT.ma   -- power shape of the inner poles -> Q-MAT .ma
poleinfo (powercrust output): header 'np ne', np lines 'x y z sqradius label d' (label 2 = inner, 1 = outer),
then the power shape lines '2 i j' (edges) and '3 i j k' (triangles). Keep inner poles, edges/triangles whose vertices
are all inner; radius = sqrt(sqradius). Prints nV nE nF."""
import sys, numpy as np
L = open(sys.argv[1]).read().split("\n")
np_, ne = map(int, L[0].split()[:2])
P = np.array([[float(x) for x in l.split()] for l in L[1:1 + np_]])
inner = P[:, 4] == 2
idx = -np.ones(np_, int); idx[inner] = np.arange(inner.sum())
E, F = set(), []
for l in L[1 + np_:]:
    t = l.split()
    if not t: continue
    k = int(t[0]); v = [int(x) for x in t[1:1 + k]]
    if not all(inner[i] for i in v): continue
    v = [int(idx[i]) for i in v]
    if k == 2: E.add(tuple(sorted(v)))
    elif k == 3: F.append(v)
for f in F:
    for a, b in ((0, 1), (1, 2), (0, 2)): E.add(tuple(sorted((f[a], f[b]))))
V = P[inner]
with open(sys.argv[2], "w") as o:
    o.write("%d %d %d\n" % (len(V), len(E), len(F)))
    for p in V: o.write("v %.9g %.9g %.9g %.9g\n" % (p[0], p[1], p[2], np.sqrt(p[3])))
    for e in sorted(E): o.write("e %d %d\n" % e)
    for f in F: o.write("f %d %d %d\n" % tuple(f))
print(len(V), len(E), len(F))

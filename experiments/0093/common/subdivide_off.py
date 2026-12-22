"""usage: subdivide_off.py IN.off OUT.off K -- K midpoint subdivisions (same surface, 4x faces each)."""
import sys, trimesh
m = trimesh.load(sys.argv[1], process=False)
for _ in range(int(sys.argv[3])): m = m.subdivide()
v, f = m.vertices, m.faces
with open(sys.argv[2], "w") as o:
    o.write("OFF\n%d %d 0\n" % (len(v), len(f)))
    for p in v: o.write("%.9g %.9g %.9g\n" % tuple(p))
    for t in f: o.write("3 %d %d %d\n" % tuple(t))
print(len(v), len(f), m.is_watertight)

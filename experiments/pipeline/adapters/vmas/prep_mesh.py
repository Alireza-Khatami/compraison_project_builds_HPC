"""usage: prep_mesh.py SHAPE_JSON OUT.off MIN_FACES -- input_obj midpoint-subdivided until it has >= MIN_FACES faces (same surface, input frame)."""
import json, sys
import trimesh
sh = json.load(open(sys.argv[1])); out = sys.argv[2]; minf = int(sys.argv[3])
m = trimesh.load(sh["input_obj"], process=False)
k = 0
while len(m.faces) < minf:
    m = m.subdivide(); k += 1
with open(out, "w") as o:
    o.write("OFF\n%d %d 0\n" % (len(m.vertices), len(m.faces)))
    for p in m.vertices: o.write("%.9g %.9g %.9g\n" % tuple(p))
    for t in m.faces: o.write("3 %d %d %d\n" % tuple(t))
print("subdivisions", k, "V", len(m.vertices), "F", len(m.faces), "watertight", m.is_watertight)

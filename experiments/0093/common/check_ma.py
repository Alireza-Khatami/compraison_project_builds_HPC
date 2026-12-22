"""usage: check_ma.py RESULT.ma MESH.off  -- adds geometry sanity numbers (centres inside the mesh, ball touches surface)."""
import sys, json, numpy as np, trimesh
ma, mesh = sys.argv[1:3]
L = open(ma).read().split("\n")
V = np.array([[float(x) for x in l.split()[1:5]] for l in L[1:] if l.startswith("v ")])
m = trimesh.load(mesh, process=False)
ins = m.contains(V[:, :3])
d = trimesh.proximity.closest_point(m, V[:, :3])[1]
rel = np.abs(d - V[:, 3]) / np.maximum(V[:, 3], 1e-9)
out = {"centres_inside": int(ins.sum()), "n": len(V), "radius_gt_surface_dist_5pct": int((V[:, 3] > d * 1.05).sum()),
       "median_rel_|dist-r|": float(np.median(rel)), "p90_rel_|dist-r|": float(np.percentile(rel, 90))}
print(ma.split("/")[-2] + "/" + ma.split("/")[-1], json.dumps(out))
js = ma[:-3] + ".json"
try:
    j = json.load(open(js)); j["geometry_checks"] = out; json.dump(j, open(js, "w"), indent=1)
except Exception as e: print("json not updated", e)

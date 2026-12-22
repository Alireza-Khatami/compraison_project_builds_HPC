"""Per-vertex error of a reconstruction: distance of each vertex to the original surface (exact point-to-triangle, trimesh),
divided by the original bbox diagonal. Saves ERR_DIR/<id>.npy (float32, same vertex order as the obj) + <id>.json stats.
usage: python compute_err.py --runs runs.json --gt original_ds.obj --out ERR_DIR --index K   (K indexes the surface-kind runs)"""
import argparse, json, os
import numpy as np, trimesh

ap = argparse.ArgumentParser()
ap.add_argument("--runs", required=True)
ap.add_argument("--gt", required=True)
ap.add_argument("--out", required=True)
ap.add_argument("--index", type=int, required=True)
a = ap.parse_args()


def read_v(p):
    out = []
    with open(p) as f:
        for ln in f:
            if ln.startswith("v "):
                out.append([float(x) for x in ln.split()[1:4]])
    return np.asarray(out, dtype=np.float64)


r = [x for x in json.load(open(a.runs)) if x.get("kind") == "surface"][a.index]
gt = trimesh.load(a.gt, process=False)
diag = float(np.linalg.norm(gt.bounds[1] - gt.bounds[0]))
P = read_v(r["mesh"])
pq = trimesh.proximity.ProximityQuery(gt)
d = np.concatenate([pq.on_surface(P[i:i + 200000])[1] for i in range(0, len(P), 200000)])
e = (d / diag).astype("<f4")
assert len(e) == len(P) and np.isfinite(e).all()
os.makedirs(a.out, exist_ok=True)
np.save(os.path.join(a.out, r["id"] + ".npy"), e)
st = dict(id=r["id"], n=len(e), diag=diag, mean=float(e.mean()), median=float(np.median(e)), p95=float(np.percentile(e, 95)), p99=float(np.percentile(e, 99)), max=float(e.max()))
json.dump(st, open(os.path.join(a.out, r["id"] + ".json"), "w"), indent=1)
print(st)

"""Sanity/quality check of result*.ma files of the MAT methods on one shape.
usage: eval_results.py MESH.obj ROOT OUT_PREFIX   (ROOT/<method>/result*.ma)"""
import sys, json, glob, os
import numpy as np, trimesh
from scipy.spatial import cKDTree

mesh_path, root, out = sys.argv[1:4]
mesh = trimesh.load(mesh_path, process=False)
diag = float(np.linalg.norm(mesh.bounds[1] - mesh.bounds[0]))
rng = np.random.default_rng(0)
S = mesh.sample(400000)
tree = cKDTree(S)

def read_ma(p):
    L = [l.split() for l in open(p) if l.strip()]
    nv, ne, nf = map(int, L[0][:3])
    assert len(L) == 1 + nv + ne + nf, f"{p}: line count {len(L)} != {1+nv+ne+nf}"
    V = np.array([[float(x) for x in l[1:5]] for l in L[1:1 + nv]]).reshape(nv, 4)
    E = np.array([[int(x) for x in l[1:3]] for l in L[1 + nv:1 + nv + ne]], dtype=int).reshape(ne, 2)
    F = np.array([[int(x) for x in l[1:4]] for l in L[1 + nv + ne:]], dtype=int).reshape(nf, 3)
    return V, E, F

def inside(P, mesh):
    T = mesh.triangles
    v0, e1, e2 = T[:, 0], T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]
    votes = np.zeros(len(P), int)
    for d in ([0.5773, 0.5774, 0.5775], [-0.3, 0.8, 0.5], [0.7, -0.2, -0.6]):
        d = np.array(d) / np.linalg.norm(d)
        h = np.cross(d, e2); a = (e1 * h).sum(1)
        ok = np.abs(a) > 1e-14
        cnt = np.zeros(len(P), int)
        for i, p in enumerate(P):
            s_ = p - v0; u = (s_ * h).sum(1) / np.where(ok, a, 1)
            q = np.cross(s_, e1); v = (d * q).sum(1) / np.where(ok, a, 1)
            t = (e2 * q).sum(1) / np.where(ok, a, 1)
            cnt[i] = (ok & (u >= 0) & (v >= 0) & (u + v <= 1) & (t > 1e-12)).sum()
        votes += cnt % 2
    return votes >= 2

rows = []
for p in sorted(glob.glob(os.path.join(root, '*', 'result*.ma')) + glob.glob(os.path.join(root, '*', 'final', 'result*.ma'))):
    m = os.path.basename(os.path.dirname(p) if not p.split(os.sep)[-2]=='final' else os.path.dirname(os.path.dirname(p))) + ':' + os.path.basename(p)[:-3]
    r = {'run': m, 'file': p}
    try:
        V, E, F = read_ma(p)
        c, rad = V[:, :3], V[:, 3]
        r.update(n_vertices=len(V), n_edges=len(E), n_faces=len(F))
        r['finite'] = bool(np.isfinite(V).all())
        r['index_ok'] = bool((E.min(initial=0) >= 0) and (E.max(initial=-1) < len(V)) and (F.min(initial=0) >= 0) and (F.max(initial=-1) < len(V)))
        r['radius_min'] = float(rad.min()); r['radius_max'] = float(rad.max())
        r['radius_nonpositive'] = int((rad <= 0).sum())
        r['inside_frac'] = float(inside(c, mesh).mean())
        d, _ = tree.query(c)                       # centre -> surface
        te = np.abs(d - rad) / diag
        r['tangent_err_median'] = float(np.median(te)); r['tangent_err_p95'] = float(np.percentile(te, 95)); r['tangent_err_max'] = float(te.max())
        # surface sample -> nearest sphere boundary
        ct = cKDTree(c)
        k = min(len(c), 16)
        dd, ii = ct.query(S[::4], k=k)
        env = np.abs(dd - rad[ii]).min(axis=1) / diag
        r['surf_to_spheres_mean'] = float(env.mean()); r['surf_to_spheres_p99'] = float(np.percentile(env, 99)); r['surf_to_spheres_max'] = float(env.max())
        r['ok'] = r['finite'] and r['index_ok'] and r['radius_nonpositive'] == 0
    except Exception as e:
        r['ok'] = False; r['error'] = repr(e)
    rows.append(r)
    print(json.dumps(r), flush=True)
json.dump({'mesh': mesh_path, 'bbox_diag': diag, 'rows': rows}, open(out + '.json', 'w'), indent=1)
with open(out + '.md', 'w') as f:
    f.write('| run | V | E | F | ok | inside | tangent err med / p95 | surface->spheres mean / p99 |\n|---|---|---|---|---|---|---|---|\n')
    for r in rows:
        if 'n_vertices' not in r: f.write(f"| {r['run']} | - | - | - | FAIL {r.get('error','')} | | | |\n"); continue
        f.write(f"| {r['run']} | {r['n_vertices']} | {r['n_edges']} | {r['n_faces']} | {r['ok']} | {r['inside_frac']:.3f} | {r['tangent_err_median']:.2e} / {r['tangent_err_p95']:.2e} | {r['surf_to_spheres_mean']:.2e} / {r['surf_to_spheres_p99']:.2e} |\n")

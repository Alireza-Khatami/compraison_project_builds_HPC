"""usage: finalize_ma.py RESULT.ma OUTDIR/result.json method 'command' 'input' 'notes' [jobids]
Validates a Q-MAT-format .ma (counts, NaN, radii, index range) and writes result.json."""
import sys, json, numpy as np
ma, js, method, cmd, inp, notes = sys.argv[1:7]
jobs = sys.argv[7] if len(sys.argv) > 7 else ""
L = open(ma).read().split("\n")
nv, ne, nf = map(int, L[0].split())
rows = [l.split() for l in L[1:] if l.strip()]
V = np.array([[float(x) for x in r[1:5]] for r in rows if r[0] == "v"])
E = np.array([[int(x) for x in r[1:3]] for r in rows if r[0] == "e"])
F = np.array([[int(x) for x in r[1:4]] for r in rows if r[0] == "f"])
ok = (len(V) == nv and len(E) == ne and len(F) == nf)
chk = {"counts_match_header": bool(ok), "nan": bool(np.isnan(V).any()),
       "min_radius": float(V[:, 3].min()), "max_radius": float(V[:, 3].max()),
       "idx_ok": bool((len(E) == 0 or (E.min() >= 0 and E.max() < nv)) and (len(F) == 0 or (F.min() >= 0 and F.max() < nv))),
       "bbox_min": V[:, :3].min(0).tolist(), "bbox_max": V[:, :3].max(0).tolist()}
json.dump({"method": method, "ok": bool(ok and not chk["nan"] and chk["idx_ok"]), "n_vertices": nv, "n_edges": ne, "n_faces": nf,
           "params": cmd, "input": inp, "notes": notes, "jobs": jobs, "checks": chk, "result_ma": ma}, open(js, "w"), indent=1)
print(json.dumps({k: chk[k] for k in chk}), nv, ne, nf)

# usage: write_json.py result.ma input.obj shape.json params notes -> result.json next to the .ma (+ geometry_checks)
import sys, json, subprocess, os
ma, inp, sj, params, notes = sys.argv[1:6]
nv, ne, nf = map(int, open(ma).readline().split())
if nv <= 0: raise SystemExit("empty .ma")
j = {"ok": True, "n_vertices": nv, "n_edges": ne, "n_faces": nf, "input": inp, "TV": json.load(open(sj))["TV"], "params": params, "notes": notes}
json.dump(j, open(ma[:-3] + ".json", "w"), indent=1)
r = subprocess.run([sys.executable, "/groups/czhang/axk230084/source/experiments/0093/common/check_ma.py", ma, inp], capture_output=True, text=True)
print(r.stdout, r.stderr)
if r.returncode: raise SystemExit("check_ma failed")

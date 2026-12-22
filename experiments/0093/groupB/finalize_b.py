#!/usr/bin/env python3
"""Group B: convert a method's .ma output to the dataset frame (scaled_sf.obj frame), write <name>.ma + <name>.json.
usage: finalize_b.py --method M --ma IN.ma --out DIR --frame tool1000|matfp10|none --cmd "..." [--notes ...] [--jobs ...] [--result-name result]
Frames (derived from the input files, nothing hardcoded):
  tool1000: MATTopo/MATStruct normalise the tet vertices to [0,1000] by (v-bbmin)*1000/maxside (libmat load_tet).
            Inverse back to the _sf.obj frame, then the affine _sf.obj -> _scaled_sf.obj frame (dataset frame).
  matfp10 : MATFP_PRE normalises by (p-center)/(maxext/10); inverse uses the bbox of the PRE input (scaled_sf.obj).
"""
import argparse, json, math, os, random
IN = "/groups/czhang/axk230084/NQMAT/experiments/mat_methods_0093_20261221/input"
N = "01_00040093_6f8f50d16c8a4ef7abda5aea_trimesh_000"
def read_obj(p):
    V, F = [], []
    for l in open(p):
        t = l.split()
        if not t: continue
        if t[0] == "v": V.append([float(x) for x in t[1:4]])
        elif t[0] == "f": F.append([int(x.split("/")[0]) - 1 for x in t[1:4]])
    return V, F
def bbox(V): return [min(v[i] for v in V) for i in range(3)], [max(v[i] for v in V) for i in range(3)]
def read_ma(p):
    L = open(p).read().split("\n"); nv, ne, nf = [int(x) for x in L[0].split()[:3]]
    V, E, F = [], [], []
    for l in L[1:]:
        t = l.split()
        if not t: continue
        if t[0] == "v": V.append([float(x) for x in t[1:5]])
        elif t[0] == "e": E.append([int(x) for x in t[1:3]])
        elif t[0] == "f": F.append([int(x) for x in t[1:4]])
    return (nv, ne, nf), V, E, F
def inside(p, V, F, dirs):
    votes = 0
    for d in dirs:
        c = 0
        for f in F:
            a, b, cc = V[f[0]], V[f[1]], V[f[2]]
            e1 = [b[i]-a[i] for i in range(3)]; e2 = [cc[i]-a[i] for i in range(3)]
            h = [d[1]*e2[2]-d[2]*e2[1], d[2]*e2[0]-d[0]*e2[2], d[0]*e2[1]-d[1]*e2[0]]
            det = sum(e1[i]*h[i] for i in range(3))
            if abs(det) < 1e-14: continue
            s = [p[i]-a[i] for i in range(3)]; u = sum(s[i]*h[i] for i in range(3))/det
            if u < 0 or u > 1: continue
            q = [s[1]*e1[2]-s[2]*e1[1], s[2]*e1[0]-s[0]*e1[2], s[0]*e1[1]-s[1]*e1[0]]
            v = sum(d[i]*q[i] for i in range(3))/det
            if v < 0 or u+v > 1: continue
            if sum(e2[i]*q[i] for i in range(3))/det > 0: c += 1
        votes += c % 2
    return votes*2 > len(dirs)
ap = argparse.ArgumentParser()
ap.add_argument("--method", required=True); ap.add_argument("--ma", required=True); ap.add_argument("--out", required=True)
ap.add_argument("--frame", required=True, choices=["tool1000", "matfp10", "none"])
ap.add_argument("--cmd", default=""); ap.add_argument("--notes", default=""); ap.add_argument("--jobs", default="")
ap.add_argument("--result-name", default="result")
a = ap.parse_args()
(nv, ne, nf), V, E, F = read_ma(a.ma)
dsV, dsF = read_obj(f"{IN}/{N}_scaled_sf.obj"); dmin, dmax = bbox(dsV)
if a.frame == "tool1000":
    sfV, _ = read_obj(f"{IN}/{N}.obj__sf.obj"); smin, smax = bbox(sfV)
    ext = [smax[i]-smin[i] for i in range(3)]; maxside = max(ext)
    ratio = [(dmax[i]-dmin[i])/ext[i] for i in range(3)]
    assert max(ratio)-min(ratio) < 1e-4*ratio[0], ratio
    s = ratio[0]
    def tf(p):
        q = [smin[i] + p[i]*maxside/1000.0 for i in range(3)]
        return [dmin[i] + (q[i]-smin[i])*s for i in range(3)]
    rs = maxside/1000.0*s
elif a.frame == "matfp10":
    ctr = [(dmin[i]+dmax[i])/2 for i in range(3)]; size = max(dmax[i]-dmin[i] for i in range(3))/10.0
    def tf(p): return [p[i]*size + ctr[i] for i in range(3)]
    rs = size
else:
    def tf(p): return p
    rs = 1.0
W = [tf(v[:3]) + [v[3]*rs] for v in V]
os.makedirs(a.out, exist_ok=True)
with open(f"{a.out}/{a.result_name}.ma", "w") as f:
    f.write(f"{nv} {ne} {nf}\n")
    for w in W: f.write("v %.9g %.9g %.9g %.9g\n" % tuple(w))
    for e in E: f.write("e %d %d\n" % tuple(e))
    for t in F: f.write("f %d %d %d\n" % tuple(t))
bad = sum(1 for w in W if any(math.isnan(x) or math.isinf(x) for x in w))
rneg = sum(1 for w in W if w[3] <= 0)
wmin, wmax = bbox([w[:3] for w in W])
random.seed(0); dirs = []
for _ in range(3):
    d = [random.gauss(0, 1) for _ in range(3)]; n = math.sqrt(sum(x*x for x in d)); dirs.append([x/n for x in d])
outs = [w for w in W if not inside(w[:3], dsV, dsF, dirs)]
out_c = len(outs)
out_big = sum(1 for w in outs if w[3] > 1e-3)
out_rmax = max([w[3] for w in outs], default=0.0)
res = dict(method=a.method, ok=(bad == 0 and nv > 0), n_vertices=nv, n_edges=ne, n_faces=nf,
           n_vertices_used_by_faces=len(set(i for t in F for i in t)), params=a.cmd,
           input=f"{IN}/{N}_scaled_sf.obj (298 v / 592 f)",
           frame="dataset frame = scaled_sf.obj frame (bbox [%.3f,%.3f]x[%.3f,%.3f]x[%.3f,%.3f])" % (dmin[0], dmax[0], dmin[1], dmax[1], dmin[2], dmax[2]),
           converted_from=a.frame, notes=a.notes, jobs=a.jobs, source_ma=a.ma,
           checks=dict(nan_or_inf=bad, nonpositive_radius=rneg, centres_outside_input_mesh=out_c, centres_outside_with_radius_over_0p001=out_big, max_radius_of_outside_centres=out_rmax, centre_bbox=[wmin, wmax]))
json.dump(res, open(f"{a.out}/{a.result_name}.json", "w"), indent=1)
print(json.dumps(res, indent=1))

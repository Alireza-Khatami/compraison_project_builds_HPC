# Same calls as SkeletonLearning/main.py; only delta/time_limit/seed come from the command line. Run from the SkeletonLearning dir.
import sys, time, numpy as np, torch
from io3d import to_obj
from geometry import sample_mesh
from build_neural_skeleton import build_neural_skeleton
inp, out, delta = sys.argv[1], sys.argv[2], float(sys.argv[3])
tl = float(sys.argv[4]) if len(sys.argv) > 4 else 100
np.random.seed(0); torch.manual_seed(0)
t = time.time()
pc, nc, M = sample_mesh(inp, 100000)
v, e, f, net, skpts, upts = build_neural_skeleton(pc, nc, tv=True, activation="Sine", npl=64, dep=6, hints=10000, delta=delta, time_limit=tl)
to_obj(v * M, out, lines=e, tri=f)
print("M", M, "delta", delta, "n_vertices", len(v), "n_edges", len(e), "n_tri", len(f), "time", time.time() - t)

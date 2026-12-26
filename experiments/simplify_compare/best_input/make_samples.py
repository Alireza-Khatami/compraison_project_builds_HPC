"""usage: make_samples.py INPUT_OBJ COUNT OUT.xyz SEED -- COUNT blue-noise surface samples of the input mesh (trimesh sample_surface_even), x y z per line, same frame as the mesh."""
import sys, numpy as np, trimesh
obj, n, out, seed = sys.argv[1], int(sys.argv[2]), sys.argv[3], int(sys.argv[4])
m = trimesh.load(obj, process=False, force="mesh")
P, _ = trimesh.sample.sample_surface_even(m, n, seed=seed)
assert len(P) >= 0.9 * n, ("sampler returned far fewer points than asked", len(P), n)
np.savetxt(out, P, fmt="%.6f")
print("samples", len(P), "of", n, "bbox", P.min(0).tolist(), P.max(0).tolist(), "mesh bbox", m.bounds.tolist())

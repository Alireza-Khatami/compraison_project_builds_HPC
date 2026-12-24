"""Are two state files' Voronoi faces the same set (only the order differs)? usage: diag_faces.py A.state B.state"""
import sys
sys.path.insert(0, sys.argv[0].rsplit("/", 1)[0]); sys.argv_backup = sys.argv
import importlib.util, numpy as np
src = open(sys.argv[0].rsplit("/", 1)[0] + "/state_diff.py").read().split("a, b = read(sys.argv[1])")[0]
ns = {}; exec(src, ns)
a, b = ns["read"](sys.argv[1]), ns["read"](sys.argv[2])
def canon(d):   # one row per triangle: its sorted vertex ids + its site pair
    f = np.sort(d["F"], axis=1); fs = d["face_sites"]
    m = np.hstack([f, fs]); return m[np.lexsort(m.T[::-1])]
ca, cb = canon(a), canon(b)
print("faces:", len(ca), len(cb), "| same multiset of (sorted triangle, site pair):", np.array_equal(ca, cb))
fa = np.sort(a["F"], axis=1); fb = np.sort(b["F"], axis=1)
print("same multiset of sorted triangles only:", np.array_equal(fa[np.lexsort(fa.T[::-1])], fb[np.lexsort(fb.T[::-1])]))

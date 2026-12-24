"""state_diff.py A.state B.state : compare two Structural MAT split state files section by section (exact bytes, then order-independent).
Format = split_state::write in patches/structural_mat/make_split_patch.py."""
import struct, sys
import numpy as np

def read(path):
    b = open(path, "rb").read(); o = 0
    def take(fmt):
        nonlocal o
        v = struct.unpack_from(fmt, b, o); o += struct.calcsize(fmt); return v if len(v) > 1 else v[0]
    def arr(dt, n):
        nonlocal o
        a = np.frombuffer(b, dtype=dt, count=n, offset=o); o += a.nbytes; return a
    assert b[:8] == b"SMATST01", "bad magic"; o = 8
    d = {"input_hash": take("<Q")}
    d["gen"] = (take("<i"), take("<B"), take("<B"), round(take("<f"), 4), take("<B"))
    def mat(dt):
        r, c = take("<qq"); return arr(dt, r * c).reshape((r, c), order="F")
    d["V"] = mat("<f8"); d["F"] = mat("<i4")
    n = take("<Q"); d["face_sites"] = arr("<i4", 2 * n).reshape(n, 2)
    n = take("<Q"); d["vertex_sites"] = arr("<i4", 4 * n).reshape(n, 4)
    nr = take("<Q"); cnt = []; pts = []
    for _ in range(nr):
        nb = take("<Q"); row = []
        for _ in range(nb):
            nv = take("<Q"); row.append(nv); pts.append(arr("<f8", 3 * nv).reshape(nv, 3))
        cnt.append(row)
    d["regions_shape"] = np.array([len(c) for c in cnt]); d["regions_sizes"] = np.array([x for c in cnt for x in c])
    d["regions_pts"] = np.concatenate(pts) if pts else np.zeros((0, 3))
    n = take("<Q"); d["samples"] = arr("<f8", 3 * n).reshape(n, 3)
    n = take("<Q"); d["flags"] = arr("<i4", n)
    assert take("<Q") == 0x454E44454E44 and o == len(b), "end marker / trailing bytes"
    return d

def lex(a):
    a = a.reshape(-1, 1) if a.ndim == 1 else a
    return a[np.lexsort(a.T[::-1])]

a, b = read(sys.argv[1]), read(sys.argv[2])
print("input hash equal:", a["input_hash"] == b["input_hash"], "| generation params equal:", a["gen"] == b["gen"])
for k in ["samples", "regions_shape", "regions_sizes", "regions_pts", "V", "F", "vertex_sites", "face_sites", "flags"]:
    x, y = a[k], b[k]
    if x.shape != y.shape:
        print("%-14s SHAPE DIFFERS %s vs %s" % (k, x.shape, y.shape)); continue
    eq = np.array_equal(x, y)
    extra = ""
    if not eq and x.dtype.kind == "f":
        extra = "max|d|=%.3g; same set when sorted: %s" % (np.abs(x - y).max(), np.array_equal(lex(x), lex(y)))
    elif not eq:
        extra = "%d entries differ" % int((x != y).sum())
    print("%-14s %s  %s" % (k, "IDENTICAL" if eq else "DIFFERENT", extra))

# Numbering-independent view. Vertices are matched by their coordinates; every Delaunay edge (unordered site pair) owns one Voronoi polygon,
# whose vertex set is a property of the diagram (the fan triangulation of the polygon, the face order and the vertex numbering are not).
Va, Vb = a["V"], b["V"]
uniq, inv = np.unique(np.vstack([Va, Vb]), axis=0, return_inverse=True)
ia, ib = inv[:len(Va)], inv[len(Va):]
print("%-14s %s" % ("vertex set", "IDENTICAL as a set (coordinates)" if np.array_equal(np.sort(ia), np.sort(ib)) and len(np.unique(ia)) == len(ia) else "DIFFERENT"))
def vsites(ids, d):
    t = np.sort(d["vertex_sites"].astype(np.int64), axis=1); m = np.hstack([ids[:, None], t]); return m[np.lexsort(m.T[::-1])]
print("%-14s %s" % ("(vertex, sites)", "IDENTICAL" if np.array_equal(vsites(ia, a), vsites(ib, b)) else "DIFFERENT"))
def polygons(d, ids):
    f, fs = ids[d["F"]].astype(np.int64), np.sort(d["face_sites"].astype(np.int64), axis=1)
    key = fs[:, 0] * (int(fs.max()) + 1) + fs[:, 1]
    return np.unique(np.concatenate([np.stack([key, f[:, c]], 1) for c in range(3)]), axis=0)
pa, pb = polygons(a, ia), polygons(b, ib)
print("%-14s %s  (%d polygons)" % ("polygons", "IDENTICAL (same vertex set per site pair)" if np.array_equal(pa, pb) else "DIFFERENT", len(np.unique(pa[:, 0]))))
def regions(d):   # 2D Voronoi regions: set of points per site, order within a site free
    return np.unique(d["regions_pts"], axis=0)
print("%-14s %s" % ("regions (set)", "IDENTICAL" if np.array_equal(regions(a), regions(b)) else "DIFFERENT"))

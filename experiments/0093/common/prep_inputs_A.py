"""Group A inputs for 01_00040093. Writes .off/.xyz into the output dir (originals untouched).
sf.off: the 298-v/592-f scaled_sf.obj. hires_ds.off: the 26666-v original .obj mapped into the dataset
frame with the same transform that relates the two (x' = (x - bbmin)*s + 0.997991, s from the x-extent)."""
import sys, numpy as np
D = "/groups/xguo/axk230084/data/abc_full_10k/ABC_input(use scaled_sf.obj)/01_00040093_6f8f50d16c8a4ef7abda5aea_trimesh_000/"
N = "01_00040093_6f8f50d16c8a4ef7abda5aea_trimesh_000"
out = sys.argv[1]
def read_obj(p):
    V, F = [], []
    for l in open(p):
        t = l.split()
        if not t: continue
        if t[0] == "v": V.append([float(x) for x in t[1:4]])
        elif t[0] == "f": F.append([int(x.split("/")[0]) - 1 for x in t[1:]])
    return np.array(V), F
def write_off(p, V, F):
    with open(p, "w") as f:
        f.write("OFF\n%d %d 0\n" % (len(V), len(F)))
        for v in V: f.write("%.9g %.9g %.9g\n" % tuple(v))
        for q in F: f.write("%d %s\n" % (len(q), " ".join(map(str, q))))
Vs, Fs = read_obj(D + N + "_scaled_sf.obj")
assert all(len(q) == 3 for q in Fs)
write_off(out + "/sf.off", Vs, Fs)
Vh, Fh = read_obj(D + N + ".obj")
assert all(len(q) == 3 for q in Fh)
s = (Vs[:, 0].max() - Vs[:, 0].min()) / (Vh[:, 0].max() - Vh[:, 0].min())
Vd = (Vh - Vh.min(0)) * s + Vs[:, 0].min()
print("scale", s, "sf bbox", Vs.min(0), Vs.max(0), "hires bbox in ds frame", Vd.min(0), Vd.max(0))
write_off(out + "/hires_ds.off", Vd, Fh)
print("sf", len(Vs), len(Fs), "hires", len(Vd), len(Fh))

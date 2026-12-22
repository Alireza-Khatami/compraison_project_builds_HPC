"""mesh.off -> solid voxel volume .mrc (Voxel Cores needs a volume; its README points to Polymender or any voxelizer).
usage: voxelize_mrc.py MESH.off OUT.mrc N   (N = voxels along the longest bbox side; 2 voxels of padding)
Writes OUT.mrc.json with pitch/origin so results can be mapped back: model = origin + idx*pitch."""
import sys, json, struct, numpy as np, trimesh
from scipy.ndimage import binary_fill_holes
m = trimesh.load(sys.argv[1], process=False)
N = int(sys.argv[3])
pitch = float((m.bounds[1] - m.bounds[0]).max() / N)
print("watertight", m.is_watertight, "pitch", pitch)
vg = m.voxelized(pitch)
M = vg.matrix.copy()
M = binary_fill_holes(np.pad(M, 1))[1:-1, 1:-1, 1:-1]
M = np.pad(M, 2)
origin = vg.transform[:3, 3] - 2 * pitch        # world position of voxel (0,0,0) centre
print("grid", M.shape, "filled voxels", int(M.sum()), "surface-only", int(vg.matrix.sum()))
nx, ny, nz = M.shape
hdr = bytearray(1024)
struct.pack_into("<4i3i3i", hdr, 0, nx, ny, nz, 2, 0, 0, 0, nx, ny, nz)
struct.pack_into("<3f3f", hdr, 40, (nx - 1), (ny - 1), (nz - 1), 90.0, 90.0, 90.0)   # spacing 1 => voxel index space
struct.pack_into("<3i", hdr, 64, 1, 2, 3)
d = M.astype(np.float32)
struct.pack_into("<3f", hdr, 76, float(d.min()), float(d.max()), float(d.mean()))
struct.pack_into("<f", hdr, 216, float(d.std()))
with open(sys.argv[2], "wb") as f:
    f.write(hdr)
    np.ascontiguousarray(d.transpose(2, 1, 0)).tofile(f)      # x fastest, then y, then z
json.dump({"pitch": pitch, "origin": origin.tolist(), "shape": list(M.shape)}, open(sys.argv[2] + ".json", "w"))

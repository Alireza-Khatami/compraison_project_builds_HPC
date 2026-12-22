# Normalise the 0093 input to the unit box (s = max extent, t = bbox min) and write .off + transform.
import sys, json, trimesh, numpy as np
I = sys.argv[1]; out = sys.argv[2]
m = trimesh.load(I, process=False)
bmin = m.bounds[0]; s = float((m.bounds[1] - m.bounds[0]).max())
v = (np.asarray(m.vertices) - bmin) / s
n = trimesh.Trimesh(v, m.faces, process=False)
n.export(out + '.off')
json.dump({'scale': s, 'shift': bmin.tolist()}, open(out + '_xform.json', 'w'))
print('scale', s, 'shift', bmin.tolist(), 'bounds', n.bounds.tolist())

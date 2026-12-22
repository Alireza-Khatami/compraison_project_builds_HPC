# 0093 -> 2000-point ply for Point2Skeleton, normalised like its data (bbox centred, max half-extent 1). usage: in.obj outdir name
import sys, os, json, numpy as np, trimesh
I, outdir, name = sys.argv[1:4]
m = trimesh.load(I, process=False)
c = (m.bounds[0] + m.bounds[1]) / 2; h = float((m.bounds[1] - m.bounds[0]).max() / 2)
p, _ = trimesh.sample.sample_surface(m, 2000, seed=0)
p = (np.asarray(p) - c) / h
os.makedirs(outdir, exist_ok=True)
with open(os.path.join(outdir, name + '.ply'), 'w') as f:
    f.write('ply\nformat ascii 1.0\nelement vertex 2000\nproperty float x\nproperty float y\nproperty float z\nend_header\n')
    for q in p: f.write('%.8f %.8f %.8f\n' % tuple(q))
open(os.path.join(outdir, 'list.txt'), 'w').write(name + '\n')
json.dump({'scale': h, 'shift': c.tolist()}, open(os.path.join(outdir, 'xform.json'), 'w'))
print('half-extent', h, 'centre', c.tolist(), 'pts', p.shape, p.min(0), p.max(0))

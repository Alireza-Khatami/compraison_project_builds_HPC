# usage: finalize.py <method_dir> <result.ma> <json fields as k=v ...>; writes <method_dir>/result.ma copy + result.json (counts from the .ma) + sanity check
import sys, json, shutil, subprocess, os
mdir, ma = sys.argv[1:3]
kv = dict(a.split('=', 1) for a in sys.argv[3:])
dst = os.path.join(mdir, kv.pop('name', 'result.ma')); shutil.copy(ma, dst)
nv, ne, nf = map(int, open(dst).readline().split())
IN = "/groups/xguo/axk230084/data/abc_full_10k/ABC_input(use scaled_sf.obj)/01_00040093_6f8f50d16c8a4ef7abda5aea_trimesh_000/01_00040093_6f8f50d16c8a4ef7abda5aea_trimesh_000_scaled_sf.obj"
chk = subprocess.run([sys.executable, '/groups/czhang/axk230084/source/experiments/0093/common/check_ma.py', dst, IN], capture_output=True, text=True).stdout.strip()
j = {'ok': True, 'n_vertices': nv, 'n_edges': ne, 'n_faces': nf, 'input': IN, 'check': chk}; j.update(kv)
json.dump(j, open(dst.replace('.ma', '.json'), 'w'), indent=1); print(json.dumps(j, indent=1))

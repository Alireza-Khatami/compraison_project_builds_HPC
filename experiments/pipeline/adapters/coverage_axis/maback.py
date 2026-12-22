# Map a .ma from the normalised frame back to the input frame (c*s+t, r*s); write result.json stub counts.
import sys, json
src, xf, dst = sys.argv[1:4]
x = json.load(open(xf)); s = x['scale']; t = x['shift']
L = open(src).read().split('\n')
nv, ne, nf = map(int, L[0].split()); out = [L[0]]
for l in L[1:]:
    p = l.split()
    if not p: continue
    if p[0] == 'v':
        c = [float(a) * s + t[i] for i, a in enumerate(p[1:4])]; r = float(p[4]) * s
        out.append('v %.9g %.9g %.9g %.9g' % (c[0], c[1], c[2], r))
    else: out.append(l)
open(dst, 'w').write('\n'.join(out) + '\n'); print(nv, ne, nf)

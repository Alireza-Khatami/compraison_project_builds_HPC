"""Render the medial mesh of every run in runs.json with ONE fixed camera (blender python, uses blendertoolbox).
The camera is derived from the original shape (original_ds.obj), not from each result, so every panel has the same view and scale.
usage: python render_mat_blender.py --runs runs.json --gt original_ds.obj --out_dir DIR [--only id1 id2] [--az 35 --el 25]"""
import argparse, json, math, os, sys, time
import numpy as np
import bpy, mathutils

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import errcmap

sys.path.insert(0, "/groups/czhang/axk230084/Blender/blender_toolbox")
import blendertoolbox as bt

ap = argparse.ArgumentParser()
ap.add_argument("--runs", required=True)
ap.add_argument("--gt", required=True)
ap.add_argument("--out_dir", required=True)
ap.add_argument("--only", nargs="*", default=None)
ap.add_argument("--index", type=int, default=None, help="render only runs[index] (Slurm array task id)")
ap.add_argument("--az", type=float, default=35.0)
ap.add_argument("--el", type=float, default=25.0)
ap.add_argument("--margin", type=float, default=1.12, help="ortho frame = this x the original shape's projected extent")
ap.add_argument("--proj", choices=["ortho", "persp"], default="ortho")
ap.add_argument("--fov", type=float, default=14.0, help="perspective field of view in degrees (small = weak perspective)")
ap.add_argument("--res", type=int, default=800)
ap.add_argument("--samples", type=int, default=128)
ap.add_argument("--rgb", type=float, nargs=3, default=[0.122, 0.765, 0.627])
ap.add_argument("--edge_rel", type=float, default=0.003, help="wire thickness / original bbox diagonal")
ap.add_argument("--wire_max_faces", type=int, default=30000, help="no wire above this face count (dense meshes)")
ap.add_argument("--light", type=float, default=1.0, help="light intensity multiplier")
ap.add_argument("--err_max", type=float, default=None, help="colour scale max (relative error = distance / bbox diagonal) for runs that have an err file")
a = ap.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:])


def read_obj_vertices(p):
    return np.array([[float(t) for t in l.split()[1:4]] for l in open(p) if l.startswith("v ")])


def read_obj_mesh(p):
    v, f = [], []
    for l in open(p):
        if l.startswith("v "):
            v.append(l.split()[1:4])
        elif l.startswith("f "):
            idx = [int(t.split("/")[0]) - 1 for t in l.split()[1:]]
            for k in range(1, len(idx) - 1):
                f.append((idx[0], idx[k], idx[k + 1]))
    return np.array(v, dtype=np.float64), np.array(f, dtype=np.int64)


def read_ma(p):
    """V, F and the naked edges (edges that are on no face; drawn as cylinders)."""
    with open(p) as f:
        nv, ne, nf = (int(x) for x in f.readline().split())
        v, fc, ed = [], [], []
        for l in f:
            c = l[0]
            if c == "v":
                v.append(l.split()[1:4])
            elif c == "e":
                ed.append(l.split()[1:3])
            elif c == "f":
                fc.append(l.split()[1:4])
    V = np.array(v, dtype=np.float64)
    F = np.array(fc, dtype=np.int64)
    E = np.array(ed, dtype=np.int64).reshape(-1, 2)
    assert len(V) == nv and len(F) == nf and len(E) == ne, (p, len(V), nv, len(F), nf, len(E), ne)
    on_face = {tuple(sorted(e)) for f in F.reshape(-1, 3) for e in ((f[0], f[1]), (f[1], f[2]), (f[0], f[2]))}
    naked = np.array([e for e in E if tuple(sorted(e)) not in on_face], dtype=np.int64).reshape(-1, 2)
    return V, F, naked


def cylinders(V, E, radius, n=8):
    """One triangle mesh: an open cylinder of the given radius around every edge (a, b)."""
    ang = np.linspace(0, 2 * np.pi, n, endpoint=False)
    verts, tris = [], []
    for k, (i, j) in enumerate(E):
        A, B = V[i], V[j]
        d = B - A
        L = np.linalg.norm(d)
        if L <= 0:
            continue
        d = d / L
        t = np.array([1.0, 0, 0]) if abs(d[0]) < 0.9 else np.array([0, 1.0, 0])
        u = np.cross(d, t); u /= np.linalg.norm(u); w = np.cross(d, u)
        ring = radius * (np.outer(np.cos(ang), u) + np.outer(np.sin(ang), w))
        base = len(verts)
        verts += list(A + ring) + list(B + ring)
        for m in range(n):
            m2 = (m + 1) % n
            tris += [[base + m, base + m2, base + n + m], [base + m2, base + n + m2, base + n + m]]
    return np.array(verts, dtype=np.float64).reshape(-1, 3), np.array(tris, dtype=np.int64).reshape(-1, 3)


gt = read_obj_vertices(a.gt)
lo, hi = gt.min(0), gt.max(0)
center, diag = (lo + hi) / 2, float(np.linalg.norm(hi - lo))
corners = np.array([[x, y, z] for x in (lo[0], hi[0]) for y in (lo[1], hi[1]) for z in (lo[2], hi[2])])
az, el = math.radians(a.az), math.radians(a.el)
w = np.array([math.cos(el) * math.cos(az), math.cos(el) * math.sin(az), math.sin(el)])  # scene -> camera
right = np.cross([0, 0, 1.0], w); right /= np.linalg.norm(right)
upc = np.cross(w, right)
pr, pu = (corners - center) @ right, (corners - center) @ upc
u0, v0 = (pr.max() + pr.min()) / 2, (pu.max() + pu.min()) / 2
ortho = max(pr.max() - pr.min(), pu.max() - pu.min()) * a.margin
target = center + right * u0 + upc * v0
if a.proj == "ortho":
    D = 3.0 * diag
    cam_loc = target + w * D
else:  # the bounding sphere of the original shape fits the frame; centred on the bbox centre
    target = center
    D = 0.5 * diag * a.margin / math.sin(math.radians(a.fov) / 2)
    cam_loc = target + w * D
os.makedirs(a.out_dir, exist_ok=True)
_tmp = os.path.join(a.out_dir, "camera.%d.tmp" % os.getpid())  # array tasks write this file concurrently
json.dump(dict(gt=a.gt, az=a.az, el=a.el, margin=a.margin, center=center.tolist(), diag=diag, ortho_scale=ortho,
               cam_loc=cam_loc.tolist(), target=target.tolist(), res=a.res, samples=a.samples, rgb=a.rgb, proj=a.proj, fov=a.fov, light=a.light, edge_rel=a.edge_rel), open(_tmp, "w"), indent=1)
os.replace(_tmp, os.path.join(a.out_dir, "camera.json"))

runs = json.load(open(a.runs))
if a.only:
    runs = [r for r in runs if r["id"] in a.only]
if a.index is not None:
    runs = [runs[a.index]]


def add_light(cam, name, local_xyz, energy, size):
    ld = bpy.data.lights.new(name, "POINT")
    ld.energy, ld.shadow_soft_size, ld.use_shadow = energy, size, False
    ob = bpy.data.objects.new(name, ld)
    bpy.context.scene.collection.objects.link(ob)
    ob.parent = cam
    ob.location = local_xyz


for r in runs:
    t0 = time.time()
    surf = r.get("kind") in ("surface", "input")
    if surf:
        V, F = read_obj_mesh(r["mesh"]); naked = np.zeros((0, 2), dtype=np.int64)
    else:
        V, F, naked = read_ma(r["ma"])
    bt.blenderInit(a.res, a.res, a.samples, 1.5, True)
    mesh = bt.readNumpyMesh(V, F, (0, 0, 0), (0, 0, 0), (1, 1, 1))
    rgba = (a.rgb[0], a.rgb[1], a.rgb[2], 1)
    thick = a.edge_rel * diag if (len(F) <= a.wire_max_faces and not surf) else 0.0
    if r.get("err"):  # error colour map on the reconstruction: per-vertex colour attribute, same lights / roughness as the other panels
        assert a.err_max, "--err_max is required for runs with an err file"
        e = np.load(r["err"])
        assert len(e) == len(V) == len(mesh.data.vertices), ("err length", len(e), len(V), len(mesh.data.vertices))
        col = errcmap.srgb_to_linear(errcmap.lut(e / a.err_max))
        ca = mesh.data.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
        ca.data.foreach_set("color", np.concatenate([col, np.ones((len(col), 1))], axis=1).ravel().astype(np.float32))
        mat = bpy.data.materials.new("errmat")
        mat.use_nodes = True
        nt = mat.node_tree
        bsdf = nt.nodes["Principled BSDF"]
        an = nt.nodes.new("ShaderNodeAttribute")
        an.attribute_name = "Col"
        nt.links.new(an.outputs["Color"], bsdf.inputs["Base Color"])
        bsdf.inputs["Roughness"].default_value = 1.0
        mesh.data.materials.clear()
        mesh.data.materials.append(mat)
    else:
        bt.setMat_edge(mesh, thick, bt.colorObj((0, 0, 0, 1), 0.5, 1.0, 1.0, 0.0, 0.0), rgba, 1.0, base_mesh_roughness=1.0)
    if len(naked):  # edges on no face (e.g. an edge-only Voxel Cores result): a thin cylinder per edge, same colour as the faces
        CV, CF = cylinders(V, naked, 1.5 * a.edge_rel * diag)
        cyl = bt.readNumpyMesh(CV, CF, (0, 0, 0), (0, 0, 0), (1, 1, 1))
        bt.setMat_edge(cyl, 0.0, bt.colorObj((0, 0, 0, 1), 0.5, 1.0, 1.0, 0.0, 0.0), rgba, 1.0, base_mesh_roughness=1.0)
    if surf and r.get("kind") != "input":  # the coarse CAD input keeps flat shading (sharp edges)
        mesh.data.polygons.foreach_set("use_smooth", [True] * len(mesh.data.polygons))
        mesh.data.update()
    bpy.ops.object.camera_add(location=tuple(cam_loc))
    cam = bpy.context.object
    if a.proj == "ortho":
        cam.data.type = "ORTHO"
        cam.data.ortho_scale = ortho
    else:
        cam.data.type = "PERSP"
        cam.data.sensor_fit = "VERTICAL"
        cam.data.angle = math.radians(a.fov)
    cam.data.clip_start, cam.data.clip_end = 0.01 * D / 3, D * 10
    cam.rotation_euler = mathutils.Vector(tuple(-w)).to_track_quat("-Z", "Y").to_euler()
    # three-point light behind the camera, scaled with the camera distance (irradiance ~ energy / distance^2)
    E = 2000.0 * a.light * (D / 3.0) ** 2
    add_light(cam, "key", (0.6 * D, 0.6 * D, 0.2 * D), E, 0.4 * D / 3)
    add_light(cam, "fill", (-0.7 * D, 0.2 * D, 0.2 * D), 0.5 * E, 0.4 * D / 3)
    add_light(cam, "rim", (0.0, -0.8 * D, 0.1 * D), 0.2 * E, 0.4 * D / 3)
    bt.setLight_ambient(color=(0.1, 0.1, 0.1, 1))
    out = os.path.join(a.out_dir, r["id"] + ".png")
    bt.renderImage(out, cam)
    print("rendered %s V %d F %d naked edges %d wire %s in %.1fs -> %s" % (r["id"], len(V), len(F), len(naked), thick > 0, time.time() - t0, out), flush=True)

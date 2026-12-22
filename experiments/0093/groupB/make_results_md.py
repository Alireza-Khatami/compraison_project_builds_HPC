import json, glob, os
R = "/groups/czhang/axk230084/NQMAT/experiments/mat_methods_0093_20261221"
out = []
P = out.append
P("""# 0093 comparison, group B: MATFP, MATTopo, MATStruct

Shape 01_00040093 (CAD, 298 v / 592 f). Our final simplification: 351 vertices, 738 faces (budget: <= ~351 v and <= 738 f, fewer is fine).
Input surface: `input/01_00040093_..._scaled_sf.obj` (dataset frame, bbox [0.998,999.002] x [0.998,747.423] x [0.998,740.884]).
Tet mesh for MATTopo/MATStruct: the dataset's `.obj_.msh` (fTetWild of `.obj__sf.obj`, 579 nodes; the same surface in the [-0.5,0.5] frame).
All results are converted to the dataset frame (`groupB/finalize_b.py`; the frames are derived from the input files).
Output root: `/groups/czhang/axk230084/NQMAT/experiments/mat_methods_0093_20261221/<method>/` (the chosen run is copied to `<method>/final/`).

## What was run, and the source changes

- **MATTopo** `MATTOPO <msh> <nb_spheres> cad [thinning]`: no source change. It ends in a blocking `polyscope::show()`, so it runs under Xvfb (`groupB/gui_capture_b.sh`) and our own process is stopped after the .ma/.ply exist. Upstream does not create `out/mat`; the script creates it.
- **MATStruct** `VolumeVoronoiGPU -i <msh> -p <poisson>`: no source change; same Xvfb/stop handling; the script creates `out/<name>/mat`.
- **MATFP** is GUI-only. Driver `matfp/matfp_cli.cpp` (new file) repeats the GUI buttons Stage1..Stage4, Thinning and save .ma with the same calls in the same order (display calls left out). `MATFP_PRE ... --show 0` is already headless.
  - **One upstream source change** (`patches/MATFP/add_missing_return.patch`, `changes/MATFP/BUILD_CHANGES.md`): `bool add_or_delete_for_se(...)` has no `return`; GCC 9 at -O3 runs past the end and Stage 3 aborts (ASan heap-use-after-free, jobs 4342755/4342756). I added `return true;`; both callers ignore the value.
  - The driver ends with `_exit(0)` after the .ma is written, because `~GuiWindow()` does `delete args` on a stack object (upstream bug, crash at exit).

## All runs (dataset-frame .ma)
""")
for m in ("mattopo", "matstruct", "matfp"):
    P(f"\n### {m}\n\n| run | V | E | F | V<=351 | F<=738 | centres outside mesh (with r>1e-3) |\n|---|---|---|---|---|---|---|")
    rows = []
    for j in glob.glob(f"{R}/{m}/*/result.json"):
        t = os.path.basename(os.path.dirname(j))
        if t == "final" or any(x in t for x in ("failed", "nooutdir", "asan", "exitcrash")):
            continue
        d = json.load(open(j))
        rows.append((d["n_vertices"], t, d))
    for v, t, d in sorted(rows, key=lambda r: (r[0], r[1])):
        c = d["checks"]
        P(f"| {t} | {d['n_vertices']} | {d['n_edges']} | {d['n_faces']} | {'yes' if d['n_vertices'] <= 351 else 'no'} | {'yes' if d['n_faces'] <= 738 else 'no'} | {c['centres_outside_input_mesh']} ({c.get('centres_outside_with_radius_over_0p001', '-')}) |")
P("""
## Parameter notes
- MATTopo: `nb_spheres` is only the initial count; the CAD pipeline adds feature spheres, so the result stays above 351 (floor 398 at nb_spheres=10; nb_spheres=351 gives 820). Thinning threshold 0.1 (default) vs 1.0 changes faces only.
- MATStruct: no count parameter. `-p` (Poisson density) is the only knob and counts are not monotone in it (p5 1162, p10 923, p15 1085, p20 1237, p40 2986). p<=3 aborts in `init_and_shrink_given_pins` (assertion, too few samples).
- MATFP: no count parameter. `--r` (r-sample, larger = sparser) controls it: r0.9 1267, r1.5 587, r2 417, r2.2 330, r2.5 280, r3 262, r9 243. `--ds 0.1/0.3` (fraction of triangle centroids) gives 572/698. Seeds are random, so counts vary between runs; the thinning threshold barely matters. MATFP_PRE `--sub 1` gives more spheres at the same r.
- MATFP centres counted as 'outside the mesh' are the zero-radius (1e-10) spheres on sharp edges and corners, which lie on the surface. None has a radius above 1e-3.

## Chosen results
""")
for m, t in (("matfp", "sub0_r2.2"), ("mattopo", "n10"), ("matstruct", "p10")):
    for n in ("result", "result_qmat351"):
        p = f"{R}/{m}/{t}/{n}.json"
        if os.path.exists(p):
            d = json.load(open(p))
            tag = "method alone" if n == "result" else "+ Q-MAT to 351, NOT the method"
            P(f"- **{m}** ({tag}): {d['n_vertices']} V / {d['n_edges']} E / {d['n_faces']} F ({d['n_vertices_used_by_faces']} vertices used by faces) -> `{m}/final/{n}.ma`")
P("""
The '+ Q-MAT' lines are a separate variant: the method's own result was simplified to 351 vertices by the official Q-MAT (our qmat_cli driver, `groupB/post_qmat351_b.sbatch`), because the method cannot reach the budget with its own parameters.""")
open("/groups/czhang/axk230084/source/experiments/0093/groupB/results_groupB.md", "w").write("\n".join(out) + "\n")
print("written")

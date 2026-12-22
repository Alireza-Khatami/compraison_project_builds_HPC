import json, glob, os, sys
R = sys.argv[1]
rows = []
for d in sorted(glob.glob(R + "/recon_metro_2/*") + glob.glob(R + "/recon_metro_3/*") + glob.glob(R + "/recon_metro_2_nosub/*")):
    name = os.path.basename(d) + (" (no subdivision)" if "nosub" in d else "")
    j = os.path.join(d, "original_eval.json")
    if not os.path.exists(j): rows.append((name, None)); continue
    e = json.load(open(j)); r = e["reconstruction_vs_original_surface"]; t = e["sphere_tangency"]
    rows.append((name, (r["hausdorff"], r["rms"], r["chamfer_l1"], r.get("metro_chamfer_rel", float("nan")), t["within_tol_pct"], t["median_abs_r_minus_d"], r["faces"])))
print("| run | Metro Hausdorff | Metro RMS | Chamfer L1 | Metro chamfer rel | tangent within 0.002 (%) | median abs(r-d) | recon faces |\n|---|---|---|---|---|---|---|---|")
for n, v in rows:
    print(f"| {n} | no result | | | | | | |" if v is None else f"| {n} | {v[0]:.3e} | {v[1]:.3e} | {v[2]:.3e} | {v[3]:.3e} | {v[4]:.1f} | {v[5]:.2e} | {v[6]} |")

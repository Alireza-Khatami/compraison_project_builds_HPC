"""Plain (no error colours) reconstruction renders: for each shape root write figure_plain/runs.json (surface + input entries of figure/runs.json without the "err" key) and append one "ROOT index" line per entry to TASKS.
usage: plain_prep.py ROOTS_LIST TASKS"""
import json, os, sys
roots = open(sys.argv[1]).read().split(); n = 0
with open(sys.argv[2], "w") as T:
    for r in roots:
        runs = [dict((k, v) for k, v in x.items() if k != "err") for x in json.load(open(r + "/figure/runs.json")) if x["kind"] in ("surface", "input")]
        out = r + "/figure_plain"; assert not os.path.exists(out), ("exists", out)
        os.makedirs(out + "/panels"); json.dump(runs, open(out + "/runs.json", "w"), indent=1)
        for i in range(len(runs)): T.write("%s %d\n" % (r, i)); n += 1
print(len(roots), "shapes,", n, "render tasks")

#!/usr/bin/env python3
"""Check tracker-data.js is valid. Run: python3 plan/tracker/validate.py"""
import json, sys, pathlib
p = pathlib.Path(__file__).with_name("tracker-data.js")
txt = p.read_text()
body = txt.split("\nwindow.PLANB_TRACKER =", 1)[1].strip().rstrip(";")
d = json.loads(body)
cols = set(d["columns"]); ids = set(); errs = []
for c in d["cards"]:
    if c["id"] in ids: errs.append(f"duplicate card id {c['id']}")
    ids.add(c["id"])
    if c["column"] not in cols: errs.append(f"{c['id']}: unknown column {c['column']}")
    for dep in c.get("depends", []):
        if dep not in {x["id"] for x in d["cards"]}: errs.append(f"{c['id']}: unknown dependency {dep}")
dec = {x["id"] for x in d["decisions"]}
for c in d["cards"]:
    for x in c.get("decisions", []):
        if x not in dec: errs.append(f"{c['id']}: unknown decision {x}")
for r in d["runs"]:
    if r.get("prompt") not in ids: errs.append(f"run for unknown prompt {r.get('prompt')}")
if errs:
    print("\n".join(errs)); sys.exit(1)
print(f"OK: {len(d['cards'])} cards, {len(d['decisions'])} decisions, {len(d['questions'])} questions, {len(d['runs'])} runs")

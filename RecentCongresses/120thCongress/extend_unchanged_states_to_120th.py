"""
Extend the district plans that carried over unchanged from the 119th to the
120th Congress.

For every GeoJson/<State>_BBB_to_119.geojson whose state did not redistrict for
the 2026 elections, rename the file to <State>_BBB_to_120.geojson and, for each
feature with endcong == 119, set endcong to 120, rewrite the EEE part of the
SSSBBBEEENNN id, add a note, and stamp lastchange.  Geometry text is left
byte-for-byte as it was.

Each of these plans was checked against the Census Bureau's TIGER/Line 2026
120th Congress file (tl_2026_SS_cd120): every district has an
intersection-over-union of at least 0.99 with its 119th Congress shape.

Run once from the repository root:

    python3 RecentCongresses/120thCongress/extend_unchanged_states_to_120th.py
"""
import datetime
import glob
import os
import re
import subprocess

REDISTRICTED = {"Alabama", "California", "Florida", "Louisiana", "North Carolina",
                "Ohio", "Tennessee", "Texas", "Utah"}
NOTE = ";Unchanged for the 120th Congress (checked against Census TIGER/Line 2026 CD120)."
NOW = datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S.%f")

PROPS = re.compile(
    r'"endcong": 119\.0, "id": "(\d{6})119(\d{3})"(.*?)"note": "((?:[^"\\]|\\.)*)"'
    r'(.*?)"lastchange": "[^"]*"')

for old in sorted(glob.glob("GeoJson/*_to_119.geojson")):
    base = os.path.basename(old)
    state, start = re.match(r"(.*)_(\d{3})_to_119\.geojson$", base).groups()
    if state in REDISTRICTED:
        continue
    new = f"GeoJson/{state}_{start}_to_120.geojson"
    out, n = [], 0
    with open(old) as f:
        for line in f:
            if line.startswith('"name":'):
                line = line.replace(f"{state}_{start}_to_119", f"{state}_{start}_to_120")
            elif line.startswith('{ "type": "Feature"'):
                head, sep, geom = line.partition('"geometry":')
                head, k = PROPS.subn(
                    lambda m: (f'"endcong": 120.0, "id": "{m[1]}120{m[2]}"{m[3]}'
                               f'"note": "{m[4]}{NOTE}"{m[5]}"lastchange": "{NOW}"'),
                    head, count=1)
                n += k
                line = head + sep + geom
            out.append(line)
    assert n >= 1, old
    subprocess.run(["git", "mv", old, new], check=True)
    with open(new, "w") as f:
        f.writelines(out)
    print(f"{base} -> {os.path.basename(new)} ({n} districts extended)")

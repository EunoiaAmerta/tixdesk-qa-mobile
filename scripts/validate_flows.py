#!/usr/bin/env python3
"""Validasi statis flow Maestro: YAML sah, appId cocok, subflow yang dirujuk ada."""
import sys
from pathlib import Path

import yaml

root = Path(__file__).resolve().parent.parent
config = yaml.safe_load((root / "config.yaml").read_text())
app_id = config.get("appId")
errors, checked = [], 0

for path in sorted(root.glob("**/*.yaml")):
    if ".maestro" in path.parts or path.name == "config.yaml":
        continue
    rel = path.relative_to(root)
    try:
        docs = [d for d in yaml.safe_load_all(path.read_text()) if d is not None]
    except yaml.YAMLError as exc:
        errors.append(f"{rel}: YAML tidak sah ({exc})")
        continue
    if not docs:
        errors.append(f"{rel}: kosong")
        continue
    checked += 1
    header = docs[0] if isinstance(docs[0], dict) else {}
    if "appId" in header and header["appId"] != app_id:
        errors.append(f"{rel}: appId '{header['appId']}' != '{app_id}'")
    stack = [docs[0]]
    while stack:
        node = stack.pop()
        if isinstance(node, dict):
            target = node.get("runFlow")
            if isinstance(target, str):
                ref = (path.parent / target).resolve()
                if not ref.exists():
                    errors.append(f"{rel}: runFlow menunjuk berkas hilang -> {target}")
            stack.extend(node.values())
        elif isinstance(node, list):
            stack.extend(node)

print(f"{checked} berkas YAML diperiksa")
if errors:
    print("\n".join(errors))
    sys.exit(1)
print("semua referensi valid")

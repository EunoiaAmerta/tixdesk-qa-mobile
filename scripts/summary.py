#!/usr/bin/env python3
"""Ubah JUnit XML Maestro menjadi ringkasan Markdown yang mudah dibaca."""
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

src, dst = sys.argv[1], sys.argv[2]
root = ET.parse(src).getroot()
suites = [root] if root.tag == "testsuite" else list(root.iter("testsuite"))

rows, total, failed = [], 0, 0
for suite in suites:
    for case in suite.findall("testcase"):
        total += 1
        name = case.get("name") or "?"
        cls = case.get("classname") or ""
        bad = case.find("failure") is not None or case.find("error") is not None
        skipped = case.find("skipped") is not None
        if bad:
            failed += 1
        state = "FAIL" if bad else ("SKIP" if skipped else "PASS")
        rows.append((state, cls, name))

out = [f"# Ringkasan hasil Maestro", "", f"Sumber: `{Path(src).name}`", "",
       f"- Total: **{total}**", f"- Lulus: **{total - failed}**", f"- Gagal: **{failed}**", "",
       "| Status | Suite | Flow |", "|---|---|---|"]
for state, cls, name in rows:
    out.append(f"| {state} | {cls} | {name} |")
Path(dst).write_text("\n".join(out) + "\n", encoding="utf-8")
print(f"{total - failed}/{total} lulus, {failed} gagal -> {dst}")

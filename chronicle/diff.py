"""Translate unified patches into virtualized, numbered rows."""

import re

from .git import decode


def rows(patch):
    result = []
    old = new = 0
    started = False
    for line in decode(patch[:2_000_000]).split("\n"):
        if len(result) >= 12000:
            break
        if not line:
            continue
        match = re.match(r"^@@ -(\d+)(?:,\d+)? \+(\d+)(?:,\d+)? @@", line)
        if match:
            started = True
            old, new = map(int, match.groups())
        elif started and line[0] in " +-":
            mark = line[0]
            result.append([mark, old if mark != "+" else "", new if mark != "-" else "",
                           line[1:4097].replace("\t", "    ").rstrip("\r")])
            old += mark != "+"
            new += mark != "-"
            continue
        elif line.startswith(("diff --git ", "index ", "--- ", "+++ ")):
            continue
        result.append(["@", "", "", line[:4096]])
    if len(patch) > 2_000_000 or len(result) >= 12000:
        result.append(["@", "", "", "Preview truncated · Open the file for the full content"])
    return result

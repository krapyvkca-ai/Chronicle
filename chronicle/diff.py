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


def editable(entry, patch):
    """Only enable partial application when displayed and raw rows align."""
    return (entry.code == "M" and not entry.binary and len(patch) <= 2_000_000
            and patch.count(b"\n") < 12000 and b"\n@@ " in patch
            and b"\n\\ No newline" not in patch and b"\nold mode " not in patch
            and patch.startswith(b"diff --git ") and patch.count(b"\ndiff --git ") == 0
            and all(len(line) <= 4096 for line in patch.split(b"\n")))


def selected_patch(patch, row, reverse=False):
    """Build one index-only patch from a hunk header or a single changed row.

    Retain lines already in the index as context. Drop unselected additions.
    For unstaging the right-hand side is the source, so invert these roles.
    """
    header, raw = patch.split(b"\n@@ ", 1)
    lines = (b"@@ " + raw).split(b"\n")[:-1]
    if not 0 <= row < len(lines) or not lines[row].startswith((b"@@ ", b"+", b"-")):
        raise ValueError("Select a hunk or a changed line.")
    start = max(i for i in range(row+1) if lines[i].startswith(b"@@ "))
    end = next((i for i in range(start+1, len(lines)) if lines[i].startswith(b"@@ ")), len(lines))
    body = []
    for i in range(start+1, end):
        line = lines[i]
        if row != start and i != row:
            if line.startswith(b"-" if reverse else b"+"):
                continue
            if line.startswith(b"+" if reverse else b"-"):
                line = b" " + line[1:]
        body.append(line)
    old = sum(not line.startswith(b"+") for line in body)
    new = sum(not line.startswith(b"-") for line in body)
    match = re.match(rb"@@ -(\d+)(?:,\d+)? \+(\d+)(?:,\d+)? @@", lines[start])
    if not match:
        raise ValueError("Unsupported hunk header.")
    offset = int(match.group(2 if reverse else 1))
    anchor = max(1, offset)
    hunk = f"@@ -{anchor if old else 0},{old} +{anchor if new else 0},{new} @@".encode()
    return b"\n".join([header, hunk, *body, b""])

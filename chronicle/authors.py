"""Local-only author and explicit co-author attribution."""

import re
from hashlib import blake2s
from collections import Counter

from .models import display
from .process import GitError

TRAILERS = "%(trailers:key=Co-authored-by,valueonly,separator=%x1f)"
CONTACT = re.compile(rb"([^<>\n\r]+?)\s*<([^<>\s]+)>")


CODEX = b"codex <267193182+codex@users.noreply.github.com>"


def contact(name, email):
    """Match mailmapped identities without exposing addresses to the graph."""
    return blake2s(email.lower() or name.encode(), digest_size=16).hexdigest()


def coauthors(repo, trailers):
    """Canonicalize trailer contacts in a single mailmap query per batch."""
    groups = [[item.strip() for item in line.split(b"\x1f") if CONTACT.fullmatch(item.strip())]
              for line in trailers]
    contacts = list(dict.fromkeys(c for group in groups for c in group))
    if not contacts:
        return [[] for _ in groups]
    mapped = repo.git("check-mailmap", "--stdin", data=b"\n".join(contacts) + b"\n")
    result = {}
    for original, canonical in zip(contacts, mapped.split(b"\n")):
        match = CONTACT.fullmatch(canonical)
        if match:
            result[original] = (display(match[1].strip()), match[2].lower())
    return [[(*result[c], c.lower() == CODEX) for c in group if c in result] for group in groups]


def aggregate(repo, cancel):
    """Count one full credit per distinct contact on each reachable commit."""
    people = {}
    offset = 0
    tips = ["--branches", "--remotes", "--tags"] + (["HEAD"] if repo.head() else [])
    while True:
        if cancel.is_set():
            raise GitError("Contributor analysis cancelled.")
        raw = repo.git("log", "--no-ext-diff", "--no-textconv", "--no-renames",
                       "--numstat", "-z", "--format=H%H%x00%aN%x00%aE%x00%as%x00" + TRAILERS,
                       "--max-count=2000", f"--skip={offset}", *tips, "--", cancel=cancel)
        batch = []
        tokens = iter(raw.split(b"\0"))
        for token in tokens:
            if token.startswith(b"H"):
                batch.append([display(next(tokens)), next(tokens).lower(), next(tokens).decode(),
                              next(tokens), 0, 0])
            elif token:
                a, d, _ = token.strip(b"\n").split(b"\t", 2)
                if a != b"-":
                    batch[-1][4] += int(a)
                    batch[-1][5] += int(d)
        aliases = coauthors(repo, [row[3] for row in batch])
        for (name, email, date, _, added, removed), extra in zip(batch, aliases):
            seen = set()
            for index, (person, address, codex) in enumerate([(name, email, False)] + extra):
                identity = address or person
                if identity in seen:
                    continue
                seen.add(identity)
                if identity not in people:
                    people[identity] = dict(name=person, contact=contact(person, address),
                                            codex=0, commits=0, coauthored=0, added=0,
                                            removed=0, first=date, last=date, months=Counter())
                record = people[identity]
                record["commits"] += 1
                record["codex"] += int(codex)
                record["coauthored"] += int(index > 0)
                record["first"] = min(record["first"], date)
                record["last"] = max(record["last"], date)
                record["months"][date[:7]] += 1
                record["added"] += added
                record["removed"] += removed
        offset += len(batch)
        if len(batch) < 2000:
            break
    return sorted(people.values(), key=lambda p: -p["commits"])

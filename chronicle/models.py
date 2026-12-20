"""Git objects and lossless file identities."""

from dataclasses import dataclass, field


def display(raw: bytes) -> str:
    """Keep control characters visible without changing the bytes passed to Git."""
    text = raw.decode("utf-8", "backslashreplace")
    return "".join(c if c.isprintable() else ascii(c)[1:-1] for c in text)


@dataclass(slots=True)
class Commit:
    oid: str
    parents: list[str]
    author: str
    date: str
    title: str
    refs: list[str] = field(default_factory=list)
    lane: int = -1
    color: int = 0
    coauthors: list[str] = field(default_factory=list)
    contacts: tuple = ()
    codex: bool = False

    def node(self):
        return dict(oid=self.oid, parents=self.parents, author=self.author, date=self.date,
                    title=self.title, refs=self.refs, lane=self.lane, color=self.color,
                    coauthors=self.coauthors, codex=self.codex)


@dataclass(slots=True)
class File:
    path: bytes
    code: str
    area: str
    added: int = 0
    removed: int = 0
    binary: bool = False
    source: bytes = b""

    def view(self) -> dict:
        label = (display(self.source) + " → " if self.source else "") + display(self.path)
        return dict(path=display(self.path), label=label, code=self.code, area=self.area,
                    group="untracked" if self.code == "?" else self.area,
                    added=self.added, removed=self.removed, binary=self.binary)

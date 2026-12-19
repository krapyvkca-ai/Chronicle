"""Measure local, end-to-end opens and 2 seconds of automated timeline pans."""

import os
import statistics
import subprocess
import tempfile
import time
from pathlib import Path

from large import long_history
from chronicle.git import Repository
from chronicle.graph import layout


def rss(pid):
    """Sample only the test host, its worker and their own child processes."""
    try:
        path = Path("/proc") / str(pid)
        own = int((path / "statm").read_text().split()[1]) * os.sysconf("SC_PAGE_SIZE")
        return own + sum(rss(int(c)) for c in (path / f"task/{pid}/children").read_text().split())
    except (FileNotFoundError, ProcessLookupError, IndexError):
        return 0


def measure(count):
    root = long_history(count)
    repo = Repository(root)
    head = repo.head()
    commits, _ = repo.history(head, repo.refs())
    samples = []
    for _ in range(5):
        start = time.perf_counter()
        layout(commits, head)
        samples.append(1000 * (time.perf_counter()-start))
    proc = subprocess.Popen(["build/ui-test", "", "--bench", root], stdout=subprocess.PIPE)
    peak = 0
    deadline = time.monotonic()+45
    while proc.poll() is None:
        peak = max(peak, rss(proc.pid))
        time.sleep(0.01)
        if time.monotonic() > deadline:
            proc.kill()
            raise TimeoutError("UI benchmark stalled")
    if proc.returncode:
        raise RuntimeError("Qt benchmark failed")
    first, second, gap, pan, frames = map(int, proc.stdout.read().split())
    print(f"| {count} | {len(commits)} | {first} | {second} | {statistics.median(samples):.1f} "
          f"| {peak/1048576:.1f} | {gap} | {pan} | {frames} |", flush=True)


if __name__ == "__main__":
    work = Path("tests/work").resolve()
    work.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(dir=work) as home:
        os.environ.update(HOME=home, XDG_CONFIG_HOME=home, XDG_CACHE_HOME=home, XDG_DATA_HOME=home,
                          QT_QPA_PLATFORM="offscreen", QT_QUICK_BACKEND="software",
                          QT_FORCE_STDERR_LOGGING="1", GIT_CONFIG_GLOBAL=os.devnull,
                          GIT_CONFIG_NOSYSTEM="1")
        for size in (100, 1000, 10000, 100000):
            measure(size)

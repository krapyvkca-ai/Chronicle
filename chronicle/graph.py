"""Left-to-right DAG layout independent of the Qt scene."""

from dataclasses import asdict
from heapq import heappop, heappush

from .models import Commit


def layout(commits: list[Commit], head: str) -> dict:
    """Pin HEAD's first-parent chain and pack the remaining chains into lanes.

    Input is in reverse Git date-order (parents before children). Intervals
    reserve space to route the fork and merge at the ends of each chain.
    """
    index = {c.oid: i for i, c in enumerate(commits)}
    children = [[] for _ in commits]
    for i, c in enumerate(commits):
        c.lane = -1
        c.color = 0
        for parent in c.parents:
            if parent in index:
                children[index[parent]].append(i)

    def trace(tip):
        chain = []
        while tip is not None and commits[tip].lane == -1:
            node = commits[tip]
            node.lane = -2
            chain.append(tip)
            tip = index.get(node.parents[0]) if node.parents else None
        return chain, tip

    if head in index:
        for i in trace(index[head])[0]:
            commits[i].lane = 0
    chains = []
    for i in reversed(range(len(commits))):
        if commits[i].lane != -1:
            continue
        chain, fork = trace(i)
        start = fork if fork is not None else chain[-1]
        end = max(children[i], default=i)
        chains.append((start, end, chain))

    active, free = [], []
    lanes = int(head in index)
    for series, (start, end, chain) in enumerate(sorted(chains)):
        while active and active[0][0] <= start:
            _, lane = heappop(active)
            heappush(free, lane)
        if free:
            lane = heappop(free)
        else:
            lane = lanes
            lanes += 1
        heappush(active, (end, lane))
        for i in chain:
            commits[i].lane = lane
            commits[i].color = 1 + series % 5

    # Edge intervals are indexed in blocks so panning doesn't scan the DAG.
    bins = [[] for _ in range((len(commits) + 63) // 64)]
    edges, long_edges = [], []
    for i, c in enumerate(commits):
        for position, parent in enumerate(c.parents):
            if parent not in index:
                continue
            j = index[parent]
            edge = [j, i, position > 0]
            if i - j > 2048:
                long_edges.append(edge)
                continue
            for block in range(j // 64, i // 64 + 1):
                bins[block].append(len(edges))
            edges.append(edge)
    return dict(nodes=[asdict(c) for c in commits], lanes=lanes,
                headIndex=index.get(head, -1), edges=edges, bins=bins, longEdges=long_edges)

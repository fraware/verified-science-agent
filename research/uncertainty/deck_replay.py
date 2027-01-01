"""Independent replay of the concrete uniform lotteries in the Lean sources.

Ignore all declared coverage claims and proof splits. Read only the actual
query trees. Use exhaustive five-label oracles and joint seven-label traces.
"""

import re
from itertools import combinations
from pathlib import Path


def trees(path, n):
    """Parse only the canonical generated shape, rejecting unconsumed bytes."""
    source = path.read_text().split("def tickets : List Ticket := [")[1].split(
        "def casesList")[0]
    for part in source.split("⟨")[1:]:
        data = part.split(", [", 1)[0].strip()
        token = re.compile(r"\s*(\.ask|\.leaf|none|some|∅|\{[0-9,]+\}|[()])")
        at = 0

        def take(want=None):
            nonlocal at
            m = token.match(data, at)
            if not m or (want and want != m[1]):
                raise ValueError(f"unexpected tree token at {at}")
            at = m.end()
            return m[1]

        def panel():
            a = take()
            if a == "∅":
                return 0
            bits = [int(x) for x in a[1:-1].split(",")]
            if len(set(bits)) != len(bits) or max(bits) >= n:
                raise ValueError("invalid panel")
            return sum(1 << x for x in bits)

        def parse():
            take("(")
            kind = take()
            if kind == ".ask":
                result = panel(), parse(), parse()
            elif kind == ".leaf":
                if take() == "none":
                    result = None
                else:
                    take("some")
                    result = panel()
                    take(")")
            else:
                raise ValueError("invalid node")
            take(")")
            return result

        tree = parse()
        if at != len(data):
            raise ValueError("trailing data")
        yield tree


def ideals(n):
    if n == 0:
        yield 0
        yield 1
        return
    smaller = list(ideals(n-1))
    for lo in smaller:
        for hi in smaller:
            if hi & ~lo == 0:
                yield lo | (hi << (1 << (n-1)))


def play(tree, passes):
    while isinstance(tree, tuple):
        x, left, right = tree
        tree = left if passes >> x & 1 else right
    return tree


def exhaustive(deck):
    total = 0
    worst = len(deck)
    for passes in ideals(5):
        total += 1
        bad = [x for x in range(32) if not passes >> x & 1]
        j = min(map(int.bit_count, bad), default=6)
        accept = {x for x in bad if x.bit_count() == j} or {None}
        worst = min(worst, sum(play(t, passes) in accept for t in deck))
    assert total == 7581
    return worst


def pairwise(deck):
    """Bound the number of simultaneous errors by one.

    Each signature overestimates possible lost minimum witnesses. Two
    signatures sharing a witness need mutually consistent replies to matter.
    """
    down = [sum(1 << x for x in range(128) if x & y == x) for y in range(128)]
    # Include the feasibility witness at bit 128 only before a failure.
    allowed = [sum(1 << x for x in range(128) if x.bit_count() <= j) for j in range(8)]
    full = (1 << 129)-1

    def leaves(t, yes, no, live):
        if isinstance(t, tuple):
            x, left, right = t
            if not no & down[x]:
                yield from leaves(left, yes | down[x], no, live & ~down[x])
            if not yes >> x & 1:
                yield from leaves(right, yes, no | (1 << x), live & allowed[x.bit_count()])
        else:
            if t is None:
                live &= ~(1 << 128)
            elif no >> t & 1:
                # The answer fails, hence it loses only to a smaller panel.
                live &= allowed[t.bit_count()-1] if t else 0
            else:
                live &= ~(1 << t)
            if live:
                yield yes, no, live

    traces = [list(leaves(t, 0, 0, full)) for t in deck]
    for a, b in combinations(traces, 2):
        for yes, no, live in a:
            for other_yes, other_no, other_live in b:
                if live & other_live and not (no & other_yes or yes & other_no):
                    raise AssertionError("potential simultaneous loss")
    return len(deck)-1


def depth(t):
    return 0 if not isinstance(t, tuple) else 1 + max(depth(t[1]), depth(t[2]))


def replay(root):
    if not __debug__:
        raise RuntimeError("run without -O")
    for n, cap, length, hits in ((5, 4, 23, 8), (5, 5, 9, 4), (5, 6, 37, 20),
                                 (7, 24, 3, 2), (7, 27, 4, 3)):
        deck = list(trees(root / f"K{cap}.lean", n))
        assert len(deck) == length and max(map(depth, deck)) == cap
        assert (exhaustive if n == 5 else pairwise)(deck) == hits
        print(n, cap, hits, length)


if __name__ == "__main__":
    replay(Path(__file__).resolve().parents[2] / "formal")

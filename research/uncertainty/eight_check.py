"""Orbit certificates for depth three. No enumeration of the hereditary inputs."""

import json
from fractions import Fraction
from math import comb
from pathlib import Path


def rank(x, n):
    return n + 1 if x is None else x.bit_count()


def labels(tree, n, k=3):
    if k == 0:
        assert tree is None or type(tree) is int and 0 <= tree < 1 << n
        return [tree], []
    t, yes, no = tree
    assert type(t) is int and 0 <= t < 1 << n
    a, left = labels(yes, n, k - 1)
    b, right = labels(no, n, k - 1)
    return a + b, [t] + left + right


def covers(tree, x, tied, known=()):
    """Check all transcripts compatible with x being a minimum, overapproximating."""
    if not isinstance(tree, list):
        return tree == x or tree in known
    t, yes, no = tree
    if x is None or t.bit_count() < x.bit_count():
        return covers(yes, x, tied, known)
    if t & x == x:
        return covers(no, x, tied, known)
    if not covers(yes, x, tied, known):
        return False
    if t.bit_count() > x.bit_count():
        return covers(no, x, tied, known)
    return not tied or covers(no, x, tied, known + (t,))


def loss(n, x, panels):
    """Union bound per other minimum, conditional on x mapping to a specified one."""
    if x is None:
        return 0
    j = x.bit_count()
    result = Fraction()
    for y in panels - {x}:
        if rank(y, n) == j:
            i = (x & y).bit_count()
            result += Fraction(1, comb(j, i) * comb(n - j, j - i))
    return result


def audit_rows(n, r, rows):
    counts = [comb(n, j) if j <= r + 1 else 0 for j in range(n + 1)] + [1]
    mass = [Fraction() for _ in counts]
    robust = mass.copy()
    for a, b, tree in rows:
        weight = Fraction(a, b)
        assert weight > 0
        out, tested = labels(tree, n)
        assert len(set(out)) == 8
        protected = set()
        for x in out:
            assert covers(tree, x, False)
            assert loss(n, x, set(out + tested)) <= Fraction(1, 3)
            j = rank(x, n)
            mass[j] += weight
            if covers(tree, x, True):
                protected.add(j)
        for j in protected:
            robust[j] += weight
    assert mass == counts
    assert all(4 * a >= b for a, b in zip(robust, counts, strict=True))
    return Fraction(8, sum(counts))


def sample(record, rng):
    """Draw a labeled tree using the integer sampler in fixed_replay."""
    from fixed_replay import draw

    n, r = record["n"], record["r"]
    count = 1 + sum(comb(n, j) for j in range(min(r + 1, n) + 1))
    return draw([(8 * a, count * b, tree) for a, b, tree in record["rows"]], n, rng)


def audit():
    if not __debug__:
        raise RuntimeError("run without -O")
    pending = {(7, 4), (7, 5), (7, 6), (9, 5), (9, 6), (9, 7), (9, 8), (11, 6)}
    for record in json.loads(Path(__file__).with_name("eight_rows.json").read_text()):
        pending.remove((record["n"], record["r"]))
        print(record["n"], record["r"], audit_rows(**record))
    assert not pending


if __name__ == "__main__":
    audit()

"""Exact checks for the subset-oracle theorem, independent of the Lean strategy."""
from functools import lru_cache
from math import comb


def truth_tables(n, r):
    """Enumerate all Boolean tables, retaining downward-closed passes with the promise."""
    for passes in range(1 << (1 << n)):
        minimum = n + 1
        answers = set()
        for a in range(1 << n):
            parents_pass = all(
                (passes >> (a ^ (1 << i))) & 1 for i in range(n) if a & (1 << i)
            )
            if passes & (1 << a):
                if not parents_pass:
                    break
            elif parents_pass:
                size = a.bit_count()
                if size > r + 1:
                    break
                if size < minimum:
                    answers.clear()
                    minimum = size
                if size == minimum:
                    answers.add(a)
        else:
            yield passes, answers or {None}


def depth(n, tables):
    """Try every informative test. Terminate exactly when a common answer exists."""
    queries = [0] * (1 << n)
    terminals = {}
    for i, (table, answers) in enumerate(tables):
        for a in answers:
            terminals[a] = terminals.get(a, 0) | (1 << i)
        for a in range(1 << n):
            if table & (1 << a):
                queries[a] |= 1 << i

    @lru_cache(None)
    def opt(state):
        if any(state & group == state for group in terminals.values()):
            return 0
        parts = {state & query for query in queries}
        return 1 + min(max(opt(y), opt(state ^ y)) for y in parts - {0, state})

    return opt((1 << len(tables)) - 1)


def test_all_tables():
    for n in range(2, 5):
        for r in range(1, n):
            tables = list(truth_tables(n, r))
            if r == n - 1:
                assert len(tables) == {2: 6, 3: 20, 4: 168}[n]
            q = depth(n, tables)
            assert q == 1 + comb(n, min(r, n // 2))
            assert (q == comb(n, r) + 1) == (2 * r <= n + 1)
    assert depth(3, list(truth_tables(3, 0))) == 3  # excluded rank


def test_ordered_leaf_costs():
    """Reoptimize the prefix decision tree without reading the Lean certificates."""
    def best(m, a, end, sentinel):
        @lru_cache(None)
        def cost(i, j):
            if i + 1 == j:
                if sentinel and i == end:
                    return 0
                partners = min(2 * m, i // 2 * 2)
                return (partners - 1).bit_length()
            return 1 + min(max(cost(i, c), cost(c, j)) for c in range(i + 1, j))
        return cost(a, end + int(sentinel))

    for n in range(4, 20):
        suffix = 0 if n % 2 == 0 else (3 if n == 5 else 5)
        m = (n - suffix) // 2
        if n == 8:
            assert best(m, 2, n, True) == 6
            assert 1 + max(best(4, 2, 6, False), best(1, 2, 8, True)) == 5
        else:
            assert best(m, 2, n, True) <= n // 2 + 1
        if suffix:
            assert best(suffix // 2, 2, suffix, False) <= n // 2

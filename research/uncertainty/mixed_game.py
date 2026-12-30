"""Small exact minimax experiments. Python 3.10+ and SciPy with HiGHS.

A float LP proposes a saddle point. Both directions are rechecked with
integers or Fractions. An uncertified result raises instead of rounding.
"""
from functools import lru_cache
from fractions import Fraction as Q
from itertools import permutations
from math import lcm
import json

from scipy.optimize import linprog


def games(n, r, failed=False, unique=False):
    """Enumerate antichains of minimal failures on labelled inputs."""
    cells = range(1 << n)

    def visit(options, edges):
        if edges or not failed:
            size = min(map(int.bit_count, edges), default=n + 1)
            winners = [a for a in edges if a.bit_count() == size] or [None]
            if not unique or len(winners) == 1:
                yield edges, winners
        for i, a in enumerate(options):
            tail = [b for b in options[i + 1:] if a & b not in (a, b)]
            yield from visit(tail, edges + (a,))

    return list(visit([a for a in cells if a.bit_count() <= r + 1], ()))


class Game:
    """Symmetrize by all label permutations. Bitsets encode sets of worlds."""

    def __init__(self, n, r, failed=False, unique=False, cap=None):
        if not 1 <= r < n <= 4:
            raise ValueError("This exhaustive audit supports 1 <= r < n <= 4")
        self.worlds = games(n, r, failed, unique)
        self.full = (1 << len(self.worlds)) - 1
        self.queries = []
        for a in range(1 << n):
            if cap is None or a.bit_count() <= cap:
                self.queries.append(sum(1 << i for i, (edges, _) in enumerate(self.worlds)
                                        if any(e & a == e for e in edges)))
        self.answers = [sum(1 << i for i, (_, wins) in enumerate(self.worlds) if a in wins)
                        for a in [None, *range(1 << n)]]
        index = {edges: i for i, (edges, _) in enumerate(self.worlds)}
        perms = [[sum(1 << p[j] for j in range(n) if (a >> j) & 1)
                  for a in range(1 << n)] for p in permutations(range(n))]
        self.orbits = []
        seen = set()
        for i, (edges, _) in enumerate(self.worlds):
            if i in seen:
                continue
            orbit = {index[tuple(sorted(p[a] for a in edges))] for p in perms}
            self.orbits.append(sum(1 << j for j in orbit))
            seen.update(orbit)

    def deterministic(self):
        """Return None if some worlds with identical transcripts share no answer."""
        @lru_cache(None)
        def solve(state):
            if any(state & a == state for a in self.answers):
                return 0
            return min((1 + max(solve(y), solve(state ^ y)) for q in self.queries
                        if 0 < (y := q & state) < state), default=float("inf"))
        result = solve(self.full)
        return None if result == float("inf") else result

    def rates(self, mask):
        return [Q((mask & orbit).bit_count(), orbit.bit_count()) for orbit in self.orbits]

    def response(self, k, distribution):
        """Return a realizable success mask maximizing the dual weighted payoff."""
        costs = [p / orbit.bit_count() for p, orbit in zip(distribution, self.orbits) if p]
        active = [o for p, o in zip(distribution, self.orbits) if p]
        scale = lcm(*(x.denominator for x in costs))
        scored = [(int(x * scale), o) for x, o in zip(costs, active)]

        @lru_cache(None)
        def value(mask):
            return sum(c * (mask & o).bit_count() for c, o in scored)

        @lru_cache(None)
        def solve(state, depth):
            best = max((state & a for a in self.answers), key=value)
            if depth and value(best) < value(state):
                for q in self.queries:
                    y = q & state
                    if not y or y == state:
                        continue
                    candidate = solve(y, depth - 1) | solve(state ^ y, depth - 1)
                    if value(candidate) > value(best):
                        best = candidate
                        if value(best) == value(state):
                            break
            return best
        mask = solve(self.full, k)
        return self.rates(mask), Q(value(mask), scale)

    def mixed(self, k):
        """Column generation. Every column is a uniform relabelling of a tree."""
        cols = [self.rates(a) for a in self.answers]
        while True:
            result = linprog([0] * len(cols) + [-1],
                             A_ub=[[-float(x) for x in row] + [1] for row in zip(*cols)],
                             b_ub=[0] * len(self.orbits), A_eq=[[1] * len(cols) + [0]],
                             b_eq=[1], bounds=(0, None), method="highs")
            if not result.success:
                raise ArithmeticError(result.message)
            dual = [Q(-float(x)).limit_denominator(10**7) for x in result.ineqlin.marginals]
            mix = [Q(float(x)).limit_denominator(10**7) for x in result.x[:-1]]
            if min(dual + mix) < 0 or sum(dual) != 1 or sum(mix) != 1:
                raise ArithmeticError("Invalid rational probability vector")
            col, upper = self.response(k, dual)
            lower = min(sum(p * x for p, x in zip(mix, row)) for row in zip(*cols))
            if upper == lower:
                return str(lower)
            if upper < lower or col in cols:
                raise ArithmeticError(f"Unclosed rational gap {lower}..{upper}")
            cols.append(col)


def experiment(n, r):
    game = Game(n, r)
    costs = {}
    for bad in (False, True):
        for one in (False, True):
            key = ("failed" if bad else "either") + ("_unique" if one else "_ties")
            costs[key] = [Game(n, r, bad, one, b).deterministic() for b in range(n + 1)]
    return dict(n=n, r=r, costs=costs, success=[game.mixed(k) for k in range(game.deterministic()+1)])


if __name__ == "__main__":
    print(json.dumps([experiment(n, r) for n in range(2, 5) for r in range(1, n)], indent=2))

"""Sharp finite query depth for one closed affine inequality per label.

Standalone audit. Python >=3.10, z3-solver 4.16 or 5.5. Exhaustive, n<=4.
No feasibility oracle is allowed to see the real coefficients.
"""
from itertools import combinations
import json

import z3

from mixed_game import Game


def realizable(n, d, edges):
    """Simultaneous primal witnesses and normalized Farkas multipliers."""
    # Change coordinates so an independent basis of row normals has
    # thresholds zero and normals equal to the first coordinate vectors.
    # A minimal conflict of size h has normal rank h-1.
    lower = max((e.bit_count() - 1 for e in edges), default=0)
    for rank in range(lower, min(n, d) + 1):
        for basis in combinations(range(n), rank):
            mask = sum(1 << i for i in basis)
            if any(e & mask == e for e in edges):
                continue
            if in_basis(n, rank, edges, basis):
                return True
    return False


def in_basis(n, d, edges, basis):
    sat = z3.SolverFor("QF_NRA")
    a = [[z3.Real(f"a{i}_{j}") for j in range(d)] for i in range(n)]
    b = [z3.Real(f"b{i}") for i in range(n)]
    for j, i in enumerate(basis):
        a[i] = [int(k == j) for k in range(d)]
        b[i] = 0
    for i in set(range(n)) - set(basis):
        sat.add(z3.Or(b[i] == 0, b[i] == 1, b[i] == -1))
    cells = range(1 << n)
    good = [s for s in cells if all(s & e != e for e in edges)]
    for s in good:
        if any(s != t and s & t == s for t in good):
            continue
        x = [z3.Real(f"x{s}_{j}") for j in range(d)]
        for i in range(n):
            if s >> i & 1:
                sat.add(sum(u * v for u, v in zip(a[i], x)) <= b[i])
    for e in edges:
        ids = [i for i in range(n) if e >> i & 1]
        lam = {i: z3.Real(f"y{e}_{i}") for i in ids}
        sat.add(*(y > 0 for y in lam.values()))
        sat.add(sum(lam[i] * b[i] for i in ids) == -1)
        for j in range(d):
            sat.add(sum(lam[i] * a[i][j] for i in ids) == 0)
    status = sat.check()
    if status == z3.unknown:
        raise ArithmeticError(sat.reason_unknown())
    return status == z3.sat


def solve(n, d):
    if not 2 <= n <= 4 or d < 1:
        raise ValueError("use 2 <= n <= 4, d >= 1")
    menu = Game(n, min(n - 1, d))
    mask = 0
    for orbit in menu.orbits:
        edges, _ = menu.worlds[(orbit & -orbit).bit_length() - 1]
        if 0 not in edges and realizable(n, d, edges):
            mask |= orbit
    menu.full = mask
    return mask.bit_count(), menu.deterministic()


if __name__ == "__main__":
    print(json.dumps({f"{n},{d}": solve(n, d) for n in range(2, 5)
                      for d in range(1, n)}, indent=2))


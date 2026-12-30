"""Numerical cross-check of mixed_game.json via a nonsymmetric sequence-form LP.

Run from any directory. Requires SciPy and NumPy. The largest four-label
instances are slow. This diagnostic is independent of the exact saddle check.
"""
from fractions import Fraction
import json
from pathlib import Path
import runpy

import numpy as np
from scipy.optimize import linprog
from scipy.sparse import coo_matrix

HERE = Path(__file__).resolve().parent
truth_tables = runpy.run_path(str(HERE.parents[1] / "tests/test_width.py"))["truth_tables"]


def flow_value(n, r, k):
    """Propagate strategy mass along both possible replies at each state."""
    worlds = list(truth_tables(n, r))
    count = len(worlds)
    queries = [sum(1 << j for j, (table, _) in enumerate(worlds) if (table >> i) & 1)
               for i in range(1 << n)]
    answers = [sum(1 << j for j, (_, win) in enumerate(worlds) if a in win)
               for a in [None, *range(1 << n)]]
    nodes = [((1 << count) - 1, k)]
    ids = {nodes[0]: 0}
    eq, inequality = [], []
    var = 0

    # Appending to the list implements breadth-first traversal. A variable
    # gives the unconditioned mass of selecting one action at one node.
    for i, (state, depth) in enumerate(nodes):
        choices = {terminal & state for terminal in answers} - {0}
        for successes in choices:
            eq.append((i, var, 1))
            while successes:
                bit = successes & -successes
                inequality.append((bit.bit_length() - 1, var, -1))
                successes -= bit
            var += 1
        if depth and state not in choices:
            for a in {q & state for q in queries} - {0, state}:
                eq.append((i, var, 1))
                for child in ((a, depth - 1), (state ^ a, depth - 1)):
                    if child not in ids:
                        ids[child] = len(nodes)
                        nodes.append(child)
                    eq.append((ids[child], var, -1))
                var += 1
    inequality.extend((j, var, 1) for j in range(count))

    def matrix(rows, height):
        i, j, val = zip(*rows)
        return coo_matrix((val, (i, j)), shape=(height, var + 1)).tocsr()

    objective = np.zeros(var + 1)
    objective[-1] = -1
    result = linprog(objective, A_eq=matrix(eq, len(nodes)), b_eq=[1] + [0] * (len(nodes) - 1),
                     A_ub=matrix(inequality, count), b_ub=np.zeros(count), method="highs")
    if not result.success:
        raise ArithmeticError(result.message)
    return -result.fun


if __name__ == "__main__":
    for row in json.loads((HERE / "results/mixed_game.json").read_text()):
        n, r = row["n"], row["r"]
        for k, exact in enumerate(row["success"]):
            if n == 4 and k > 4:
                continue
            value = flow_value(n, r, k)
            if not abs(value - float(Fraction(exact))) < 1e-8:
                raise ArithmeticError((n, r, k, exact, value))
            print(n, r, k, exact, value, flush=True)

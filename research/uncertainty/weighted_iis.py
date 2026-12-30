"""Dense shared-weight LPs with exact, planted minimum report conflicts."""
import json
from random import Random
from time import perf_counter

import highspy as hp
import pyscipopt as sc


def panel(n, d, seed):
    """Integer scores. Permanent simplex. All filler rows pass at every vertex."""
    rng = Random(seed)
    reports = []
    for i in range(d):
        # (2d-1) w_i >= 2. Add a common offset on the simplex.
        offset = 10 + i
        reports.append(([offset + (2*d-1)*(j == i) for j in range(d)], offset+2))
    for _ in range(n-d):
        row = [rng.randrange(1, 1000) for _ in range(d)]
        reports.append((row, min(row)-1))
    order = list(range(n))
    rng.shuffle(order)
    return [reports[i] for i in order], {i for i, t in enumerate(order) if t < d}


def solve(rows, solver):
    d = len(rows[0][0])
    if solver == 'highs':
        m = hp.Highs()
        for key, value in [('output_flag', False), ('threads', 1), ('iis_strategy', 4)]:
            if m.setOptionValue(key, value) != hp.HighsStatus.kOk:
                raise RuntimeError(key)
        w = m.addVariables(d, lb=0)
        m.addConstr(sum(w[i] for i in range(d)) == 1)
        for a, b in rows:
            m.addConstr(sum(x*w[i] for i, x in enumerate(a)) >= b)
        start = perf_counter()
        m.run()
        split = perf_counter()
        if m.getModelStatus() != hp.HighsModelStatus.kInfeasible:
            raise RuntimeError("Unexpected LP verdict")
        status, iis = m.getIis()
        if status != hp.HighsStatus.kOk or not iis.valid_:
            raise RuntimeError(str(status))
        selected = {int(i)-1 for i in iis.row_index_ if i != 0}
    else:
        m = sc.Model()
        m.hideOutput()
        m.setIntParam('parallel/maxnthreads', 1)
        w = [m.addVar(lb=0) for _ in range(d)]
        m.addCons(sum(w) == 1, name='domain')
        for k, (a, b) in enumerate(rows):
            m.addCons(sc.quicksum(x*y for x, y in zip(a, w)) >= b, name=str(k))
        start = perf_counter()
        m.optimize()
        split = perf_counter()
        if m.getStatus() != 'infeasible':
            raise RuntimeError("Unexpected LP verdict")
        m.generateIIS()
        selected = {int(c.name) for c in m.getIIS().getSubscip().getConss()
                    if c.name != 'domain'}
    return selected, [round(1000*t, 4) for t in (split-start, perf_counter()-split)]


def replay():
    results = []
    for solver in ('highs', 'scip'):
        solve(panel(16, 3, 0)[0], solver)
        for n, d in ((64, 4), (256, 8), (1024, 16)):
            for seed in range(3):
                rows, target = panel(n, d, seed)
                # With any planted row removed, uniform weights on the
                # remaining coordinates witness every other inequality.
                for k in target:
                    missing = rows[k][0].index(max(rows[k][0]))
                    if any(sum(a)-a[missing] < (d-1)*b
                           for j, (a, b) in enumerate(rows) if j != k):
                        raise ArithmeticError("Deletion witness failed")
                selected, times = solve(rows, solver)
                results.append(dict(solver=solver, n=n, d=d, seed=seed,
                                    exact=target == selected, size=len(selected),
                                    contains=target <= selected, ms=times))
    return results


if __name__ == '__main__':
    print(json.dumps(replay(), indent=2))

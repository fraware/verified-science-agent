"""Descriptive, offline comparison of exact solvers, including preparation cost."""
import argparse
import json
import platform
import runpy
import statistics
import time
from fractions import Fraction as Q
from itertools import combinations
from pathlib import Path
from random import Random

if __package__:
    from .projection import Projection, panel, dot
    from .regions import alternatives, minimum_basis
else:
    from projection import Projection, panel, dot
    from regions import alternatives, minimum_basis

HERE = Path(__file__).resolve().parent
solve = runpy.run_path(str(HERE / "table1/panel.py"))["solve"]


def cases():
    rng = Random(934159)
    for n in range(1, 5):
        values = [[rng.randrange(6) for _ in range(n)] for _ in range(4)]
        bounds = [(v, v+1) for v in [rng.randrange(4) for _ in values]]
        yield f"seeded-{n}", values, bounds, [(1, 0), (0, 1)]*2
    yield "deletion-trap", [[2]*3, [4,0,0], [0,4,0], [0,0,4]], [(0,1)]*4, [(1,0)]*4
    values = runpy.run_path(str(HERE.parents[1] / "formal/row.py"))["data"]()
    bounds = [(Q(x),Q(y)) for x,y in [
        ("0.59375","0.59385"), ("0.34725","0.34735"),
        ("79.195","79.205"), ("0.19745","0.19755")]]
    yield "archive-4", values, bounds, [(0,0),(0,0),(1,0),(0,1)]


def compare(name, values, bounds, shift):
    rows = panel(values, bounds, shift)
    pts = [(0,0), (0,Q(1,1000)), (Q(2,5),0), (Q(1,5),Q(1,2000)), (1,1)]
    labels = tuple(range(len(values)))
    elapsed = {}

    def timed(key, f):
        start = time.perf_counter_ns()
        out = f()
        elapsed[key] = (time.perf_counter_ns()-start)/1e6
        return out

    def lp(p, subset):
        if not subset:
            return False
        intervals = [(bounds[j][0],bounds[j][1]+dot(shift[j],p)) for j in subset]
        return Q(solve([values[j] for j in subset],intervals)["signed_gap"]) > 0

    def deletion(p):
        t = labels
        if not lp(p,t):
            return None
        for i in labels:
            trial = tuple(j for j in t if i != j)
            if lp(p, trial):
                t = trial
        return t

    def exhaustive(p):
        for size in range(1, len(labels)+1):
            for t in combinations(labels,size):
                if lp(p,t):
                    return t
        return None

    def scan(cuts, p):
        return min((tuple(sorted(c.labels)) for c in cuts if c.slack(p)<0),
                   key=lambda s: (len(s),s),default=None)

    fm = timed("fm_compile", lambda: Projection(rows, nonnegative=True))
    alt = timed("alternative_compile", lambda: alternatives(rows))
    basis, _ = timed("minimize_fm", lambda: minimum_basis(fm.cuts))
    verdicts = timed("lp_feasibility",lambda: [lp(p,labels) for p in pts])
    iis = timed("deletion",lambda: [deletion(p) for p in pts])
    reference = timed("lp_minimum",lambda: [exhaustive(p) for p in pts])
    for key,cuts in [("fm_scan",fm.cuts), ("alternative_scan",alt), ("basis_scan",basis)]:
        result = timed(key,lambda: [scan(cuts,p) for p in pts])
        if result != reference:
            raise ArithmeticError((name,key,result,reference))
    for p,b,t,u in zip(pts,verdicts,iis,reference,strict=True):
        if b != (u is not None) or b != (t is not None):
            raise ArithmeticError("Disagreement on feasibility")
        if t and (not lp(p,t) or any(lp(p,t[:j]+t[j+1:]) for j in range(len(t)))):
            raise ArithmeticError("Invalid deletion IIS")
    return dict(case=name, datasets=len(values[0]), queries=len(pts),
                fm_cuts=len(fm.cuts), alternative_vertices=len(alt),
                minimum_affine=len(basis), minimum_predicates=len({c.labels for c in basis}),
                minimum=reference, deletion=iis), elapsed


def benchmark(repeats):
    if repeats < 1:
        raise ValueError("Need a positive number of repeats")
    records = []
    for case in cases():
        trials = [compare(*case) for _ in range(repeats)]
        record = trials[0][0]
        if any(other != record for other,_ in trials):
            raise ArithmeticError("Non-reproducible result")
        record["median_ms"] = {key: round(statistics.median(t[key] for _,t in trials),4)
                               for key in trials[0][1]}
        record["trials_ms"] = [t for _,t in trials]
        records.append(record)
    return dict(python=platform.python_version(),system=platform.system(),
                arch=platform.machine(),repeats=repeats,results=records)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--repeats", type=int, default=3)
    print(json.dumps(benchmark(parser.parse_args().repeats),indent=2))

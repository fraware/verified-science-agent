"""Synthetic sparse LP/IIS replay. Run separately from the dependency-free CI."""
import json
import platform
import random
from statistics import median
from time import perf_counter

import highspy as hp
import pyscipopt as sc



def instance(n, lengths, seed):
    rows, start = [], 0
    for length in lengths:
        for i in range(length):
            rows.append((start+i, start+(i+1) % length, -int(i == length-1)))
        start += length
    rows.extend((i, i+1, 0) for i in range(start, n))
    perm = list(range(n))
    random.Random(seed).shuffle(perm)
    edges = []
    offset = 0
    for length in lengths:
        edges.append(frozenset(i for i, j in enumerate(perm) if offset <= j < offset+length))
        offset += length
    return [rows[j] for j in perm], edges


def highs(rows):
    m = hp.Highs()
    for key, value in [('output_flag', False), ('threads', 1), ('iis_strategy', 4)]:
        if m.setOptionValue(key, value) != hp.HighsStatus.kOk:
            raise RuntimeError(key)
    x = m.addVariables(len(rows)+1, lb=-hp.kHighsInf)
    for i, j, b in rows:
        m.addConstr(x[i]-x[j] <= b)
    start = perf_counter()
    m.run()
    if m.getModelStatus() != hp.HighsModelStatus.kInfeasible:
        raise RuntimeError('Unexpected LP verdict')
    split = perf_counter()
    status, iis = m.getIis()
    if status != hp.HighsStatus.kOk or not iis.valid_:
        raise RuntimeError(str(status))
    return frozenset(map(int, iis.row_index_)), split-start, perf_counter()-split


def scip(rows):
    m = sc.Model()
    m.hideOutput()
    m.setIntParam('parallel/maxnthreads', 1)
    x = [m.addVar(lb=None) for _ in range(len(rows)+1)]
    for k, (i, j, b) in enumerate(rows):
        m.addCons(x[i]-x[j] <= b, name=str(k))
    start = perf_counter()
    m.optimize()
    if m.getStatus() != 'infeasible':
        raise RuntimeError('Unexpected LP verdict')
    split = perf_counter()
    m.generateIIS()
    iis = m.getIIS()
    result = frozenset(int(c.name) for c in iis.getSubscip().getConss())
    return result, split-start, perf_counter()-split


def cycles(rows):
    """Exact minimum for this family of functional difference graphs."""
    graph = {i: (j, b, k) for k, (i, j, b) in enumerate(rows)}
    if len(graph) != len(rows):
        raise ValueError("This comparator needs outdegree at most one")
    done, conflicts = set(), []
    for start in graph:
        v, path, seen = start, [], {}
        while v in graph and v not in done and v not in seen:
            seen[v] = len(path)
            v, _, k = graph[v]
            path.append(k)
        if v in seen:
            cycle = path[seen[v]:]
            if sum(rows[k][2] for k in cycle) < 0:
                conflicts.append(frozenset(cycle))
        done.update(seen)
    return min(conflicts, key=len, default=None)


def replay():
    results = []
    for n in (64, 256, 1024):
        for lengths in [(3,), (2, 5, 11)]:
            times = {'highs': [], 'scip': []}
            graph_ms = []
            for seed in range(3):
                rows, edges = instance(n, lengths, seed)
                start = perf_counter()
                minimum = cycles(rows)
                graph_ms.append(round((perf_counter()-start)*1000, 4))
                if minimum not in edges or len(minimum) != min(lengths):
                    raise RuntimeError("Graph oracle mismatch")
                def fits(s):
                    return not any(e <= s for e in edges)
                for name, run in [('highs', highs), ('scip', scip)]:
                    result, lp, iis = run(rows)
                    if result not in edges or any(not fits(result-{i}) for i in result):
                        raise RuntimeError((name, seed, result))
                    times[name].append([len(result), round(lp*1000, 4), round(iis*1000, 4)])
            results.append(dict(n=n, blocks=lengths, solver='functional graph',
                                minimum=min(lengths), runs_ms=graph_ms))
            for name, runs in times.items():
                results.append(dict(n=n, blocks=lengths, solver=name, runs=runs,
                                    median_ms=[median(col) for col in list(zip(*runs))[1:]]))
    return results


if __name__ == '__main__':
    for run in (highs, scip, cycles):
        run(instance(32, [3], 0)[0])
    print(json.dumps(dict(highs=hp.Highs().version(), pyscipopt=sc.__version__,
                          platform=platform.machine(), python=platform.python_version(),
                          results=replay()), indent=2))

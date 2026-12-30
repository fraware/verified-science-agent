"""Minimum labelled affine descriptions on fixed polyhedral domains.

Each rule is (support, slack), active when support is contained in the
query. The constant is last. Synthesized rows need not have source prices.
"""
from projection import Projection, Row, exact


def feasible(rows, positive=None):
    """Test weak slacks plus one optional strict slack by homogenization."""
    if not rows and positive is None:
        return True
    scale = (0,) * (len(rows[0] if rows else positive) - 1) + (1,)
    system = [Row(None, tuple(-x for x in v), 0, ()) for v in rows]
    for v in ([scale] if positive is None else [scale, positive]):
        system.append(Row(None, tuple(-x for x in v), -1, ()))
    return not Projection(system).cuts


def neg(v):
    return tuple(-x for x in v)


def independent(initial, candidates):
    """Greedy basis extension modulo known equations, including constants."""
    pivots = {}
    for group, rows in enumerate((initial, candidates)):
        for v in rows:
            w = tuple(map(exact, v))
            for j, p in pivots.items():
                w = tuple(x - w[j]*y for x, y in zip(w, p, strict=True))
            if any(w):
                j = next(i for i, x in enumerate(w) if x)
                pivots[j] = tuple(x / w[j] for x in w)
                if group:
                    yield v


def local(base, own):
    if not feasible(base):
        return []
    all_rows = base + own
    if not feasible(all_rows):
        return [(0,)*(len(own[0])-1) + (-1,)]
    fixed = [v for v in base if not feasible(all_rows, v)]
    equations, facets = [], []
    for v in own:
        (facets if feasible(all_rows, v) else equations).append(v)
    output = list(independent(fixed, equations))
    if output or any(feasible(base, v) for v in fixed):
        output.append(tuple(-sum(col) for col in zip(*fixed, *output, strict=True)))
    while facets:
        v = facets.pop()
        if feasible(base + output + facets, neg(v)):
            output.append(v)
    return output


def minimize(rules, domain=()):
    """Minimize rule count. Exact elimination budget exhaustion raises."""
    fixed = [tuple(map(exact, v)) for v in domain]
    inputs = [(frozenset(s), tuple(map(exact, v))) for s, v in rules]
    rows = fixed + [v for _, v in inputs]
    if rows and (not rows[0] or any(len(v) != len(rows[0]) for v in rows)):
        raise ValueError("Inconsistent affine dimensions")
    if any(type(i) is not int or i < 0 for s, _ in inputs for i in s):
        raise ValueError("Expected nonnegative integer labels")
    output = []
    for s in sorted({s for s, _ in inputs}, key=lambda t: (len(t), sorted(t))):
        base = fixed + [v for t, v in output if t < s]
        own = [v for t, v in inputs if t == s]
        output.extend((s, v) for v in local(base, own))
    for system, targets in ((inputs, output), (output, inputs)):
        for s, v in targets:
            if feasible(fixed + [w for t, w in system if t <= s], neg(v)):
                raise ArithmeticError("Equivalence check failed")
    return output

"""Conservative natural-log KL queries over mixtures of paired predictions."""
from fractions import Fraction as Q
from functools import lru_cache
from itertools import combinations
from projection import exact


@lru_cache(maxsize=2048)
def _log(x, n):
    if x == 1:
        return Q(0), Q(0)
    # Locate adjacent dyadics bracketing the nth root by integer comparisons.
    scale = 1 << (2*n.bit_length() + 16)
    lo, hi = 0, scale
    target = x.numerator * scale**n
    while hi**n * x.denominator < target:
        hi *= 2
    while hi-lo > 1:
        mid = (hi+lo)//2
        if mid**n * x.denominator <= target:
            lo = mid
        else:
            hi = mid
    if not lo:
        lower, upper = _log(1/x, n)
        return -upper, -lower
    return n*(1-Q(scale, lo)), n*(Q(hi, scale)-1)


def _bounds(points, n):
    low = high = 0
    tangent = [Q(0)]*len(points)
    for col in zip(*points, strict=True):
        xs, ys = zip(*col)
        l, u, p, q = min(xs), max(xs), min(ys), max(ys)
        a, b = _log(l/q, n)[0], _log(u/p, n)[1]
        low += min(l*a, u*a)
        high += max(l*b, u*b)
        ratio = sum(xs)/sum(ys)
        log_lo = _log(ratio, n)[0]
        for j, (x, y) in enumerate(col):
            tangent[j] += x*log_lo + x - ratio*y
    return max(0, low, min(tangent)), high


def audit(pairs, band, *, cells=63, power=128):
    """Existential closed band. Return witness weights, exclusion or unknown."""
    if type(power) is not int or not 1 <= power <= 4096 or type(cells) is not int or cells < 1:
        raise ValueError("Invalid budget")
    lo, hi = map(exact, band)
    points = []
    for p, q in pairs:
        p, q = tuple(map(exact, p)), tuple(map(exact, q))
        if sum(p) != 1 or sum(q) != 1 or min(p+q) <= 0:
            raise ValueError("Expected strictly positive distributions")
        points.append(tuple(zip(p, q, strict=True)))
    if not points or lo > hi or any(len(x) != len(points[0]) for x in points):
        raise ValueError("Invalid panel or band")
    size = len(points)
    weights = [tuple(Q(i == j) for j in range(size)) for i in range(size)]
    stack = [(points, weights)]
    unresolved = False
    while stack and cells:
        vertices, w = stack.pop()
        cells -= 1
        a, b = _bounds(vertices, power)
        if b < lo or hi < a:
            continue
        for v, weight in zip(vertices, w):
            a, b = _bounds([v], power)
            if lo <= a and b <= hi:
                return "witness", weight
        if size == 1:
            unresolved = True
            continue
        def dist(ij):
            i, j = ij
            return sum((x-y)**2 for x, y in zip(w[i], w[j]))
        i, j = max(combinations(range(size), 2), key=dist)
        mid = tuple(tuple((x+y)/2 for x, y in zip(r, s))
                    for r, s in zip(vertices[i], vertices[j]))
        mw = tuple((x+y)/2 for x, y in zip(w[i], w[j]))
        for k in (i, j):
            child, cw = vertices.copy(), w.copy()
            child[k], cw[k] = mid, mw
            stack.append((child, cw))
    return ("unknown" if unresolved or stack else "excluded"), None

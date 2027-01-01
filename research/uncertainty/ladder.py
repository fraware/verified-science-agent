"""Odd rational and linear bands, d >= 5. Construct a tree implicitly and audit its depth."""
from fractions import Fraction
from itertools import combinations
from math import ceil, comb, lcm
from pathlib import Path
from runpy import run_path
from types import SimpleNamespace

Band = run_path(str(Path(__file__).with_name("band.py")))["Band"]


def target(d, k):
    n = 2*d+1
    if d < 5 or not comb(n, d-2)+3 <= k < comb(n, d):
        raise ValueError("outside the ladder range")
    return min(Fraction(k, comb(n, d)+1),
               Fraction(2*k*(k-1), (2*comb(n, d)+1)*(k-1)+comb(n, d-1)+1))


def bits(x):
    while x:
        yield x & -x
        x &= x-1


def shadow(xs):
    return {x ^ bit for x in xs for bit in bits(x)}


def fill(core, choices, count):
    result = set(core)
    for x in sorted(choices):
        if len(result) >= count:
            break
        result.add(x)
    if len(result) != count:
        raise ValueError("insufficient slack")
    return result


def scaffold(d):
    """Provide enough ordinary subsets of each prefix, even after collisions."""
    a = (1 << (d+3))-1
    top = set(sorted(a ^ b for b in bits(a))[:3])
    mid = set(sorted(shadow(top))[:5])
    low = set(sorted(shadow(mid))[:6])
    for q in range(4, d+1):
        bit = 1 << (d+q-1)
        for omit in (1, 2):
            x = bit | (((1 << d)-1) ^ omit)
            low.add(x)
            mid.add(x | (1 << d))
            top.add(x | (3 << d))
    return low, mid, top


class Ladder:
    """Precompute the layers once. Cost in space is exponential in d."""

    def __init__(self, d, k):
        self.p = target(d, k)
        self.d, self.k = d, k
        self.n = n = 2*d+1
        self.layers = [tuple(sum(1 << x for x in a) for a in combinations(range(n), j))
                       for j in range(n+1)]
        # Reuse the rational mode table without constructing the subset cache.
        model = SimpleNamespace(n=n, d=d, outer=comb(n, d-1), layer=self.layers,
                                target=lambda _: self.p)
        self.rows = list(Band.modes(model, k))
        self.den = lcm(*(w.denominator for w, *_ in self.rows))
        self.check_masses()

    def check_masses(self):
        if sum(row[0] for row in self.rows) != 1 or any(row[0] <= 0 for row in self.rows):
            raise ArithmeticError("invalid mixture")
        for j, layer in enumerate(self.layers):
            covered = sum(w*(keep[j]+counts[j]) for w, _, keep, counts in self.rows)
            if covered < self.p*len(layer):
                raise ArithmeticError("singleton deficit")
            if j > self.d and sum(w*keep[j] for w, _, keep, _ in self.rows) < self.p:
                raise ArithmeticError("retention deficit")
        if sum(w*keep[-1] for w, _, keep, _ in self.rows) < self.p:
            raise ArithmeticError("feasibility deficit")

    def build(self, row, rng):
        d, n = self.d, self.n
        _, last, keep, counts = row
        L = self.layers
        full = (1 << n)-1
        pools = [set() for _ in L]
        core = set()
        for i in range(d):
            pools[i] = fill(core, L[i], counts[i])
            core = {x | ((full ^ x) & -(full ^ x)) for x in pools[i]}
        core_h = {x | ((full ^ x) & -(full ^ x)) for x in core}
        core_j = {x | ((full ^ x) & -(full ^ x)) for x in core_h}
        pivots = [(1 << j)-1 for j in range(n+1)]
        if last == n:
            low, mid, top = scaffold(d)
            core |= low
            core_h |= mid
            core_j |= top
        if last >= d+2:
            J = fill(core_j, L[d+2], counts[d+2])
            y = pivots[d+2] = rng.choice(L[d+2])
            pools[d+2] = fill(J-{y}, set(L[d+2])-{y}, counts[d+2])
            allowed = shadow(pools[d+2] | {y})
            inside = set(sorted(shadow({y}))[:3])
            core_h |= inside
        else:
            allowed = set(L[d+1])
        H = fill(core_h, allowed, counts[d+1])
        x = pivots[d+1] = rng.choice(L[d+1])
        pools[d+1] = fill(H-{x}, allowed-{x}, counts[d+1])
        extra = set(sorted(shadow({x}))[:3])
        if last >= d+2:
            extra.update(sorted(shadow(inside)-extra)[:2])
        pools[d] = fill(core | extra, shadow(pools[d+1] | {x}), counts[d])
        if last == n:
            for j in range(d+3, n+1):
                pools[j] = set(L[j])-{pivots[j]}
        return pivots, pools

    def audit(self, row, plan):
        _, last, keep, counts = row
        roots, pools = plan
        layers = [a.copy() for a in pools]
        for j, layer in enumerate(layers):
            if len(layer) != counts[j] or not layer.issubset(self.layers[j]):
                raise ArithmeticError("invalid ordinary pool")
            if self.d < j <= last:
                if roots[j] in layer or roots[j] not in self.layers[j]:
                    raise ArithmeticError("invalid pivot")
                layer.add(roots[j])
            if j and j <= last and not layers[j-1].issubset(shadow(layer)):
                # A passed pivot never needs to be lifted.
                if layers[j-1]-shadow(layer)-({roots[j-1]} if j-1 > self.d else set()):
                    raise ArithmeticError("uncovered lower panel")
        passed = []
        for j in range(self.d+1, last+2):
            if j == self.n+1:
                break
            cap = self.k-(min(j,last)-self.d)
            for i in range(j):
                live = sum(all(a & x != a for x in passed) for a in pools[i])
                reserve = (i == j-1)*(1-keep[j])
                if live and live+j-1-i > cap+reserve:
                    raise ArithmeticError((j, i, live, cap, reserve))
            passed.append(roots[j])

    def draw(self, oracle, rng):
        """Use independent uniform mode, pivot and permutation draws."""
        d, n = self.d, self.n
        idx = rng.randrange(self.den)
        for row in self.rows:
            idx -= int(row[0]*self.den)
            if idx < 0:
                break
        _, last, keep, _ = row
        roots, pools = self.build(row, rng)
        perm = [1 << i for i in range(n)]
        rng.shuffle(perm)
        calls = 0

        def rename(a):
            return sum(perm[b.bit_length()-1] for b in bits(a))

        def ask(a):
            nonlocal calls
            calls += 1
            if calls > self.k:
                raise ArithmeticError("budget exceeded")
            return oracle(rename(a))

        answer = None
        passed = []
        for j in range(d+1, last+1):
            if not ask(roots[j]):
                answer = roots[j]
                break
            passed.append(roots[j])
        else:
            j = last+1
            if last < n and keep[j]:
                answer = roots[j]
        reserve = 1-keep[j]
        live = [{a for a in layer if all(a & x != a for x in passed)} for layer in pools[:j]]
        while any(live):
            i = next(i for i, layer in enumerate(live) if layer)
            x = min(live[i])
            for layer in live[i+1:]:
                x = min(y for y in layer if x & y == x)
            if reserve and len(live[-1]) == 1:
                # A guess has no reply. Lower panels must still be searched.
                answer = x
            elif ask(x):
                live = [{y for y in layer if x & y != y} for layer in live]
                continue
            else:
                answer = x
            live.pop()
            reserve = 0
        return None if answer is None else rename(answer), calls

"""Generate and check intermediate odd-layer lotteries, using integer arithmetic.

The verifier rejects any failed coverage or depth condition. These checks are
exponential in label count. The full replay needs no optimizer or network.
"""
from collections import defaultdict
from fractions import Fraction
from functools import cache
from itertools import combinations
from math import ceil, comb, lcm
from random import Random


def elements(bits):
    while bits:
        low = bits & -bits
        yield low.bit_length() - 1
        bits -= low


def family(items):
    return sum(1 << x for x in items)


def subsets(x):
    y = x
    while y:
        yield y
        y = (y-1) & x
    yield 0


@cache
def cells(n, j):
    """Unordered pairs in each orbit of a fixed j-panel's stabilizer."""
    buckets = defaultdict(list)
    pivot = (1 << j) - 1
    layer = (a for a in range(1 << n) if a.bit_count() == j and a != pivot)
    for a, b in combinations(layer, 2):
        key = (*sorted(((a & pivot).bit_count(), (b & pivot).bit_count())),
               (a & b).bit_count(), (a & b & pivot).bit_count())
        buckets[key].append((1 << a) | (1 << b))
    return tuple(buckets.values())


def canonical(n, pivot, pool):
    order = [*elements(pivot), *elements(((1 << n)-1) ^ pivot)]
    return family(sum(1 << order.index(i) for i in elements(a)) for a in elements(pool))


class Band:
    """Masks represent panels. Bit x of a pool represents panel x."""

    def __init__(self, d):
        if d < 2:
            raise ValueError("the construction starts at d=2")
        self.d = d
        self.n = n = 2*d + 1
        self.layer = [[x for x in range(1 << n) if x.bit_count() == j] for j in range(n+1)]
        self.down = [family(subsets(x)) for x in range(1 << n)]
        self.width = comb(n, d)
        self.outer = comb(n, d-1)

    def target(self, k):
        if not 3 <= k < self.width:
            raise ValueError("expected 3 <= k < W")
        return min(Fraction(k, self.width+1),
                   Fraction(2*k*(k-1), (2*self.width+1)*(k-1)+self.outer+1))

    def modes(self, k):
        """Yield mass, last pivot, retention flags and ordinary counts."""
        d, n, v = self.d, self.n, self.outer
        p = self.target(k)
        z = max(p, (v+1)*p/(k-1))
        for mode, mass in enumerate((p, (z-p)/2, (z-p)/2, 1-z)):
            if not mass:
                continue
            last = (n, d+2, d+2, d+1)[mode]
            keep = [0]*(n+2)
            keep[d+1] = int(mode <= 1)
            if mode == 0:
                keep[d+2:] = [1]*(n-d)
            counts = [ceil(len(layer)*p) for layer in self.layer]
            counts[d] = k - keep[d+1]
            counts[d+1] = k - int(mode != 3) - keep[d+2]
            counts[d+2] = min((k-3, k-1, k-1, 0)[mode], v-1)
            for j in range(d+3, n+1):
                counts[j] = (len(self.layer[j])-1)*int(mode == 0)
            if k == v+1:
                # A continuation has only v-1 ordinary positions at d+2.
                # Transfer one free guess to the modes stopping there.
                if mode == 0:
                    yield 2*p-z, last, keep.copy(), counts.copy()
                    mass = z-p
                    keep[d+3] = 0
                    counts[d+2] = v-1
                if mode in (1, 2):
                    keep[d+3] = 1
            yield mass, last, keep, counts

    def propose(self, row, seed):
        """Deterministic candidate ordering. Correctness is checked separately."""
        _, _, _, counts = row
        d, n = self.d, self.n
        rng = Random(seed)
        pivot = [rng.choice(layer) for layer in self.layer]
        pools = []
        for j, layer in enumerate(self.layer):
            order = [x for x in layer if j <= d or x != pivot[j]]
            rng.shuffle(order)
            if d <= j < n:
                order.sort(key=lambda x: x & pivot[j+1] != x)
            pools.append(family(order[:counts[j]]))
        for j in reversed(range(d+2)):
            order = [x for x in self.layer[j] if j <= d or x != pivot[j]]
            rng.shuffle(order)
            above = tuple(elements(pools[j+1]))
            order.sort(key=lambda x: (j >= d and x & pivot[j+1] != x,
                                      -sum(x & y == x for y in above)))
            pools[j] = family(order[:counts[j]])
        return pivot, pools

    def choose(self, live, lower):
        return max(elements(live), key=lambda x: (self.down[x] & lower).bit_count())

    def depth(self, row, plan):
        """All replies are allowed. Forget passed panels outside remaining pools."""
        _, last, keep, _ = row
        pivot, pools = plan
        masks = [sum(pools[:j+1]) for j in range(self.n+1)]

        @cache
        def scan(j, passed, reserve):
            if j < 0:
                return 0
            live = pools[j] & ~passed
            cost = used = 0
            while live.bit_count() > reserve:
                x = self.choose(live, pools[j-1] & ~passed if j else 0)
                used += 1
                cost = max(cost, used + scan(j-1, passed & masks[j-1], 0))
                live ^= 1 << x
                passed |= self.down[x]
            return max(cost, used + scan(j-1, passed & masks[j-1], 0))

        passed = worst = 0
        for j in range(self.d+1, last+1):
            worst = max(worst, j-self.d + scan(j-1, passed, 1-keep[j]))
            passed |= self.down[pivot[j]]
        result = max(worst, last-self.d + scan(last, passed, 1-keep[last+1]))
        scan.cache_clear()
        return result

    def check(self, k, copies):
        """Return the exact mixture only on success. A failed trial proves nothing."""
        if copies <= 0:
            raise ValueError("need a positive number of copies")
        p = self.target(k)
        entries = [(row[0]/copies, row, self.propose(row, seed))
                   for row in self.modes(k) for seed in range(copies)]
        if sum(w for w, _, _ in entries) != 1:
            raise ValueError("invalid mass")
        for w, row, (pivot, pools) in entries:
            _, last, keep, counts = row
            if w <= 0 or any(keep[last+2:]) or any(pools[last+1:]):
                raise ValueError("invalid continuation")
            for j, layer in enumerate(self.layer):
                if (pivot[j] not in layer or pools[j].bit_count() != counts[j]
                        or pools[j] & ~family(layer)
                        or (j > self.d and pools[j] >> pivot[j] & 1)):
                    raise ValueError("invalid pool")
            if self.depth(row, (pivot, pools)) > k:
                raise ValueError("budget exceeded")
        if sum(w*row[2][-1] for w, row, _ in entries) < p:
            raise ValueError("feasibility deficit")
        for j, layer in enumerate(self.layer):
            diag = sum(w*row[2][j] for w, row, _ in entries)
            ordinary = sum(w*pools[j].bit_count() for w, _, (_, pools) in entries)
            if ordinary + diag < len(layer)*p:
                raise ValueError(f"singleton deficit at {j}")
            if j <= self.d:
                continue
            if diag < p:
                raise ValueError(f"pivot deficit at {j}")
            if j > self.d+2:
                # Nonpivot coverage for these ranks comes from complete pools.
                if sum(w for w, _, (_, pools) in entries
                       if pools[j].bit_count() == len(layer)-1) < p:
                    raise ValueError("incomplete upper layer")
                continue
            sources = [(w, canonical(self.n, roots[j], pools[j]))
                       for w, _, (roots, pools) in entries]
            for cell in cells(self.n, j):
                hit = sum(w*sum(bool(a & pool) for a in cell) for w, pool in sources)
                if hit < p*len(cell):
                    raise ValueError(f"pair deficit at {j}")
        return entries

    def expected_seed(self, seed):
        """Check the single paid tree for the conjectured general endpoint.

        A zero-query leaf handles each omitted answer. Return the program,
        omitted panels, and endpoint when the exact maximum depth succeeds.
        """
        k = self.outer+2
        mass, last, keep, counts = next(self.modes(k))
        if last != self.n or not all(keep[self.d+1:]):
            raise ValueError("the paid seed must retain all pivots")
        counts = counts.copy()
        for j in range(self.d):
            counts[j] = len(self.layer[j])
        row = mass, last, keep, counts
        roots, pools = self.propose(row, seed)
        holes = []
        for j, layer in enumerate(self.layer):
            omitted = [x for x in layer if not (pools[j] >> x & 1)
                       and not (j > self.d and roots[j] == x)]
            missing = self.width-k+1 if j in (self.d, self.d+1) else 0
            if len(omitted) != missing:
                raise ValueError("wrong number of omissions")
            holes.extend(omitted)
        if self.depth(row, (roots, pools)) != k:
            raise ValueError("paid tree depth mismatch")
        return [(Fraction(1), row, (roots, pools))], holes, Fraction(1, len(holes)+1)

    def run(self, entries, oracle, rng):
        """Run a checked lottery once, assuming independent uniform draws."""
        den = lcm(*(w.denominator for w, _, _ in entries))
        ticket = rng.randrange(den)
        for w, row, (roots, pools) in entries:
            ticket -= int(w*den)
            if ticket < 0:
                break
        else:
            raise ValueError("invalid ticket")
        order = list(range(self.n))
        rng.shuffle(order)
        return self.execute(row, (roots, pools), oracle, order)

    def execute(self, row, plan, oracle, order=None):
        """Execute one checked deterministic ticket in the given label order."""
        _, last, keep, _ = row
        roots, pools = plan
        if order is None:
            order = range(self.n)
        calls = passed = 0
        answer = None

        def rename(x):
            return sum(1 << order[i] for i in elements(x))

        def ask(x):
            nonlocal calls, passed
            calls += 1
            if oracle(rename(x)):
                passed |= self.down[x]
                return True
            return False

        for j in range(self.d+1, last+1):
            if not ask(roots[j]):
                answer = roots[j]
                reserve = 1-keep[j]
                start = j-1
                break
        else:
            start = last
            reserve = 1-keep[last+1]
            if not reserve and last < self.n:
                answer = roots[last+1]
        for j in range(start, -1, -1):
            live = pools[j] & ~passed
            while live.bit_count() > reserve:
                x = self.choose(live, pools[j-1] & ~passed if j else 0)
                if not ask(x):
                    answer = x
                    break
                live ^= 1 << x
            else:
                if live:
                    answer = next(elements(live))
            reserve = 0
        return None if answer is None else rename(answer), calls


def replay():
    for d, seed in ((2, 0), (3, 2), (4, 1), (5, 0)):
        _, _, endpoint = Band(d).expected_seed(seed)
        print("expected", 2*d+1, endpoint, flush=True)
    for d, start, exceptions in ((2, 4, {4: 3}), (3, 10, {10: 4, 11: 3}),
                                 (4, 39, {39: 2, 40: 3, 41: 3, 42: 3, 43: 2, 44: 2, 56: 2})):
        game = Band(d)
        for k in range(start, game.width):
            entries = game.check(k, exceptions.get(k, 1))
            print(game.n, k, game.target(k), len(entries), flush=True)


if __name__ == "__main__":
    replay()

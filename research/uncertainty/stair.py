"""Odd expected-cost endpoint sampler with a caller-provided uniform index.

Space is exponential in d, proportional to the Boolean lattice. The search
does not materialize the decision tree. A set bit denotes a member label.
"""
from itertools import combinations
from math import comb


def masks(n, i):
    return [sum(1 << x for x in a) for a in combinations(range(n), i)]


class Endpoint:
    """Retain one parent of each lower panel, then pad both middle layers."""

    def __init__(self, d):
        if d < 3:
            raise ValueError("the staircase starts at seven labels")
        self.d = d
        self.n = n = 2*d+1
        self.fuel = comb(n, d-1)+2
        full = (1 << n)-1
        layers = [masks(n, i) for i in range(n+1)]
        holes = []
        for j in (d, d+1):
            required = 1 << (j-d)
            parents = set()
            for a in layers[j-1]:
                free = full ^ a
                parents.add(a | (required if free & required else free & -free))
            for x in layers[j]:
                if len(parents) == self.fuel-1:
                    break
                parents.add(x)
            holes.extend(x for x in layers[j] if x not in parents)
            layers[j] = sorted(parents)
        self.layers = tuple(tuple(layer) for layer in layers)
        self.holes = tuple(holes)
        self.tickets = len(holes)+1
        if self.tickets != 2*(comb(n, d)-comb(n, d-1))-1:
            raise ArithmeticError("invalid ticket count")

    def draw(self, ticket, oracle):
        """Return (answer, paid calls). None denotes feasibility."""
        if not 0 <= ticket < self.tickets:
            raise ValueError("ticket out of bounds")
        if ticket:
            return self.holes[ticket-1], 0
        calls = 0
        prior = None
        for t in range(self.d, self.n):
            probe = (1 << (t+1))-1
            calls += 1
            if not oracle(probe):
                incumbent = probe
                break
            prior = probe
        else:
            return None, calls
        pools = [[a for a in layer if prior is None or a & prior != a]
                 for layer in self.layers[:t+1]]
        while any(pools):
            if calls >= self.fuel:
                raise ArithmeticError("staircase bound violated")
            j = len(pools)-1
            i = next(i for i, layer in enumerate(pools) if layer)
            x = pools[i][0]
            for level in range(i+1, j+1):
                x = next(y for y in pools[level] if x & y == x)
            calls += 1
            if oracle(x):
                pools = [[y for y in layer if x & y != y] for layer in pools]
            else:
                incumbent = x
                pools.pop()
        return incumbent, calls

    def audit(self):
        """Check all lifts and every starting profile after a first failure."""
        for j, layer in enumerate(self.layers[:-1]):
            above = set(self.layers[j+1])
            for a in layer:
                if not any((a | (1 << b)) in above and not a >> b & 1 for b in range(self.n)):
                    raise ArithmeticError("missing parent")
        for t in range(self.d, self.n):
            for i, layer in enumerate(self.layers[:t+1]):
                prior = (1 << t)-1
                live = sum(t == self.d or x & prior != x for x in layer)
                if live+t-i > self.fuel-(t-self.d+1):
                    raise ArithmeticError("insufficient initial credit")

"""Small independent checks. Run the expensive five-row depth audit separately."""

import runpy
from itertools import combinations
from pathlib import Path
from random import Random

ROOT = Path(__file__).resolve().parents[1] / "research" / "uncertainty"


def test_two_path_prices():
    game = runpy.run_path(str(ROOT / "two_paths.py"))
    assert [game["dual"](d) for d in (1, 2)] == [1, 1]
    assert [game["gap"](d) for d in (1, 2)] == [1, 2]


def test_five_row_inclusions():
    game = runpy.run_path(str(ROOT / "five_rows.py"))
    plane, cover, space, universal = game["families"]()
    assert plane < cover < universal
    assert plane < space < universal
    assert list(map(len, [plane, cover, space, universal])) == [1414, 1529, 1509, 1600]
    assert (31,) in universal - space
    assert (3, 28) in space - plane
    assert game["feasible"]({(), (1,), (2,)}, 2)
    assert not game["feasible"]({(), (1,), (2,)}, 1)
    assert game["feasible"]({(1, 2), (2, 4)}, 0)


def test_odd_reconstruction():
    game = runpy.run_path(str(ROOT / "odd_rebuild.py"))
    game["audit"]()


def test_quartet_orbits_and_cross_sum():
    design = runpy.run_path(str(ROOT / "two_query.py"))
    for d in range(1, 5):
        for overlap in range(1, d + 1):
            design["shadow_certificate"](d, overlap)
    for n in (5, 7, 9):
        for r in range(n // 2 + 1, n):
            plans = design["design"](n, r)
            assert all(len(plan) == 5 for plan in plans)


def test_fixed_trees(monkeypatch):
    monkeypatch.syspath_prepend(str(ROOT))
    game = runpy.run_path(str(ROOT / "fixed_replay.py"))
    game["audit"]()


def test_retained_tickets_and_chains():
    game = runpy.run_path(str(ROOT / "odd_tickets.py"))
    replay = runpy.run_path(str(ROOT / "odd_rebuild.py"))
    left, right = game["lists"](5)
    seeds = [(tuple(left[i] for i in ids), tuple(right[i] for i in ids))
             for ids in combinations(range(11), 10)]
    for table in replay["ideals"](5):
        fail = {x for x in range(32) if not table >> x & 1}
        best = min(map(int.bit_count, fail), default=6)
        accept = {x for x in fail if x.bit_count() == best} or {None}
        hits = 0
        for seed in seeds:
            ans, calls = game["run"](5, seed, lambda x, bad=fail: x not in bad)
            hits += ans in accept
            assert calls <= 10
        assert hits >= 10
    small = runpy.run_path(str(ROOT / "two_query.py"))
    for i in range(100):
        row = small["chain_plan"](51, 50, 3, Random(i))
        for t in row:
            assert small["chain_run"](row, lambda x, a=t: a is None or x.bit_count() < a.bit_count()) == t


def test_eight_slot_certificates():
    runpy.run_path(str(ROOT / "eight_check.py"))["audit"]()
    design = runpy.run_path(str(ROOT / "two_query.py"))
    for n, r in [(11, 7), (13, 7), (51, 50)]:
        for i in range(24):
            row = design["paired_plan"](n, r, 3, Random(i))
            assert len(set(row)) == 8
            for t in row:
                ans = design["chain_run"](row, lambda x, y=t: y is None or x & y != y)
                assert ans == t


def test_seven_reference_witnesses():
    runpy.run_path(str(ROOT / "seven_check.py"))["audit"]()


def test_seven_lotteries():
    module = runpy.run_path(str(ROOT / "seven_plans.py"))
    module["audit"]()
    rng = Random(20270101)
    for (r, k), group in module["plans"]().items():
        for j in range(r+2):
            layer = module["LAYERS"][j]
            bad = set(rng.sample(layer, min(3, len(layer))))
            out, count = module["run"](group, lambda x: all(x & a != a for a in bad), rng)
            assert count <= k
            assert out is None or 0 <= out < 128
    seed = module["expected_seed"]()
    selected = set(seed[4])
    for pool in seed[-1]:
        selected.update(module["members"](pool))
    for a in selected:
        # Two different completions with the same unique minimum.
        for reply in (lambda x: x & a != a,
                      lambda x: x.bit_count() <= a.bit_count() and x != a):
            out, count = module["interpret"](seed, reply)
            assert out == a and count <= 23
    assert module["interpret"](seed, lambda x: True)[0] is None


def test_general_band():
    from fractions import Fraction

    module = runpy.run_path(str(ROOT / "band.py"))
    rng = Random(1349)
    for d, seed, endpoint in [(2, 0, 9), (3, 2, 27), (4, 1, 83)]:
        game = module["Band"](d)
        paid, holes, point = game.expected_seed(seed)
        assert point == Fraction(1, endpoint)
        assert len(set(holes)) == endpoint - 1
        assert game.run(paid, lambda x: True, rng)[0] is None
    for d, k, copies, value in [(2, 4, 3, "8/23"), (3, 10, 4, "180/661"), (3, 22, 1, "924/1513"),
                                (4, 39, 2, "988/3233"), (4, 56, 2, "11/25"),
                                (4, 85, 1, "14280/21337"), (4, 86, 1, "86/127")]:
        game = module["Band"](d)
        assert game.target(k) == Fraction(value)
        entries = game.check(k, copies)
        for layer in game.layer:
            bad = set(rng.sample(layer, min(2, len(layer))))
            _, calls = game.run(entries, lambda x: all(x & a != a for a in bad), rng)
            assert calls <= k


def test_uniform_decks():
    runpy.run_path(str(ROOT / "deck_replay.py"))["replay"](ROOT.parents[1] / "formal")


def test_minimum_uniform_band():
    from fractions import Fraction

    module = runpy.run_path(str(ROOT / "uniform_band.py"))
    game = module["Band"](3)
    for k in range(23, 36):
        plans = module["edge"](game) if k == 35 else module["build"](game, k)
        p = Fraction(k, 36)
        assert len(plans) == p.denominator
        cases = [[None]]
        for layer in game.layer[1:]:
            cases.extend([[y] for y in layer])
            cases.append(layer)
            cases.extend([[layer[0], y] for y in layer[1:]])
        for minima in cases:
            def oracle(x, minima=minima):
                return all(y is None or x & y != y for y in minima)

            results = [game.execute(row, plan, oracle) for row, plan in plans]
            assert max(calls for _, calls in results) <= k
            assert sum(answer in minima for answer, _ in results) >= p.numerator


def test_nine_frontier():
    from fractions import Fraction

    module = runpy.run_path(str(ROOT / "frontier.py"))
    for k in range(4, 39):
        assert module["upper"](k) == module["parameters"](k)[0]
    for k, expected in [(4, Fraction(43, 1608)), (5, Fraction(156, 4337))]:
        assert module["upper"](k) == expected
        module["audit_small"](k)
    for k in (6, 12, 13, 38):
        plans = module["band"](k)
        assert module["G"].run(plans, lambda x: True, Random(43))[1] <= k


def test_staircase():
    module = runpy.run_path(str(ROOT / "stair.py"))
    for d, tickets in ((3, 27), (4, 83), (5, 263), (6, 857)):
        game = module["Endpoint"](d)
        game.audit()
        assert game.tickets == tickets
        assert game.draw(0, lambda x: True)[0] is None
        for i, hole in enumerate(game.holes):
            assert game.draw(i+1, lambda x: False) == (hole, 0)
        for j in range(game.n+1):
            answer, calls = game.draw(0, lambda x: x.bit_count() < j)
            assert calls <= game.fuel and answer.bit_count() == j
        if d <= 4:
            for layer in game.layers:
                for a in layer:
                    answer, calls = game.draw(0, lambda x: x & a != a)
                    assert answer == a and calls <= game.fuel


def test_ladder():
    module = runpy.run_path(str(ROOT / "ladder.py"))
    for d, k in ((5, 168), (5, 330), (5, 331), (5, 332), (5, 461), (6, 718)):
        game = module["Ladder"](d, k)
        rng = Random(437)
        for row in game.rows:
            game.audit(row, game.build(row, rng))
        for j in range(game.n+2):
            _, calls = game.draw(lambda x: x.bit_count() < j, rng)
            assert calls <= k

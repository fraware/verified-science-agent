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

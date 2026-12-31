"""Small independent checks. Run the expensive five-row depth audit separately."""

import runpy
from pathlib import Path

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

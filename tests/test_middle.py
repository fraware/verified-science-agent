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

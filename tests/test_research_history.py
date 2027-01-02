"""Exercise the change ledger in an isolated Git repository."""
from pathlib import Path
import runpy
import subprocess
import pytest


ROOT = Path(__file__).resolve().parents[1]


def test_export_tracks_history(tmp_path):
    api = runpy.run_path(str(ROOT / "scripts" / "research_history.py"))

    def git(*args):
        subprocess.run(["git", "-c", "user.name=Test", "-c", "user.email=test@example.org",
                        "-c", "commit.gpgsign=false", *args], cwd=tmp_path, check=True)

    git("init", "-b", "primary")
    p = tmp_path / "space and tab\t.txt"
    p.write_text("first")
    git("add", ".")
    git("commit", "-m", "root")
    git("checkout", "-b", "side")
    p.write_text("second")
    git("commit", "-am", "change")
    git("checkout", "primary")
    (tmp_path / "added").write_bytes(b"\0")
    git("add", ".")
    git("commit", "-m", "parallel")
    git("merge", "--no-ff", "side", "-m", "merge")
    p.unlink()
    git("commit", "-am", "remove")
    report = api["export"](tmp_path)
    rows = report["history"]
    assert len(rows) == 5 and rows[-1]["commit"] == report["head"]
    assert rows[0]["diffs"][0]["parent"] is None
    assert len(rows[-2]["diffs"]) == 2
    assert rows[-2]["diffs"][0]["changes"][0]["status"] == "M"
    assert rows[-2]["diffs"][1]["changes"][0]["status"] == "A"
    deletion = rows[-1]["diffs"][0]["changes"][0]
    assert deletion["path"] == p.name and deletion["status"] == "D"
    assert deletion["old_object"] == rows[-2]["diffs"][0]["changes"][0]["new_object"]
    (tmp_path / "added").write_text("uncommitted")
    assert report == api["export"](tmp_path)
    with pytest.raises(ValueError):
        list(api["records"](b"truncated"))

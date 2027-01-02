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
    verify = runpy.run_path(str(ROOT / "scripts" / "verify_history.py"))["verify"]
    assert verify(report) == (5, 1)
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
    rows[-2]["diffs"][1]["changes"][0]["new_object"] = "1" * len(report["head"])
    with pytest.raises(ValueError, match="tree mismatch"):
        verify(report)
    with pytest.raises(ValueError):
        list(api["records"](b"truncated"))


def test_research_inventory():
    """Catch missing build registrations, stale versions and altered review sheets."""
    from hashlib import sha256
    import json
    import re

    formal = ROOT / "formal"
    check = (formal / "check.sh").read_text(encoding="utf-8")
    build = (formal / "lakefile.toml").read_text(encoding="utf-8")
    modules = check.split("files=(", 1)[1].split(")", 1)[0].split()
    targets = json.loads(build.split("defaultTargets = ", 1)[1].splitlines()[0])
    assert len(modules) == len(set(modules))
    assert sorted(modules) == sorted(p.name for p in formal.glob("*.lean"))
    assert sorted(modules) == sorted(f"{target}.lean" for target in targets)
    version = re.search(r'^version = "([^"]+)"', (ROOT / "pyproject.toml").read_text(), re.M)
    assert version and f"| Package | {version[1]} |" in (ROOT / "docs/README.md").read_text()
    history = ROOT / "research/history"
    notes = (history / "README.md").read_text(encoding="utf-8")
    for name in ("VSA-Blind-Review.md", "VSA-Search-Blind-Supplement.md"):
        assert sha256((ROOT / "docs/review" / name).read_bytes()).hexdigest() in notes
    drafts = json.loads((history / "experiments.json").read_text(encoding="utf-8"))
    for item in drafts.values():
        assert sha256("".join(item["lines"]).encode()).hexdigest() == item["sha256"]

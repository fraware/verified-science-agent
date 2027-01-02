"""Export the committed file history of HEAD, with each merge parent explicit.

Use a full Git checkout. This reads Git objects, never working-tree file
contents. Paths use Git's raw bytes decoded with UTF-8 and surrogateescape.
No timestamps from the host, user credentials or local paths enter the data.
"""
import json
import subprocess
import sys
from pathlib import Path


def git(root, *args):
    return subprocess.check_output(["git", "--no-replace-objects", *args], cwd=root)


def records(raw):
    """Parse NUL-delimited raw diffs. Renames are a deletion plus an addition."""
    parts = raw.split(b"\0")
    if parts.pop() != b"" or len(parts) % 2:
        raise ValueError("incomplete raw Git record")
    for header, path in zip(parts[::2], parts[1::2]):
        old, new, before, after, status = header.decode("ascii").split()
        if not old.startswith(":") or not path or status not in {"A", "D", "M", "T"}:
            raise ValueError(f"unexpected Git record {header!r}")
        yield {
            "path": path.decode("utf-8", "surrogateescape"),
            "status": status, "old_mode": old[1:], "new_mode": new,
            "old_object": before, "new_object": after,
        }


def export(root):
    if git(root, "rev-parse", "--is-shallow-repository").strip() != b"false":
        raise ValueError("full history needed; use git fetch --unshallow")
    head = git(root, "rev-parse", "HEAD").decode().strip()
    history = git(root, "rev-list", "--topo-order", "--reverse", "--parents", head)
    rows = []
    for line in history.decode("ascii").splitlines():
        commit, *parents = line.split()
        date, tree = git(root, "show", "-s", "--format=%cI %T", commit).decode().split()
        diffs = []
        for parent in parents or [None]:
            args = [parent, commit] if parent else ["--root", commit]
            raw = git(root, "diff-tree", "-r", "--raw", "--no-commit-id",
                      "--no-renames", "--no-abbrev", "--ignore-submodules=none", "-z", *args)
            diffs.append({"parent": parent, "changes": list(records(raw))})
        rows.append({"commit": commit, "committed": date, "tree": tree, "diffs": diffs})
    return {"schema": 1, "head": head, "history": rows}


if __name__ == "__main__":
    json.dump(export(Path(__file__).resolve().parents[1]), sys.stdout, indent=2)
    print()

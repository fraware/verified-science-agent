"""Rebuild Git trees from a VSA history export, without a Git checkout.

Compare the head and tree IDs to an independently trusted checkout.
Internal consistency alone does not authenticate the supplied history.
"""
import argparse
import hashlib
import json
from pathlib import Path


def tree_id(files, algorithm):
    """Reconstruct directory objects from raw names, modes and object IDs."""
    root = {}
    for path, entry in files.items():
        node = root
        *parents, leaf = path.encode("utf-8", "surrogateescape").split(b"/")
        for part in parents:
            node = node.setdefault(part, {})
            if not isinstance(node, dict):
                raise ValueError(f"file used as directory: {path}")
        if leaf in node:
            raise ValueError(f"path collision: {path}")
        node[leaf] = entry

    def digest(node):
        # A subtree sorts as if it had a trailing slash, omitted in the object.
        def order(name):
            return name + (b"/" if isinstance(node[name], dict) else b"")

        body = bytearray()
        for name in sorted(node, key=order):
            item = node[name]
            mode, oid = ("40000", digest(item)) if isinstance(item, dict) else item
            body.extend(mode.encode("ascii") + b" " + name + b"\0" + bytes.fromhex(oid))
        header = b"tree " + str(len(body)).encode("ascii") + b"\0"
        return hashlib.new(algorithm, header + body).hexdigest()

    return digest(root)


def verify(report):
    """Check all parent transitions, not only the first-parent chain."""
    head = report["head"]
    if report["schema"] != 1 or len(head) not in (40, 64):
        raise ValueError("unsupported schema or object ID length")
    algorithm = {40: "sha1", 64: "sha256"}[len(head)]
    zero = ("000000", "0"*len(head))
    states = {None: {}}
    tips = set()
    for row in report["history"]:
        commit = row["commit"]
        if commit in states or not row["diffs"]:
            raise ValueError(f"invalid commit record: {commit}")
        parents = set()
        for diff in row["diffs"]:
            parent = diff["parent"]
            if parent not in states or parent in parents or (parent is None and len(row["diffs"]) != 1):
                raise ValueError(f"invalid parent at {commit}")
            parents.add(parent)
            files = states[parent].copy()
            paths = set()
            for change in diff["changes"]:
                path = change["path"]
                old = (change["old_mode"], change["old_object"])
                new = (change["new_mode"], change["new_object"])
                if path in paths or files.get(path, zero) != old:
                    raise ValueError(f"invalid prior state at {commit}: {path}")
                paths.add(path)
                status = change["status"]
                if status == "D" and old != zero and new == zero:
                    del files[path]
                elif ((status == "A" and old == zero) or
                      (status in {"M", "T"} and old != zero)) and new != zero:
                    files[path] = new
                else:
                    raise ValueError(f"invalid change at {commit}: {path}")
            if tree_id(files, algorithm) != row["tree"]:
                raise ValueError(f"tree mismatch at {commit} from {parent}")
        states[commit] = files
        tips.difference_update(parents)
        tips.add(commit)
    if tips != {head}:
        raise ValueError("expected one terminal commit matching the reported head")
    return len(states)-1, len(states[head])


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("report", type=Path)
    args = parser.parse_args()
    data = json.loads(args.report.read_bytes())
    count, size = verify(data)
    print(f"Reconstructed {count} commits through {data['head']} ({size} tracked entries)")

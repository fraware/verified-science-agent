"""Invoke the same offline verifier in distributions and editable checkouts."""

from importlib.util import find_spec
from pathlib import Path
from runpy import run_path


def main():
    if find_spec("vsa._table1") is not None:
        from vsa._table1.verify import main as verify

        return verify()
    # Some editable installers expose only src/. Resolve relative to this
    # module, never the caller's working directory.
    root = Path(__file__).resolve().parents[2]
    script = root / "research/uncertainty/table1/verify.py"
    if (root / "src/vsa/table1.py") != Path(__file__).resolve() or not script.is_file():
        raise RuntimeError("Missing Table 1 verifier. Reinstall the distribution.")
    return run_path(str(script))["main"]()

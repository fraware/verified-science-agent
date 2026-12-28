"""Reacquire the measured PDF sample and reject changed source bytes."""

import argparse
import csv
import re
import subprocess
from pathlib import Path

from prepare import digest


def populate(directory):
    directory.mkdir(exist_ok=True, parents=True)
    with Path(__file__).with_name("results").joinpath("localization.csv").open() as f:
        manifest = {(r["paper"], r["sha256"]) for r in csv.DictReader(f)}
    for paper, expected in sorted(manifest):
        if not re.fullmatch(r"[a-zA-Z0-9.-]+", paper):
            raise ValueError(paper)
        path = directory / (paper + ".pdf")
        if path.exists():
            data = path.read_bytes()
        else:
            url = (
                f"https://arxiv.org/pdf/{paper}"
                if re.fullmatch(r"\d{4}\.\d{5}", paper)
                else f"https://aclanthology.org/{paper}.pdf"
            )
            data = subprocess.check_output(
                ["curl", "-fsSL", "--max-time", "60", "--retry", "2", url]
            )
        if digest(data) != expected:
            raise ValueError(f"{paper} source drift. Recover the recorded version.")
        if not path.exists():
            path.write_bytes(data)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("data", type=Path)
    args = parser.parse_args()
    populate(args.data / "pdf")

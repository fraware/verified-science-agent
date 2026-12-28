"""Generate the standalone public investigation from the numerical ledger."""

import json
import sys
from pathlib import Path

from vsa.support import evaluate

ROOT = Path(__file__).resolve().parents[1]
if __name__ == "__main__":
    report = evaluate(json.loads((ROOT / "examples/study/papers.json").read_text(encoding="utf-8")))
    html = (ROOT / "web/review.html").read_text(encoding="utf-8")
    output = Path(sys.argv[1])
    output.mkdir(parents=True, exist_ok=True)
    data = json.dumps(report, sort_keys=True).replace("<", "\\u003c")
    (output / "index.html").write_text(html.replace("__AUDIT__", data), encoding="utf-8")

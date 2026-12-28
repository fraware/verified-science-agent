"""Re-evaluate on fixed queries, including losses, review volume and strict alignment."""

import argparse
import csv
import json
from itertools import groupby
from operator import itemgetter
from pathlib import Path

from evaluate import TEST_SHA, ledger, match, metrics, normalize
from prepare import digest, fetch
from uncertainty import paired_interval

from vsa import locate, reading


def evaluate(data, test, out):
    base = Path(__file__).with_name("results")
    with (base / "localization.csv").open() as f:
        queries = list(csv.DictReader(f))
    with (base / "diagnostics.csv").open() as f:
        raw = {r["id"]: r for r in csv.DictReader(f)}
    source = {s["claim_id"]: s for s in fetch(data, "dev_task1_release.json")}
    rows = []
    volume = []
    for paper, group in groupby(sorted(queries, key=itemgetter("paper")), key=itemgetter("paper")):
        pdf = data / "pdf" / (paper + ".pdf")
        doc = reading.extract(pdf)
        old = locate.extract(pdf)
        limited = reading.shortlist(doc, len(old["claims"]))
        volume.append(
            dict(
                paper=paper,
                layout=len(old["claims"]),
                reading=len(doc["claims"]),
                budget=len(limited["claims"]),
                pages=doc["pages"],
                regions=len(doc["regions"]),
            )
        )
        for r in group:
            if old["sha256"] != r["sha256"] or doc["sha256"] != r["sha256"]:
                raise ValueError(paper)
            s = source[r["id"]]
            if s["paper_id"] != paper or s["label"] != "Supported":
                raise ValueError(r["id"])
            c = match(s["claim"], doc["claims"])
            leads = [doc["regions"][x["region"]]["name"] for x in c["leads"]] if c else []
            target = r["target"]
            q = match(s["claim"], limited["claims"])
            first = doc["regions"][q["leads"][0]["region"]]["name"] if q and q["leads"] else ""
            exact = bool(c and normalize(s["claim"]) == normalize(c["text"]))
            rows.append(
                dict(
                    id=r["id"],
                    paper=paper,
                    target=target,
                    layout=int(r["top1"]),
                    raw=int(raw[r["id"]]["raw_hit"]),
                    matched=int(bool(c)),
                    budget_first=first,
                    budget_hit=int(first == target),
                    exact=int(exact),
                    direct=int(bool(c and target in c["references"])),
                    top1=int(target in leads[:1]),
                    top3=int(target in leads),
                    returned=len(leads),
                    leads="/".join(leads),
                )
            )
    raw_test = test.read_bytes()
    if digest(raw_test) != TEST_SHA:
        raise ValueError("Unexpected abstract test split")
    sentences = []
    for line in raw_test.splitlines():
        item = json.loads(line)
        for i, (text, label) in enumerate(zip(item["sentences"], item["labels"], strict=True)):
            sentences.append(
                dict(
                    paper=item["paper_id"],
                    sentence=i,
                    gold=int(label),
                    reading=int(bool(reading.locate(text)["claims"])),
                )
            )
    out.mkdir(exist_ok=True, parents=True)
    for filename, values in [("queries", rows), ("volume", volume), ("abstracts", sentences)]:
        ledger(out / (filename + ".csv"), values)
    report = dict(
        sentences=metrics(
            sum(x["gold"] * x["reading"] for x in sentences),
            sum(x["reading"] for x in sentences),
            sum(x["gold"] for x in sentences),
        ),
        candidates={k: sum(r[k] for r in volume) for k in ("layout", "reading", "budget")},
        matched=sum(r["matched"] for r in rows),
        exact=sum(r["exact"] for r in rows),
        budget=metrics(
            sum(r["budget_hit"] for r in rows),
            sum(bool(r["budget_first"]) for r in rows),
            len(rows),
        ),
        budget_change=paired_interval(rows, "budget_hit", "layout"),
        strict_first=sum(r["exact"] * r["top1"] for r in rows),
        by_baseline={k: paired_interval(rows, "top1", k) for k in ("layout", "raw")},
    )
    for k in (1, 3):
        report[f"top{k}"] = metrics(
            sum(r[f"top{k}"] for r in rows), sum(min(k, r["returned"]) for r in rows), len(rows)
        )
    (out / "report.json").write_text(json.dumps(report, indent=2) + "\n")
    print(json.dumps(report))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("data", type=Path)
    parser.add_argument("test", type=Path)
    parser.add_argument("out", type=Path)
    args = parser.parse_args()
    evaluate(args.data, args.test, args.out)

"""Measure frozen sentence selection and claim-to-caption retrieval separately."""

import argparse
import csv
import json
import re
from collections import Counter
from pathlib import Path

from prepare import SEEN, digest, fetch, reserve

from vsa.locate import extract, locate

TEST_SHA = "574672e34b3ebbf605f84d9266cec468729453e6b1e5babf9d2f6eeba711ee53"
LOCATOR_SHA = "415eb5b8dd6a6c79c2c94f16b6c20fb483ff120b2193d513d2bd6fdcdeb6fb92"


def ledger(path, rows):
    with path.open("w", encoding="utf-8", newline="") as stream:
        writer = csv.DictWriter(stream, fieldnames=list(rows[0]), lineterminator="\n")
        writer.writeheader()
        writer.writerows(rows)


def metrics(tp, returned, gold):
    return dict(
        hits=tp,
        returned=returned,
        gold=gold,
        precision=round(tp / returned, 5) if returned else None,
        recall=round(tp / gold, 5) if gold else None,
        f1=round(2 * tp / (returned + gold), 5) if returned + gold else None,
    )


def sentences(test, out):
    raw = test.read_bytes()
    if digest(raw) != TEST_SHA:
        raise ValueError("Unexpected abstract test split")
    rows = []
    for line in raw.splitlines():
        item = json.loads(line)
        for i, (text, label) in enumerate(zip(item["sentences"], item["labels"], strict=True)):
            if str(label) not in ("0", "1"):
                raise ValueError("Unexpected label")
            rows.append(
                dict(
                    paper=item["paper_id"],
                    sentence=i,
                    gold=int(label),
                    vsa=int(bool(locate(text)["claims"])),
                    digits=int(bool(re.search(r"\d", text))),
                    all_positive=1,
                )
            )
    ledger(out / "sentences.csv", rows)
    return {
        key: metrics(
            sum(r[key] * r["gold"] for r in rows),
            sum(r[key] for r in rows),
            sum(r["gold"] for r in rows),
        )
        for key in ["vsa", "digits", "all_positive"]
    }


def normalize(text):
    return re.sub("[^a-z0-9]", "", text.casefold())


def match(query, candidates):
    target = normalize(query)
    matches = []
    for i, c in enumerate(candidates):
        a, b = sorted((normalize(c["text"]), target), key=len)
        if len(a) >= 20 and a in b and len(a) >= 0.8 * len(b):
            matches.append((len(a) / len(b), -i))
    return candidates[-max(matches)[1]] if matches else None


def localization(root, out):
    data = fetch(root, "dev_task1_release.json")
    rows = []
    skipped = Counter()
    docs = {}
    held = set()
    for x in data:
        paper = x["paper_id"]
        if paper in SEEN:
            skipped["inspected"] += 1
            continue
        if reserve(paper):
            held.add(paper)
            skipped["reserved"] += 1
            continue
        if x["label"] != "Supported":
            skipped["modified_evidence"] += 1
            continue
        number = re.match(r"^\s*(Table|Figure)\s+(\d+)\b", x["caption"], re.I)
        if not number:
            skipped["unparsed_gold_caption"] += 1
            continue
        gold = number[1].title() + " " + number[2]
        pdf = root / "pdf" / (paper + ".pdf")
        if not pdf.exists():
            skipped["no_pdf"] += 1
            continue
        if paper not in docs:
            docs[paper] = extract(pdf)
        doc = docs[paper]
        claim = match(x["claim"], doc["claims"])
        leads = [] if not claim else [doc["regions"][r["region"]]["name"] for r in claim["leads"]]
        rows.append(
            dict(
                id=x["claim_id"],
                paper=paper,
                sha256=doc["sha256"],
                target=gold,
                detected=int(bool(claim)),
                caption_found=int(any(r["name"] == gold for r in doc["regions"])),
                top1=int(gold in leads[:1]),
                top3=int(gold in leads),
                returned=len(leads),
                leads="/".join(leads),
            )
        )
    ledger(out / "localization.csv", rows)
    (out / "reserve.txt").write_text("".join(p + "\n" for p in sorted(held)))
    detected = sum(r["detected"] for r in rows)
    results = dict(
        papers=len(docs),
        reserved_papers=len(held),
        omitted=dict(skipped),
        queries=len(rows),
        detected=detected,
        caption_found=sum(r["caption_found"] for r in rows),
    )
    for k in (1, 3):
        hits = sum(r[f"top{k}"] for r in rows)
        returned = sum(min(k, r["returned"]) for r in rows)
        results[f"top{k}"] = metrics(hits, returned, len(rows))
        results[f"conditional_top{k}"] = metrics(hits, returned, detected)
    return results


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("test", type=Path)
    parser.add_argument("data", type=Path)
    parser.add_argument("out", type=Path)
    args = parser.parse_args()
    import vsa.locate

    if digest(Path(vsa.locate.__file__).read_bytes()) != LOCATOR_SHA:
        raise SystemExit("Use the frozen locator")
    args.out.mkdir(exist_ok=True, parents=True)
    results = dict(
        sentences=sentences(args.test, args.out), localization=localization(args.data, args.out)
    )
    (args.out / "metrics.json").write_text(json.dumps(results, indent=2) + "\n")

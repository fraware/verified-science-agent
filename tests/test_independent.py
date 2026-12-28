"""Audit checked-in observations offline. No PDF, model or network dependency."""

import csv
import json
import subprocess
import sys
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[1]
STUDY = ROOT / "research" / "independent"
OUT = STUDY / "results"


@pytest.fixture(scope="module")
def studies():
    sys.path.insert(0, str(STUDY))
    try:
        import custody
        import score
        import uncertainty

        yield custody, score, uncertainty
    finally:
        sys.path.remove(str(STUDY))


def rows(name):
    with (OUT / name).open(encoding="utf-8") as f:
        return list(csv.DictReader(f))


def report(name):
    return json.loads((OUT / name).read_bytes())


def test_abstracts():
    data = rows("sentences.csv")
    linear = rows("linear.csv")
    assert len({(r["paper"], r["sentence"]) for r in data}) == len(data) == 2933
    assert len({r["paper"] for r in data}) == 375
    for x, y in zip(data, linear, strict=True):
        assert all(x[k] == y[k] for k in ("paper", "sentence", "gold"))
    for name in ("digits", "all_positive", "vsa", "prediction"):
        selected = linear if name == "prediction" else data
        gold = sum(int(r["gold"]) for r in selected)
        hits = sum(int(r["gold"]) * int(r[name]) for r in selected)
        predicted = sum(int(r[name]) for r in selected)
        metrics = (
            report("diagnostics.json")["linear"]
            if selected is linear
            else report("metrics.json")["sentences"][name]
        )
        assert (hits, predicted, gold) == (metrics["hits"], metrics["returned"], metrics["gold"])
        assert metrics["precision"] == round(hits / predicted, 5)
        assert metrics["recall"] == round(hits / gold, 5)
        assert metrics["f1"] == round(2 * hits / (gold + predicted), 5)


def test_pdf_ledger(studies):
    _, _, uncertainty = studies
    data = rows("localization.csv")
    diagnostic = rows("diagnostics.csv")
    reserve = set((OUT / "reserve.txt").read_text().splitlines())
    assert len(reserve) == 26
    assert reserve.isdisjoint({r["paper"] for r in data + report("key.json")})
    assert len({r["id"] for r in data}) == len(data) == 221
    assert len({r["paper"] for r in data}) == 79
    for r, d in zip(data, diagnostic, strict=True):
        assert (r["id"], r["paper"], r["top1"], r["detected"]) == (
            d["id"],
            d["paper"],
            d["layout_hit"],
            d["layout_matched"],
        )
        leads = r["leads"].split("/") if r["leads"] else []
        assert len(leads) == int(r["returned"]) <= 3
        for k in (1, 3):
            assert (r["target"] in leads[:k]) == bool(int(r[f"top{k}"]))
    summary = report("metrics.json")["localization"]
    assert sum(summary["omitted"].values()) + len(data) == 727
    for k in (1, 3):
        hits = sum(int(r[f"top{k}"]) for r in data)
        returned = sum(min(k, int(r["returned"])) for r in data)
        assert summary[f"top{k}"]["recall"] == round(hits / len(data), 5)
        assert summary[f"top{k}"]["precision"] == round(hits / returned, 5)
    for k, v in report("diagnostics.json")["pdf"].items():
        assert sum(int(r[k]) for r in diagnostic) == v
    for k, v in report("paired.json").items():
        assert uncertainty.paired_interval(diagnostic, "raw_" + k, "layout_" + k) == v


def test_replay(studies, tmp_path):
    _, score, _ = studies
    gold = report("key.json")
    assert len({h for r in gold for h in r["hashes"]}) == 64
    for model in score.MODELS:
        path = OUT / (model + ".jsonl")
        lines = path.read_text().splitlines()
        for subset in ("full", "self_contained", "unmarked"):
            result = score.score(path, model, gold, subset=subset)
            assert report("scores.json")[model][subset] == result
            assert result["papers"] == {"full": 32, "self_contained": 23, "unmarked": 16}[subset]
            for letter in "AB":
                m = result[letter]
                assert (
                    m["correct_tables"]
                    == result["papers"] + m["correct_pairs"] - m["reversed_pairs"]
                )
        for invalid in [
            lines[:-1],
            lines[:1] + [lines[2]] + lines[2:],
            lines[:-1] + [lines[-1].replace('"votes":[', '"votes":["C",')],
        ]:
            broken = tmp_path / "invalid"
            broken.write_text("\n".join(invalid))
            with pytest.raises(ValueError):
                score.score(broken, model, gold)


def test_custodian(studies):
    c, _, _ = studies
    docs = [dict(source="fresh", sentences=["First result.", "Background."])]
    with pytest.raises(ValueError):
        c.batch(docs, ["fresh"])
    with pytest.raises(ValueError):
        c.batch(docs + [dict(source="another", sentences=["First result"])], [])
    manifest = c.batch(docs, [])

    def reader(name, links):
        return dict(
            reader=name,
            batch=c.digest(c.encode(manifest)),
            rows=[
                dict(id="s000001", claim=True, links=links),
                dict(id="s000002", claim=False, links=[]),
            ],
        )

    a, b, final, pred = [
        reader(n, ["Table 1"] if n != "system" else ["Table 2"])
        for n in ("one", "two", "third", "system")
    ]
    result = c.assess(manifest, a, b, final, pred)
    assert result["claims"]["f1"] == 1 and result["links"]["f1"] == 0
    for broken in (
        a,
        dict(pred, batch="bad"),
        dict(pred, rows=[]),
        reader("system", ["Figure 1", "Figure 1"]),
    ):
        with pytest.raises(ValueError):
            c.assess(manifest, a, b, final, broken)
    with pytest.raises(ValueError):
        c.assess(manifest, a, b, reader("third", []), pred)


def test_site(tmp_path):
    subprocess.run([sys.executable, str(ROOT / "web" / "build.py"), str(tmp_path)], check=True)
    page = (tmp_path / "index.html").read_text(encoding="utf-8")
    assert "__AUDIT__" not in page
    assert "mdl-grokking-correlation" in page and "Download audit" in page

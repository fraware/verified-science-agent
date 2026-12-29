"""Audit printed summaries, candidate comparators and plot data sources in the pinned archive."""

import argparse
import ast
import csv
import hashlib
import json
import math
import re
import statistics
import subprocess
from decimal import Decimal
from itertools import combinations, product
from pathlib import Path

import pymupdf
from replay import REV
from scipy import stats

from vsa.baselines import aggregate, audit

GRID = "grid_based_noise_adaptation"
STYLE = "multi_style_adapter"
WEIGHT = "weight_initialization_grokking"
PM = re.compile(r"(\d+(?:\.\d+)?)\s*±\s*(\d+(?:\.\d+)?)")


def require(ok, what):
    if not ok:
        raise ValueError(what)


def save(path, rows):
    with path.open("w", encoding="utf-8", newline="") as stream:
        writer = csv.DictWriter(stream, fieldnames=list(rows[0]), lineterminator="\n")
        writer.writeheader()
        writer.writerows(rows)


def exact(a, b):
    """Two-sided absolute mean differences over equally weighted assignments."""
    pool = a + b
    observed = abs(sum(a) - sum(b))
    random = [abs(2 * sum(subset) - sum(pool)) for subset in combinations(pool, len(a))]
    paired = [
        abs(sum(sign * (x - y) for sign, x, y in zip(signs, a, b, strict=True)))
        for signs in product([-1, 1], repeat=len(a))
    ]
    return tuple(sum(d >= observed for d in sample) / len(sample) for sample in (random, paired))


def intervals(page, archive, out):
    printed = PM.findall(page)
    require(len(printed) == 20 and "95% Confidence Intervals" in page, "Unexpected PDF table")
    rows = []
    tests = []
    for i, method in enumerate(["Default", "Xavier", "He", "Orthogonal", "Kaiming Normal"]):
        for task in ["x_plus_y", "x_minus_y", "x_div_y", "permutation"]:
            centre, width = map(int, printed[len(rows)])
            block = archive[i][task]
            values = block["final_info_dict"]["step_val_acc_99"]
            require(
                len(values) == 3 and round(statistics.mean(values)) == centre, "Unexpected centre"
            )
            sem = statistics.stdev(values) / math.sqrt(3)
            reported = block["stderrs"]["step_val_acc_99_stderr"]
            t = stats.t.ppf(0.975, 2)
            half = {
                "archive": reported,
                "sample": sem,
                "normal": 1.96 * sem,
                "student": t * sem,
                "archive_normal": 1.96 * reported,
                "archive_student": t * reported,
            }
            rows.append(
                dict(
                    method=method,
                    run=i,
                    task=task,
                    steps="/".join(map(str, values)),
                    centre=centre,
                    width=width,
                    **{k: round(float(v), 6) for k, v in half.items()},
                    matches="/".join(k for k, v in half.items() if round(v) == width),
                )
            )
            if i in (1, 3):
                base = archive[0][task]["final_info_dict"]["step_val_acc_99"]
                independent, paired = exact(base, values)
                tests.append(
                    dict(
                        method=method,
                        task=task,
                        mean_reduction=round(statistics.mean(base) - statistics.mean(values), 6),
                        two_sided_permutation=independent,
                        two_sided_sign_flip=paired,
                        welch=round(
                            float(
                                stats.ttest_ind_from_stats(
                                    statistics.mean(base),
                                    statistics.stdev(base),
                                    len(base),
                                    statistics.mean(values),
                                    statistics.stdev(values),
                                    len(values),
                                    equal_var=False,
                                ).pvalue
                            ),
                            7,
                        ),
                        paired_t=round(float(stats.ttest_rel(base, values).pvalue), 7),
                    )
                )
    save(out / "intervals.csv", rows)
    save(out / "sensitivity.csv", tests)


def style_table(page, archive, out):
    """Match each displayed centre across all runs, never assign a run by label alone."""
    printed = PM.findall(
        page.split("Table 2: Performance Comparison")[1].split("Table 2 presents")[0]
    )
    require(len(printed) == 15, "Unexpected comparison table")
    rows = []
    for group in ("baseline", "adapter"):
        for dataset in ("shakespeare_char", "enwik8", "text8"):
            metrics = ["best_val_loss", "avg_inference_tokens_per_second"]
            if group == "adapter":
                metrics.append("style_consistency_scores")
            for metric in metrics:
                mean, error = printed[len(rows)]
                digits = len(mean.partition(".")[2])
                matches = []
                for i, run in enumerate(archive):
                    block = run[dataset]
                    if metric == "style_consistency_scores":
                        if metric not in block["means"]:
                            continue
                        value = block["means"][metric]["mean_consistency"]
                        est = block["stderrs"][metric]["mean_consistency"]
                        samples = [s["mean_consistency"] for s in block["final_info_dict"][metric]]
                    else:
                        value = block["means"][metric + "_mean"]
                        est = block["stderrs"][metric + "_stderr"]
                        samples = block["final_info_dict"][metric]
                    if round(value, digits) == float(mean):
                        matches.append((i, est, samples))
                require(
                    matches and all(m[1:] == matches[0][1:] for m in matches),
                    f"Inconsistent centre {dataset} {metric} {mean} {matches}",
                )
                _, est, samples = matches[0]
                run = "/".join(str(m[0]) for m in matches)
                sem = (
                    statistics.stdev(samples) / math.sqrt(len(samples))
                    if len(samples) > 1
                    else None
                )
                rows.append(
                    dict(
                        group=group,
                        dataset=dataset,
                        metric=metric,
                        centre=mean,
                        printed=error,
                        run=run,
                        n=len(samples),
                        archived=est,
                        sem=sem,
                        archive_match=int(round(est, digits) == float(error)),
                        sem_match=None if sem is None else int(round(sem, digits) == float(error)),
                    )
                )
    save(out / "style.csv", rows)


def grid(pages, archive, notes, out):
    require(
        "41.6%" in pages[0] and "36.8%" in pages[1] and "22.5%" in pages[1], "Changed percentages"
    )
    require("Run 0: Baseline" in notes and "41.6% decrease from Run 2" in notes, "Changed notes")
    all_runs = {
        f"run_{i}": {
            t: str(r[t]["means"]["kl_divergence"]) for t in ("line", "moons", "circle", "dino")
        }
        for i, r in enumerate(archive)
    }
    table = pages[6].split("Table 1: Summary of results")[-1]
    require(
        "KL Divergence" in table and "Baseline DDPM" in table and "Multi-scale + L1 Reg" in table,
        "Unexpected Table 1",
    )

    def kl(label):
        cells = PM.findall(table.split(label, 1)[1])
        return cells[1][0]

    totals = dict(
        schema="vsa.aggregate.v1",
        reference="run_0",
        printed_reference=kl("Baseline DDPM"),
        printed_candidate=kl("Multi-scale + L1 Reg"),
        runs=all_runs,
    )
    require(
        (totals["printed_reference"], totals["printed_candidate"]) == ("0.4409", "0.3473"),
        "Changed Table 1 centres",
    )
    for filename, data in [("aggregate", totals), ("bounds", aggregate(totals))]:
        (out / (filename + ".json")).write_text(json.dumps(data, indent=2) + "\n")
    panel = dict(
        schema="vsa.reductions.v1",
        reductions={"line": "36.8", "moons": "22.5"},
        runs={k: {t: v[t] for t in ("line", "moons")} for k, v in all_runs.items()},
    )
    result = audit(panel)
    (out / "grid.json").write_text(json.dumps(panel, indent=2) + "\n")
    (out / "pairs.json").write_text(json.dumps(result, indent=2) + "\n")
    rows = []
    for base, a in all_runs.items():
        for candidate, b in all_runs.items():
            if base == candidate:
                continue
            for task in a:
                change = 100 * (1 - Decimal(b[task]) / Decimal(a[task]))
                rows.append(
                    dict(
                        reference=base,
                        candidate=candidate,
                        task=task,
                        before=a[task],
                        after=b[task],
                        reduction=round(change, 9),
                        matches_abstract=int(round(change, 1) == Decimal("41.6")),
                    )
                )
    save(out / "changes.csv", rows)


def run(repo, out):
    out.mkdir(parents=True, exist_ok=True)

    def git(*args):
        return subprocess.check_output(["git", "-C", str(repo), *args])

    def read(rel):
        return git("show", REV + ":example_papers/" + rel)

    files = git("ls-tree", "-r", "--name-only", REV + ":example_papers").decode().splitlines()
    papers = [name[:-4] for name in files if "/" not in name and name.endswith(".pdf")]
    require(len(papers) == 10, "Unexpected examples")
    inventory = []
    for paper in papers:
        data = read(paper + ".pdf")
        code = read(paper + "/plot.py")
        with pymupdf.open(stream=data, filetype="pdf") as doc:
            pages = [p.get_text() for p in doc]
        tree = ast.parse(code)
        refs = sorted(
            n.lineno for n in ast.walk(tree) if isinstance(n, ast.Constant) and n.value == "stderrs"
        )
        inventory.append(
            dict(
                paper=paper,
                pdf_sha256=hashlib.sha256(data).hexdigest(),
                plot_sha256=hashlib.sha256(code).hexdigest(),
                printed_pm=sum(len(PM.findall(s)) for s in pages),
                stderr_key_lines="/".join(map(str, refs)),
                npy_files=sum(
                    f.startswith(paper + "/") and f.endswith("/all_results.npy") for f in files
                ),
            )
        )
        if paper not in (GRID, STYLE, WEIGHT):
            continue
        archive = [json.loads(read(f"{paper}/run_{i}/final_info.json")) for i in range(6)]
        if paper == GRID:
            grid(pages, archive, read(paper + "/notes.txt").decode(), out)
        elif paper == STYLE:
            style_table(pages[6], archive, out)
        else:
            intervals(pages[8], archive, out)
    save(out / "inventory.csv", inventory)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("repo", type=Path)
    parser.add_argument("out", type=Path)
    args = parser.parse_args()
    run(args.repo, args.out)

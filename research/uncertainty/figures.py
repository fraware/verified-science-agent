"""Reconstruct Multi-Style Adapter bars from JSON and compare all decoded RGB pixels."""

import argparse
import ast
import hashlib
import io
import json
import math
import statistics
import subprocess
from pathlib import Path

import matplotlib as mpl
import numpy as np
import pymupdf
from matplotlib.backends.backend_agg import FigureCanvasAgg
from matplotlib.figure import Figure
from PIL import Image
from replay import REV

PAPER = "example_papers/multi_style_adapter"
TASKS = ["shakespeare_char", "enwik8", "text8"]
STYLE = "style_consistency_scores"
SPEED = "avg_inference_tokens_per_second"
TITLES = {
    STYLE: ("Style Consistency Scores", "Style Consistency Score"),
    "inference_speed": ("Inference Speed", "Tokens per Second"),
}


def values(data, kind, variant):
    """Keep centres fixed. Intervene only on the supplied uncertainty vector."""
    if kind == STYLE:
        centre = data["means"].get(STYLE, {}).get("mean_consistency", 0)
        error = data["stderrs"].get(STYLE, {}).get("mean_consistency", 0)
        samples = [x["mean_consistency"] for x in data["final_info_dict"].get(STYLE, [])]
    else:
        centre = data["means"][SPEED + "_mean"]
        key = SPEED + ("_stderr" if variant == "key" else "_mean")
        error = data["stderrs"].get(key, 0)
        samples = data["final_info_dict"][SPEED]
    if variant == "zero":
        error = 0
    if variant == "sem" and len(samples) >= 2:
        error = statistics.stdev(samples) / math.sqrt(len(samples))
    return centre, error


def render(kind, labels, archive, variant):
    figure = Figure(figsize=(12, 6), dpi=100)
    canvas = FigureCanvasAgg(figure)
    axes = figure.subplots()
    width = 0.8 / len(labels)
    x = np.arange(len(TASKS))
    for i, (run, label) in enumerate(labels.items()):
        entries = [values(archive[run][task], kind, variant) for task in TASKS]
        means, errors = zip(*entries, strict=True)
        axes.bar(x + i * width, means, width, label=label, yerr=errors, capsize=5)
    title, ylabel = TITLES[kind]
    axes.set(xlabel="Dataset", ylabel=ylabel, title=title + " Across Runs and Datasets")
    axes.set_xticks(x + width * (len(labels) - 1) / 2, TASKS)
    axes.legend()
    figure.tight_layout()
    canvas.draw()
    return np.asarray(canvas.buffer_rgba())[:, :, :3].copy()


def audit(repo):
    def read(path):
        return subprocess.check_output(["git", "-C", str(repo), "show", REV + ":" + path])

    tree = ast.parse(read(PAPER + "/plot.py"))
    (labels,) = [
        ast.literal_eval(node.value)
        for node in tree.body
        if isinstance(node, ast.Assign)
        and any(isinstance(t, ast.Name) and t.id == "labels" for t in node.targets)
    ]
    if list(labels) != [f"run_{i}" for i in range(5)]:
        raise ValueError("Unexpected plotting runs")
    archive = {run: json.loads(read(f"{PAPER}/{run}/final_info.json")) for run in labels}
    result = {}
    with pymupdf.open(stream=read(PAPER + ".pdf"), filetype="pdf") as doc:
        for kind in TITLES:
            png = read(f"{PAPER}/{kind}.png")
            image = np.asarray(Image.open(io.BytesIO(png)).convert("RGB"))
            locations = []
            for page in doc:
                for ref in page.get_images():
                    raster = pymupdf.Pixmap(doc, ref[0])
                    if (
                        raster.height,
                        raster.width,
                        raster.n,
                    ) == image.shape and raster.samples == image.tobytes():
                        locations.append((page.number + 1, ref[0]))
            if len(locations) != 1:
                raise ValueError("Expected one exact PDF image match")
            counts = {}
            with mpl.rc_context(rc=mpl.rcParamsDefault):
                for variant in ["original", "zero", "sem"] + ([] if kind == STYLE else ["key"]):
                    reconstruction = render(kind, labels, archive, variant)
                    counts[variant] = int(np.any(reconstruction != image, axis=2).sum())
            result[kind] = dict(
                page=locations[0][0],
                xref=locations[0][1],
                pixels=image.shape[0] * image.shape[1],
                rgb_sha256=hashlib.sha256(image.tobytes()).hexdigest(),
                different_pixels=counts,
            )
    return result


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("repo", type=Path)
    args = parser.parse_args()
    print(json.dumps(audit(args.repo), indent=2))

"""Reconcile selected PDF values with archived summaries, never importing upstream code."""

import json
import subprocess
import sys
from pathlib import Path
from statistics import mean

REV = "22eb79b747d6df6cef821d495b5e99996c9771ee"


def reconcile(repo: Path) -> dict:
    def read(name, run, filename="final_info.json"):
        path = f"example_papers/{name}/run_{run}/{filename}"
        return json.loads(
            subprocess.check_output(["git", "-C", str(repo), "show", REV + ":" + path])
        )

    mdl = read("mdl_grokking_correlation", 4)
    printed = {
        "x_div_y": [3983, 4173],
        "x_minus_y": [4403, 4610],
        "x_plus_y": [2350, 2573],
        "permutation": [7347, 7390],
    }
    steps = {
        k: [v["final_info_dict"][f"step_val_acc_{p}"] for p in (95, 99)] for k, v in mdl.items()
    }
    trials = [
        read("mdl_grokking_correlation", 4, f"final_info_permutation_{i}.json") for i in range(3)
    ]
    individual = [[trial[f"step_val_acc_{p}"] for trial in trials] for p in (95, 99)]
    if steps["permutation"] != individual:
        raise ValueError("Individual trial records disagree with the run summary")
    study = Path(__file__).resolve().parents[1] / "examples/study/papers.json"
    evidence = {
        e["id"]: e["values"] for e in json.loads(study.read_text(encoding="utf-8"))["evidence"]
    }
    values = evidence["mdl-grokking-correlation"]
    if [int(values[f"Trial {i}"]) for i in (1, 2, 3)] != individual[0] or values[
        "Training budget"
    ] != "7500":
        raise ValueError("Viewer does not match the trial records")
    rounded = {k: [round(mean(a)) for a in pair] for k, pair in steps.items()}
    if printed != rounded:
        raise ValueError("Table 2 differs from archived capped means")
    rl = [read("rl_lr_adaptation", r) for r in (0, 1)]
    losses = {k: [round(r[k]["means"]["best_val_loss_mean"], 4) for r in rl] for k in rl[0]}
    dual = {
        str(r): round(read("dual_expert_denoiser", r)["dino"]["means"]["kl_divergence"], 3)
        for r in range(6)
    }
    if losses["shakespeare_char"] != [
        float(evidence["rl-lr-adaptation"][key]) for key in ("Baseline", "Q-learning")
    ]:
        raise ValueError("Viewer does not match the validation loss means")
    if [dual["0"], dual["4"]] != [
        float(evidence["dual-expert-denoiser"][key]) for key in ("Baseline", "With diversity loss")
    ]:
        raise ValueError("Viewer does not match the diversity-loss comparison")
    return dict(
        revision=REV,
        mdl_run4_table2=rounded,
        permutation_capped_steps_95_99=steps["permutation"],
        rl_best_val_loss_run0_run1=losses,
        dual_dino_kl_by_run=dual,
    )


if __name__ == "__main__":
    print(json.dumps(reconcile(Path(sys.argv[1])), indent=2, sort_keys=True))

# Reproduction guide

Run from the repository root on Linux. Use a fresh directory for each replay. Recorded versions were Python 3.12.16, Poppler 25.03.0, scikit-learn 1.7.2, Node 24.24.0 and node-llama-cpp 3.22.5 on CPU. Install curl, git and Poppler with your package manager. The default tests use the published observations offline. Fresh inference needs downloads, roughly 1.5 GB of model weights in total, additional disk for PDFs and native dependencies, and several GB of free RAM. Keep the weights on disk. Runtime varies by CPU.

## Check the archived measurements

```sh
python -m pip install -e '.[dev]'
python -m pytest -q tests/test_independent.py
python web/build.py /tmp/vsa-public
```

Open the generated index.html locally. The page uses the separate fifteen-comparison ledger. No model or manuscript upload is involved.

## Reconstruct the public data

```sh
set -eu
python -m pip install scikit-learn==1.7.2
s="$PWD/research/independent"
d=$(mktemp -d "$PWD/replay.XXXXXXXX")
mkdir "$d/out"
git clone https://github.com/titipata/detecting-scientific-claim.git "$d/claims"
git -C "$d/claims" checkout 7a6547c907e20c6df734e956b7fd04f9dd0faac5
python "$s/prepare.py" "$d"
python "$s/papers.py" "$d"
python "$s/evaluate.py" "$d/claims/dataset/test_labels.json" "$d" "$d/out"
OPENBLAS_NUM_THREADS=1 python "$s/diagnose.py" "$d/claims/dataset" "$d" "$d/out"
python "$s/uncertainty.py" "$d/out"
cp "$s"/results/qwen*.jsonl "$d/out/"
python "$s/score.py" "$d" "$d/out"
diff -ru "$s/results" "$d/out"
```

Use a clean checkout with LF line endings. The source script pins the public SciClaimEval development revision and checks both label files. The paired input digest covers table hashes, claim text, order and serialization. PDF downloads use the recorded arXiv or ACL identifiers. A changed PDF stops the replay. Recover the exact bytes from the source archive or report missing coverage. Poppler differences also affect the match ledger. Review upstream rights for every document. Keep downloads outside version control.

## Regenerate votes

Continue in the same shell. Each output file must be new. Check the checksums in score.py before loading the models.

```sh
cd "$d"
npm init -y >/dev/null
npm install --save-exact node-llama-cpp@3.22.5
cp "$s/infer.mjs" .
mkdir rerun
for size in 0.6 1.7; do
  case "$size" in
    0.6) rev=50968a4468ef4233ed78cd7c3de230dd1d61a56b ;;
    1.7) rev=d7f544eead698dbd1f15126ef60b45a1e1933222 ;;
  esac
  name="Qwen3-${size}B"
  curl -fL --retry 2 "https://huggingface.co/unsloth/$name-GGUF/resolve/$rev/$name-Q4_K_M.gguf" -o "$name.gguf"
  expected=$(PYTHONPATH="$s" python -c "from score import MODELS; print(MODELS['qwen3-${size}b'])")
  echo "$expected  $name.gguf" | sha256sum -c -
  node infer.mjs "$d/$name.gguf" inputs.json "rerun/qwen3-${size}b.jsonl"
done
python "$s/score.py" "$d" rerun
for file in rerun/*; do diff -u "out/$(basename "$file")" "$file"; done
```

The loader reported an override for the control-looking token `</s>`. Prompts use ChatML delimiters and an empty thinking block. Output is one grammar-constrained token, greedy decoding, seed 42, four CPU threads and a 4,096-token context reset before every request. Device kernels and native versions affect reproducibility. Retain divergent outputs. The original 0.6B run stopped under memory pressure after 39 complete rows. It resumed at zero-based row 39 after moving weights to disk and streaming their hashes. The 1.7B run also stopped and resumed after 57 rows. Headers matched in each run and all 64 ordered rows per model passed validation. For an interrupted replay, supply the completed row count as the final argument with a fresh destination, verify identical headers, and append only the new data rows.

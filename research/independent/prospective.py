"""Generate machine decisions for a custodian's new PDFs before opening the gold forms."""

import argparse
import json
from pathlib import Path

from custody import batch, encode, validate
from evaluate import normalize
from prepare import digest

from vsa import reading


def predict(documents, manifest, pdf_dir):
    """Align only exact normalized, unambiguous spans, with no reuse across sentences."""
    if batch(documents, []) != manifest:
        raise ValueError("Source sentences differ from frozen manifest")
    seen = set()
    rows = []
    audit = []
    for doc in documents:
        sha = doc["pdf_sha256"]
        if (
            not isinstance(sha, str)
            or len(sha) != 64
            or any(c not in "0123456789abcdef" for c in sha)
            or sha in seen
        ):
            raise ValueError("Missing or repeated PDF digest")
        seen.add(sha)
        path = pdf_dir / (sha + ".pdf")
        with path.open("rb") as stream:
            if digest(stream.read(reading.LIMIT + 1)) != sha:
                raise ValueError("PDF bytes differ from registered digest")
        report = reading.extract(path)
        if report["sha256"] != sha:
            raise ValueError("PDF changed during extraction")
        index = {}
        for candidate in report["claims"]:
            index.setdefault(normalize(candidate["text"]), []).append(candidate)
        ambiguous = 0
        start = len(rows)
        for sentence in doc["sentences"]:
            options = index.get(normalize(sentence), [])
            ambiguous += len(options) > 1
            links = []
            if len(options) == 1:
                links = list(
                    dict.fromkeys(
                        report["regions"][x["region"]]["name"] for x in options[0]["leads"]
                    )
                )
            rows.append(
                dict(id=manifest["items"][len(rows)]["id"], claim=len(options) == 1, links=links)
            )
        audit.append(
            dict(
                pdf_sha256=sha,
                first_id=rows[start]["id"],
                last_id=rows[-1]["id"],
                ambiguous=ambiguous,
                candidates=len(report["claims"]),
            )
        )
    output = dict(
        reader="vsa-reading-v1",
        batch=digest(encode(manifest)),
        rows=rows,
        locator=digest(Path(reading.__file__).read_bytes()),
        papers=audit,
    )
    validate(output, manifest, prediction=True)
    return output


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ("documents", "manifest", "pdf_dir", "output"):
        parser.add_argument(name, type=Path)
    args = parser.parse_args()
    result = predict(
        json.loads(args.documents.read_bytes()),
        json.loads(args.manifest.read_bytes()),
        args.pdf_dir,
    )
    with args.output.open("xb") as stream:
        stream.write(encode(result))
    print(digest(encode(result)))

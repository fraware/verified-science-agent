# Research evidence and change tracking

Start with the [status register](../../docs/research-status.md).
The [revision index](revisions.md) captures 16 main revisions and 132
development commits through ef0eb38a. The register summarizes claims.
Git holds the file changes. These records cover this project, not private
reviewer workspaces.

## Reconstruct changes

Use a full clone. Run the following in the repository root.

```sh
git status --short --untracked-files=all
git log --all --graph --oneline --decorate
git diff --stat 4480dc8..ef0eb38
git log --follow -p -- formal/Universal.lean
python -I scripts/research_history.py > ../vsa-history.json
python -I scripts/verify_history.py ../vsa-history.json
```

The exporter reads the committed tree at HEAD and all its ancestors.
It records each commit, tree ID, committer date and a separate diff
against each parent. Each diff contains paths, object IDs, file modes
and status. A move appears as a removal and an addition. A root commit
is compared with an empty tree. Empty changes are retained. Working
copies, ignored files and unmerged branches are outside the export.
The exporter refuses a shallow history. On pull requests GitHub's tested
merge commit can differ from the branch tip.

The verifier replays every parent transition and reconstructs every Git
tree ID from the paths, modes and object IDs. For independent validation
compare the head with `git rev-parse HEAD` and the commit/tree pairs with
`git log --format="%H %T"` in a trusted clone. The report does not include
file contents, authenticate its own origin or replace a repository backup.
The verifier holds historical path maps in memory.

CI exports this record as research_history.json in offline-acceptance
and the Lean dependency report in lean-dependencies. GitHub artifacts
have finite retention. Rebuild the history for a particular checkout
using the command above. Run `bash formal/check.sh` to regenerate the
axiom inventory. The source at ef0eb38a names 77 Lean modules and
checks 268 result entries. The counts measure coverage of a build list,
not original theorems.

For a new result, record the problem and motivation, changed assumptions,
precise theorem or experiment, failure cases, replay command, scope of
verification, remaining gap and superseded result. Link the evidence
from the register and note material changes in the changelog. Keep a
failing example when correcting an algorithm. Record technical and human
approvals separately. Never silently replace a frozen benchmark.

## Reproduce the search evidence

```sh
python -I research/history/replay.py
python -m pytest tests/test_middle.py tests/test_research_history.py
bash formal/check.sh
```

The offline replay verifies the archived text digests, independently
recomputes the reference upper prices and matches the 35 recorded
nine-label values. It also checks each generated row for all 294
eleven-label budgets 168–461 (917 rows, one deterministic seed per
budget). This last sweep is a regression test. It does not enumerate
all choices or establish the general theorem. The primary argument and
scope are in [OddFrontier](../../formal/OddFrontier.md).

[experiments.json](experiments.json) preserves the eleven surviving
exploratory files from the January 1 search workspace as text with
SHA-256 digests, outside the executable import paths. The original
line endings are included in each lines array. Join with an empty string
and encode as UTF-8 to reconstruct an entry. The files reflect the last
available versions, not every intermediate edit.

| Entries | Role and limits |
|---|---|
| low.py, lp.py, opt.py, show.py | Incomplete profile sketch, numerical price discovery and tree exploration. The sketch is a stub. Floating-point candidates need exact checks |
| nine.py, price.py, trial.py, out | Draft recurrence and pivot trials including rejected tie profiles. Superseded by [frontier.py](../uncertainty/frontier.py) |
| audit.py, stress.py | Exploratory depth and pivot sweeps. The forced choices vary one pivot at a time, not the Cartesian product |
| replay.log | Recorded nine-label rational values checked against the maintained implementation |

Do not treat these drafts as a stable API. The final implementation
corrects a four-query branch that selected the empty set instead of the
specified pair, and ensures three children of the first pivot survive
selection for the depth argument. The stress tests and the small-branch
audit address different failure modes.

## Reconstruction custody

Give a reviewer only the relevant standalone sheet, outside the answer
repository. Preserve prior exposure, conflicts and the timestamped
original before unblinding. No external review or timestamp is implied.

* [Table 1 brief](../../docs/review/VSA-Blind-Review.md)
* [Adaptive search supplement](../../docs/review/VSA-Search-Blind-Supplement.md)

The two internal archives contain answer material. They remain separate
from the public repository. Their hashes identify the reviewed copies.
A digest neither provides a backup nor proves independent reconstruction.

| Original file | SHA-256 |
|---|---|
| VSA-Blind-Review.md | `39f3e9f790d912ed261a275de2f3d1658c8713ecb419d227fb577b7653783fcd` |
| VSA-Search-Blind-Supplement.md | `bf679da13c573f5d82640906783b769107677a1d241fbb5385b17c094045965b` |
| VSA-Internal-Reconstruction.zip | `7aeab074e1a439caa8002155b43f7b6bce87bf2bc3c8693e834676d8f6da5448` |
| VSA-Internal-Search-Audit.zip | `db007fb4d52baf6d91f937cf23e7851a03a5a8fb87eea7df28eac874da65a857` |

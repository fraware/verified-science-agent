# Exact solver comparison

Run from the repository root with Python 3.10 or later.

```sh
python research/uncertainty/benchmark_regions.py --repeats 3
python -m pytest -q tests/test_regions.py tests/test_projection.py tests/test_joint_row.py
bash formal/check.sh
```

[Raw per-trial measurements](results/regions.json) · [Proofs and scope](../../formal/Regions.md)

The offline benchmark uses four seeded panels of four reports on one to four datasets, a deletion counterexample, and the archived run 4 panel. Each receives the same five pairs of nonnegative allowances. The seed, units and exact rational inputs are in [benchmark_regions.py](benchmark_regions.py). The archived query pairs in seconds are (0,0), (0,0.001), (0.4,0), (0.2,0.0005) and (1,1).

## Correctness

The exact minimax LP solver enumerates small bases with matching primal and dual certificates. We use this solver both to answer full-panel queries and to scan subsets in ascending cardinality. A second baseline uses forward deletion to find one inclusion-minimal infeasible subsystem (IIS). The two reusable compilers use labelled Fourier–Motzkin elimination and vertices of a normalized alternative polyhedron, respectively. A third query path scans a minimum affine representation derived from the first compiler.

All three compiled paths matched the exhaustive LP minimum, including lexicographic ties, on all 30 queries in every repetition. Full-panel verdicts also matched. Deletion returned a larger conflict on three queries of the constructed case. It first discards a report that fails alone, then returns the three remaining reports. This meets its inclusion-minimal specification. The 30 queries reuse six panels and do not constitute an independent sample. Tests also compare both compilers on all 8 label sets and 9 parameter pairs for each of 12 seeded panels.

## Timings

The table gives median milliseconds over three runs on the archived panel. Each query batch contains five queries. Input parsing and cross-checks following the timed calls are excluded. Both compiler times include checking their generated combinations. The optional independent verification of minimum representation size is outside the timings.

| Method | Preparation | Five queries | Output |
|---|---:|---:|---|
| Direct exact LP | — | 1,003.45 | Feasibility |
| LP with forward deletion | — | 3,052.54 | One IIS or feasibility |
| LP by increasing subset size | — | 2,214.34 | Minimum or feasibility |
| Fourier–Motzkin | 797.07 | 0.23 | Minimum or feasibility |
| Alternative vertices | 354.68 | 1.93 | Minimum or feasibility |
| Minimum affine basis | Fourier–Motzkin plus 5.35 | 0.06 | Minimum or feasibility |

On this panel the alternative method prepares 54 vertices and the Fourier–Motzkin method retains two cuts after monotone reduction. The implementation scans all alternative vertices without the latter reduction. This is a comparison of the supplied paths. Applying the same reduction to both would change query times. The alternatives method prepares faster here. The seeded four-dataset panel reverses that ordering (374.09 ms versus 43.36 ms).

The host was shared and loaded. The runs used fixed order, no process isolation and no formal timing uncertainty model. These measurements do not support general speedup claims or comparisons to optimized external LP libraries. All calculations are rational. The printed timings are descriptive wall-clock measurements.

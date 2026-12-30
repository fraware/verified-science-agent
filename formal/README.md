# A certificate for paired aggregates

Run `bash formal/check.sh` from the repository with Python 3.10+, Git and Elan. The project pins Lean 4.19.0 and Mathlib at c44e0c8. The first run downloads build dependencies. Reproduce the upstream byte check separately with `python research/uncertainty/table1/verify.py --source /path/to/AI-Scientist`.

**General facts.** An affine inequality holds on every finite binary mixture if and only if it holds on each input point. The separate finite-sum theorem accepts arbitrary nonnegative real weights summing to one. The strip theorem allows either sign of slope. The rectangle theorem proves an exact overlap test given attained lower and upper extrema. It covers zero-height and singleton cases. It does not assert that a particular algorithm always finds those extrema.

**Application.** Each coordinate in Table1.lean is KL multiplied by 10¹⁸. The direction of the inequality is preserved. The applications use the original 24 decimal pairs, including the reference run. Supporting-line coefficients D and M are the positive horizontal and vertical differences of two contact points. The constant term makes the line pass through the dino reference. Each point satisfies D y ≥ M x + B. For any admissible mixture satisfying the baseline floor L, the result is at least (M L + B)/D. A two-point blend attains this bound. This proves sharpness even if the run is chosen separately per dataset. The conclusion already holds for the larger set allowing arbitrary mixtures. The strict comparison uses the upper rounding endpoint of the reported centre.

**Boundary.** Lean reasons over real numbers and checked constants. Python compares the decimal source data with the generated list. Neither the PDF transcription, the archive's completeness, nor the choice of common weights is a Lean theorem. The result does not cover recomputing KL after pooling samples. To test changed data, regenerate with `python formal/inputs.py --write`, review the diff, then recheck the proof.

## Distance to compatibility

How far is the feasible set from the two closed rounding intervals in the maximum norm? Enlarge both intervals outward by e on each side. For m ≥ 0, d > 0 and d y ≥ m x + c, feasibility implies m(l − e) + c ≤ d(b + e), where l is the original reference floor and b the candidate ceiling. Thus e ≥ (m l + c − d b)/(d + m). The general theorem `expansion_iff` proves necessity and sufficiency given an attaining witness. For this archive `exact_radius` constructs that witness on the two-point segment. In original KL units the minimum enlargement is approximately 0.02135016622568564. Only the aggregate intervals move. This is neither a sampling uncertainty estimate nor a bound for omitted runs.

## If the two models use different dataset weights

For probability vectors w and v on a common finite index set, write T for half the sum of absolute differences. This equals the mass that must move to change w into v. Lean proves the identity in `moved_eq_half`. The two aggregates are X = Σ wᵢ xᵢ and Y = Σ vᵢ yᵢ.

Suppose m xᵢ + b ≤ min(yᵢ, C) and yᵢ ≥ h for every atom, with C > h. Split each weight into the common part min(wᵢ,vᵢ) and its excess. The common contribution to mX + b − Y is nonpositive. Excess reference mass contributes at most CT, and the remaining candidate mass contributes at most −hT. Thus

```text
mX + b − Y ≤ (C − h) T.
```

For m ≥ 0, X ≥ L and Y ≤ Uᵧ this implies T ≥ (mL + b − Uᵧ)/(C − h). The cap applies to the supporting line. Some archived measurements are higher. Using the full range of measurements gives a weaker bound.

`shift_bound` works for any finite index type. `shift_iff` gives the exact threshold under a matching witness. `fixed_shift_iff` and `relaxed_shift_iff` construct witnesses from three archived tasks for the fixed comparator and six-run relaxation. The y coordinates in the two proofs differ. In the relaxed version the Lean cost is on dataset/run atoms. To interpret it as dataset cost, split each dataset's two weights by the same conditional run proportions. The baseline value is constant within that dataset and the sum of absolute differences is unchanged. For zero candidate mass choose any proportions. This lifting argument is mathematical commentary outside the Lean proof.

The [reconstruction](../research/uncertainty/table1/shift.py) uses a separate transport optimization over ordered dataset pairs. An entry from i to j contributes xᵢ, yⱼ and unit cost if i differs from j. Any coupling pays at least T. Matching the common mass first and coupling residuals attains T. A vertex has at most three positive entries, since normalization and two active strip constraints have rank at most three. The script enumerates supports of size one through three with exact fractions and checks a supporting bound on every admissible run. The relaxed witness selects the lowest archived y per dataset. Its validity for the full panel follows from the dual bound and attainment, independently of any monotonicity assumption about interval membership.

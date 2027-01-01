import Odd
import Three
import Coupled

namespace VSA.Odd
open VSA.Adaptive VSA.Risk VSA.Mix Finset

/-- Exact minimax expected query cost in the odd high-rank regime. -/
theorem exactExpected {s : Panel} {d r : ℕ} (odd : s.card = 2*d+1)
    (pos : 0 < d) (rank : d+1 ≤ r) (p c : ℝ) (lo : 1 ≤ 2*p) (hi : p ≤ 1) :
    Expected s r p c ↔ ((s.card.choose d : ℝ)+3/2)*p-1/2 ≤ c := by
    refine ⟨lower odd pos rank p c,fun h => ?_⟩
    by_cases large : 2 ≤ d
    · exact upper odd large rank p c lo hi h
    have size : s.card = 3 := by omega
    rw [size,show d = 1 by omega,show Nat.choose 3 1 = 3 by decide] at h
    push_cast at h
    exact three size (by omega) p c (by linarith) hi (by linarith)

theorem exactThree {s : Panel} {r : ℕ} (size : s.card = 3) (rank : 2 ≤ r)
    (p c : ℝ) (lo : 1 ≤ 9*p) (hi : p ≤ 1) :
    Expected s r p c ↔ (9*p-1)/2 ≤ c := by
  refine ⟨fun h => ?_,three size rank p c lo hi⟩
  have b := lower (d := 1) (by omega : s.card = 2*1+1) (by decide) rank p c h
  rw [size,show Nat.choose 3 1 = 3 by decide] at b
  push_cast at b
  linarith

/-- Complete three-label curve, including the zero-query interval. -/
theorem threeCurve {s : Panel} {r : ℕ} (size : s.card = 3) (rank : 2 ≤ r)
    (p c : ℝ) (hi : p ≤ 1) :
    Expected s r p c ↔ max 0 ((9*p-1)/2) ≤ c := by
  by_cases lo : 1 ≤ 9*p
  · rw [max_eq_right (by linarith : 0 ≤ (9*p-1)/2)]
    exact exactThree size rank p c lo hi
  rw [max_eq_left (by linarith : (9*p-1)/2 ≤ 0)]
  constructor
  · rintro ⟨n,T,w,_,pos,_,_,cost⟩
    apply le_trans _ (cost (base r) (baseValid s le_rfl))
    exact sum_nonneg fun i _ => mul_nonneg (pos i) (Nat.cast_nonneg _)
  intro h
  obtain ⟨n,T,w,l,nn,unit,hit,cost⟩ :=
    three size rank (1/9) c (by linarith) (by linarith) (by linarith)
  exact ⟨n,T,w,l,nn,unit,fun q v => (show p ≤ 1/9 by linarith).trans (hit q v),cost⟩

theorem fixedBound {s : Panel} {d r k : ℕ} (odd : s.card = 2*d+1)
    (pos : 0 < d) (rank : d+1 ≤ r) {ι : Type} [Fintype ι]
    (T : ι → Tree) (w : ι → ℝ) (p : ℝ) (leg : ∀ i, legal s (T i))
    (nn : ∀ i, 0 ≤ w i) (unit : ∑ i, w i = 1) (good : Success s r T w p)
    (cap : ∀ i, depth (T i) ≤ k) :
    (2*(s.card.choose d : ℝ)+3)*p ≤ 2*(k : ℝ)+1 := by
  have h : Expected s r p k := by
    apply VSA.Middle.reindex T w leg nn unit good
    conv_rhs => rw [← one_mul (k : ℝ),← unit,sum_mul]
    exact sum_le_sum fun i _ => mul_le_mul_of_nonneg_left (by exact_mod_cast cap i) (nn i)
  linarith [lower odd pos rank p k h]

end VSA.Odd
#print axioms VSA.Odd.exactExpected
#print axioms VSA.Odd.exactThree

#print axioms VSA.Odd.threeCurve
#print axioms VSA.Odd.fixedBound

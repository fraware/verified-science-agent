import Mathlib.Data.Fintype.Sum
import Mathlib.Analysis.SpecialFunctions.Log.Basic
import Mathlib.LinearAlgebra.FiniteDimensional.Lemmas
import Mathlib.LinearAlgebra.Dimension.Constructions
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.FieldSimp

namespace VSA.Bounds
open Real

theorem lower {x : ℝ} (h : 0 < x) : 1 - x⁻¹ ≤ log x := by
  have e := log_le_sub_one_of_pos (inv_pos.mpr h)
  rw [log_inv] at e
  linarith

theorem bracket {x a b : ℝ} {n : ℕ} (h : 0 < x) (ha : 0 < a) (hb : 0 < b)
    (lo : a^n ≤ x) (hi : x ≤ b^n) :
    n * (1 - a⁻¹) ≤ log x ∧ log x ≤ n * (b-1) := by
  have l := log_le_log (pow_pos ha n) lo
  have u := log_le_log h hi
  rw [log_pow] at l u
  exact ⟨le_trans (mul_le_mul_of_nonneg_left (lower ha) (Nat.cast_nonneg n)) l,
    u.trans (mul_le_mul_of_nonneg_left (log_le_sub_one_of_pos hb) (Nat.cast_nonneg n))⟩

theorem tangent {x y a : ℝ} (hx : 0 < x) (hy : 0 < y) (ha : 0 < a) :
    x * log a + x - a*y ≤ x * log (x/y) := by
  have h := mul_le_mul_of_nonneg_left (log_le_sub_one_of_pos
    (div_pos (mul_pos ha hy) hx)) hx.le
  rw [log_div (mul_pos ha hy).ne' hx.ne', log_mul ha.ne' hy.ne',
      mul_sub, mul_sub, mul_div_cancel₀ _ hx.ne',mul_one] at h
  rw [log_div hx.ne' hy.ne']
  linarith

theorem pooled {I : Type} [Fintype I] (x y a : I → ℝ)
    (hx : ∀ i, 0 < x i) (hy : ∀ i, 0 < y i) (ha : ∀ i, 0 < a i) :
    (∑ i, (x i * log (a i) + x i - a i*y i)) ≤ ∑ i, x i * log (x i/y i) :=
  Finset.sum_le_sum fun i _ => tangent (hx i) (hy i) (ha i)

theorem term {x y l u p q : ℝ} (hx : 0 < x) (hy : 0 < y)
    (lp : l ≤ x) (up : x ≤ u) (hp : 0 < p) (py : p ≤ y) (yq : y ≤ q)
    (hl : 0 < l) {a b : ℝ} (ha : a ≤ log (l/q)) (hb : log (u/p) ≤ b) :
    min (l*a) (u*a) ≤ x * log (x/y) ∧ x * log (x/y) ≤ max (l*b) (u*b) := by
  have le := ha.trans (log_le_log (div_pos hl (hy.trans_le yq))
    (div_le_div₀ hx.le lp hy yq))
  have ge := (log_le_log (div_pos hx hy) (div_le_div₀ (hx.le.trans up) up hp py)).trans hb
  constructor
  · apply le_trans _ (mul_le_mul_of_nonneg_left le hx.le)
    rcases le_total 0 a with z|z
    · exact (min_le_left _ _).trans (mul_le_mul_of_nonneg_right lp z)
    exact (min_le_right _ _).trans (mul_le_mul_of_nonpos_right up z)
  · apply le_trans (mul_le_mul_of_nonneg_left ge hx.le)
    rcases le_total 0 b with z|z
    · exact (mul_le_mul_of_nonneg_right up z).trans (le_max_right _ _)
    exact (mul_le_mul_of_nonpos_right lp z).trans (le_max_left _ _)

theorem enforce {I : Type} [Fintype I] (s : I → ℝ) (pos : ∀ i, 0 ≤ s i) :
    0 ≤ -(∑ i, s i) ↔ ∀ i, s i = 0 := by
  constructor
  · intro h i
    have le : s i ≤ ∑ j, s j := Finset.single_le_sum (f := s)
      (fun j _ => pos j) (Finset.mem_univ i)
    linarith [pos i]
  intro h
  simp [h]

theorem positiveSpan {V J : Type} [AddCommGroup V] [Module ℝ V]
    [FiniteDimensional ℝ V] [Fintype J] (A : V →ₗ[ℝ] (J → ℝ))
    (dim : 0 < Module.finrank ℝ V)
    (kill : ∀ v, (∀ j, A v j ≤ 0) → v = 0) :
    Module.finrank ℝ V < Fintype.card J := by
  have inj : Function.Injective A := by
    intro x y e
    exact sub_eq_zero.mp (kill (x-y) (by simp [map_sub,e]))
  have h := LinearMap.finrank_le_finrank_of_injective inj
  rw [Module.finrank_pi] at h
  rcases h.eq_or_lt with eq|lt
  · have sur := (LinearMap.injective_iff_surjective_of_finrank_eq_finrank
      (f := A) (by rw [Module.finrank_pi,eq])).mp inj
    obtain ⟨v,hv⟩ := sur (fun _ => -1)
    have z := kill v (by rw [hv]; intro; norm_num)
    obtain ⟨j⟩ := Fintype.card_pos_iff.mp (dim.trans_eq eq)
    have e := congrFun hv j
    simp [z] at e
  exact lt
end VSA.Bounds
#print axioms VSA.Bounds.bracket
#print axioms VSA.Bounds.tangent
#print axioms VSA.Bounds.pooled
#print axioms VSA.Bounds.term
#print axioms VSA.Bounds.enforce
#print axioms VSA.Bounds.positiveSpan

namespace VSA.Bounds
/-- Replacing the lighter endpoint by the midpoint preserves the mixture
after transferring twice its mass to that midpoint. -/
theorem bisect {a b : ℝ} (ha : 0 ≤ a) (hab : a ≤ b) :
    0 ≤ 2*a ∧ 0 ≤ b-a ∧ 2*a+(b-a) = a+b ∧
    ∀ x y : ℝ, a*x+b*y = (2*a)*((x+y)/2)+(b-a)*y := by
  refine ⟨by linarith,by linarith,by ring,?_⟩
  intro x y
  ring

theorem interval {I : Type} [Fintype I] (l x u : I → ℝ)
    (h : ∀ i, l i ≤ x i ∧ x i ≤ u i) {a b : ℝ}
    (outside : (∑ i, u i) < a ∨ b < ∑ i, l i) :
    ¬ (a ≤ ∑ i, x i) ∨ ¬ ((∑ i, x i) ≤ b) := by
  rcases outside with below|above
  · exact Or.inl (not_le.mpr ((Finset.sum_le_sum fun i _ => (h i).2).trans_lt below))
  exact Or.inr (not_le.mpr (above.trans_le (Finset.sum_le_sum fun i _ => (h i).1)))
end VSA.Bounds
#print axioms VSA.Bounds.bisect
#print axioms VSA.Bounds.interval

namespace VSA.Bounds
/-- Count active equations separately from the rows forced at relative
facets. The two geometric inputs are exclusion of nonzero directions
and an injection into the inactive tests. -/
theorem relativeCost {V J F : Type} [AddCommGroup V] [Module ℝ V]
    [FiniteDimensional ℝ V] [Fintype J] [Fintype F] (active : J → Prop)
    [DecidablePred active] (A : V →ₗ[ℝ] (Subtype active → ℝ))
    (kill : ∀ v, (∀ j, A v j ≤ 0) → v = 0)
    (proper : Nonempty (Subtype active))
    (facet : F → {j // ¬ active j}) (inj : Function.Injective facet) :
    Module.finrank ℝ V + 1 + Fintype.card F ≤ Fintype.card J := by
  have bound : Module.finrank ℝ V + 1 ≤ Fintype.card (Subtype active) := by
    rcases Nat.eq_zero_or_pos (Module.finrank ℝ V) with z|p
    · rw [z]
      exact Fintype.card_pos_iff.mpr proper
    exact positiveSpan A p kill
  have sum := Nat.add_le_add bound (Fintype.card_le_of_injective facet inj)
  have e := Fintype.card_congr (Equiv.sumCompl active)
  rw [Fintype.card_sum] at e
  rw [e] at sum
  exact sum
end VSA.Bounds
#print axioms VSA.Bounds.relativeCost

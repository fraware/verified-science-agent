import Layered

namespace VSA.Layered
open Finset
noncomputable section
open Classical

variable {U I : Type} [Fintype I]

/-- At the known optimum p, test whether column t belongs to some optimal
    support. The compensating cone excludes t. No strict LP constraint is needed. -/
theorem supportIff (a : U → I → ℝ) (p : ℝ) (t : I) :
    (∃ w : I → ℝ, (∀ i, 0 ≤ w i) ∧ (∑ i, w i) = 1 ∧ 0 < w t ∧
      ∀ u, p ≤ ∑ i, w i * a u i) ↔
    (∃ z : I → ℝ, (∀ i, 0 ≤ z i) ∧ z t = 0 ∧
      ∀ u, p - a u t ≤ ∑ i, z i * (a u i - p)) := by
  constructor
  · rintro ⟨w,nn,unit,pos,hit⟩
    let z := fun i => if i = t then (0 : ℝ) else w i / w t
    refine ⟨z,fun i => by unfold z; split; exact le_rfl; exact div_nonneg (nn i) pos.le,
      by simp [z],?_⟩
    intro u
    have splitSum : (∑ i, w i * (a u i - p)) =
        w t * (a u t - p) + w t * ∑ i, z i * (a u i - p) := by
      rw [mul_sum]
      calc
        _ = ∑ i, ((if i = t then w t * (a u t - p) else 0) +
              w t * (z i * (a u i - p))) := by
          apply sum_congr rfl
          intro i _
          by_cases h : i = t
          · simp [z,h]
          simp only [z,if_neg h,zero_add,← mul_assoc,mul_div_cancel₀ _ pos.ne']
        _ = _ := by rw [sum_add_distrib]; simp
    have left : (∑ i, w i * (a u i - p)) = (∑ i, w i * a u i) - p := by
      simp only [mul_sub,sum_sub_distrib,← sum_mul,unit,one_mul]
    rw [left] at splitSum
    apply le_of_mul_le_mul_left _ pos
    linarith [hit u]
  rintro ⟨z,nn,_,compensate⟩
  let b := fun i => z i + if i = t then (1 : ℝ) else 0
  let m := (∑ i, z i) + 1
  have pm : 0 < m := add_pos_of_nonneg_of_pos (sum_nonneg fun i _ => nn i) zero_lt_one
  have nz (i : I) : 0 ≤ b i := by
    unfold b
    split <;> linarith [nn i]
  have sumDiv (f : I → ℝ) : (∑ i, f i / m) = (∑ i, f i) / m := by
    simp only [div_eq_mul_inv,sum_mul]
  refine ⟨fun i => b i / m,fun i => div_nonneg (nz i) pm.le,?_,?_,?_⟩
  · rw [sumDiv b]
    have e : (∑ i, b i) = m := by simp [b,m,sum_add_distrib]
    rw [e,div_self pm.ne']
  · apply div_pos _ pm
    unfold b
    rw [if_pos rfl]
    linarith [nn t]
  intro u
  simp only [div_mul_eq_mul_div]
  rw [sumDiv (fun i => b i * a u i)]
  apply (le_div_iff₀ pm).mpr
  have eq : (∑ i, b i * a u i) = (∑ i, z i * a u i) + a u t := by
    simp [b,add_mul,sum_add_distrib,ite_mul]
  rw [eq]
  have h := compensate u
  simp only [mul_sub,sum_sub_distrib,← sum_mul] at h
  unfold m
  linarith

end
end VSA.Layered
#print axioms VSA.Layered.supportIff

import Middle

namespace VSA.Odd
open VSA.Adaptive VSA.Width VSA.Mix VSA.Thin VSA.Risk VSA.Middle Finset
noncomputable section
open Classical
variable {s : Panel} {w : World} {d r : ℕ}

/-- Three labels have nine possible outputs, giving an exact interpolation
from success 1/9 at cost zero to success one at cost four. -/
theorem three (size : s.card = 3) (rank : 2 ≤ r) (p c : ℝ)
    (lo : 1 ≤ 9*p) (hi : p ≤ 1) (cap : (9*p-1)/2 ≤ c) : Expected s r p c := by
  obtain ⟨A,la,da,ga⟩ := uniform s r (by omega) (by omega)
  rw [width,show min r (s.card/2) = 1 by omega,size] at da
  change depth A ≤ 4 at da
  let C : Finset (Option Panel) := insert none (s.powerset.image some)
  have sizeC : C.card = 9 := by
    unfold C
    rw [card_insert_of_not_mem (by simp),card_image_of_injective _ (fun _ _ h => Option.some.inj h),
      card_powerset,size]
    decide
  let a := (1-p)/8
  let b := (9*p-1)/8
  have na : 0 ≤ a := by unfold a; linarith
  have nb : 0 ≤ b := by unfold b; linarith
  let T : Unit ⊕ ↥C → Tree := Sum.elim (fun _ => A) (fun x => Tree.leaf x.val)
  let wt : Unit ⊕ ↥C → ℝ := Sum.elim (fun _ => b) (fun _ => a)
  apply reindex T wt
  · rintro (_|x)
    · exact la
    trivial
  · rintro (_|x)
    · exact nb
    exact na
  · simp [wt,Fintype.sum_sum_type,sizeC]
    unfold a b
    ring
  · intro q v
    have mem : play q A ∈ C := by
      have ok := ga q v
      generalize play q A = t at ok ⊢
      cases t with
      | none => exact mem_insert_self _ _
      | some x => exact mem_insert_of_mem (mem_image.mpr ⟨x,mem_powerset.mpr ok.1,rfl⟩)
    let f := fun x : ↥C => a * score s q (.leaf x.val)
    have h := single_le_sum (f := f) (fun x _ => by unfold f score; split <;> simp [na])
      (mem_univ (⟨play q A,mem⟩ : ↥C))
    have hit : f ⟨play q A,mem⟩ = a := by simp [f,score,play,ga q v]
    rw [hit] at h
    have e : score s q A = 1 := by simp [score,ga q v]
    simp only [T,wt,Fintype.sum_sum_type,Sum.elim_inl,Sum.elim_inr,Fintype.sum_unique,e,mul_one]
    exact (show p = b+a by unfold a b; ring).le.trans (add_le_add le_rfl h)
  have h := mul_le_mul_of_nonneg_left (show (depth A : ℝ) ≤ 4 by exact_mod_cast da) nb
  simp [T,wt,Fintype.sum_sum_type,depth]
  unfold b at h ⊢
  linarith
end
end VSA.Odd
#print axioms VSA.Odd.three

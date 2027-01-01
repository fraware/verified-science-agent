import Cap
import Risk
import Outputs

namespace VSA.Outcomes
open VSA.Middle VSA.Mix VSA.Adaptive Finset
noncomputable section
open Classical

theorem firstCaps (s : Panel) (r k : ℕ) (p : ℝ) (small : k ≤ 1) :
    Capped s r k p ↔ ((pool s r).card : ℝ)*p ≤ k+1 := by
  constructor
  · rintro ⟨ι,inst,T,w,h,nn,unit,good⟩
    have b := counting s r k T w nn unit p good (fun i => (h i).2)
    rcases (show k = 0 ∨ k = 1 by omega) with e|e <;> subst k <;> norm_num at b ⊢ <;> linarith
  intro b
  have room : k+1 ≤ (pool s r).card := by
    have g : (none : Option Panel) ∈ pool s r := by simp [pool]
    have h : some ∅ ∈ pool s r := (someMem _).mpr ⟨empty_subset _,by simp⟩
    have := one_lt_card.mpr ⟨_,g,_,h,by simp⟩
    omega
  let S := (pool s r).powersetCard (k+1)
  obtain ⟨nz,T,ok,hit⟩ := guess s r k room
  have sp : 0 < (S.card : ℝ) := by exact_mod_cast nz
  have pp : 0 < ((pool s r).card : ℝ) := by exact_mod_cast (show 0 < (pool s r).card by omega)
  refine ⟨↥S,inferInstance,fun i => T i.val,fun _ => 1/(S.card : ℝ),
    fun i => ok i i.property,fun _ => div_nonneg zero_le_one sp.le,?_,?_⟩
  · rw [sum_const,card_univ,Fintype.card_coe,nsmul_eq_mul]
    exact mul_div_cancel₀ _ sp.ne'
  intro q v
  rw [← mul_sum]
  have conv : (∑ i : ↥S, score s q (T i.val)) = ∑ i ∈ S, score s q (T i) := by
    simpa using (Finset.sum_attach S (fun i => score s q (T i)))
  rw [conv]
  rw [one_div,← div_eq_inv_mul]
  apply (le_div_iff₀ sp).mpr
  apply le_of_mul_le_mul_left _ pp
  have h := hit q v
  push_cast at h
  change _ ≤ ((pool s r).card : ℝ) * ∑ i ∈ S, score s q (T i) at h
  rw [← mul_assoc,mul_comm _ (S.card : ℝ)]
  exact (mul_le_mul_of_nonneg_left b sp.le).trans h
open VSA.Risk

theorem zeroPhase (s : Panel) (r : ℕ) (p : ℝ) :
    Expected s r p 0 ↔ ((pool s r).card : ℝ)*p ≤ 1 := by
  have bridge := firstCaps s r 0 p (by decide)
  simp only [Nat.cast_zero,zero_add] at bridge
  rw [← bridge]
  constructor
  · rintro ⟨n,T,w,_,nn,unit,hit,cost⟩
    let B := fun i => Tree.leaf (play (base r) (T i))
    refine ⟨Fin n,inferInstance,B,w,fun _ => ⟨trivial,le_rfl⟩,nn,unit,?_⟩
    intro q v
    apply (hit q v).trans
    apply sum_le_sum
    intro i _
    by_cases z : w i = 0
    · simp [z]
    have h := single_le_sum (f := fun j => w j * (queries (base r) (T j) : ℝ))
      (fun j _ => mul_nonneg (nn j) (Nat.cast_nonneg _)) (mem_univ i)
    have bound := h.trans (cost _ (baseValid s le_rfl))
    have no : queries (base r) (T i) = 0 := by
      by_contra nz
      exact (not_lt.mpr bound) (mul_pos (lt_of_le_of_ne (nn i) (Ne.symm z))
        (by exact_mod_cast Nat.pos_of_ne_zero nz))
    unfold B
    cases t : T i with
    | leaf a => simp [play]
    | ask a l u => rw [t,queries] at no; omega
  rintro ⟨ι,inst,T,w,ok,nn,unit,hit⟩
  apply reindex T w (fun i => (ok i).1) nn unit hit
  apply sum_nonpos
  intro i _
  rw [Nat.eq_zero_of_le_zero (ok i).2,Nat.cast_zero,mul_zero]
end
end VSA.Outcomes
#print axioms VSA.Outcomes.firstCaps
#print axioms VSA.Outcomes.zeroPhase

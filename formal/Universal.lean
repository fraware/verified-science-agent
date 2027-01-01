import Stair

namespace VSA.Stair
open VSA.Frontier Finset

variable {n d i j t : ℕ}

theorem rising (ij : i ≤ j) (mid : 2*j ≤ n) : n.choose i ≤ n.choose j := by
  induction j, ij using Nat.le_induction with
  | base => exact le_rfl
  | succ a _ ih =>
    apply (ih (by omega)).trans
    apply le_of_mul_le_mul_right _ (show 0 < a+1 by omega)
    rw [Nat.choose_succ_right_eq]
    exact Nat.mul_le_mul_left _ (by omega)

theorem growth (pos : 2 ≤ i) (le : i ≤ t) :
    2*(t-i)+1 ≤ t.choose i := by
  obtain ⟨a,rfl⟩ := Nat.exists_eq_add_of_le (by omega : 1 ≤ i)
  induction t, le using Nat.le_induction with
  | base => simp
  | succ b h ih =>
    have u := Nat.choose_le_choose a h
    rw [Nat.add_comm 1 a] at u ih ⊢
    have e : (a+1).choose a = a+1 := by
      have g := Nat.choose_symm (show 1 ≤ a+1 by omega)
      rw [show a+1-1 = a by omega,Nat.choose_one_right] at g
      exact g
    rw [e] at u
    rw [Nat.choose_succ_succ, Nat.succ_eq_add_one a]
    omega

theorem gaps (odd : n = 2*d+1) (pos : 3 ≤ d) :
    n.choose (d-1)+1 < n.choose d ∧ n.choose (d-2)+3*d ≤ n.choose (d-1) := by
  have v := Nat.choose_succ_right_eq n (d-1)
  have u := Nat.choose_succ_right_eq n (d-2)
  rw [show d-1+1 = d by omega,show n-(d-1) = d+2 by omega] at v
  rw [show d-2+1 = d-1 by omega,show n-(d-2) = d+3 by omega] at u
  constructor
  · have a := growth (i := d-1) (t := n) (by omega) (by omega)
    have big : d < 2*n.choose (d-1) := by omega
    by_contra! h
    nlinarith only [big,v,Nat.mul_le_mul_right d h]
  by_cases small : d = 3
  · subst d
    subst n
    decide
  have lo : n.choose 2 ≤ n.choose (d-2) := rising (by omega) (by omega)
  have e := Nat.choose_succ_right_eq n 1
  rw [Nat.choose_one_right] at e
  have w : n-1 = 2*d := by omega
  rw [w,odd] at e
  rw [odd] at lo
  have a : 3*d*(d-1) ≤ 4*n.choose (d-2) := by
    rw [odd]
    nlinarith [Nat.mul_le_mul_left d (Nat.sub_le d 1)]
  apply le_of_mul_le_mul_right _ (show 0 < d-1 by omega)
  nlinarith [show d-1+1 = d by omega,
    congrArg (fun x => n.choose (d-2)*x) (show d-1+1 = d by omega)]

set_option maxHeartbeats 1200000 in
theorem counts (odd : n = 2*d+1) (pos : 3 ≤ d) : Counts n d := by
  intro t dt i
  have tn := t.isLt
  have it := i.isLt
  have aux : ∀ a, a ≤ t.val → 2 ≤ a → 2*(t.val-a)+1 ≤ t.val.choose a :=
    fun a h u => growth u h
  have other : n.choose (d-2)+3*d ≤ n.choose (d-1) := (gaps odd pos).2
  by_cases a : i.val = d
  · simp only [sizeAt,removed,a,or_true,true_or,if_true]
    split
    · omega
    have := growth (i := d-1) (t := t.val-1) (by omega) (by omega)
    omega
  by_cases b : i.val = d+1
  · simp only [sizeAt,removed,if_neg a,if_pos (Or.inr b : i.val = d ∨ i.val = d+1),if_pos b,if_neg (by omega : t.val ≠ d)]
    have := growth (i := d-1) (t := t.val-2) (by omega) (by omega)
    omega
  rw [sizeAt,if_neg (by tauto : ¬(i.val = d ∨ i.val = d+1))]
  by_cases c : i.val = d-1
  · rw [c,removed,if_neg (by omega : d-1 ≠ d),if_neg (by omega : d-1 ≠ d+1)]
    split
    · omega
    have := aux (d-1) (by omega) (by omega)
    omega
  by_cases e : i.val = d+2
  · have sym := Nat.choose_symm (show d-1 ≤ n by omega)
    rw [show n-(d-1) = d+2 by omega] at sym
    rw [removed,if_neg (by omega : t.val ≠ d),if_neg a,if_neg b,e,sym]
    have := aux (d+2) (by omega) (by omega)
    omega
  have sm : n.choose i.val ≤ n.choose (d-2) := by
    by_cases h : i.val ≤ d-2
    · exact rising h (by omega)
    rw [← Nat.choose_symm (show i.val ≤ n by omega)]
    exact rising (by omega) (by omega)
  omega

theorem universal (odd : n = 2*d+1) (pos : 2 ≤ d) {r : ℕ} (rank : d+1 ≤ r)
    (p : ℝ) (hi : p ≤ 1) :
    Executable (range n) r p (((n.choose d : ℝ)+3/2)*p-1/2) ↔
      1 ≤ (2*(n.choose d : ℝ)-2*(n.choose (d-1) : ℝ)-1)*p :=
  by
    by_cases small : d = 2
    · subst d
      subst n
      rw [expected]
      have h := VSA.Pruned.Five.breakpoint rank p hi
      change VSA.Risk.Expected (range 5) r p ((10+3/2)*p-1/2) ↔ 1 ≤ 9*p at h
      change VSA.Risk.Expected (range 5) r p (((Nat.choose 5 2 : ℝ)+3/2)*p-1/2) ↔
        1 ≤ (2*(Nat.choose 5 2 : ℝ)-2*(Nat.choose 5 1 : ℝ)-1)*p
      rw [show Nat.choose 5 2 = 10 by decide,show Nat.choose 5 1 = 5 by decide]
      norm_num at h ⊢
      exact h
    have big : 3 ≤ d := by omega
    exact exactLine odd pos rank (gaps odd big).1 (counts odd big) p hi

end VSA.Stair
#print axioms VSA.Stair.gaps
#print axioms VSA.Stair.counts
#print axioms VSA.Stair.universal

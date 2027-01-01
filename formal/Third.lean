import Coupled
import Odd
import Three
import Cap

namespace VSA.Odd
open VSA.Adaptive VSA.Width VSA.Mix VSA.Thin VSA.Risk VSA.Middle Finset
noncomputable section
open Classical
variable {s : Panel} {d r : ℕ}

theorem sharpCap {k : ℕ} (odd : s.card = 2*d+1) (pos : 0 < d) (rank : d+1 ≤ r)
    (hk : 0 < k) {p : ℝ} (h : Capped s r k p) :
    ((s.card.choose d : ℝ)+1)*p ≤ k := by
  obtain ⟨ι,inst,T,w,ok,nn,unit,good⟩ := h
  have a := sum_le_sum (s := tests s d) fun u m => good _ (validQ rank m)
  rw [sum_comm (s := tests s d),sum_const,nsmul_eq_mul,sizeTests odd pos] at a
  push_cast at a
  have each (i : ι) : tally s d (tests s d) (T i) ≤ 2*(k : ℝ) := by
    have h := pairSharp (by omega : d+1 < s.card) pos (T i) (tests s d) (Finset.Subset.refl _)
    have path (q : Oracle) : (queries q (T i) : ℝ) ≤ depth (T i) := by
      exact_mod_cast (charges q (T i)).2
    have b : (depth (T i) : ℝ) ≤ k := by exact_mod_cast (ok i).2
    by_cases deep : 0 < depth (T i)
    · linarith [h.2.2 deep,path (base d),path (base (d+1))]
    have z : (depth (T i) : ℝ) = 0 := by exact_mod_cast (show depth (T i) = 0 by omega)
    have l : (1 : ℝ) ≤ k := by exact_mod_cast hk
    linarith [h.1,path (base d),path (base (d+1))]
  have b := sum_le_sum (s := (univ : Finset ι)) fun i _ =>
    mul_le_mul_of_nonneg_left (each i) (nn i)
  rw [← sum_mul,unit,one_mul] at b
  simp only [tally,mul_sum] at b
  linarith

theorem symmetry (odd : s.card = 2*d+1) :
    s.card.choose (d+1) = s.card.choose d := by
  conv_lhs => rw [← Nat.choose_symm (show d+1 ≤ s.card by omega)]
  rw [show s.card-(d+1) = d by omega]

/-- A single tree uses the cheaper branch of each complementary search. -/
theorem doubleSkip (odd : s.card = 2*d+1) (pos : 2 ≤ d) (r : ℕ) :
    ∃ x Y, Win s (fun q => Valid s r q ∧ ¬Solves s q (some x) ∧ ¬Solves s q (some Y))
      (s.card.choose d) := by
  obtain ⟨P,ps,pe⟩ := exists_subset_card_eq (show d+1+1 ≤ s.card by omega)
  obtain ⟨X,xs,xe⟩ := exists_subset_card_eq (show d+1 ≤ s.card by omega)
  obtain ⟨x,xt,et⟩ := exists_subset_card_eq (show d ≤ s.card by omega)
  have mx := mem_powersetCard.mpr ⟨xs,xe⟩
  have large := outsideCount ps pe
  obtain ⟨Y,hy⟩ := card_pos.mp (show 0 < ((s.powersetCard (d+1)).erase X).card by
    rw [card_erase_of_mem mx,card_powersetCard]; omega)
  obtain ⟨diff,my⟩ := mem_erase.mp hy
  have nz := Nat.choose_pos (by omega : d ≤ s.card)
  refine ⟨x,Y,?_⟩
  rw [← Nat.sub_add_cancel nz]
  apply query X xs
  · have yes := (highSide (r := r) odd pos mx my diff ps pe).2
    rw [symmetry odd] at yes
    exact grow yes le_rfl (fun _ h => ⟨⟨h.1.1,h.1.2.2⟩,h.2⟩)
  exact grow (lowSide (r := r) odd pos xs xe (mem_powersetCard.mpr ⟨xt,et⟩)).2 le_rfl
    (fun _ h => ⟨⟨h.1.1,h.1.2.1⟩,h.2⟩)

theorem third (odd : s.card = 2*d+1) (pos : 0 < d) (rank : d+1 ≤ r)
    (p c : ℝ) (lo : 1 ≤ 3*p) (hi : p ≤ 1) :
    Expected s r p c ↔ ((s.card.choose d : ℝ)+3/2)*p-1/2 ≤ c := by
  refine ⟨lower odd pos rank p c,fun cap => ?_⟩
  by_cases large : 2 ≤ d
  case neg =>
    have size : s.card = 3 := by omega
    rw [size,show d = 1 by omega,show Nat.choose 3 1 = 3 by decide] at cap
    push_cast at cap
    exact three size (by omega) p c (by linarith) hi (by linarith)
  obtain ⟨x,Y,B,lb,db,gb⟩ := doubleSkip odd large r
  obtain ⟨A,la,da,ga⟩ := uniform s r (by omega) (by omega)
  rw [width,show min r (s.card/2) = d by omega] at da
  let a := (1-p)/2
  have nn : 0 ≤ a := by unfold a; linarith
  have nb : 0 ≤ p-a := by unfold a; linarith
  let T : Fin 4 → Tree := fun i =>
    if i = 0 then A else if i = 1 then B else if i = 2 then .leaf (some x) else .leaf (some Y)
  let wt : Fin 4 → ℝ := fun i => if i = 0 then p-a else a
  refine ⟨4,T,wt,?_,?_,?_,?_,?_⟩
  · intro i
    unfold T
    split
    · exact la
    split
    · exact lb
    split <;> trivial
  · intro i
    unfold wt
    split
    · exact nb
    exact nn
  · simp [Fin.sum_univ_succ,wt,a]
    ring
  · intro q v
    have e : score s q A = 1 := by simp [score,ga q v]
    have hit : 1 ≤ score s q B + score s q (.leaf (some x)) + score s q (.leaf (some Y)) := by
      simp only [score,play]
      split
      · split <;> split <;> norm_num
      next bad =>
        split
        · split <;> norm_num
        next nx =>
          split
          · norm_num
          next ny => exact (bad (gb q ⟨v,nx,ny⟩)).elim
    have h := mul_le_mul_of_nonneg_left hit nn
    simp [Fin.sum_univ_succ,wt,T,e]
    linarith
  intro q _
  have bound := mul_le_mul_of_nonneg_left
    (show (queries q A : ℝ) ≤ (s.card.choose d : ℝ)+1 by
      exact_mod_cast (charges q A).2.trans da) nb
  have other := mul_le_mul_of_nonneg_left
    (show (queries q B : ℝ) ≤ s.card.choose d by exact_mod_cast (charges q B).2.trans db) nn
  simp [Fin.sum_univ_succ,wt,T,queries]
  unfold a at bound other ⊢
  linarith
end
end VSA.Odd
#print axioms VSA.Odd.sharpCap
#print axioms VSA.Odd.doubleSkip
#print axioms VSA.Odd.third

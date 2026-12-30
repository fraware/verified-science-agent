import Middle
import Shadow

namespace VSA.Odd
open VSA.Adaptive VSA.Width VSA.Mix VSA.Thin VSA.Risk VSA.Middle Finset
noncomputable section
open Classical
variable {s : Panel} {w : World} {d r : ℕ}

theorem afterPassOdd {P : Panel} (odd : s.card = 2*d+1)
    (sub : P ⊆ s) (sz : P.card = d+1+1) (v : Down w)
    (pass : ∀ p, w p → p P) :
    Win s w (s.card.choose (d+1)-2) := by
  obtain ⟨f,c⟩ := chains (s := s) P (d+1) (by omega) (by omega) s.card (by omega)
  have := outsideCount sub sz
  apply sweepBudget c (by omega) (by omega) (by omega) _ s.card (outside s P (d+1)) v pass _
    (by omega) 1 le_rfl (Or.inr (Or.inr ⟨sub,by omega⟩)) (by omega)
    ⟨none,fun _ _ g => g _ (Finset.Subset.refl _) le_rfl⟩
  rintro a sa l u ⟨p,hp,bad⟩
  exact c.1 a sa (fun e => bad (v p hp _ _ e (pass p hp))) l u

theorem omittedFinish {P x : Panel} (sub : P ⊆ s) (sz : P.card = d+1+1)
    (fail : ∀ p, w p → ¬p P) (omitted : ∀ p, w p → ¬Solves s p (some x)) :
    ∃ ans, ∀ p, w p → Safe s d p →
      (∀ a ∈ (s.powersetCard (d+1)).erase x, p a) → Solves s p ans := by
  refine ⟨some P,fun p hp safe ok => ⟨sub,fail p hp,?_⟩⟩
  intro t st lt
  by_cases small : t.card ≤ d
  · exact safe t st small
  by_cases e : t = x
  · subst t
    by_contra no
    exact omitted p hp ⟨st,no,fun a sa l => safe a sa (by omega)⟩
  exact ok t (mem_erase.mpr ⟨e,mem_powersetCard.mpr ⟨st,by omega⟩⟩)

theorem lowSide {X x : Panel} (odd : s.card = 2*d+1) (pos : 2 ≤ d)
    (xs : X ⊆ s) (xe : X.card = d+1) (m : x ∈ s.powersetCard d) :
    Win s (fun q => Valid s r q ∧ ¬q X) (s.card.choose d) ∧
    Win s (fun q => (Valid s r q ∧ ¬Solves s q (some x)) ∧ ¬q X) (s.card.choose d-1) := by
  constructor
  · apply descend d _ (fun _ h => h.1.1) (by omega) (by omega) (Or.inl (by omega)) _
      (solved xs xe.le fun _ h => h.2)
    apply le_trans (card_le_card (filter_subset _ _))
    rw [card_powersetCard]
  obtain ⟨j,rfl⟩ := Nat.exists_eq_succ_of_ne_zero (show d ≠ 0 by omega)
  apply skipOne (fun _ h => h.1.1.1) (by omega : 2*(j+1) ≤ s.card) (by omega) x
  · apply le_trans (b := ((s.powersetCard (j+1)).erase x).card)
    · apply card_le_card
      intro a ha
      obtain ⟨ne,l⟩ := mem_erase.mp ha
      exact mem_erase.mpr ⟨ne,(mem_filter.mp l).1⟩
    rw [card_erase_of_mem m,card_powersetCard]
  exact omittedFinish xs xe (fun _ h => h.2) (fun _ h => h.1.2)

theorem highSide {X P Y : Panel} (odd : s.card = 2*d+1) (pos : 2 ≤ d)
    (mx : X ∈ s.powersetCard (d+1)) (my : Y ∈ s.powersetCard (d+1)) (diff : Y ≠ X)
    (ps : P ⊆ s) (pe : P.card = d+1+1) :
    Win s (fun q => Valid s r q ∧ q X) (s.card.choose (d+1)) ∧
    Win s (fun q => (Valid s r q ∧ ¬Solves s q (some Y)) ∧ q X) (s.card.choose (d+1)-1) := by
  have enough := outsideCount ps pe
  have missing {z : World} (yes : ∀ q, z q → q X) : X ∉ live s z (d+1) := by
    intro m
    obtain ⟨_,_,p,h,bad⟩ := VSA.Width.mem.mp m
    exact bad (yes p h)
  have inc {z : World} (yes : ∀ q, z q → q X) :
      live s z (d+1) ⊆ (s.powersetCard (d+1)).erase X :=
    fun a ha => mem_erase.mpr ⟨fun e => missing yes (e ▸ ha),(mem_filter.mp ha).1⟩
  constructor
  · apply grow (k := s.card.choose (d+1)-1+1) _ (by omega) (fun _ h => h)
    apply query P ps
    · apply grow _ (show s.card.choose (d+1)-2 ≤ s.card.choose (d+1)-1 by omega) (fun _ h => h)
      exact afterPassOdd odd ps pe (fun _ h => h.1.1.1) (fun _ h => h.2)
    apply descend (d+1) _ (fun _ h => h.1.1.1) (by omega) (by omega)
      (Or.inr ⟨X,mx,missing (fun _ h => h.1.2)⟩) _ (solved ps pe.le fun _ h => h.2)
    apply (card_le_card (inc (fun _ h => h.1.2))).trans
    rw [card_erase_of_mem mx,card_powersetCard]
  apply grow (k := s.card.choose (d+1)-2+1) _ (by omega) (fun _ h => h)
  apply query P ps
  · exact afterPassOdd odd ps pe (fun _ h => h.1.1.1.1) (fun _ h => h.2)
  apply skipWith (fun _ h => h.1.1.1.1) (by omega : 2*d ≤ s.card)
    (fun z sub vz ne => proper odd pos vz ne ⟨X,mx,missing (fun q h => (sub q h).1.2)⟩) Y
  · apply le_trans (b := (((s.powersetCard (d+1)).erase X).erase Y).card)
    · apply card_le_card
      intro a ha
      obtain ⟨ne,l⟩ := mem_erase.mp ha
      exact mem_erase.mpr ⟨ne,inc (fun _ h => h.1.2) l⟩
    rw [card_erase_of_mem (mem_erase.mpr ⟨diff,my⟩),card_erase_of_mem mx,card_powersetCard]
    omega
  exact omittedFinish ps pe (fun _ h => h.2) (fun _ h => h.1.1.2)

def Protects (s : Panel) (r : ℕ) (T : Tree) (x : Panel) :=
  legal s T ∧ ∀ q, Valid s r q → ¬Solves s q (some x) → Solves s q (play q T)

theorem couple (odd : s.card = 2*d+1) (pos : 2 ≤ d) (r : ℕ) :
    ∃ L U x Y, Protects s r L x ∧ Protects s r U Y ∧
      ∀ q, queries q L + queries q U ≤ 2*s.card.choose d+1 := by
  obtain ⟨P,ps,pe⟩ := exists_subset_card_eq (show d+1+1 ≤ s.card by omega)
  obtain ⟨X,xs,xe⟩ := exists_subset_card_eq (show d+1 ≤ s.card by omega)
  obtain ⟨x,xt,et⟩ := exists_subset_card_eq (show d ≤ s.card by omega)
  have mx := mem_powersetCard.mpr ⟨xs,xe⟩
  have large := outsideCount ps pe
  obtain ⟨Y,hy⟩ := card_pos.mp (show 0 < ((s.powersetCard (d+1)).erase X).card by
    rw [card_erase_of_mem mx,card_powersetCard]; omega)
  obtain ⟨diff,my⟩ := mem_erase.mp hy
  obtain ⟨⟨A,la,da,ga⟩,⟨B,lb,db,gb⟩⟩ :=
    lowSide (r := r) odd pos xs xe (mem_powersetCard.mpr ⟨xt,et⟩)
  obtain ⟨⟨C,lc,dc,gc⟩,⟨D,ld,dd,gd⟩⟩ :=
    highSide (r := r) odd pos mx my diff ps pe
  refine ⟨Tree.ask X C B,Tree.ask X D A,x,Y,⟨⟨xs,lc,lb⟩,?_⟩,⟨⟨xs,ld,la⟩,?_⟩,?_⟩
  · intro q v h
    rw [play]
    split
    next k => exact gc q ⟨v,k⟩
    next k => exact gb q ⟨⟨v,h⟩,k⟩
  · intro q v h
    rw [play]
    split
    next k => exact gd q ⟨⟨v,h⟩,k⟩
    next k => exact ga q ⟨v,k⟩
  intro q
  have eq : s.card.choose (d+1) = s.card.choose d := by
    conv_lhs => rw [← Nat.choose_symm (show d+1 ≤ s.card by omega)]
    rw [show s.card-(d+1) = d by omega]
  have qa := (charges q A).2
  have qb := (charges q B).2
  have qc := (charges q C).2
  have qd := (charges q D).2
  rw [queries,queries]
  split <;> omega

theorem supplement {T : Tree} {x : Panel} (plan : Protects s r T x)
    {q : Oracle} (v : Valid s r q) :
    1 ≤ score s q T + score s q (.leaf (some x)) := by
  by_cases ok : Solves s q (some x)
  · simp [score,play,ok]
    split <;> simp
  simp [score,play,ok,plan.2 q v ok]

/-- The expected cost uses the sum of path lengths on the same input. -/
theorem upper (odd : s.card = 2*d+1) (pos : 2 ≤ d) (rank : d+1 ≤ r)
    (p c : ℝ) (lo : 1 ≤ 2*p) (hi : p ≤ 1) (cap : ((s.card.choose d : ℝ)+3/2)*p-1/2 ≤ c) :
    Expected s r p c := by
  obtain ⟨L,U,x,Y,pl,pu,total⟩ := couple odd pos r
  obtain ⟨A,la,da,ga⟩ := uniform s r (by omega) (by omega)
  rw [width,show min r (s.card/2) = d by omega] at da
  let a := (1-p)/2
  have nn : 0 ≤ a := by unfold a; linarith
  let T : Fin 5 → Tree := fun i =>
    if i = 0 then A else if i = 1 then L else if i = 2 then U
    else if i = 3 then .leaf (some x) else .leaf (some Y)
  let wt : Fin 5 → ℝ := fun i => if i = 0 then 2*p-1 else a
  refine ⟨5,T,wt,?_,?_,?_,?_,?_⟩
  · intro i
    unfold T
    split
    · exact la
    split
    · exact pl.1
    split
    · exact pu.1
    split <;> trivial
  · intro i
    unfold wt
    split
    · exact sub_nonneg.mpr lo
    exact nn
  · simp [Fin.sum_univ_succ,wt,a]
    ring
  · intro q v
    have e : score s q A = 1 := by simp [score,ga q v]
    have left := mul_le_mul_of_nonneg_left (supplement pl v) nn
    have right := mul_le_mul_of_nonneg_left (supplement pu v) nn
    simp [Fin.sum_univ_succ,wt,T,e]
    unfold a at left right ⊢
    linarith
  intro q _
  have bound := mul_le_mul_of_nonneg_left
    (show (queries q A : ℝ) ≤ (s.card.choose d : ℝ)+1 by
      exact_mod_cast (charges q A).2.trans da) (sub_nonneg.mpr lo)
  have both := mul_le_mul_of_nonneg_left
    (show (queries q L : ℝ) + queries q U ≤ 2*(s.card.choose d : ℝ)+1 by
      exact_mod_cast total q) nn
  simp [Fin.sum_univ_succ,wt,T,queries]
  unfold a at both ⊢
  linarith
end
end VSA.Odd
#print axioms VSA.Odd.couple
#print axioms VSA.Odd.upper

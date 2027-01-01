import Cross
import Third

namespace VSA.Odd
open VSA.Adaptive VSA.Width VSA.Mix VSA.Thin VSA.Risk VSA.Middle Finset
noncomputable section
open Classical
variable {s : Panel} {d j r : ℕ} {w : World}

theorem skipMany (H : Family) (v : Down w) (mid : 2*j ≤ s.card)
    (reserve : ∀ z : World, (∀ p, z p → w p) → Down z → (live s z j).Nonempty →
      (live s z j).card + (H.card+1) ≤ (live s z (j+1)).card)
    (n : ℕ) (cost : (live s w (j+1) \ H).card ≤ n)
    (finish : ∃ ans, ∀ p, w p → Safe s j p →
      (∀ a ∈ s.powersetCard (j+1) \ H, p a) → Solves s p ans) :
    Win s w n := by
  induction n generalizing w with
  | zero =>
    have empty := card_eq_zero.mp (Nat.eq_zero_of_le_zero cost)
    have lower : live s w j = ∅ := by
      by_contra no
      have := reserve w (fun _ h => h) v (nonempty_iff_ne_empty.mpr no)
      have := card_le_card (show live s w (j+1) ⊆ H from by
        intro a ha
        by_contra noH
        exact not_mem_empty a (empty ▸ mem_sdiff.mpr ⟨ha,noH⟩))
      omega
    obtain ⟨ans,g⟩ := finish
    apply done ans
    intro p hp
    apply g p hp (clear v (by omega) lower p hp)
    intro a ha
    obtain ⟨m,ne⟩ := mem_sdiff.mp ha
    obtain ⟨sa,sz⟩ := mem_powersetCard.mp m
    by_contra bad
    exact not_mem_empty a (empty ▸ mem_sdiff.mpr ⟨VSA.Width.mem.mpr ⟨sa,sz,p,hp,bad⟩,ne⟩)
  | succ n ih =>
    by_cases slack : (live s w (j+1) \ H).card ≤ n
    · exact grow (ih v reserve slack finish) (by omega) (fun _ h => h)
    obtain ⟨a,ha⟩ := card_pos.mp (show 0 < (live s w (j+1) \ H).card by omega)
    obtain ⟨m,_⟩ := mem_sdiff.mp ha
    obtain ⟨sa,sz,_⟩ := VSA.Width.mem.mp m
    apply query a sa
    · apply ih (fun p h => v p h.1) (fun z sub => reserve z (fun p h => (sub p h).1))
      · apply Nat.le_of_lt_succ
        apply lt_of_lt_of_le _ cost
        apply card_lt_card
        constructor
        · intro b hb
          obtain ⟨l,ne⟩ := mem_sdiff.mp hb
          obtain ⟨bs,be,p,h,bad⟩ := VSA.Width.mem.mp l
          exact mem_sdiff.mpr ⟨VSA.Width.mem.mpr ⟨bs,be,p,h.1,bad⟩,ne⟩
        intro rev
        obtain ⟨_,_,p,h,bad⟩ := VSA.Width.mem.mp (mem_sdiff.mp (rev ha)).1
        exact bad h.2
      obtain ⟨ans,g⟩ := finish
      exact ⟨ans,fun p h => g p h.1⟩
    apply descend j _ (fun p h => v p h.1) (by omega) (by omega) (Or.inl (by omega))
      _ (solved sa sz.le fun _ h => h.2)
    apply le_trans (b := (live s w j).card)
    · apply card_le_card
      intro b hb
      obtain ⟨bs,be,p,h,bad⟩ := VSA.Width.mem.mp hb
      exact VSA.Width.mem.mpr ⟨bs,be,p,h.1,bad⟩
    rcases (live s w j).eq_empty_or_nonempty with z|ne
    · simp [z]
    have := reserve w (fun _ h => h) v ne
    have inc : live s w (j+1) ⊆ (live s w (j+1) \ H) ∪ H := by
      intro b hb
      by_cases bh : b ∈ H
      · exact mem_union_right _ bh
      exact mem_union_left _ (mem_sdiff.mpr ⟨hb,bh⟩)
    have := (card_le_card inc).trans (card_union_le _ _)
    omega

theorem sharpShadow (odd : s.card = 2*d+1) (v : Down w)
    (ne : (live s w d).Nonempty)
    (miss : ∃ t ∈ s.powersetCard (d+1), t ∉ live s w (d+1)) :
    (live s w d).card + d ≤ (live s w (d+1)).card := by
  let M := s.powersetCard (d+1) \ live s w (d+1)
  let f := fun t : Panel => s \ t
  have info {t : Panel} (ht : t ∈ M) := mem_powersetCard.mp (mem_sdiff.mp ht).1
  have inc : M.image f ⊆ s.powersetCard d := by
    intro b hb
    obtain ⟨t,ht,rfl⟩ := mem_image.mp hb
    obtain ⟨ts,tc⟩ := info ht
    exact mem_powersetCard.mpr ⟨sdiff_subset,by unfold f; rw [card_sdiff ts]; omega⟩
  have inj : Set.InjOn f M := by
    intro t ht u hu e
    ext x
    have ts := (info ht).1
    have us := (info hu).1
    have eq := Finset.ext_iff.mp e x
    simp only [f,mem_sdiff] at eq
    exact ⟨fun h => Classical.byContradiction fun k => (eq.mpr ⟨ts h,k⟩).2 h,
      fun h => Classical.byContradiction fun k => (eq.mp ⟨us h,k⟩).2 h⟩
  obtain ⟨t,ht,nt⟩ := miss
  have nz : M.Nonempty := ⟨t,mem_sdiff.mpr ⟨ht,nt⟩⟩
  have meet : Meets (live s w d) (M.image f) := by
    intro a ha b hb
    obtain ⟨u,hu,rfl⟩ := mem_image.mp hb
    obtain ⟨us,uc⟩ := info hu
    have no : ¬ a ⊆ u := fun h => (mem_sdiff.mp hu).2 (up v ha h us uc)
    obtain ⟨x,xa,xu⟩ := Set.not_subset.mp (show ¬(a : Set ℕ) ⊆ u from no)
    exact ⟨x,mem_inter.mpr ⟨xa,mem_sdiff.mpr ⟨(VSA.Width.mem.mp ha).1 xa,xu⟩⟩⟩
  have h := crossSum (A := live s w d) odd (filter_subset _ _) inc ne (nz.image f) meet
  rw [card_image_of_injOn inj] at h
  have eq : M.card + (live s w (d+1)).card = s.card.choose d := by
    rw [← symmetry odd,← card_powersetCard]
    exact card_sdiff_add_card_eq_card (filter_subset _ _)
  omega

theorem deeper {P : Panel} (odd : s.card = 2*d+1) (pos : 2 ≤ d)
    (ps : P ⊆ s) (pe : P.card = d+1+1) (v : Down w) (pass : ∀ p, w p → p P) :
    Win s w (s.card.choose (d+1)-d) := by
  obtain ⟨Q,qs,qe⟩ := exists_subset_card_eq (show d+1+1+1 ≤ s.card by omega)
  have size := outsideCount ps pe
  have huge : 2*d+1 ≤ Q.card.choose (d+1) := by
    obtain ⟨U,up',ue⟩ := exists_subset_card_eq (show d+1 ≤ P.card by omega)
    have inc : U.powersetCard d ⊆ P.powersetCard d := by
      intro a ha
      obtain ⟨au,ac⟩ := mem_powersetCard.mp ha
      exact mem_powersetCard.mpr ⟨au.trans up',ac⟩
    have le := card_le_card inc
    rw [card_powersetCard,card_powersetCard,ue,pe] at le
    rw [qe,Nat.choose_succ_succ (d+1+1) d]
    simp at le ⊢
    omega
  have count : (outside s Q (d+1)).card + Q.card.choose (d+1) = s.card.choose (d+1) := by
    have eq : outside s Q (d+1) = s.powersetCard (d+1) \ Q.powersetCard (d+1) := by
      ext a
      simp only [outsideMem,mem_sdiff,mem_powersetCard]
      tauto
    have sub : Q.powersetCard (d+1) ⊆ s.powersetCard (d+1) := by
      intro a ha
      obtain ⟨aq,ac⟩ := mem_powersetCard.mp ha
      exact mem_powersetCard.mpr ⟨aq.trans qs,ac⟩
    rw [eq,← card_powersetCard,← card_powersetCard]
    exact card_sdiff_add_card_eq_card sub
  apply grow (k := s.card.choose (d+1)-d-1+1) _ (by omega) (fun _ h => h)
  apply query Q qs
  · obtain ⟨f,c⟩ := chains (s := s) Q (d+1) (by omega) (by omega) s.card (by omega)
    apply sweepBudget c (by omega) (by omega) (by omega) _ s.card (outside s Q (d+1))
      (fun p h => v p h.1) (fun _ h => h.2) _ (by omega) 1 le_rfl
      (Or.inr (Or.inr ⟨qs,by omega⟩)) (by omega)
      ⟨none,fun _ _ g => g _ (Finset.Subset.refl _) le_rfl⟩
    rintro a sa l u ⟨p,hp,bad⟩
    exact c.1 a sa (fun e => bad (v p hp.1 _ _ e hp.2)) l u
  obtain ⟨f,c⟩ := chains (s := s) P (d+1) (by omega) (by omega) s.card (by omega)
  apply sweepBudget c (by omega) (by omega) (by omega) _ (d+1+1) (outside s P (d+1))
    (fun p h => v p h.1) (fun p h => pass p h.1) _ (by omega) 1 le_rfl
    (Or.inr (Or.inr ⟨ps,by omega⟩)) (by omega) (solved qs qe.le fun _ h => h.2)
  rintro a sa l u ⟨p,hp,bad⟩
  exact c.1 a sa (fun e => bad (v p hp.1 _ _ e (pass p hp.1))) l (by omega)

theorem finishOmitted {P : Panel} {H : Family} (ps : P ⊆ s) (pe : P.card = j+1+1)
    (fail : ∀ q, w q → ¬ q P) (omissions : ∀ q, w q → ∀ x ∈ H, ¬Solves s q (some x)) :
    ∃ ans, ∀ q, w q → Safe s j q →
      (∀ a ∈ s.powersetCard (j+1) \ H, q a) → Solves s q ans := by
  refine ⟨some P,fun q h safe ok => ⟨ps,fail q h,?_⟩⟩
  intro t st lt
  by_cases small : t.card ≤ j
  · exact safe t st small
  by_cases hit : t ∈ H
  · by_contra no
    exact omissions q h t hit ⟨st,no,fun a sa l => safe a sa (by omega)⟩
  exact ok t (mem_sdiff.mpr ⟨mem_powersetCard.mpr ⟨st,by omega⟩,hit⟩)

theorem scanCost {F H : Family} (sub : H ⊆ F) (inc : live s w j ⊆ F) :
    (live s w j \ H).card ≤ F.card - H.card := by
  rw [← card_sdiff sub]
  apply card_le_card
  intro x hx
  obtain ⟨a,b⟩ := mem_sdiff.mp hx
  exact mem_sdiff.mpr ⟨inc a,b⟩

set_option maxHeartbeats 1600000 in
theorem pairedHoles (odd : s.card = 2*d+1) (pos : 2 ≤ d) (r : ℕ) (m : ℕ) (le : m < d) :
    ∃ H : Family, H.card = 2*m ∧ m ≤ s.card.choose d ∧
      Win s (fun q => Valid s r q ∧ ∀ x ∈ H, ¬Solves s q (some x)) (s.card.choose d-m+1) := by
  obtain ⟨P,ps,pe⟩ := exists_subset_card_eq (show d+1+1 ≤ s.card by omega)
  obtain ⟨X,xs,xe⟩ := exists_subset_card_eq (show d+1 ≤ s.card by omega)
  have mx := mem_powersetCard.mpr ⟨xs,xe⟩
  have big := outsideCount ps pe
  have sy := symmetry odd
  let R := (s.powersetCard (d+1)).erase X
  have rc : R.card = s.card.choose d-1 := by
    unfold R
    rw [card_erase_of_mem mx,card_powersetCard,sy]
  obtain ⟨A,sa,ac⟩ := exists_subset_card_eq
    (show m ≤ (s.powersetCard d).card by rw [card_powersetCard]; omega)
  obtain ⟨B,sb,bc⟩ := exists_subset_card_eq (show m ≤ R.card by omega)
  have dis : Disjoint A B := by
    refine disjoint_left.mpr fun x hx hy => ?_
    have := (mem_powersetCard.mp (sa hx)).2
    have := (mem_powersetCard.mp (mem_of_mem_erase (sb hy))).2
    omega
  refine ⟨A ∪ B,by rw [card_union_of_disjoint dis,ac,bc]; omega,by omega,?_⟩
  apply query X xs
  · apply grow (k := s.card.choose d-m-1+1) _ (by omega) (fun _ h => h)
    apply query P ps
    · apply grow (deeper odd pos ps pe (w := fun q => Valid s r q ∧ q P)
        (fun _ h => h.1.1) (fun _ h => h.2)) (by omega) (fun _ h => ⟨h.1.1.1,h.2⟩)
    apply skipMany B (fun _ h => h.1.1.1.1) (by omega : 2*d ≤ s.card)
    · intro z inc vz nz
      have gap := sharpShadow odd vz nz ⟨X,mx,by
        intro hit
        obtain ⟨_,_,p,h,bad⟩ := VSA.Width.mem.mp hit
        exact bad (inc p h).1.2⟩
      omega
    · refine (scanCost sb ?_).trans (by rw [bc,rc]; omega)
      intro a ha
      refine mem_erase.mpr ⟨?_,(mem_filter.mp ha).1⟩
      intro e
      subst a
      obtain ⟨_,_,p,h,bad⟩ := VSA.Width.mem.mp ha
      exact bad h.1.2
    exact finishOmitted ps pe (fun _ h => h.2) (fun _ h x hx => h.1.1.2 x (mem_union_right _ hx))
  obtain ⟨j,rfl⟩ := Nat.exists_eq_succ_of_ne_zero (show d ≠ 0 by omega)
  apply skipMany A (fun _ h => h.1.1.1) (by omega : 2*j ≤ s.card)
  · intro z _ vz nz
    have := surplus vz (by omega : 2*(j+1) ≤ s.card) nz
    omega
  · refine (scanCost sa (filter_subset _ _)).trans ?_
    rw [card_powersetCard,ac]
  exact finishOmitted xs xe (fun _ h => h.2) (fun _ h x hx => h.1.2 x (mem_union_left _ hx))

theorem belowThird (odd : s.card = 2*d+1) (pos : 2 ≤ d) (rank : d+1 ≤ r)
    (p c : ℝ) (lo : 1 ≤ (2*(d : ℝ)-1)*p) (hi : p ≤ 1) :
    Expected s r p c ↔ ((s.card.choose d : ℝ)+3/2)*p-1/2 ≤ c := by
  refine ⟨lower odd (by omega) rank p c,fun le => ?_⟩
  obtain ⟨H,hc,hw,plan⟩ := pairedHoles odd pos r (d-1) (by omega)
  let m := s.card.choose d - (d-1)
  have nz : 0 < H.card := by omega
  have hc' : (H.card : ℝ)+1 = 2*(d : ℝ)-1 := by
    have e : H.card + 1 + 1 = 2*d := by omega
    have h : (H.card : ℝ) + 1 + 1 = 2*(d : ℝ) := by exact_mod_cast e
    linarith
  rw [← hc'] at lo
  have eq : 2*m + H.card = 2*s.card.choose d := by unfold m; omega
  obtain ⟨U,lu,du,gu⟩ := uniform s r (by omega) (by omega)
  rw [width,show min r (s.card/2) = d by omega] at du
  obtain ⟨T,lt,dt,gt⟩ := plan
  change depth T ≤ m+1 at dt
  let a := (1-p)/(H.card : ℝ)
  have nn : 0 ≤ a := div_nonneg (by linarith) (Nat.cast_nonneg _)
  have scale : (H.card : ℝ)*a = 1-p := by
    unfold a
    exact mul_div_cancel₀ _ (by exact_mod_cast nz.ne')
  have small : a ≤ p := (div_le_iff₀ (by exact_mod_cast nz : (0 : ℝ) < H.card)).mpr
    (by linarith)
  let B : Unit ⊕ (Unit ⊕ ↥H) → Tree := Sum.elim (fun _ => U)
    (Sum.elim (fun _ => T) (fun x => Tree.leaf (some x.val)))
  let weights : Unit ⊕ (Unit ⊕ ↥H) → ℝ := Sum.elim (fun _ => p-a)
    (Sum.elim (fun _ => a) (fun _ => a))
  apply reindex B weights
  · rintro (_ | (_ | x))
    · exact lu
    · exact lt
    trivial
  · rintro (_ | (_ | x))
    · exact sub_nonneg.mpr small
    · exact nn
    exact nn
  · simp [weights,Fintype.sum_sum_type,scale]
    linarith
  · intro q v
    let f := fun x : ↥H => a * score s q (.leaf (some x.val))
    have nonneg (x : ↥H) (_ : x ∈ univ) : 0 ≤ f x := by
      unfold f score
      split <;> simp [nn]
    have cover : a ≤ a * score s q T + ∑ x, f x := by
      by_cases good : ∀ x ∈ H, ¬Solves s q (some x)
      · have hit : score s q T = 1 := by simp [score,gt q ⟨v,good⟩]
        rw [hit,mul_one]
        exact le_add_of_nonneg_right (sum_nonneg nonneg)
      push_neg at good
      obtain ⟨x,hx,ok⟩ := good
      have b := single_le_sum nonneg (mem_univ (⟨x,hx⟩ : ↥H))
      have e : f ⟨x,hx⟩ = a := by simp [f,score,play,ok]
      rw [e] at b
      exact b.trans (le_add_of_nonneg_left (by unfold score; split <;> simp [nn]))
    have hit : score s q U = 1 := by simp [score,gu q v]
    simp only [B,weights,Fintype.sum_sum_type,Sum.elim_inl,Sum.elim_inr,Fintype.sum_unique,hit,mul_one]
    unfold f at cover
    linarith
  have fullBound := mul_le_mul_of_nonneg_left
    (show (depth U : ℝ) ≤ (s.card.choose d : ℝ)+1 by exact_mod_cast du) (sub_nonneg.mpr small)
  have e := mul_le_mul_of_nonneg_left
    (show (depth T : ℝ) ≤ (m : ℝ)+1 by exact_mod_cast dt) nn
  have size : 2*(m : ℝ) + H.card = 2*(s.card.choose d : ℝ) := by exact_mod_cast eq
  simp [B,weights,Fintype.sum_sum_type,depth]
  linarith [congrArg (fun x : ℝ => x*a) size]
end
end VSA.Odd
#print axioms VSA.Odd.sharpShadow
#print axioms VSA.Odd.deeper
#print axioms VSA.Odd.pairedHoles
#print axioms VSA.Odd.belowThird

import Third

namespace VSA.Odd
open VSA.Adaptive VSA.Width VSA.Mix VSA.Thin VSA.Risk VSA.Middle Finset
noncomputable section
open Classical
variable {s : Panel} {d r : ℕ}

variable {X P : Panel}

abbrev LeftSeeds (s : Panel) (d : ℕ) := Option ↥(s.powersetCard d)
abbrev RightSeeds (s X : Panel) (d : ℕ) := Option (Option ↥((s.powersetCard (d+1)).erase X))

def injectR (s X : Panel) (d : ℕ) : RightSeeds s X d → Seeds s (d+1)
  | none => none
  | some none => some none
  | some (some y) => some (some ⟨y.val,mem_of_mem_erase y.property⟩)

theorem inj (s X : Panel) (d : ℕ) : Function.Injective (injectR s X d) := by
  rintro (_|(_|x)) (_|(_|y)) h <;> simp [injectR] at h ⊢
  exact Subtype.ext (congrArg Subtype.val h)

theorem recoverGuess {w : World} {x : Panel} (mx : x ∈ s.powersetCard (d+1))
    (no : ∀ q, w q → ¬Safe s (d+1) q) :
    ∃ ans, ∀ q, w q → Safe s d q →
      (∀ a ∈ (s.powersetCard (d+1)).erase x, q a) → Solves s q ans := by
  obtain ⟨xs,xe⟩ := mem_powersetCard.mp mx
  refine ⟨some x,fun q h safe ok => ⟨xs,?_,fun a sa lt => safe a sa (by omega)⟩⟩
  intro hit
  apply no q h
  intro a sa le
  by_cases small : a.card ≤ d
  · exact safe a sa small
  by_cases same : a = x
  · exact same.symm ▸ hit
  exact ok a (mem_erase.mpr ⟨same,mem_powersetCard.mpr ⟨sa,by omega⟩⟩)

theorem leftWin (odd : s.card = 2*d+1) (pos : 2 ≤ d) (mx : X ∈ s.powersetCard (d+1))
    (i : LeftSeeds s d) :
    Win s (fun q => (Valid s r q ∧ need s X d q (some i)) ∧ ¬q X) (s.card.choose d-1) := by
  obtain ⟨j,rfl⟩ := Nat.exists_eq_succ_of_ne_zero (show d ≠ 0 by omega)
  obtain ⟨xs,xe⟩ := mem_powersetCard.mp mx
  have room (x : Panel) (hx : x ∈ s.powersetCard (j+1)) (w : World) :
      ((live s w (j+1)).erase x).card ≤ s.card.choose (j+1)-1 := by
    apply le_trans (b := ((s.powersetCard (j+1)).erase x).card)
    · apply card_le_card
      intro a ha
      obtain ⟨ne,m⟩ := mem_erase.mp ha
      exact mem_erase.mpr ⟨ne,(mem_filter.mp m).1⟩
    rw [card_erase_of_mem hx,card_powersetCard]
  cases i with
  | none =>
    obtain ⟨x,hx⟩ := powersetCard_nonempty.mpr (by omega : j+1 ≤ s.card)
    apply skipOne (fun _ h => h.1.1.1) (by omega : 2*(j+1) ≤ s.card) (by omega) x _ (room x hx _)
    exact recoverGuess hx (fun _ h safe => h.2 (h.1.2 safe))
  | some x =>
    apply skipOne (fun _ h => h.1.1.1) (by omega : 2*(j+1) ≤ s.card) (by omega)
      x.val _ (room _ x.property _)
    exact ⟨some X,fun _ h safe ok => ⟨xs,h.2,fun t st lt => h.1.2 safe ok t st (by omega)⟩⟩

theorem rightWin (odd : s.card = 2*d+1) (pos : 2 ≤ d) (mx : X ∈ s.powersetCard (d+1))
    (ps : P ⊆ s) (pe : P.card = d+1+1) (i : RightSeeds s X d) :
    Win s (fun q => (Valid s r q ∧ need s P (d+1) q (injectR s X d i)) ∧ q X)
      (s.card.choose d-1) := by
  rw [← symmetry odd]
  have enough := outsideCount ps pe
  have missing {z : World} (yes : ∀ q, z q → q X) : X ∉ live s z (d+1) := by
    intro m
    obtain ⟨_,_,p,h,bad⟩ := VSA.Width.mem.mp m
    exact bad (yes p h)
  have inc {z : World} (yes : ∀ q, z q → q X) :
      live s z (d+1) ⊆ (s.powersetCard (d+1)).erase X :=
    fun a ha => mem_erase.mpr ⟨fun e => missing yes (e ▸ ha),(mem_filter.mp ha).1⟩
  cases i with
  | none =>
    apply descend (d+1) _ (fun _ h => h.1.1.1) (by omega) (by omega)
      (Or.inr ⟨X,mx,missing (fun _ h => h.2)⟩)
    · apply (card_le_card (inc (fun _ h => h.2))).trans
      rw [card_erase_of_mem mx,card_powersetCard]
    exact ⟨some P,fun _ h safe => ⟨ps,h.1.2 safe,fun t st lt => safe t st (by omega)⟩⟩
  | some j =>
    apply grow (k := s.card.choose (d+1)-2+1) _ (by omega) (fun _ h => h)
    apply query P ps
    · exact afterPassOdd odd ps pe (fun _ h => h.1.1.1.1) (fun _ h => h.2)
    let R := (s.powersetCard (d+1)).erase X
    obtain ⟨u,hu⟩ := card_pos.mp (show 0 < R.card by
      unfold R; rw [card_erase_of_mem mx,card_powersetCard]; omega)
    let y : ↥R := j.getD ⟨u,hu⟩
    apply skipWith (fun _ h => h.1.1.1.1) (by omega : 2*d ≤ s.card)
      (fun z sub vz ne => proper odd pos vz ne ⟨X,mx,missing (fun q h => (sub q h).1.2)⟩) y.val
    · apply le_trans (b := (R.erase y.val).card)
      · apply card_le_card
        intro a ha
        obtain ⟨ne,l⟩ := mem_erase.mp ha
        exact mem_erase.mpr ⟨ne,inc (fun _ h => h.1.2) l⟩
      rw [card_erase_of_mem y.property]
      unfold R
      rw [card_erase_of_mem mx,card_powersetCard]
      omega
    cases j with
    | none => exact recoverGuess (mem_of_mem_erase y.property)
        (fun _ h safe => h.2 (h.1.1.2 safe))
    | some j =>
      exact ⟨some P,fun _ h safe ok => ⟨ps,h.2,fun t st lt => h.1.1.2 safe ok t st (by omega)⟩⟩

theorem pull {ι κ : Type} [Nonempty ι] (f : ι → κ) (injF : Function.Injective f)
    (Q : κ → Prop) (h : ∃ lost, ∀ j, j ≠ lost → Q j) :
    ∃ lost, ∀ i, i ≠ lost → Q (f i) := by
  obtain ⟨u,hu⟩ := h
  by_cases hit : ∃ i, f i = u
  · obtain ⟨i,rfl⟩ := hit
    exact ⟨i,fun j ne => hu _ (fun e => ne (injF e))⟩
  exact ⟨Classical.choice (inferInstance : Nonempty ι),fun j _ => hu _ (fun e => hit ⟨j,e⟩)⟩

theorem oddBoundary (odd : s.card = 2*d+1) (pos : 2 ≤ d) (rank : d+1 ≤ r) (p : ℝ) :
    Capped s r (s.card.choose d) p ↔ ((s.card.choose d : ℝ)+1)*p ≤ s.card.choose d := by
  refine ⟨sharpCap odd (by omega) rank (Nat.choose_pos (by omega)),fun bound => ?_⟩
  obtain ⟨P,ps,pe⟩ := exists_subset_card_eq (show d+1+1 ≤ s.card by omega)
  obtain ⟨X,xs,xe⟩ := exists_subset_card_eq (show d+1 ≤ s.card by omega)
  have mx := mem_powersetCard.mpr ⟨xs,xe⟩
  let I := LeftSeeds s d
  let W := s.card.choose d
  have nz := Nat.choose_pos (by omega : d ≤ s.card)
  have size : Fintype.card I = W+1 := by simp [I,LeftSeeds,W]
  have rs : Fintype.card (RightSeeds s X d) = W+1 := by
    simp only [RightSeeds,Fintype.card_option,Fintype.card_coe,card_erase_of_mem mx,
      card_powersetCard,symmetry odd]
    unfold W; omega
  let e : I ≃ RightSeeds s X d := Fintype.equivOfCardEq (size.trans rs.symm)
  let Q := fun (q : Oracle) (i : I) => if q X then need s P (d+1) q (injectR s X d (e i))
    else need s X d q (some i)
  have h (i : I) : Win s (fun q => Valid s r q ∧ Q q i) W := by
    unfold W
    rw [← Nat.sub_add_cancel nz]
    apply query X xs
    · apply grow (rightWin (r := r) odd pos mx ps pe (e i)) le_rfl
      intro q h
      exact ⟨⟨h.1.1,by simpa [Q,h.2] using h.1.2⟩,h.2⟩
    apply grow (leftWin (r := r) odd pos mx i) le_rfl
    intro q h
    exact ⟨⟨h.1.1,by simpa [Q,h.2] using h.1.2⟩,h.2⟩
  have lost (q : Oracle) : ∃ j : I, ∀ i, i ≠ j → Q q i := by
    by_cases pass : q X
    · simp only [Q,if_pos pass]
      exact pull (fun i => injectR s X d (e i)) ((inj s X d).comp e.injective)
        _ (atMostOne s P d q)
    simp only [Q,if_neg pass]
    have h' : ∃ j : Seeds s d, ∀ i, i ≠ j → need s X d q i := by
      obtain ⟨j,rfl⟩ := Nat.exists_eq_succ_of_ne_zero (show d ≠ 0 by omega)
      exact atMostOne s X j q
    exact pull some (fun _ _ h => Option.some.inj h) _ h'
  unfold Win at h
  choose T legalT cost good using h
  let a := 1/((W : ℝ)+1)
  have positive : 0 < (W : ℝ)+1 := by have := Nat.cast_nonneg (α := ℝ) W; linarith
  have nn : 0 ≤ a := div_nonneg zero_le_one positive.le
  refine ⟨I,inferInstance,T,fun _ => a,fun i => ⟨legalT i,cost i⟩,fun _ => nn,?_,?_⟩
  · rw [sum_const,card_univ,size,nsmul_eq_mul,Nat.cast_add,Nat.cast_one]
    exact mul_div_cancel₀ _ positive.ne'
  intro q v
  obtain ⟨j,g⟩ := lost q
  have num : ((univ : Finset I).erase j).card = W := by
    rw [card_erase_of_mem (mem_univ _),card_univ,size]; omega
  have low : p ≤ (W : ℝ)*a := by
    unfold a
    rw [← mul_div_assoc,mul_one]
    exact (le_div_iff₀ positive).mpr (by rw [mul_comm]; exact bound)
  apply low.trans
  have eq : (W : ℝ)*a = ∑ i : I, if i ≠ j then a else 0 := by
    rw [← sum_filter,show (univ.filter fun i : I => i ≠ j) = univ.erase j by ext; simp,
      sum_const,num,nsmul_eq_mul]
  rw [eq]
  apply sum_le_sum
  intro i _
  split
  next ne => simp [score,good i q ⟨v,g i ne⟩]
  unfold score
  split <;> simp [nn]
end
end VSA.Odd
#print axioms VSA.Odd.oddBoundary

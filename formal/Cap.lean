import Middle

namespace VSA.Middle
open VSA.Adaptive VSA.Width VSA.Mix VSA.Thin Finset
noncomputable section
open Classical

variable {s P : Panel} {j r : ℕ}

abbrev Seeds (s : Panel) (d : ℕ) := Option (Option ↥(s.powersetCard d))

/-- The extra two seeds take opposite positions when the whole layer passes. -/
def need (s P : Panel) (d : ℕ) (q : Oracle) : Seeds s d → Prop
  | none => Safe s d q → ¬q P
  | some none => Safe s d q → q P
  | some (some x) => Covers s d ((s.powersetCard d).erase x.val) q

theorem atMostOne (s P : Panel) (j : ℕ) (q : Oracle) :
    ∃ lost : Seeds s (j+1), ∀ i, i ≠ lost → need s P (j+1) q i := by
  by_cases all : Safe s (j+1) q
  · by_cases pass : q P
    · refine ⟨none,?_⟩
      rintro (_|(_|x)) ne
      · exact (ne rfl).elim
      · exact fun _ => pass
      exact fun _ _ => all
    refine ⟨some none,?_⟩
    rintro (_|(_|x)) ne
    · exact fun _ => pass
    · exact (ne rfl).elim
    exact fun _ _ => all
  by_cases lower : Safe s j q
  · have miss := all
    unfold Safe at miss
    push_neg at miss
    obtain ⟨a,sa,sz,bad⟩ := miss
    have eq : a.card = j+1 := by
      by_contra g
      exact bad (lower a sa (by omega))
    let y : ↥(s.powersetCard (j+1)) := ⟨a,mem_powersetCard.mpr ⟨sa,eq⟩⟩
    refine ⟨some (some y),?_⟩
    rintro (_|(_|x)) ne
    · exact fun h => (all h).elim
    · exact fun h => (all h).elim
    have diff : a ≠ x.val := fun e => ne (by rw [show x = y from Subtype.ext e.symm])
    exact fun _ ok => (bad (ok a (mem_erase.mpr ⟨diff,y.property⟩))).elim
  refine ⟨none,?_⟩
  rintro (_|(_|x)) _
  · exact fun h => (all h).elim
  · exact fun h => (all h).elim
  exact fun h _ => (lower h).elim

theorem special (op : Opening s r (j+1) P) (mid : 2*(j+1) ≤ s.card) (pos : 0 < j) :
    Win s (fun q => Valid s r q ∧ (Safe s (j+1) q → q P)) (s.card.choose (j+1)) := by
  have nz := Nat.choose_pos (by omega : j+1 ≤ s.card)
  obtain ⟨x,mx⟩ := powersetCard_nonempty.mpr (by omega : j+1 ≤ s.card)
  obtain ⟨xs,xe⟩ := mem_powersetCard.mp mx
  rw [← Nat.sub_add_cancel nz]
  apply query P op.1
  · exact grow op.2.2 le_rfl (fun _ h => ⟨h.1.1,h.2⟩)
  apply skipOne (fun _ h => h.1.1.1) mid pos x
  · apply le_trans (b := ((s.powersetCard (j+1)).erase x).card)
    · apply card_le_card
      intro a ha
      obtain ⟨ne,m⟩ := mem_erase.mp ha
      exact mem_erase.mpr ⟨ne,(mem_filter.mp m).1⟩
    rw [card_erase_of_mem mx,card_powersetCard]
  refine ⟨some x,fun q h safe ok => ⟨xs,?_,fun a sa lt => safe a sa (by omega)⟩⟩
  intro hit
  apply h.2
  apply h.1.2
  intro a sa le
  by_cases small : a.card ≤ j
  · exact safe a sa small
  by_cases same : a = x
  · exact same.symm ▸ hit
  exact ok a (mem_erase.mpr ⟨same,mem_powersetCard.mpr ⟨sa,by omega⟩⟩)

theorem trees (op : Opening s r (j+1) P) (mid : 2*(j+1) ≤ s.card) (pos : 0 < j)
    (i : Seeds s (j+1)) :
    Win s (fun q => Valid s r q ∧ need s P (j+1) q i) (s.card.choose (j+1)) := by
  rcases i with _|(_|x)
  · apply descend (j+1) _ (fun _ h => h.1.1) (by omega) (by omega) (Or.inl mid)
    · exact (card_le_card (filter_subset _ _)).trans (card_powersetCard _ _).le
    exact ⟨some P,fun _ h safe => ⟨op.1,h.2 safe,
      fun a sa le => safe a sa (by have := op.2.1; omega)⟩⟩
  · exact special op mid pos
  exact insureAll op mid pos _ x.property

def Capped (s : Panel) (r k : ℕ) (p : ℝ) :=
  ∃ (ι : Type) (_inst : Fintype ι) (T : ι → Tree) (w : ι → ℝ),
    (∀ i, legal s (T i) ∧ depth (T i) ≤ k) ∧
    (∀ i, 0 ≤ w i) ∧ (∑ i, w i) = 1 ∧ Success s r T w p

theorem available (op : Opening s r (j+1) P) (mid : 2*(j+1) ≤ s.card) (pos : 0 < j)
    (p : ℝ) (bound : ((s.card.choose (j+1) : ℝ)+2)*p ≤ (s.card.choose (j+1) : ℝ)+1) :
    Capped s r (s.card.choose (j+1)) p := by
  have h := trees op mid pos
  unfold Win at h
  choose T legalT cost good using h
  let I := Seeds s (j+1)
  let W := s.card.choose (j+1)
  have size : Fintype.card I = W+2 := by simp [I,Seeds,W]
  let a := 1/((W : ℝ)+2)
  have nz : 0 < (W : ℝ)+2 := by have := Nat.cast_nonneg (α := ℝ) W; linarith
  have nn : 0 ≤ a := div_nonneg zero_le_one nz.le
  refine ⟨I,inferInstance,T,fun _ => a,fun i => ⟨legalT i,cost i⟩,fun _ => nn,?_,?_⟩
  · rw [sum_const,card_univ,size,nsmul_eq_mul,Nat.cast_add,Nat.cast_ofNat]
    exact mul_div_cancel₀ _ nz.ne'
  intro q v
  obtain ⟨lost,g⟩ := atMostOne s P j q
  have num : ((univ : Finset I).erase lost).card = W+1 := by
    rw [card_erase_of_mem (mem_univ _),card_univ,size]
    omega
  have low : p ≤ (W+1 : ℝ)*a := by
    rw [show (W+1 : ℝ)*a = (W+1 : ℝ)/((W : ℝ)+2) by unfold a; rw [← mul_div_assoc,mul_one]]
    exact (le_div_iff₀ nz).mpr (by rw [mul_comm]; exact bound)
  apply low.trans
  have e : (W+1 : ℝ)*a = ∑ i : I, if i ≠ lost then a else 0 := by
    rw [← sum_filter,show (univ.filter fun i : I => i ≠ lost) = univ.erase lost by ext; simp,
      sum_const,num,nsmul_eq_mul,Nat.cast_add,Nat.cast_one]
  rw [e]
  apply sum_le_sum
  intro i _
  split
  next ne => simp [score,good i q ⟨v,g i ne⟩]
  unfold score
  split <;> simp [nn]

theorem boundaryCap (rank : 2 ≤ r) (large : 4 ≤ s.card)
    (regime : 2*r ≤ s.card ∨ s.card % 2 = 0) (p : ℝ) :
    Capped s r (width s.card r) p ↔
      ((width s.card r : ℝ)+2)*p ≤ (width s.card r : ℝ)+1 := by
  constructor
  · rintro ⟨ι,inst,T,w,ok,pos,u,g⟩
    exact bounded s r _ (by omega) T w pos u p g (fun i => (ok i).2)
  obtain ⟨P,op⟩ := opening rank large regime
  unfold width
  generalize he : min r (s.card/2) = d at *
  cases d with
  | zero => omega
  | succ j => exact available op (by omega) (by omega) p
end
end VSA.Middle
#print axioms VSA.Middle.boundaryCap

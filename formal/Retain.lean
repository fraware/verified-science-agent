import Many
import Sample

namespace VSA.Odd
open VSA.Adaptive VSA.Width VSA.Mix VSA.Thin VSA.Risk VSA.Middle Finset
noncomputable section
open Classical
variable {s P : Panel} {d j r k : ℕ} {w : World} {L D : Family}

/- A ticket is either the first failing layer member, the incumbent,
   or a request to search above the incumbent. -/
def Ticket (s : Panel) (j : ℕ) (L : Family) (P : Panel) (q : Oracle) (t : Panel) :=
  (t ∈ L ∧ ¬q t) ∨ (t = P ∧ ¬q P ∧ Safe s (j+1) q) ∨ (t = ∅ ∧ q P ∧ Safe s (j+1) q)

theorem ticketExists (cover : ∀ a ∈ s.powersetCard (j+1), a ∉ L → ∀ q, w q → q a)
    (q : Oracle) (h : w q) (safe : Safe s j q) :
    ∃ t, Ticket s j L P q t := by
  by_cases all : Safe s (j+1) q
  · by_cases pass : q P
    · exact ⟨∅,Or.inr (Or.inr ⟨rfl,pass,all⟩)⟩
    exact ⟨P,Or.inr (Or.inl ⟨rfl,pass,all⟩)⟩
  unfold Safe at all
  push_neg at all
  obtain ⟨a,sa,le,no⟩ := all
  have large : ¬ a.card ≤ j := fun b => no (safe a sa b)
  have m := mem_powersetCard.mpr ⟨sa,show a.card = j+1 by omega⟩
  exact ⟨a,Or.inl ⟨Classical.byContradiction fun n => no (cover a m n q h),no⟩⟩

set_option maxHeartbeats 1500000 in
theorem retained (sub : L ⊆ s.powersetCard (j+1)) (ps : P ⊆ s) (pe : P.card = j+1+1)
    (inc : D ⊆ insert P L) (nz : D.Nonempty) (v : Down w) (mid : 2*j ≤ s.card)
    (liveSub : live s w (j+1) ⊆ L)
    (gap : ∀ z : World, (∀ p, z p → w p) → Down z → (live s z j).Nonempty →
      (live s z j).card + (L.card+2-D.card) ≤ (live s z (j+1)).card)
    (hit : ∀ q, w q → Safe s j q → ∃ t ∈ D, Ticket s j L P q t) :
    Win s w (D.card-1) := by
  obtain ⟨g,hg,last⟩ : ∃ g ∈ D, P ∈ D → g = P := by
    by_cases h : P ∈ D
    · exact ⟨P,h,fun _ => rfl⟩
    obtain ⟨a,ha⟩ := nz
    exact ⟨a,ha,fun b => (h b).elim⟩
  have dl : D.erase g ⊆ L := by
    intro a ha
    obtain ⟨ne,m⟩ := mem_erase.mp ha
    rcases mem_insert.mp (inc m) with e|l
    · subst a
      exact (ne (last m).symm).elim
    exact l
  let H := L \ D.erase g
  have size : H.card + (D.card-1) = L.card := by
    have := card_sdiff_add_card_eq_card dl
    rw [card_erase_of_mem hg] at this
    exact this
  have pos := card_pos.mpr nz
  apply skipMany H v mid
  · intro z zw vz ne
    have := gap z zw vz ne
    omega
  · refine (scanCost (show H ⊆ L from sdiff_subset) liveSub).trans ?_
    omega
  refine ⟨some g,fun q h safe ok => ?_⟩
  obtain ⟨t,td,ticket⟩ := hit q h safe
  rcases ticket with ⟨tl,bad⟩|⟨rfl',bad,all⟩|⟨e,_,_⟩
  · have eq : t = g := by
      by_contra ne
      exact bad (ok t (mem_sdiff.mpr ⟨sub tl,fun b =>
        (mem_sdiff.mp b).2 (mem_erase.mpr ⟨ne,td⟩)⟩))
    rw [← eq]
    obtain ⟨ts,tc⟩ := mem_powersetCard.mp (sub tl)
    exact ⟨ts,bad,fun a sa lt => safe a sa (by omega)⟩
  · subst t
    rw [last td]
    exact ⟨ps,bad,fun a sa lt => all a sa (by omega)⟩
  · subst t
    rcases mem_insert.mp (inc td) with e|l
    · rw [← e,card_empty] at pe
      omega
    have := (mem_powersetCard.mp (sub l)).2
    rw [card_empty] at this
    omega

def Protect (s : Panel) (j : ℕ) (L : Family) (P : Panel) (q : Oracle) (D : Family) :=
  Safe s j q → ∃ t ∈ D, Ticket s j L P q t

theorem quota (C : Family) (_h : k ≤ C.card) (pos : 0 < C.card) (p : ℝ)
    (bound : (C.card : ℝ)*p ≤ k)
    (f : Family → ℝ) (nn : ∀ D, 0 ≤ f D)
    (win : ∃ t ∈ C, ∀ D ∈ C.powersetCard k, t ∈ D → f D = 1) :
    p * ((C.powersetCard k).card : ℝ) ≤ ∑ D : ↥(C.powersetCard k), f D.val := by
  obtain ⟨t,tc,g⟩ := win
  have freq := VSA.Sample.frequency C k tc
  let S := (C.powersetCard k).filter fun D => t ∈ D
  have low : (S.card : ℝ) ≤ ∑ D : ↥(C.powersetCard k), f D.val := by
    have eq : (∑ D : ↥(C.powersetCard k), f D.val) = ∑ D ∈ C.powersetCard k, f D := by
      simpa using (Finset.sum_attach (C.powersetCard k) f)
    rw [eq]
    calc
      _ = ∑ _D ∈ S, (1 : ℝ) := by simp
      _ = ∑ D ∈ S, f D := sum_congr rfl fun D m =>
        (g D (mem_filter.mp m).1 (mem_filter.mp m).2).symm
      _ ≤ _ := sum_le_sum_of_subset_of_nonneg (filter_subset _ _) fun D _ _ => nn D
  apply le_trans _ low
  apply le_of_mul_le_mul_left _ (by exact_mod_cast pos : (0 : ℝ) < C.card)
  rw [← mul_assoc,mul_comm _ ((C.powersetCard k).card : ℝ)]
  apply (mul_le_mul_of_nonneg_left bound (Nat.cast_nonneg _)).trans
  exact_mod_cast freq

set_option maxHeartbeats 1600000 in
theorem lottery {A B : Family} (size : A.card = B.card)
    (cap : k ≤ A.card) (pos : 0 < A.card) (p : ℝ) (bound : (A.card : ℝ)*p ≤ k)
    (R : Oracle → Family → Prop) (S : Oracle → Family → Prop) (test : Oracle → Prop)
    (left : ∀ q, Valid s r q → ¬test q → ∃ t ∈ A, ∀ D ∈ A.powersetCard k, t ∈ D → R q D)
    (right : ∀ q, Valid s r q → test q → ∃ t ∈ B, ∀ D ∈ B.powersetCard k, t ∈ D → S q D)
    (plan : ∀ D ∈ A.powersetCard k, ∀ E ∈ B.powersetCard k,
      Win s (fun q => Valid s r q ∧ (if test q then S q E else R q D)) k) :
    Capped s r k p := by
  let I := A.powersetCard k
  let J := B.powersetCard k
  have same : I.card = J.card := by simp [I,J,size]
  let e : ↥I ≃ ↥J := Fintype.equivOfCardEq (by rw [Fintype.card_coe,Fintype.card_coe,same])
  have plans := fun i : ↥I => plan i.val i.property (e i).val (e i).property
  unfold Win at plans
  choose T legalT cost good using plans
  have nz : 0 < (I.card : ℝ) := by
    unfold I
    exact_mod_cast (card_pos.mpr (powersetCard_nonempty.mpr cap))
  refine ⟨↥I,inferInstance,T,fun _ => 1/(I.card : ℝ),fun i => ⟨legalT i,cost i⟩,
    fun _ => div_nonneg zero_le_one nz.le,?_,?_⟩
  · rw [sum_const,card_univ,Fintype.card_coe,nsmul_eq_mul]
    exact mul_div_cancel₀ _ nz.ne'
  intro q v
  rw [← mul_sum,one_div,← div_eq_inv_mul]
  apply (le_div_iff₀ nz).mpr
  by_cases pass : test q
  · let f := fun D : Family => if S q D then (1 : ℝ) else 0
    have b := quota B (k := k) (by rw [← size]; exact cap) (by rw [← size]; exact pos) p (by rw [← size]; exact bound)
      f (by intro D; unfold f; split <;> norm_num) (by
        obtain ⟨t,tc,g⟩ := right q v pass
        exact ⟨t,tc,fun D m h => if_pos (g D m h)⟩)
    rw [same]
    apply b.trans
    rw [← Equiv.sum_comp e (fun i : ↥J => f i.val)]
    apply sum_le_sum
    intro i _
    unfold f
    split
    next yes => simp [score,good i q ⟨v,by simpa [pass] using yes⟩]
    unfold score
    split <;> norm_num
  let f := fun D : Family => if R q D then (1 : ℝ) else 0
  apply (quota A cap pos p bound f (by intro D; unfold f; split <;> norm_num) (by
    obtain ⟨t,tc,g⟩ := left q v pass
    exact ⟨t,tc,fun D m h => if_pos (g D m h)⟩)).trans
  apply sum_le_sum
  intro i _
  unfold f
  split
  next yes => simp [score,good i q ⟨v,by simpa [pass] using yes⟩]
  unfold score
  split <;> norm_num

set_option maxHeartbeats 3200000 in
theorem nearCap (odd : s.card = 2*d+1) (pos : 2 ≤ d) (rank : d+1 ≤ r)
    (lo : s.card.choose d+2 ≤ k+d) (hi : k ≤ s.card.choose d+1) (p : ℝ) :
    Capped s r k p ↔ ((s.card.choose d : ℝ)+1)*p ≤ k := by
  obtain ⟨P,ps,pe⟩ := exists_subset_card_eq (show d+1+1 ≤ s.card by omega)
  obtain ⟨X,xs,xe⟩ := exists_subset_card_eq (show d+1 ≤ s.card by omega)
  have mx := mem_powersetCard.mpr ⟨xs,xe⟩
  have large := outsideCount ps pe
  have sy := symmetry odd
  let L := (s.powersetCard (d+1)).erase X
  let A := insert X (s.powersetCard d)
  let B := insert ∅ (insert P L)
  have lc : L.card = s.card.choose d-1 := by
    unfold L
    rw [card_erase_of_mem mx,card_powersetCard,sy]
  have ac : A.card = s.card.choose d+1 := by
    have out : X ∉ s.powersetCard d := by simp [mem_powersetCard,xe]
    unfold A
    rw [card_insert_of_not_mem out,card_powersetCard]
  have bc : B.card = s.card.choose d+1 := by
    have out : P ∉ L := by
      intro h
      have := (mem_powersetCard.mp (mem_of_mem_erase h)).2
      omega
    have z : ∅ ∉ insert P L := by
      intro h
      rcases mem_insert.mp h with e|m
      · rw [← e,card_empty] at pe
        omega
      have := (mem_powersetCard.mp (mem_of_mem_erase m)).2
      rw [card_empty] at this
      omega
    unfold B
    rw [card_insert_of_not_mem z,card_insert_of_not_mem out,lc]
    omega
  refine ⟨sharpCap odd (by omega) rank (by omega),fun bound => ?_⟩
  obtain ⟨j,eq⟩ := Nat.exists_eq_succ_of_ne_zero (show d ≠ 0 by omega)
  subst d
  apply lottery (k := k) (ac.trans bc.symm) (by omega) (by omega) p (by rw [ac]; push_cast; exact bound)
    (Protect s j (s.powersetCard (j+1)) X) (Protect s (j+1) L P) (fun q => q X)
  · intro q _ fail
    by_cases safe : Safe s j q
    · obtain ⟨t,g⟩ := ticketExists (P := X) (w := fun _ => True) (L := s.powersetCard (j+1))
        (fun _ m n => (n m).elim) q trivial safe
      refine ⟨t,?_,fun _ _ h _ => ⟨t,h,g⟩⟩
      rcases g with ⟨m,_⟩|⟨e,_⟩|⟨_,yes,_⟩
      · exact mem_insert_of_mem m
      · exact mem_insert.mpr (.inl e)
      exact (fail yes).elim
    exact ⟨X,mem_insert_self _ _,fun _ _ _ h => (safe h).elim⟩
  · intro q _ pass
    by_cases safe : Safe s (j+1) q
    · obtain ⟨t,g⟩ := ticketExists (P := P) (w := fun u => u X) (L := L)
        (fun a m n u h => by
          have e : a = X := Classical.byContradiction fun ne => n (mem_erase.mpr ⟨ne,m⟩)
          exact e.symm ▸ h) q pass safe
      refine ⟨t,?_,fun _ _ h _ => ⟨t,h,g⟩⟩
      rcases g with ⟨m,_⟩|⟨e,_⟩|⟨e,_⟩
      · exact mem_insert_of_mem (mem_insert_of_mem m)
      · exact mem_insert_of_mem (mem_insert.mpr (.inl e))
      exact mem_insert.mpr (.inl e)
    exact ⟨∅,mem_insert_self _ _,fun _ _ _ h => (safe h).elim⟩
  intro D hd E he
  obtain ⟨da,dc⟩ := mem_powersetCard.mp hd
  obtain ⟨eb,ec⟩ := mem_powersetCard.mp he
  have right (F : Family) (fc : k-1 ≤ F.card) (fi : F ⊆ insert P L) (z : World)
      (vz : Down z) (pass : ∀ q, z q → q X)
      (ok : ∀ q, z q → Protect s (j+1) L P q F) : Win s z (F.card-1) := by
    have inc : live s z (j+1+1) ⊆ L := by
      intro a ha
      refine mem_erase.mpr ⟨?_,(mem_filter.mp ha).1⟩
      intro e
      subst a
      obtain ⟨_,_,u,h,bad⟩ := VSA.Width.mem.mp ha
      exact bad (pass u h)
    apply retained (L := L) (erase_subset _ _) ps pe fi (card_pos.mp (by omega)) vz
      (by omega) inc _ ok
    intro u uz vu nz
    have gap := sharpShadow odd vu nz ⟨X,mx,by
      intro hit
      obtain ⟨_,_,q,h,bad⟩ := VSA.Width.mem.mp hit
      exact bad (pass q (uz q h))⟩
    have room : L.card + 2 - F.card ≤ j+1 := by
      change s.card.choose (j+1) + 2 ≤ k + (j+1) at lo
      change L.card = s.card.choose (j+1) - 1 at lc
      rw [lc]
      omega
    exact (Nat.add_le_add_left room _).trans gap
  apply grow (k := k-1+1) _ (by omega) (fun _ h => h)
  apply query X xs
  · by_cases zero : ∅ ∈ E
    · apply grow (k := (E.erase ∅).card-1+1) _
        (by rw [card_erase_of_mem zero]; omega) (fun _ h => h)
      apply query P ps
      · exact grow (deeper odd pos ps pe (w := fun q => Valid s r q ∧ q P)
          (fun _ h => h.1.1) (fun _ h => h.2))
          (by rw [card_erase_of_mem zero]; omega) (fun _ h => ⟨h.1.1.1,h.2⟩)
      refine right (E.erase ∅) (by rw [card_erase_of_mem zero,ec]) ?_ _ (fun _ h => h.1.1.1.1)
        (fun _ h => h.1.2) ?_
      rotate_left
      · intro q h safe
        have g : Protect s (j+1) L P q E := by simpa [h.1.2] using h.1.1.2
        obtain ⟨t,te,win⟩ := g safe
        refine ⟨t,mem_erase.mpr ⟨?_,te⟩,win⟩
        intro e
        subst t
        rcases win with ⟨m,_⟩|⟨e,_⟩|⟨_,yes,_⟩
        · have := (mem_powersetCard.mp (mem_of_mem_erase m)).2
          rw [card_empty] at this
          omega
        · rw [← e,card_empty] at pe
          omega
        exact h.2 yes
      intro a ha
      exact (mem_insert.mp (eb (mem_of_mem_erase ha))).resolve_left (mem_erase.mp ha).1
    rw [← ec]
    refine right E (by omega) ?_ _ (fun _ h => h.1.1.1) (fun _ h => h.2) ?_
    rotate_left
    · intro q h
      simpa [h.2] using h.1.2
    intro a ha
    exact (mem_insert.mp (eb ha)).resolve_left (fun e => zero (e ▸ ha))
  rw [← dc]
  apply retained (L := s.powersetCard (j+1)) (Finset.Subset.refl _) xs xe da (card_pos.mp (by omega))
    (fun _ h => h.1.1.1) (by omega) (filter_subset _ _)
  · intro z _ vz nz
    have gap := surplus vz (by omega : 2*(j+1) ≤ s.card) nz
    rw [card_powersetCard]
    have room : s.card.choose (j+1) + 2 - D.card ≤ s.card - j - 1 := by
      change s.card.choose (j+1) + 2 ≤ k + (j+1) at lo
      rw [dc]
      omega
    exact (Nat.add_le_add_left room _).trans gap
  intro q h
  have g : Protect s j (s.powersetCard (j+1)) X q D := by simpa [h.2] using h.1.2
  exact g
end
end VSA.Odd
#print axioms VSA.Odd.nearCap

import Exact
import Mix

namespace VSA.Promises
open VSA.Adaptive VSA.Width VSA.Mix Finset
noncomputable section
open Classical
variable {s : Panel} {d r b k : ℕ}

def hidden (a : Panel) : Oracle := fun t => ¬a ⊆ t
theorem hiddenValid (a : Panel) (sz : a.card ≤ r+1) : Valid s r (hidden a) := by
  refine ⟨fun _ _ h g m => g (m.trans h),?_⟩
  intro t _ bad
  exact ⟨a,of_not_not bad,fun g => g (Finset.Subset.refl _),sz⟩

theorem pathCap (p : Oracle) (T : Tree) (h : capped b T) : ∀ a ∈ path p T, a.card ≤ b := by
  induction T with
  | leaf => simp [path]
  | ask a l r il ir =>
    rw [path]
    intro t ht
    rcases mem_insert.mp ht with e|m
    · exact e.symm ▸ h.1
    split at m
    · exact il h.2.1 t m
    exact ir h.2.2 t m

theorem required (a : Panel) (sub : a ⊆ s) (sz : a.card ≤ r+1)
    {T : Tree} (ok : ∀ p, Valid s r p → Solves s p (play p T)) :
    ∃ t ∈ path (fun _ => True) T, a ⊆ t := by
  have good := ok (fun _ => True) ⟨fun _ _ _ _ => trivial,fun _ _ n => (n trivial).elim⟩
  have bad := ok (hidden a) (hiddenValid a sz)
  by_contra! h
  have e := indistinguishable (fun _ => True) (hidden a) T
    (fun t m => ⟨fun _ => h t m,fun _ => trivial⟩)
  rw [← e] at bad
  generalize he : play (fun _ => True) T = v at good bad
  cases v with
  | none => exact bad sub
  | some t => exact good.2.1 trivial

theorem impossible (small : b < min s.card (r+1)) :
    ¬Limited s (Valid s r) k b := by
  rintro ⟨T,_,_,cap,ok⟩
  obtain ⟨a,sub,sz⟩ := exists_subset_card_eq (show b+1 ≤ s.card by omega)
  obtain ⟨t,ht,at'⟩ := required a sub (by omega) ok
  have := (card_le_card at').trans (pathCap _ T cap t ht)
  omega

theorem tightCap (s : Panel) (r k : ℕ) (mid : 2*(r+1) ≤ s.card) :
    Limited s (Valid s r) k (r+1) ↔ s.card.choose (r+1) ≤ k := by
  constructor
  · rintro ⟨T,_,cost,cap,ok⟩
    have sub : s.powersetCard (r+1) ⊆ path (fun _ => True) T := by
      intro a ha
      obtain ⟨asub,eq⟩ := mem_powersetCard.mp ha
      obtain ⟨t,ht,at'⟩ := required a asub eq.le ok
      rwa [eq_of_subset_of_card_le at' ((pathCap _ T cap _ ht).trans eq.ge)]
    rw [← card_powersetCard]
    exact (card_le_card sub).trans ((pathCost _ _).trans cost)
  intro le
  apply limitedDescend (r+1) k _ le_rfl (fun _ h => h.1) (by omega) (by omega)
    (Or.inl mid)
  · exact (card_le_card (filter_subset _ _)).trans ((card_powersetCard _ _).le.trans le)
  refine ⟨none,?_⟩
  intro p v g
  change p s
  by_contra h
  obtain ⟨t,ts,bad,small⟩ := v.2 s (Finset.Subset.refl _) h
  exact bad (g t ts small)

theorem failed (s : Panel) (r k : ℕ) (pos : 0 < r) (big : 3 ≤ s.card) :
    Win s (fun p => Valid s r p ∧ ¬p s) k ↔ width s.card r+1 ≤ k := by
  constructor
  · rintro ⟨T,_,cost,ok⟩
    let d := min r (s.card/2)
    have lt : d+1 < s.card := by unfold d; omega
    have le : d ≤ r := min_le_left _ _
    have good := ok (base d) ⟨baseValid s le,not_le.mpr (by omega : d < s.card)⟩
    generalize e : play (base d) T = ans at good
    cases ans with
    | none => exact (not_le.mpr (by omega : d < s.card) good).elim
    | some t =>
      have large : d < t.card := lt_of_not_ge good.2.1
      have sub : s.powersetCard d ⊆ path (base d) T := by
        intro a ha
        obtain ⟨sa,sz⟩ := mem_powersetCard.mp ha
        have ne : a ≠ s := fun h => by rw [h] at sz; omega
        have valid := altValid le (s := s) (u := a) (mem_insert_of_mem ha)
        rw [alt,if_neg ne] at valid
        have h := ok _ ⟨valid,fun m => (not_le.mpr (by omega : d < s.card)) m.1⟩
        apply Classical.byContradiction
        intro no
        have same := indistinguishable (base d) (fun u => base d u ∧ u ≠ a) T
          (fun u hu => ⟨fun pass => ⟨pass,fun eq => no (eq ▸ hu)⟩,And.left⟩)
        rw [← same,e] at h
        exact (h.2.2 a sa (by omega)).2 rfl
      have extra : ∃ u ∈ path (base d) T, d < u.card := by
        by_contra! h
        obtain ⟨x,hx⟩ := card_pos.mp (by omega : 0 < t.card)
        obtain ⟨a,asub,sz⟩ := exists_subset_card_eq
          (show d+1 ≤ (s.erase x).card by rw [card_erase_of_mem (good.1 hx)]; omega)
        have sa := asub.trans (erase_subset _ _)
        have g := ok _ ⟨hiddenValid a (by omega),fun p => p sa⟩
        have same := indistinguishable (base d) (hidden a) T (fun u hu =>
          ⟨fun _ au => by have := card_le_card au; have := h u hu; omega,fun _ => h u hu⟩)
        rw [← same,e] at g
        have at' : a ⊆ t := of_not_not g.2.1
        have small : t.card ≤ a.card := le_of_not_gt (fun z =>
          g.2.2 a sa z (Finset.Subset.refl _))
        exact not_mem_erase x s (asub ((eq_of_subset_of_card_le at' small).symm ▸ hx))
      obtain ⟨u,hu,sz⟩ := extra
      have strict : s.powersetCard d ⊂ path (base d) T :=
        ⟨sub,fun rev => sz.ne ((mem_powersetCard.mp (rev hu)).2.symm)⟩
      have cnt := card_lt_card strict
      rw [card_powersetCard] at cnt
      exact cnt.trans_le ((pathCost _ T).trans cost)
  exact fun le => grow (uniform s r pos (by omega)) le (fun _ h => h.1)
end
end VSA.Promises
#print axioms VSA.Promises.tightCap
#print axioms VSA.Promises.impossible
#print axioms VSA.Promises.failed

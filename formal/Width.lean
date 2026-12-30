import Adaptive
import Mathlib.Combinatorics.Hall.Finite
import Mathlib.Combinatorics.Enumerative.DoubleCounting

namespace VSA.Width
open Finset VSA.Adaptive
noncomputable section
open Classical
variable {s : Panel} {w : World} {r j n : ℕ}

def live (s : Panel) (w : World) (j : ℕ) :=
  (s.powersetCard j).filter fun a => ∃ p, w p ∧ ¬p a

theorem mem {a : Panel} :
    a ∈ live s w j ↔ a ⊆ s ∧ a.card = j ∧ ∃ p, w p ∧ ¬p a := by
  simp only [live,mem_filter,mem_powersetCard,and_assoc]

def Down (w : World) := ∀ p, w p → ∀ a b, a ⊆ b → p b → p a

theorem up (v : Down w) {a b : Panel} (ha : a ∈ live s w j) (ab : a ⊆ b)
    (bs : b ⊆ s) (sz : b.card = n) : b ∈ live s w n := by
  obtain ⟨_,_,p,h,bad⟩ := mem.mp ha
  exact mem.mpr ⟨bs,sz,p,h,fun g => bad (v p h a b ab g)⟩

theorem project {a : Panel} (asub : a ⊆ s) (le : a.card ≤ j) (js : j ≤ s.card) :
    ∃ b ⊆ s, a ⊆ b ∧ b.card = j := by
  obtain ⟨t,ht,eq⟩ := exists_subset_card_eq
    (show j - a.card ≤ (s \ a).card by rw [card_sdiff asub]; omega)
  have d : Disjoint a t := disjoint_left.mpr
    fun _ h h' => (mem_sdiff.mp (ht h')).2 h
  exact ⟨a ∪ t,union_subset asub (ht.trans sdiff_subset),subset_union_left,by
    rw [card_union_of_disjoint d,eq]; omega⟩

theorem above {D : Family} {a : Panel} (sub : D ⊆ s.powersetCard (j+1))
    (sz : a.card = j) (_asub : a ⊆ s) :
    D.bipartiteAbove (· ⊆ ·) a ⊆ (s \ a).image (fun i => insert i a) := by
  intro b hb
  obtain ⟨bd,ab⟩ := (mem_bipartiteAbove _).mp hb
  obtain ⟨bs,eq⟩ := mem_powersetCard.mp (sub bd)
  obtain ⟨i,hi⟩ := card_pos.mp (show 0 < (b \ a).card by rw [card_sdiff ab]; omega)
  obtain ⟨ib,ia⟩ := mem_sdiff.mp hi
  exact mem_image.mpr ⟨i,mem_sdiff.mpr ⟨bs ib,ia⟩,
    eq_of_subset_of_card_le (insert_subset ib ab) (by rw [card_insert_of_not_mem ia]; omega)⟩

theorem degree {D : Family} {a : Panel} (sub : D ⊆ s.powersetCard (j+1))
    (sz : a.card = j) (asub : a ⊆ s) :
    (D.bipartiteAbove (· ⊆ ·) a).card ≤ s.card-j := by
  apply (card_le_card (above sub sz asub)).trans
  exact card_image_le.trans (by rw [card_sdiff asub,sz])

theorem incidence (v : Down w) {a : Panel} (h : a ∈ live s w j) :
    s.card-j ≤ ((live s w (j+1)).bipartiteAbove (· ⊆ ·) a).card := by
  obtain ⟨asub,sz,_⟩ := mem.mp h
  have inj : Set.InjOn (fun i => insert i a) (s \ a : Panel) := by
    intro x hx y hy e
    have m : x ∈ insert y a := e ▸ mem_insert_self x a
    exact (mem_insert.mp m).resolve_right (mem_sdiff.mp hx).2
  rw [← sz,← card_sdiff asub,← card_image_of_injOn inj]
  apply card_le_card
  intro b hb
  obtain ⟨i,hi,rfl⟩ := mem_image.mp hb
  obtain ⟨isub,ia⟩ := mem_sdiff.mp hi
  exact (mem_bipartiteAbove _).mpr ⟨up v h (subset_insert _ _) (insert_subset isub asub)
    (by rw [card_insert_of_not_mem ia]),subset_insert _ _⟩

theorem below {D : Family} {b : Panel} (sub : D ⊆ s.powersetCard j)
    (_eq : b.card = j+1) : D.bipartiteBelow (· ⊆ ·) b ⊆ b.powersetCard j := by
  intro a ha
  obtain ⟨ad,ab⟩ := (mem_bipartiteBelow _).mp ha
  exact mem_powersetCard.mpr ⟨ab,(mem_powersetCard.mp (sub ad)).2⟩

theorem weak (v : Down w) (le : 2*j+1 ≤ s.card) :
    (live s w j).card ≤ (live s w (j+1)).card := by
  apply le_of_mul_le_mul_right _ (show 0 < j+1 by omega)
  apply card_mul_le_card_mul (· ⊆ ·)
  · exact fun a h => le_trans (by omega : j+1 ≤ s.card-j) (incidence v h)
  intro b hb
  have eq := (mem.mp hb).2.1
  apply (card_le_card (below (show live s w j ⊆ s.powersetCard j from
    filter_subset _ _) eq)).trans
  simp [eq]

/-- At the two equal middle layers a previously passing set makes
the inequality strict. Pick a live panel closest to that set. -/
theorem boundary {D : Family} (sub : D ⊆ s.powersetCard (j+1))
    (ne : D.Nonempty) (miss : ∃ t ∈ s.powersetCard (j+1), t ∉ D) :
    ∃ b ∈ D, ∃ a ∈ b.powersetCard j, ∃ t ∈ s.powersetCard (j+1), a ⊆ t ∧ t ∉ D := by
  obtain ⟨u,hu,nu⟩ := miss
  obtain ⟨us,eu⟩ := mem_powersetCard.mp hu
  obtain ⟨b,hb,minimal⟩ := exists_min_image D (fun b => (b \ u).card) ne
  obtain ⟨bs,eb⟩ := mem_powersetCard.mp (sub hb)
  have diff : b ≠ u := fun e => nu (e ▸ hb)
  obtain ⟨i,ib,iu⟩ := Set.not_subset.mp (show ¬(b : Set ℕ) ⊆ u from
    fun h => diff (eq_of_subset_of_card_le h (by omega)))
  obtain ⟨l,lu,lb⟩ := Set.not_subset.mp (show ¬(u : Set ℕ) ⊆ b from
    fun h => diff.symm (eq_of_subset_of_card_le h (by omega)))
  let a := b.erase i
  have size : a.card = j := by rw [show a = b.erase i from rfl,card_erase_of_mem ib,eb]; omega
  refine ⟨b,hb,a,mem_powersetCard.mpr ⟨erase_subset _ _,size⟩,insert l a,
    mem_powersetCard.mpr ⟨insert_subset (us lu) ((erase_subset _ _).trans bs),
    by rw [card_insert_of_not_mem (show l ∉ a from fun h => lb (mem_of_mem_erase h)),size]⟩,
    subset_insert _ _,?_⟩
  intro h
  apply not_lt.mpr (minimal _ h)
  apply card_lt_card
  constructor
  · intro x hx
    obtain ⟨m,n⟩ := mem_sdiff.mp hx
    exact mem_sdiff.mpr ⟨mem_of_mem_erase ((mem_insert.mp m).resolve_left
      (fun e => n (e.symm ▸ lu))),n⟩
  intro rev
  have e := (mem_sdiff.mp (rev (mem_sdiff.mpr ⟨ib,iu⟩))).1
  exact (mem_insert.mp e).elim (fun z => lb (z ▸ ib)) (not_mem_erase _ _)

end
end VSA.Width

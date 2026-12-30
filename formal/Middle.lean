import Thin
import Balance

namespace VSA.Middle
open VSA.Adaptive VSA.Width VSA.Mix VSA.Thin VSA.Risk Finset
noncomputable section
open Classical
variable {s : Panel} {w : World} {j r : ℕ}

/-- A live lower layer forces two spare middle panels. At the smallest
cardinalities, count the union of two distinct upper neighborhoods. -/
theorem twoSpare (v : Down w) (mid : 2*(j+1) ≤ s.card) (pos : 0 < j)
    (ne : (live s w j).Nonempty) :
    (live s w j).card + 2 ≤ (live s w (j+1)).card := by
  let D := live s w j
  let E := live s w (j+1)
  change D.card + 2 ≤ E.card
  have inc : D.card * (j+2) ≤ E.card * (j+1) := by
    apply card_mul_le_card_mul (· ⊆ ·)
    · exact fun a h => le_trans (by omega : j+2 ≤ s.card-j) (incidence v h)
    intro b hb
    have eq := (VSA.Width.mem.mp hb).2.1
    apply (card_le_card (below (show D ⊆ s.powersetCard j from filter_subset _ _) eq)).trans
    simp [eq]
  by_contra! h
  have small : D.card ≤ j+1 := by
    have := inc.trans (Nat.mul_le_mul_right (j+1) (show E.card ≤ D.card+1 by omega))
    simp only [Nat.mul_add,Nat.add_mul,Nat.mul_one,one_mul,Nat.mul_two] at this
    omega
  obtain ⟨a,ha⟩ := ne
  have high : j+2 ≤ E.card := (show j+2 ≤ s.card-j by omega).trans
    ((incidence v ha).trans (card_le_card (filter_subset _ _)))
  obtain ⟨b,hb,c,hc,bc⟩ := one_lt_card.mp (show 1 < D.card by omega)
  obtain ⟨bs,be,_⟩ := VSA.Width.mem.mp hb
  obtain ⟨cs,ce,_⟩ := VSA.Width.mem.mp hc
  obtain ⟨x,xb,xc⟩ := Set.not_subset.mp (show ¬(b : Set ℕ) ⊆ c from
    fun sub => bc (eq_of_subset_of_card_le sub (by omega)))
  obtain ⟨i,hi⟩ := card_pos.mp (show 0 < ((s \ c).erase x).card by
    rw [card_erase_of_mem (mem_sdiff.mpr ⟨bs xb,xc⟩),card_sdiff cs,ce]; omega)
  obtain ⟨ix,ic⟩ := mem_erase.mp hi
  obtain ⟨isub,nc⟩ := mem_sdiff.mp ic
  have m : insert i c ∈ E := up v hc (subset_insert _ _) (insert_subset isub cs)
    (by rw [card_insert_of_not_mem nc,ce])
  have lt : (E.bipartiteAbove (· ⊆ ·) b).card < E.card := by
    apply card_lt_card
    refine ⟨filter_subset _ _,fun rev => ?_⟩
    exact xc ((mem_insert.mp (((mem_bipartiteAbove _).mp (rev m)).2 xb)).resolve_left ix.symm)
  have bound : s.card-j ≤ (E.bipartiteAbove (· ⊆ ·) b).card := incidence v hb
  omega

/-- Omit x. If all other middle panels pass, use the continuation. -/
theorem omit (v : Down w) (mid : 2*(j+1) ≤ s.card) (pos : 0 < j)
    (x : Panel) (n : ℕ) (cost : ((live s w (j+1)).erase x).card ≤ n)
    (finish : ∃ ans, ∀ p, w p → Safe s j p →
      (∀ a ∈ (s.powersetCard (j+1)).erase x, p a) → Solves s p ans) :
    Win s w n := by
  induction n generalizing w with
  | zero =>
    have empty := card_eq_zero.mp (Nat.eq_zero_of_le_zero cost)
    have lower : live s w j = ∅ := by
      by_contra no
      have := twoSpare v mid pos (nonempty_iff_ne_empty.mpr no)
      have := card_le_card (show live s w (j+1) ⊆ {x} from by
        intro a ha
        exact mem_singleton.mpr (by
          by_contra ne
          exact not_mem_empty a (empty ▸ mem_erase.mpr ⟨ne,ha⟩)))
      rw [card_singleton] at this
      omega
    obtain ⟨ans,g⟩ := finish
    apply done ans
    intro p hp
    apply g p hp (clear v (by omega) lower p hp)
    intro a ha
    obtain ⟨ne,m⟩ := mem_erase.mp ha
    obtain ⟨sa,sz⟩ := mem_powersetCard.mp m
    by_contra bad
    exact not_mem_empty a (empty ▸ mem_erase.mpr ⟨ne,VSA.Width.mem.mpr ⟨sa,sz,p,hp,bad⟩⟩)
  | succ n ih =>
    by_cases slack : ((live s w (j+1)).erase x).card ≤ n
    · exact grow (ih v slack finish) (by omega) (fun _ h => h)
    obtain ⟨a,ha⟩ := card_pos.mp (show 0 < ((live s w (j+1)).erase x).card by omega)
    obtain ⟨_,m⟩ := mem_erase.mp ha
    obtain ⟨sa,sz,_⟩ := VSA.Width.mem.mp m
    apply query a sa
    · apply ih (fun p h => v p h.1)
      · apply Nat.le_of_lt_succ
        apply lt_of_lt_of_le _ cost
        apply card_lt_card
        constructor
        · intro b hb
          obtain ⟨ne,l⟩ := mem_erase.mp hb
          obtain ⟨bs,be,p,h,bad⟩ := VSA.Width.mem.mp l
          exact mem_erase.mpr ⟨ne,VSA.Width.mem.mpr ⟨bs,be,p,h.1,bad⟩⟩
        intro rev
        obtain ⟨_,_,p,h,bad⟩ := VSA.Width.mem.mp (mem_of_mem_erase (rev ha))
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
    have := twoSpare v mid pos ne
    by_cases hit : x ∈ live s w (j+1)
    · rw [card_erase_of_mem hit] at cost; omega
    rw [erase_eq_of_not_mem hit] at cost
    omega


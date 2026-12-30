import Game
import Outputs

namespace VSA.UniqueSearch
open VSA.Adaptive VSA.Width VSA.Game VSA.Mix VSA.Outcomes VSA.Promises Finset
noncomputable section
open Classical

theorem only {s : Panel} {p : Oracle} {a : Option Panel}
    (h : ∀ t, Solves s p t → t = a) : Unique s p :=
  fun _ _ g k => Option.some.inj ((h _ g).trans (h _ k).symm)

theorem inside {s : Panel} (p : Oracle) (T : Tree) (h : legal s T) :
    ∀ a ∈ path p T, a ⊆ s := by
  induction T with
  | leaf => simp [path]
  | ask a l r il ir =>
    intro t ht
    rw [path] at ht
    rcases mem_insert.mp ht with eq|m
    · exact eq.symm ▸ h.1
    split at m
    · exact il h.2.1 t m
    exact ir h.2.2 t m

/-- The reference oracle need not satisfy uniqueness. Every unasked
d-set still has its own promised completion of the transcript. -/
theorem exactCost (s : Panel) (r k : ℕ) (large : 2 ≤ s.card) (pos : 0 < r) :
    Win s (fun p => Valid s r p ∧ Unique s p) k ↔ width s.card r+1 ≤ k := by
  refine ⟨?_,fun le => grow (uniform s r pos large) le (fun _ h => h.1)⟩
  rintro ⟨T,legalT,cost,ok⟩
  let d := min r (s.card/2)
  have le : d ≤ r := min_le_left _ _
  have lt : d < s.card := by unfold d; omega
  let Q := path (base d) T
  let out := play (base d) T
  have force (a : Option Panel) (h : a ∈ pool s r)
      (agree : ∀ b ∈ Q, base d b ↔ uniqueCase a b) : out = a := by
    obtain ⟨v,u⟩ := uniqueSpec a h
    exact (indistinguishable _ _ T agree).trans (u _ (ok _ ⟨v,only u⟩))
  have miss (a) (ha : a ∈ s.powersetCard d) (na : a ∉ Q) : out = some a := by
    obtain ⟨sa,sz⟩ := mem_powersetCard.mp ha
    have ne : a ≠ s := fun e => by rw [e] at sz; omega
    let f : Oracle := fun b => base d b ∧ b ≠ a
    have valid : Valid s r f := by
      have v := altValid le (s := s) (u := a) (mem_insert_of_mem ha)
      rwa [alt,if_neg ne] at v
    have u : ∀ t, Solves s f t → t = some a := by
      rintro (_|b) h
      · exact (not_le.mpr lt h.1).elim
      have bl : b.card ≤ d := le_of_not_gt fun g => (h.2.2 a sa (by omega)).2 rfl
      exact congrArg some (of_not_not fun n => h.2.1 ⟨bl,n⟩)
    have e : out = play f T := indistinguishable _ _ T
      (fun b hb => ⟨fun h => ⟨h,fun e => na (e ▸ hb)⟩,And.left⟩)
    exact e.trans (u _ (ok _ ⟨valid,only u⟩))
  have big : ∃ t ∈ Q, d < t.card := by
    by_contra! h
    have e := force none (by simp [pool]) (fun b hb => iff_true_intro (h b hb))
    obtain ⟨a,sa,sz⟩ := exists_subset_card_eq (show d+1 ≤ s.card from lt)
    have m := force (some a) ((someMem a).mpr ⟨sa,by omega⟩)
      (fun b hb => ⟨fun _ sub => by have := card_le_card sub; have := h b hb; omega,
        fun _ => h b hb⟩)
    rw [e] at m
    contradiction
  obtain ⟨t,mt,bt⟩ := big
  have nt : t ∉ s.powersetCard d := fun h => bt.ne (mem_powersetCard.mp h).2.symm
  have strict : (s.powersetCard d).card < Q.card := by
    by_cases sub : s.powersetCard d ⊆ Q
    · exact card_lt_card ⟨sub,fun rev => nt (rev mt)⟩
    obtain ⟨a,ha,na⟩ := Set.not_subset.mp (show ¬(↑(s.powersetCard d) : Set Panel) ⊆ Q from sub)
    have e := miss a ha na
    have rest : (s.powersetCard d).erase a ⊆ Q.erase t := by
      intro b hb
      obtain ⟨ne,m⟩ := mem_erase.mp hb
      refine mem_erase.mpr ⟨fun eq => nt (eq ▸ m),?_⟩
      exact Classical.byContradiction fun n => ne (Option.some.inj ((miss b m n).symm.trans e))
    have gap : (s.powersetCard d).erase a ⊂ Q.erase t := by
      refine ⟨rest,?_⟩
      intro rev
      obtain ⟨z,zt,sz⟩ := exists_subset_card_eq (show d+1 ≤ t.card from bt)
      have zs := zt.trans (inside _ _ legalT t mt)
      have m := force (some z) ((someMem z).mpr ⟨zs,by omega⟩) (by
        intro b hb
        constructor
        · intro g sub
          have := card_le_card sub
          unfold base at g
          omega
        intro ng
        have ne : b ≠ t := fun eq => ng (eq.symm ▸ zt)
        exact (mem_powersetCard.mp (mem_of_mem_erase (rev (mem_erase.mpr ⟨ne,hb⟩)))).2.le)
      have eq := congrArg Finset.card (Option.some.inj (e.symm.trans m))
      have := (mem_powersetCard.mp ha).2
      omega
    rw [← card_erase_add_one ha,← card_erase_add_one mt]
    exact Nat.succ_lt_succ (card_lt_card gap)
  rw [card_powersetCard] at strict
  exact strict.trans_le ((pathCost _ _).trans cost)
end
end VSA.UniqueSearch
#print axioms VSA.UniqueSearch.exactCost

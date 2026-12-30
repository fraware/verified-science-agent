import Width

namespace VSA.Width
open Finset VSA.Adaptive
noncomputable section
open Classical
variable {s : Panel} {w : World} {r n : ℕ}

def prune (s : Panel) (r : ℕ) (w : World) (k : ℕ) :=
  ∀ v : World, (∀ p, v p → w p) → Finish s v r → Win s v k

theorem deletion (a b : Panel) (n k : ℕ) (sub : a ⊆ b) (bs : b ⊆ s)
    (budget : b.card ≤ a.card+n+1) (tail : prune s r w k)
    (inv : ∀ p, w p → Valid s r p ∧ ¬p b ∧ ∀ t ⊆ b, ¬p t → a ⊆ t) :
    Win s w (k+n) := by
  induction n using Nat.strong_induction_on generalizing a b w with
  | h n ih =>
    by_cases small : b.card ≤ r+1
    · exact grow (tail w (fun _ h => h) (solved bs small fun p h => (inv p h).2.1))
        (by omega) (fun _ h => h)
    by_cases full : r+1 ≤ a.card
    · apply grow (tail w (fun _ h => h) _) (by omega) (fun _ h => h)
      refine ⟨some a,?_⟩
      intro p hp safe
      obtain ⟨v,bad,need⟩ := inv p hp
      obtain ⟨t,ht,fail,sz⟩ := v.2 b bs bad
      have e := eq_of_subset_of_card_le (need t ht fail) (by omega)
      subst t
      exact ⟨sub.trans bs,fail,fun u hu lt => safe u hu (by omega)⟩
    cases n with
    | zero => omega
    | succ n =>
      obtain ⟨i,hi⟩ := card_pos.mp (show 0 < (b \ a).card by rw [card_sdiff sub]; omega)
      obtain ⟨ib,ia⟩ := mem_sdiff.mp hi
      have e := card_erase_of_mem ib
      apply query (b.erase i) ((erase_subset _ _).trans bs)
      · apply ih n (by omega) (insert i a) b (insert_subset ib sub) bs (by rw [card_insert_of_not_mem ia]; omega)
          (fun _ h => tail _ (fun p g => (h p g).1)) _
        intro p hp
        obtain ⟨v,bad,need⟩ := inv p hp.1
        refine ⟨v,bad,fun t ht fail => insert_subset ?_ (need _ ht fail)⟩
        by_contra nt
        exact fail (v.1 _ _ (subset_erase.mpr ⟨ht,nt⟩) hp.2)
      apply ih n (by omega) a (b.erase i) (subset_erase.mpr ⟨sub,ia⟩) ((erase_subset _ _).trans bs)
        (by omega) (fun _ h => tail _ (fun p g => (h p g).1)) _
      exact fun p hp => ⟨(inv p hp.1).1,hp.2,fun t ht => (inv p hp.1).2.2 t
        (ht.trans (erase_subset _ _))⟩

theorem paid {B u : Panel} (bs : B ⊆ s) (sz : B.card = r) (us : u ⊆ s \ B)
    (v : Down w) (ok : ∀ p, w p → ∀ i ∈ u, p (insert i B)) :
    (live s w r).card + u.card*r + (if u.Nonempty then 1 else 0) ≤ s.card.choose r := by
  let F := fun i => ((insert i B).powersetCard r).erase B
  have prop (i) (_hi : i ∈ u) (a) (ha : a ∈ F i) :
      a ⊆ insert i B ∧ a.card = r ∧ i ∈ a := by
    obtain ⟨ne,h⟩ := mem_erase.mp ha
    obtain ⟨sub,eq⟩ := mem_powersetCard.mp h
    refine ⟨sub,eq,?_⟩
    by_contra no
    apply ne
    apply eq_of_subset_of_card_le _ (by omega)
    exact fun x hx => (mem_insert.mp (sub hx)).resolve_left (fun e => no (e ▸ hx))
  have dis : u.toSet.PairwiseDisjoint F := by
    intro i hi j hj ne
    apply disjoint_left.mpr
    intro a ha hb
    exact (mem_sdiff.mp (us hi)).2 ((mem_insert.mp ((prop j hj a hb).1
      (prop i hi a ha).2.2)).resolve_left ne)
  have size (i) (hi : i ∈ u) : (F i).card = r := by
    have m : B ∈ (insert i B).powersetCard r := mem_powersetCard.mpr ⟨subset_insert _ _,sz⟩
    simp [F,card_erase_of_mem m,card_insert_of_not_mem (mem_sdiff.mp (us hi)).2,sz]
  let D := s.powersetCard r \ live s w r
  have count : (u.biUnion F).card = u.card*r := by
    rw [card_biUnion dis, sum_congr rfl size]
    simp
  have sub : u.biUnion F ⊆ D := by
    intro a h
    obtain ⟨i,hi,ha⟩ := mem_biUnion.mp h
    obtain ⟨ab,eq,_⟩ := prop i hi a ha
    refine mem_sdiff.mpr ⟨mem_powersetCard.mpr
      ⟨ab.trans (insert_subset (mem_sdiff.mp (us hi)).1 bs),eq⟩,?_⟩
    intro m
    obtain ⟨_,_,p,hp,bad⟩ := mem.mp m
    exact bad (v p hp _ _ ab (ok p hp i hi))
  have total : D.card + (live s w r).card = s.card.choose r :=
    (card_sdiff_add_card_eq_card (show live s w r ⊆ s.powersetCard r from
      filter_subset _ _)).trans (card_powersetCard _ _)
  split
  next h =>
    obtain ⟨i,hi⟩ := h
    have bm : B ∈ D := by
      refine mem_sdiff.mpr ⟨mem_powersetCard.mpr ⟨bs,sz⟩,?_⟩
      intro m
      obtain ⟨_,_,p,hp,bad⟩ := mem.mp m
      exact bad (v p hp _ _ (subset_insert _ _) (ok p hp i hi))
    have lt := card_lt_card (show u.biUnion F ⊂ D from ⟨sub,by
      intro rev
      obtain ⟨j,_,hj⟩ := mem_biUnion.mp (rev bm)
      exact not_mem_erase _ _ hj⟩)
    omega
  next => have := card_le_card sub; omega

theorem low (s : Panel) (r : ℕ) (hr : 2 ≤ r) (mid : 2*r ≤ s.card) :
    Win s (Valid s r) (s.card.choose r+1) := by
  obtain ⟨B,bs,sz⟩ := exists_subset_card_eq (show r ≤ s.card by omega)
  suffices aux : ∀ n : ℕ, ∀ u ⊆ s \ B, ∀ w : World, (∀ p, w p → Valid s r p) →
      (∀ p, w p → ∀ i ∈ u, p (insert i B)) → s.card.choose r ≤ n + u.card →
      Win s w (n+1) from aux _ ∅ (empty_subset _) _ (fun _ h => h)
        (by simp) (by simp)
  intro n
  induction n using Nat.strong_induction_on with
  | h n ih =>
    intro u us w val ok room
    have v : Down w := fun p h => (val p h).1
    have cost := paid bs sz us v ok
    have enough : u.card*2 ≤ u.card*r := Nat.mul_le_mul_left _ hr
    have tail : prune s r w (live s w r).card := by
      intro z sub fin
      apply descend r _ (fun p h => v p (sub p h)) (by omega) (by omega)
        (Or.inl mid) _ fin
      apply card_le_card
      intro a ha
      obtain ⟨sa,eq,p,h,bad⟩ := mem.mp ha
      exact mem.mpr ⟨sa,eq,p,sub p h,bad⟩
    by_cases all : s \ B ⊆ u
    · have eq := card_le_card all
      rw [card_sdiff bs,sz] at eq
      rw [if_pos (card_pos.mp (by omega : 0 < u.card))] at cost
      have prod := Nat.mul_le_mul_right (r-2) (show 2 ≤ u.card by omega)
      have bound : u.card+r-2+u.card ≤ u.card*r := by
        rw [Nat.mul_sub_left_distrib, Nat.mul_sub_left_distrib] at prod
        omega
      apply query s (Finset.Subset.refl _)
      · exact done none fun _ h => h.2
      apply grow (deletion ∅ s (s.card-1) _ (empty_subset _) (Finset.Subset.refl _)
        (by simp; omega) (w := fun p => w p ∧ ¬p s) (r := r)
        (fun _ h => tail _ (fun p g => (h p g).1))
        (fun p h => ⟨val p h.1,h.2,fun _ _ _ => empty_subset _⟩)) (by omega) (fun _ h => h)
    obtain ⟨i,hi,iu⟩ := Set.not_subset.mp (show ¬(↑(s \ B) : Set ℕ) ⊆ u from all)
    obtain ⟨isub,ib⟩ := mem_sdiff.mp hi
    have sub := insert_subset isub bs
    have nz : 0 < n := by
      have := Nat.choose_pos (by omega : r ≤ s.card)
      omega
    apply query (insert i B) sub
    · rw [← Nat.sub_add_cancel nz]
      apply ih (n-1) (by omega) (insert i u) (insert_subset hi us) _
        (fun p h => val p h.1) _ (by rw [card_insert_of_not_mem iu]; omega)
      intro p h j hj
      exact (mem_insert.mp hj).elim (fun e => e.symm ▸ h.2) (ok p h.1 j)
    exact grow (tail (fun p => w p ∧ ¬p (insert i B)) (fun _ h => h.1)
      (solved sub (by rw [card_insert_of_not_mem ib,sz]) fun _ h => h.2))
      (by omega) (fun _ h => h)
end
end VSA.Width
#print axioms VSA.Width.low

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

theorem strict (v : Down w) (le : 2*j+1 ≤ s.card)
    (ne : (live s w (j+1)).Nonempty)
    (slack : 2*j+1 < s.card ∨ ∃ t ∈ s.powersetCard (j+1), t ∉ live s w (j+1)) :
    (live s w j).card < (live s w (j+1)).card := by
  let D := live s w j
  let E := live s w (j+1)
  have ds : D ⊆ s.powersetCard j := filter_subset _ _
  have sub (b) (h : b ∈ E) := below ds (mem.mp h).2.1
  have bound (b) (h : b ∈ E) : (D.bipartiteBelow (· ⊆ ·) b).card ≤ j+1 :=
    (card_le_card (sub b h)).trans (by simp [(mem.mp h).2.1])
  have inc : D.card * (s.card-j) ≤ ∑ b ∈ E, (D.bipartiteBelow (· ⊆ ·) b).card := by
    rw [← sum_card_bipartiteAbove_eq_sum_card_bipartiteBelow]
    simpa using (sum_le_sum (s := D) fun a h => incidence v h)
  rcases slack with h|h
  · have g : D.card * (s.card-j) ≤ E.card*(j+1) :=
      inc.trans (by simpa using (sum_le_sum (s := E) bound))
    exact lt_of_mul_lt_mul_right (g.trans_lt (Nat.mul_lt_mul_of_pos_left
      (show j+1 < s.card-j by omega) (card_pos.mpr ne))) (Nat.zero_le _)
  obtain ⟨b,hb,a,ha,t,ht,at',nt⟩ := boundary (show E ⊆ s.powersetCard (j+1)
    from filter_subset _ _) ne h
  have small : (D.bipartiteBelow (· ⊆ ·) b).card < j+1 := by
    have ss : D.bipartiteBelow (· ⊆ ·) b ⊂ b.powersetCard j := by
      refine ⟨sub b hb,fun rev => nt ?_⟩
      exact up v ((mem_bipartiteBelow _).mp (rev ha)).1 at'
        (mem_powersetCard.mp ht).1 (mem_powersetCard.mp ht).2
    simpa [(mem.mp hb).2.1] using card_lt_card ss
  have lt : D.card*(s.card-j) < E.card*(j+1) :=
    inc.trans_lt (by simpa using (sum_lt_sum bound ⟨b,hb,small⟩))
  exact lt_of_mul_lt_mul_right ((Nat.mul_le_mul_left D.card
    (by omega : j+1 ≤ s.card-j)).trans_lt lt) (Nat.zero_le _)

def Finish (s : Panel) (w : World) (k : ℕ) :=
  ∃ ans, ∀ p, w p → Safe s k p → Solves s p ans

theorem solved {t : Panel} (ts : t ⊆ s) (sz : t.card ≤ j+1)
    (bad : ∀ p, w p → ¬p t) : Finish s w j :=
  ⟨some t, fun p h pass => ⟨ts,bad p h,fun u hu lt => pass u hu (by omega)⟩⟩

theorem clear (v : Down w) (size : j ≤ s.card) (e : live s w j = ∅)
    (p : Oracle) (h : w p) : Safe s j p := by
  intro t ht le
  obtain ⟨a,hs,ta,eq⟩ := project ht le size
  apply v p h t a ta
  by_contra n
  exact not_mem_empty a (e ▸ (mem.mpr ⟨hs,eq,p,h,n⟩ : a ∈ live s w j))

theorem spends {a : Panel} (ha : a ∈ live s w j) :
    (live s (fun p => w p ∧ p a) j).card < (live s w j).card := by
  apply card_lt_card
  refine ⟨?_,fun sub => ?_⟩
  · intro b h
    obtain ⟨u,t,p,hp,bad⟩ := mem.mp h
    exact mem.mpr ⟨u,t,p,hp.1,bad⟩
  obtain ⟨_,_,p,h,bad⟩ := mem.mp (sub ha)
  exact bad h.2

theorem descend (j n : ℕ) (v : Down w) (size : j ≤ s.card)
    (mid : 2*j ≤ s.card+1)
    (slack : 2*j ≤ s.card ∨ ∃ t ∈ s.powersetCard j, t ∉ live s w j)
    (budget : (live s w j).card ≤ n) (finish : Finish s w j) : Win s w n := by
  induction n generalizing w j with
  | zero =>
    obtain ⟨ans,h⟩ := finish
    exact done ans fun p hp => h p hp (clear v size (card_eq_zero.mp (by omega)) p hp)
  | succ n ih =>
    rcases (live s w j).eq_empty_or_nonempty with e|ne
    · obtain ⟨ans,h⟩ := finish
      exact done ans fun p hp => h p hp (clear v size e p hp)
    obtain ⟨a,ha⟩ := ne
    obtain ⟨asub,eq,_⟩ := mem.mp ha
    apply query a asub
    · apply ih j (fun p h => v p h.1) size mid
        (Or.inr ⟨a,mem_powersetCard.mpr ⟨asub,eq⟩,?_⟩)
        (Nat.le_of_lt_succ ((spends ha).trans_le budget))
      · obtain ⟨ans,h⟩ := finish
        exact ⟨ans,fun p g => h p g.1⟩
      intro m
      obtain ⟨_,_,p,h,bad⟩ := mem.mp m
      exact bad h.2
    cases j with
    | zero =>
      exact done (some a) fun _ h => ⟨asub,h.2,fun _ _ lt => by omega⟩
    | succ k =>
      have lt := strict v (by omega : 2*k+1 ≤ s.card) ne (slack.imp_left (by omega))
      apply ih k (fun p h => v p h.1) (by omega) (by omega) (Or.inl (by omega))
        _ (solved asub eq.le fun _ h => h.2)
      apply le_trans _ (Nat.le_of_lt_succ (lt.trans_le budget))
      apply card_le_card
      intro t ht
      obtain ⟨u,t',p,h,bad⟩ := mem.mp ht
      exact mem.mpr ⟨u,t',p,h.1,bad⟩

end
end VSA.Width
#print axioms VSA.Width.descend

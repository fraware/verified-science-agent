import Low
import Mix

namespace VSA.Thin
open Finset VSA.Adaptive VSA.Width VSA.Mix
noncomputable section
open Classical
variable {s : Panel} {E : Family} {w : World} {r j : ℕ}

def Dense (s : Panel) (r : ℕ) (E : Family) :=
  E ⊆ s.powersetCard r ∧ ∀ a ⊆ s, a.card+1 = r →
    r < (E.bipartiteAbove (· ⊆ ·) a).card

def remaining (s : Panel) (w : World) (r : ℕ) (E : Family) := live s w r ∩ E

theorem shrink (d : Dense s (j+1) E) (v : Down w) :
    (live s w j).card * (j+2) ≤ (remaining s w (j+1) E).card * (j+1) := by
  apply card_mul_le_card_mul (· ⊆ ·)
  · intro a ha
    obtain ⟨sa,sz,_⟩ := VSA.Width.mem.mp ha
    apply (d.2 a sa (by omega)).trans_le
    apply card_le_card
    intro b hb
    obtain ⟨m,ab⟩ := (mem_bipartiteAbove _).mp hb
    obtain ⟨bs,be⟩ := mem_powersetCard.mp (d.1 m)
    exact (mem_bipartiteAbove _).mpr ⟨mem_inter.mpr ⟨up v ha ab bs be,m⟩,ab⟩
  intro b hb
  have eq := (mem_powersetCard.mp (d.1 (mem_inter.mp hb).2)).2
  apply (card_le_card (below (show live s w j ⊆ s.powersetCard j from
    filter_subset _ _) eq)).trans
  simp [eq]

def Covers (s : Panel) (r : ℕ) (E : Family) (p : Oracle) :=
  Safe s (r-1) p → (∀ t ∈ E, p t) → Safe s r p

/-- Strict expansion after every downward-closed transcript. -/
def Expands (s : Panel) (r : ℕ) (E : Family) :=
  E ⊆ s.powersetCard r ∧ ∀ w, Down w → (live s w (r-1)).Nonempty →
    (live s w (r-1)).card < (remaining s w r E).card

theorem Dense.expands (d : Dense s (j+1) E) : Expands s (j+1) E := by
  refine ⟨d.1,fun w v ne => ?_⟩
  change (live s w j).card < _
  exact lt_of_mul_lt_mul_right ((Nat.mul_lt_mul_of_pos_left
    (by omega : j+1 < j+2) (card_pos.mpr ne)).trans_le (shrink d v)) (Nat.zero_le _)

/-- Reserve all extensions of a single live panel. Every other panel
loses at most one extension, leaving enough for weak double counting. -/
theorem surplus (v : Down w) (mid : 2*(j+1) ≤ s.card) (ne : (live s w j).Nonempty) :
    (live s w j).card + (s.card - j - 1) ≤ (live s w (j+1)).card := by
  obtain ⟨a,ha⟩ := ne
  let D := (live s w j).erase a
  let F := live s w (j+1)
  let A := F.bipartiteAbove (· ⊆ ·) a
  have sub : A ⊆ F := fun _ h => ((mem_bipartiteAbove _).mp h).1
  have deg : s.card-j ≤ A.card := incidence v ha
  have weak' : D.card ≤ (F \ A).card := by
    apply le_of_mul_le_mul_right _ (show 0 < j+1 by omega)
    apply card_mul_le_card_mul (· ⊆ ·)
    · intro b hb
      obtain ⟨ba,bl⟩ := mem_erase.mp hb
      let U := F.bipartiteAbove (· ⊆ ·) b
      have inc : s.card-j ≤ U.card := incidence v bl
      have uniq (t : Panel) (h : t ∈ U ∩ A) : b ∪ a = t := by
        obtain ⟨hu,ht⟩ := mem_inter.mp h
        obtain ⟨tf,bt⟩ := (mem_bipartiteAbove _).mp hu
        have at' := ((mem_bipartiteAbove _).mp ht).2
        have lt : b.card < (b ∪ a).card := by
          apply card_lt_card
          refine ⟨subset_union_left,fun rev => ba ?_⟩
          exact (eq_of_subset_of_card_le (subset_union_right.trans rev)
            (by rw [(VSA.Width.mem.mp bl).2.1,(VSA.Width.mem.mp ha).2.1])).symm
        exact eq_of_subset_of_card_le (union_subset bt at')
          (by rw [(VSA.Width.mem.mp tf).2.1]; rw [(VSA.Width.mem.mp bl).2.1] at lt; omega)
      have small : (U ∩ A).card ≤ 1 :=
        card_le_one.mpr fun x hx y hy => (uniq x hx).symm.trans (uniq y hy)
      have part : U ⊆ ((F \ A).bipartiteAbove (· ⊆ ·) b) ∪ (U ∩ A) := by
        intro t ht
        by_cases h : t ∈ A
        · exact mem_union_right _ (mem_inter.mpr ⟨ht,h⟩)
        obtain ⟨tf,bt⟩ := (mem_bipartiteAbove _).mp ht
        exact mem_union_left _ ((mem_bipartiteAbove _).mpr ⟨mem_sdiff.mpr ⟨tf,h⟩,bt⟩)
      have := (card_le_card part).trans (card_union_le _ _)
      omega
    intro b hb
    have eq := (VSA.Width.mem.mp (mem_sdiff.mp hb).1).2.1
    apply (card_le_card (below (show D ⊆ s.powersetCard j from
      (erase_subset _ _).trans (filter_subset _ _)) eq)).trans
    simp [eq]
  have total := card_sdiff_add_card_eq_card sub
  have size : D.card = (live s w j).card - 1 := card_erase_of_mem ha
  change _ ≤ F.card
  omega

theorem spare (mid : 2*(j+1) ≤ s.card) (sub : E ⊆ s.powersetCard (j+1))
    (loss : (s.powersetCard (j+1) \ E).card < s.card-j-1) :
    Expands s (j+1) E := by
  refine ⟨sub,fun w v ne => ?_⟩
  change (live s w j).card < _
  have bound := surplus v mid ne
  have part : live s w (j+1) ⊆ remaining s w (j+1) E ∪ (s.powersetCard (j+1) \ E) := by
    intro t ht
    by_cases h : t ∈ E
    · exact mem_union_left _ (mem_inter.mpr ⟨ht,h⟩)
    exact mem_union_right _ (mem_sdiff.mpr ⟨(mem_filter.mp ht).1,h⟩)
  have := (card_le_card part).trans (card_union_le _ _)
  omega

theorem scan (d : Expands s (j+1) E) (mid : 2*(j+1) ≤ s.card) (n : ℕ)
    (v : Down w) (cost : (remaining s w (j+1) E).card ≤ n)
    (fin : ∃ ans, ∀ p, w p → Safe s j p → (∀ t ∈ E, p t) → Solves s p ans) :
    Win s w n := by
  induction n using Nat.strong_induction_on generalizing w with
  | h n ih =>
    have inc : (live s w j).Nonempty → (live s w j).card < (remaining s w (j+1) E).card :=
      d.2 w v
    rcases (remaining s w (j+1) E).eq_empty_or_nonempty with z|ne
    · obtain ⟨ans,g⟩ := fin
      have empty : live s w j = ∅ := by
        rcases (live s w j).eq_empty_or_nonempty with h|h
        · exact h
        have := inc h
        rw [z,card_empty] at this
        omega
      apply done ans
      intro p hp
      apply g p hp (clear v (by omega) empty p hp)
      intro t ht
      by_contra bad
      obtain ⟨ts,te⟩ := mem_powersetCard.mp (d.1 ht)
      exact not_mem_empty t (z ▸ (mem_inter.mpr
        ⟨VSA.Width.mem.mpr ⟨ts,te,p,hp,bad⟩,ht⟩ : t ∈ remaining s w (j+1) E))
    have less : (live s w j).card < (remaining s w (j+1) E).card := by
      rcases (live s w j).eq_empty_or_nonempty with h|h
      · rw [h,card_empty]; exact card_pos.mpr ne
      exact inc h
    obtain ⟨a,m⟩ := ne
    obtain ⟨sa,sz⟩ := mem_powersetCard.mp (d.1 (mem_inter.mp m).2)
    cases n with
    | zero => omega
    | succ n =>
      apply query a sa
      · apply ih n (by omega) (fun p h => v p h.1) _ _
        rotate_left
        · obtain ⟨ans,g⟩ := fin
          exact ⟨ans,fun p h => g p h.1⟩
        apply Nat.le_of_lt_succ
        apply lt_of_lt_of_le _ cost
        apply card_lt_card
        constructor
        · intro b hb
          obtain ⟨l,e⟩ := mem_inter.mp hb
          obtain ⟨bs,be,p,h,bad⟩ := VSA.Width.mem.mp l
          exact mem_inter.mpr ⟨VSA.Width.mem.mpr ⟨bs,be,p,h.1,bad⟩,e⟩
        intro rev
        obtain ⟨_,_,p,h,bad⟩ := VSA.Width.mem.mp (mem_inter.mp (rev m)).1
        exact bad h.2
      apply descend j _ (fun p g => v p g.1) (by omega) (by omega) (Or.inl (by omega))
        _ (solved sa sz.le fun _ g => g.2)
      apply le_trans _ (show (live s w j).card ≤ n by omega)
      apply card_le_card
      intro b hb
      obtain ⟨bs,be,p,h,bad⟩ := VSA.Width.mem.mp hb
      exact VSA.Width.mem.mpr ⟨bs,be,p,h.1,bad⟩

theorem restricted (d : Dense s (j+1) E) (mid : 2*(j+1) ≤ s.card) (n : ℕ)
    (v : Down w) (cost : (remaining s w (j+1) E).card ≤ n)
    (fin : ∃ ans, ∀ p, w p → Safe s j p → (∀ t ∈ E, p t) → Solves s p ans) :
    Win s w n := by
  exact scan d.expands mid n v cost fin

theorem guess (d : Dense s (j+1) E) (mid : 2*(j+1) ≤ s.card)
    (a : Panel) (sa : a ⊆ s) (sz : a.card = j+1) :
    Win s (fun p => Valid s (j+1) p ∧ (Safe s j p → ∃ t ∈ insert a E, ¬p t)) E.card := by
  apply restricted d mid _ (fun _ h => h.1.1) (card_le_card inter_subset_right)
  refine ⟨some a,?_⟩
  intro p h safe ok
  obtain ⟨t,m,bad⟩ := h.2 safe
  have e := (mem_insert.mp m).resolve_right (fun k => bad (ok _ k))
  subst t
  exact ⟨sa,bad,fun b hb l => safe b hb (by omega)⟩

theorem anchors {A : Panel} (sub : A ⊆ s) (sz : A.card = r+1)
    (mid : 2*r ≤ s.card) (es : E ⊆ s.powersetCard r)
    (include' : ∀ t ∈ s.powersetCard r, (t ∩ A).Nonempty → t ∈ E) : Dense s r E := by
  refine ⟨es,fun a sa eq => ?_⟩
  let L := if (a ∩ A).Nonempty then s \ a else A
  have size : r < L.card := by
    unfold L
    split
    · rw [card_sdiff sa]; omega
    omega
  have ok (i) (hi : i ∈ L) : i ∈ s ∧ i ∉ a ∧ (insert i a ∩ A).Nonempty := by
    unfold L at hi
    split at hi
    next h =>
      obtain ⟨t,mt⟩ := h
      exact ⟨(mem_sdiff.mp hi).1,(mem_sdiff.mp hi).2,t,mem_inter.mpr
        ⟨mem_insert_of_mem (mem_inter.mp mt).1,(mem_inter.mp mt).2⟩⟩
    next h => exact ⟨sub hi,fun m => h ⟨_,mem_inter.mpr ⟨m,hi⟩⟩,
      i,mem_inter.mpr ⟨mem_insert_self _ _,hi⟩⟩
  have inj : Set.InjOn (fun i => insert i a) L := by
    intro x hx y _ e
    have m : x ∈ insert y a := by rw [← show insert x a = insert y a from e]; exact mem_insert_self _ _
    exact (mem_insert.mp m).resolve_right (ok _ hx).2.1
  apply size.trans_le
  rw [← card_image_of_injOn inj]
  apply card_le_card
  intro t ht
  obtain ⟨i,hi,rfl⟩ := mem_image.mp ht
  obtain ⟨isub,ia,g⟩ := ok i hi
  exact (mem_bipartiteAbove _).mpr ⟨include' _ (mem_powersetCard.mpr
    ⟨insert_subset isub sa,by rw [card_insert_of_not_mem ia,eq]⟩) g,subset_insert _ _⟩

def Star (s B : Panel) (r : ℕ) (E : Family) :=
  B ∈ E ∧ ∀ i ∈ s \ B, (insert i B).powersetCard r ⊆ E

theorem credit {B u : Panel} (star : Star s B r E) (_bs : B ⊆ s) (sz : B.card = r) (us : u ⊆ s \ B)
    (v : Down w) (ok : ∀ p, w p → ∀ i ∈ u, p (insert i B)) :
    (remaining s w r E).card + u.card*r + (if u.Nonempty then 1 else 0) ≤ E.card := by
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
  let D := E \ remaining s w r E
  have count : (u.biUnion F).card = u.card*r := by
    rw [card_biUnion dis, sum_congr rfl size]
    simp
  have sub : u.biUnion F ⊆ D := by
    intro a h
    obtain ⟨i,hi,ha⟩ := mem_biUnion.mp h
    obtain ⟨ab,eq,_⟩ := prop i hi a ha
    refine mem_sdiff.mpr ⟨star.2 i (us hi) (mem_powersetCard.mpr ⟨ab,eq⟩),?_⟩
    intro m
    obtain ⟨_,_,p,hp,bad⟩ := VSA.Width.mem.mp (mem_inter.mp m).1
    exact bad (v p hp _ _ ab (ok p hp i hi))
  have total : D.card + (remaining s w r E).card = E.card :=
    card_sdiff_add_card_eq_card inter_subset_right
  split
  next h =>
    obtain ⟨i,hi⟩ := h
    have bm : B ∈ D := by
      refine mem_sdiff.mpr ⟨star.1,?_⟩
      intro m
      obtain ⟨_,_,p,hp,bad⟩ := VSA.Width.mem.mp (mem_inter.mp m).1
      exact bad (v p hp _ _ (subset_insert _ _) (ok p hp i hi))
    have lt := card_lt_card (show u.biUnion F ⊂ D from ⟨sub,by
      intro rev
      obtain ⟨j,_,hj⟩ := mem_biUnion.mp (rev bm)
      exact not_mem_erase _ _ hj⟩)
    omega
  next => have := card_le_card sub; omega

set_option maxHeartbeats 850000 in
theorem starWith (B : Panel) (bs : B ⊆ s) (sz : B.card = r) (star : Star s B r E)
    (hr : 2 ≤ r) (mid : 2*r ≤ s.card) (H : World)
    (tailGame : ∀ z : World, (∀ p, z p → Valid s r p ∧ H p) → Finish s z r →
      Win s z (remaining s z r E).card) :
    Win s (fun p => Valid s r p ∧ H p) (E.card+1) := by
  suffices aux : ∀ n : ℕ, ∀ u ⊆ s \ B, ∀ w : World, (∀ p, w p → Valid s r p ∧ H p) →
      (∀ p, w p → ∀ i ∈ u, p (insert i B)) → E.card ≤ n + u.card →
      Win s w (n+1) from aux _ ∅ (empty_subset _) _ (fun _ h => h)
        (by simp) (by simp)
  intro n
  induction n using Nat.strong_induction_on with
  | h n ih =>
    intro u us w val ok room
    have v : Down w := fun p h => (val p h).1.1
    have cost := credit star bs sz us v ok
    change (remaining s w r E).card + u.card*r + (if u.Nonempty then 1 else 0) ≤ E.card at cost
    have enough : u.card*2 ≤ u.card*r := Nat.mul_le_mul_left _ hr
    have tail : prune s r w (remaining s w r E).card := by
      intro z sub fin
      apply grow (tailGame z (fun p h => val p (sub p h)) fin) _ (fun _ h => h)
      apply card_le_card
      intro a ha
      obtain ⟨sa,eq,p,h,bad⟩ := VSA.Width.mem.mp (mem_inter.mp ha).1
      exact mem_inter.mpr ⟨VSA.Width.mem.mpr ⟨sa,eq,p,sub p h,bad⟩,(mem_inter.mp ha).2⟩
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
        (fun p h => ⟨(val p h.1).1,h.2,fun _ _ _ => empty_subset _⟩)) (by omega) (fun _ h => h)
    obtain ⟨i,hi,iu⟩ := Set.not_subset.mp (show ¬(↑(s \ B) : Set ℕ) ⊆ u from all)
    obtain ⟨isub,ib⟩ := mem_sdiff.mp hi
    have sub := insert_subset isub bs
    have nz : 0 < n := by
      have := card_pos.mpr (show E.Nonempty from ⟨_,star.1⟩)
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

theorem insured (B : Panel) (bs : B ⊆ s) (sz : B.card = r) (star : Star s B r E) (d : Dense s r E) (hr : 2 ≤ r) (mid : 2*r ≤ s.card) :
    Win s (fun p => Valid s r p ∧ Covers s r E p) (E.card+1) := by
  obtain ⟨j,rfl⟩ := Nat.exists_eq_succ_of_ne_zero (show r ≠ 0 by omega)
  apply starWith B bs sz star hr mid
  intro z val fin
  obtain ⟨ans,g⟩ := fin
  exact restricted d mid _ (fun p h => (val p h).1.1) le_rfl
    ⟨ans,fun p h safe ok => g p h ((val p h).2 safe ok)⟩
end
end VSA.Thin
#print axioms VSA.Thin.surplus
#print axioms VSA.Thin.spare
#print axioms VSA.Thin.insured
#print axioms VSA.Thin.guess
#print axioms VSA.Thin.anchors

namespace VSA.Thin
open Finset VSA.Adaptive VSA.Width VSA.Mix
noncomputable section
open Classical

/-- Each seed has a set of rank-r answers it protects. Insured seeds
also solve all inputs with no failure of size at most r. -/
def Target (s : Panel) (r : ℕ) (D : Family) (full : Bool) (q : Oracle) :=
  Valid s r q ∧ (Safe s (r-1) q → (∃ t ∈ D, ¬q t) ∨ (full = true ∧ Safe s r q))

theorem protect {s B : Panel} {E : Family} {r : ℕ} (bs : B ⊆ s) (sz : B.card = r)
    (star : Star s B r E) (d : Dense s r E) (hr : 2 ≤ r) (mid : 2*r ≤ s.card) :
    Win s (Target s r E true) (E.card+1) := by
  apply grow (insured B bs sz star d hr mid) le_rfl
  rintro p ⟨v,h⟩
  refine ⟨v,fun safe ok => ?_⟩
  rcases h safe with ⟨t,m,bad⟩|g
  · exact (bad (ok t m)).elim
  exact g.2

theorem lastGuess {s a : Panel} {E : Family} {j : ℕ} (d : Dense s (j+1) E)
    (mid : 2*(j+1) ≤ s.card) (sa : a ⊆ s) (sz : a.card = j+1) :
    Win s (Target s (j+1) (insert a E) false) E.card := by
  apply grow (guess d mid a sa sz) le_rfl
  intro p h
  exact ⟨h.1,fun safe => (h.2 safe).resolve_right (fun k => Bool.false_ne_true k.1)⟩

theorem balance {ι : Type} [Fintype ι] (s : Panel) (r : ℕ)
    (D : ι → Family) (full : ι → Bool) (k : ι → ℕ) (w : ι → ℝ) (p : ℝ)
    (win : ∀ i, Win s (Target s r (D i) (full i)) (k i))
    (pos : ∀ i, 0 ≤ w i) (hi : p ≤ 1) (unit : ∑ i, w i = 1)
    (mass : p ≤ ∑ i, if full i then w i else 0)
    (hit : ∀ t ∈ s.powersetCard r, p ≤ ∑ i, if t ∈ D i then w i else 0) :
    ∃ T : ι → Tree, (∀ i, legal s (T i) ∧ depth (T i) ≤ k i) ∧ Success s r T w p := by
  unfold Win at win
  choose T legalT costT solves using win
  refine ⟨T,fun i => ⟨legalT i,costT i⟩,?_⟩
  intro q v
  have cmp (i) (h : Target s r (D i) (full i) q) :
      w i * score s q (T i) = w i := by simp [score,solves i q h]
  have zero (i) : 0 ≤ w i * score s q (T i) := by
    unfold score
    split <;> simp [pos i]
  by_cases safe : Safe s (r-1) q
  · by_cases g : Safe s r q
    · apply mass.trans
      apply sum_le_sum
      intro i _
      split
      next h => exact (cmp i ⟨v,fun _ => Or.inr ⟨h,g⟩⟩).ge
      exact zero i
    unfold Safe at g
    push_neg at g
    obtain ⟨t,st,le,bad⟩ := g
    have sz : t.card = r := by
      by_contra ne
      exact bad (safe t st (by omega))
    apply (hit t (mem_powersetCard.mpr ⟨st,sz⟩)).trans
    apply sum_le_sum
    intro i _
    split
    next h => exact (cmp i ⟨v,fun _ => Or.inl ⟨t,h,bad⟩⟩).ge
    exact zero i
  exact hi.trans (unit.symm.le.trans (sum_le_sum fun i _ =>
    (cmp i ⟨v,fun h => (safe h).elim⟩).ge))

theorem interpolation (W k p : ℝ) :
    W*p ≤ p*(k-1)+(1-p)*(k+1) ↔ (W+2)*p ≤ k+1 := by constructor <;> intro h <;> linarith
end
end VSA.Thin
#print axioms VSA.Thin.balance
#print axioms VSA.Thin.protect
#print axioms VSA.Thin.lastGuess

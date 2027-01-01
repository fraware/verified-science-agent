import Search

namespace VSA.Direct
open Finset VSA.Adaptive VSA.Search VSA.Width

abbrev Log := List Panel
abbrev Result := Log × Option Panel
def push (a : Panel) (res : Result) : Result := (a :: res.1,res.2)
def Good (s : Panel) (f : Test) (n : ℕ) (res : Result) :=
  (∀ a ∈ res.1, a ⊆ s) ∧ res.1.length ≤ n ∧ Solves s (prop f) res.2

variable {s a b : Panel} {f : Test} {n j r : ℕ} {u : Log} {z : Result}

theorem paidStep (sa : a ⊆ s) (h : Good s f n z) : Good s f (n+1) (push a z) :=
  ⟨by simpa [push] using And.intro sa h.1,Nat.succ_le_succ h.2.1,h.2.2⟩

theorem more (h : Good s f n z) (le : n ≤ j) : Good s f j z :=
  ⟨h.1,h.2.1.trans le,h.2.2⟩

def layer (s : Panel) (j : ℕ) :=
  ((s.sort (· ≤ ·)).sublistsLen j).map List.toFinset

theorem layerMem : a ∈ layer s j ↔ a ⊆ s ∧ a.card = j := by
  constructor
  · intro h
    obtain ⟨l,m,rfl⟩ := List.mem_map.mp h
    obtain ⟨sub,eq⟩ := List.mem_sublistsLen.mp m
    exact ⟨fun _ h => (mem_sort _).mp (sub.subset (List.mem_toFinset.mp h)),
      (List.toFinset_card_of_nodup (sub.nodup (sort_nodup _ _))).trans eq⟩
  rintro ⟨sub,sz⟩
  let l := (s.sort (· ≤ ·)).filter fun x => decide (x ∈ a)
  have e : l.toFinset = a := by
    ext x
    simp only [l,List.mem_toFinset,List.mem_filter,mem_sort,decide_eq_true_eq]
    exact ⟨And.right,fun hx => ⟨sub hx,hx⟩⟩
  refine List.mem_map.mpr ⟨l,List.mem_sublistsLen.mpr ⟨List.filter_sublist,?_⟩,e⟩
  rw [← List.toFinset_card_of_nodup (show l.Nodup from (sort_nodup _ _).filter _),e,sz]

def pick (s : Panel) (j : ℕ) (u : Log) :=
  (layer s j).find? fun a => !(u.any fun t => decide (a ⊆ t))

def history (u : Log) : World := fun p => (∀ a b, a ⊆ b → p b → p a) ∧ ∀ t ∈ u, p t

theorem down (u : Log) : Down (history u) := fun _ h => h.1

theorem active : a ∈ live s (history u) j ↔
    a ⊆ s ∧ a.card = j ∧ ∀ t ∈ u, ¬a ⊆ t := by
  rw [VSA.Width.mem]
  refine and_congr_right fun _ => and_congr_right fun _ => ?_
  constructor
  · rintro ⟨p,h,bad⟩ t ht at'
    exact bad (h.1 _ _ at' (h.2 t ht))
  intro h
  exact ⟨fun t => ¬a ⊆ t,⟨fun _ _ sub g k => g (k.trans sub),h⟩,fun g => g (Subset.refl _)⟩

theorem picked (e : pick s j u = some a) : a ∈ live s (history u) j := by
  obtain ⟨sa,sz⟩ := layerMem.mp (List.mem_of_find?_eq_some e)
  refine active.mpr ⟨sa,sz,?_⟩
  simpa using List.find?_some e

theorem absent (e : pick s j u = none) : live s (history u) j = ∅ := by
  ext t
  simp
  intro h
  obtain ⟨ts,sz,g⟩ := active.mp h
  exact List.find?_eq_none.mp e t (layerMem.mpr ⟨ts,sz⟩) (by simpa using g)

theorem saved (h : history u (prop f)) (e : f a = true) : history (a::u) (prop f) :=
  ⟨h.1,by simpa using And.intro (show prop f a from e) h.2⟩

theorem drop (m : a ∈ live s (history u) j) :
    (live s (history (a::u)) j).card < (live s (history u) j).card := by
  apply lt_of_le_of_lt _ (spends m)
  apply card_le_card
  intro t ht
  obtain ⟨ts,sz,p,h,bad⟩ := VSA.Width.mem.mp ht
  exact VSA.Width.mem.mpr ⟨ts,sz,p,⟨⟨h.1,fun _ g => h.2 _ (List.mem_cons_of_mem _ g)⟩,
    h.2 _ (by simp)⟩,bad⟩

/-- Fuel counts queries. At exhaustion return the current incumbent. -/
def scan (s : Panel) (f : Test) : ℕ → ℕ → Log → Option Panel → Result
  | 0, _, _, best => ([],best)
  | n+1, j, u, best =>
    match pick s j u with
    | none => ([],best)
    | some a => push a (if f a then scan s f n j (a::u) best
        else if j = 0 then ([],some a) else scan s f n (j-1) u (some a))

theorem scanSpec (n j : ℕ) (best : Option Panel) (h : history u (prop f))
    (size : j ≤ s.card) (mid : 2*j ≤ s.card+1)
    (slack : 2*j ≤ s.card ∨ ∃ t ∈ s.powersetCard j, t ∉ live s (history u) j)
    (cost : (live s (history u) j).card ≤ n)
    (fin : Safe s j (prop f) → Solves s (prop f) best) :
    Good s f n (scan s f n j u best) := by
  induction n generalizing j u best with
  | zero =>
    exact ⟨by simp [scan],le_rfl,fin (clear (down u) size
      (card_eq_zero.mp (Nat.eq_zero_of_le_zero cost)) _ h)⟩
  | succ n ih =>
    rw [scan]
    cases e : pick s j u with
    | none => exact ⟨by simp, Nat.zero_le _,fin (clear (down u) size (absent e) _ h)⟩
    | some a =>
      have m := picked e
      obtain ⟨sa,sz,_⟩ := active.mp m
      apply paidStep sa
      split
      next yes =>
        apply ih j best (saved h yes) size mid _ (by have := drop m; omega) fin
        exact Or.inr ⟨a,mem_powersetCard.mpr ⟨sa,sz⟩,fun g =>
          (active.mp g).2.2 a (by simp) (Subset.refl _)⟩
      next no =>
        cases j with
        | zero =>
          rw [if_pos rfl]
          exact ⟨by simp,Nat.zero_le _,sa,no,fun t _ lt => by omega⟩
        | succ j =>
          rw [if_neg (Nat.succ_ne_zero _),Nat.succ_sub_one]
          have lt := strict (down u) (by omega : 2*j+1 ≤ s.card) ⟨a,m⟩
            (slack.imp_left (by omega))
          exact ih j _ h (by omega) (by omega) (Or.inl (by omega)) (by omega)
            fun safe => ⟨sa,no,fun t st l => safe t st (by omega)⟩

def takeSet (s : Panel) (r : ℕ) := ((s.sort (· ≤ ·)).take r).toFinset
theorem takeSpec (le : r ≤ s.card) : takeSet s r ⊆ s ∧ (takeSet s r).card = r := by
  refine ⟨fun _ h => (mem_sort _).mp (List.mem_of_mem_take (List.mem_toFinset.mp h)),?_⟩
  unfold takeSet
  rw [List.toFinset_card_of_nodup (List.Pairwise.take (sort_nodup _ _)),List.length_take,length_sort,min_eq_left le]

def first (s : Panel) := (s.sort (· ≤ ·)).head?.getD 0

theorem firstMem (h : s.Nonempty) : first s ∈ s := by
  have ne : s.sort (· ≤ ·) ≠ [] := by
    intro e
    have len := congrArg List.length e
    simp [h.ne_empty] at len
  unfold first
  apply (mem_sort (· ≤ ·)).mp
  cases e : s.sort (· ≤ ·) with
  | nil => contradiction
  | cons => simp

def reduce (f : Test) (r : ℕ) : ℕ → Panel → Panel → Log × Panel
  | 0, a, b => ([],if b.card ≤ r+1 then b else a)
  | n+1, a, b =>
    if b.card ≤ r+1 then ([],b) else if r+1 ≤ a.card then ([],a) else
    let i := first (b \ a)
    let t := b.erase i
    let out := if f t then reduce f r n (insert i a) b else reduce f r n a t
    (t::out.1,out.2)

theorem reduceSpec (v : Valid s r (prop f)) (n : ℕ)
    (sub : a ⊆ b) (bs : b ⊆ s) (budget : b.card ≤ a.card+n+1)
    (bad : ¬prop f b) (need : ∀ t ⊆ b, ¬prop f t → a ⊆ t) :
    let z := reduce f r n a b
    (∀ t ∈ z.1, t ⊆ s) ∧ z.1.length ≤ n ∧ z.2 ⊆ s ∧ ¬prop f z.2 ∧ z.2.card ≤ r+1 := by
  induction n generalizing a b with
  | zero =>
    simp only [reduce]
    split
    next h => exact ⟨by simp,le_rfl,bs,bad,h⟩
    next h =>
      obtain ⟨t,ht,fail,sz⟩ := v.2 b bs bad
      have e := eq_of_subset_of_card_le (need t ht fail) (by omega)
      subst t
      exact ⟨by simp,le_rfl,sub.trans bs,fail,sz⟩
  | succ n ih =>
    simp only [reduce]
    split
    next h => exact ⟨by simp,Nat.zero_le _,bs,bad,h⟩
    next large =>
      split
      next h =>
        obtain ⟨t,ht,fail,sz⟩ := v.2 b bs bad
        have e := eq_of_subset_of_card_le (need t ht fail) (by omega)
        subst t
        exact ⟨by simp,Nat.zero_le _,sub.trans bs,fail,sz⟩
      next small =>
        let i := first (b \ a)
        obtain ⟨ib,ia⟩ := mem_sdiff.mp (firstMem (card_pos.mp
          (show 0 < (b \ a).card by rw [card_sdiff sub]; omega)))
        have ts := (erase_subset i b).trans bs
        have len := card_erase_of_mem ib
        split
        next yes =>
          have recu := ih (insert_subset ib sub) bs (by rw [card_insert_of_not_mem ia]; omega)
            bad (by
              intro t ht fail
              refine insert_subset ?_ (need t ht fail)
              by_contra nt
              exact fail (v.1 _ _ (subset_erase.mpr ⟨ht,nt⟩) yes))
          exact ⟨List.forall_mem_cons.mpr ⟨ts,recu.1⟩,Nat.succ_le_succ recu.2.1,recu.2.2⟩
        next no =>
          have recu := ih (subset_erase.mpr ⟨sub,ia⟩) ts (by omega) no
            (fun t ht => need t (ht.trans (erase_subset _ _)))
          exact ⟨List.forall_mem_cons.mpr ⟨ts,recu.1⟩,Nat.succ_le_succ recu.2.1,recu.2.2⟩

def join (l : Log) (z : Result) : Result := (l ++ z.1,z.2)

def starLog (B U : Panel) := (U.sort (· ≤ ·)).map fun i => insert i B

def starSearch (s B : Panel) (f : Test) (r : ℕ) : ℕ → Panel → Result
  | 0, _ => ([],none)
  | n+1, U =>
    let u := starLog B U
    if s \ B ⊆ U then
      push s (if f s then ([],none) else
        let z := reduce f r (s.card-1) ∅ s
        join z.1 (scan s f (n-(s.card-1)) r u (some z.2)))
    else
      let i := first ((s \ B) \ U)
      let a := insert i B
      push a (if f a then starSearch s B f r n (insert i U)
        else scan s f n r u (some a))

set_option maxHeartbeats 900000 in
theorem starSpec (v : Valid s r (prop f)) (hr : 2 ≤ r) (mid : 2*r ≤ s.card)
    (B : Panel) (bs : B ⊆ s) (sz : B.card = r) (n : ℕ) (U : Panel)
    (us : U ⊆ s \ B) (ok : ∀ i ∈ U, prop f (insert i B))
    (room : s.card.choose r < n + U.card) : Good s f n (starSearch s B f r n U) := by
  induction n generalizing U with
  | zero =>
    have := card_le_card us
    rw [card_sdiff bs,sz] at this
    have le := paid bs sz us (down (starLog B U)) (fun _ h i hi =>
      h.2 _ (List.mem_map.mpr ⟨i,(mem_sort _).mpr hi,rfl⟩))
    have := Nat.mul_le_mul_left U.card hr
    omega
  | succ n ih =>
    let u := starLog B U
    have h : history u (prop f) := by
      refine ⟨v.1,?_⟩
      intro t ht
      obtain ⟨i,m,rfl⟩ := List.mem_map.mp ht
      exact ok i ((mem_sort _).mp m)
    have cost := paid bs sz us (down u) (fun _ g i hi =>
      g.2 _ (List.mem_map.mpr ⟨i,(mem_sort _).mpr hi,rfl⟩))
    have enough : U.card*2 ≤ U.card*r := Nat.mul_le_mul_left _ hr
    simp only [starSearch]
    split
    next all =>
      have eq := card_le_card all
      rw [card_sdiff bs,sz] at eq
      rw [if_pos (card_pos.mp (by omega : 0 < U.card))] at cost
      have prod := Nat.mul_le_mul_right (r-2) (show 2 ≤ U.card by omega)
      have bound : U.card+r-2+U.card ≤ U.card*r := by
        rw [Nat.mul_sub_left_distrib, Nat.mul_sub_left_distrib] at prod
        omega
      apply paidStep (Subset.refl _)
      split
      next yes => exact ⟨by simp,Nat.zero_le _,yes⟩
      next no =>
        obtain ⟨legal',len,sub,bad,small⟩ := reduceSpec v (s.card-1) (empty_subset s)
          (Subset.refl _) (by simp; omega) no (fun _ _ _ => empty_subset _)
        have tail := scanSpec (n-(s.card-1)) r (some (reduce f r (s.card-1) ∅ s).2)
          h (by omega) (by omega) (Or.inl mid) (by omega)
          (fun safe => ⟨sub,bad,fun t st l => safe t st (by omega)⟩)
        exact ⟨List.forall_mem_append.mpr ⟨legal',tail.1⟩,by
          simp only [join,List.length_append]; exact (Nat.add_le_add len tail.2.1).trans (by omega),tail.2.2⟩
    next missing =>
      have ne : ((s \ B) \ U).Nonempty := sdiff_nonempty.mpr missing
      obtain ⟨hi,iu⟩ := mem_sdiff.mp (firstMem ne)
      obtain ⟨isub,ib⟩ := mem_sdiff.mp hi
      have sub := insert_subset isub bs
      apply paidStep sub
      split
      next yes =>
        apply ih _ (insert_subset hi us) _ (by rw [card_insert_of_not_mem iu]; omega)
        intro j hj
        exact (mem_insert.mp hj).elim (fun e => e.symm ▸ yes) (ok j)
      next no =>
        apply scanSpec _ _ _ h (by omega) (by omega) (Or.inl mid) (by omega)
        have := card_insert_of_not_mem ib
        exact fun safe => ⟨sub,no,fun t st l => safe t st (by omega)⟩


def sweep (s : Panel) (f : Test) (h : ℕ) : ℕ → ℕ → Log → Option Panel → Result
  | 0, _, _, best => ([],best)
  | n+1, j, u, best =>
    match pick s j u with
    | none => ([],best)
    | some a => push a (if f a then sweep s f h n j (a::u) best
        else if j = h then scan s f n (h-1) u (some a)
        else sweep s f h n (j-1) u (some a))

set_option maxHeartbeats 850000 in
theorem sweepCredit {P : Panel} {h : ℕ} {color : Panel → Panel}
    (chain : Chains s P h s.card color) (mid : 2*h ≤ s.card+1) (pos : 0 < h)
    (n j : ℕ) (C : Family) (best : Option Panel) (g : history u (prop f))
    (passed : P ∈ u) (tr : track s (history u) h j color C)
    (le : h ≤ j) (size : j ≤ s.card) (credit : ℕ) (one : credit ≤ 1)
    (room : credit = 0 ∨ (P ⊆ s ∧ h ≤ P.card)) (cost : C.card + (j+1-h) ≤ n+credit)
    (fin : Safe s j (prop f) → Solves s (prop f) best) :
    Good s f n (sweep s f h n j u best) := by
  induction n generalizing j C u best with
  | zero =>
    have empty : C = ∅ := card_eq_zero.mp (by omega)
    have z : live s (history u) j = ∅ := by
      by_contra no
      obtain ⟨a,ma⟩ := nonempty_iff_ne_empty.mpr no
      obtain ⟨sa,sz,bad⟩ := VSA.Width.mem.mp ma
      exact not_mem_empty _ (empty ▸ tr a sa (by omega) sz.le bad)
    exact ⟨by simp [sweep],le_rfl,fin (clear (down u) size z _ g)⟩
  | succ n ih =>
    rw [sweep]
    cases e : pick s j u with
    | none => exact ⟨by simp, Nat.zero_le _,fin (clear (down u) size (absent e) _ g)⟩
    | some a =>
      have m := picked e
      obtain ⟨sa,sz,avoid⟩ := active.mp m
      have na := avoid P passed
      have fc := tr a sa (by omega) sz.le (VSA.Width.mem.mp m).2.2
      apply paidStep sa
      split
      next yes =>
        apply ih j (C.erase (color a)) best (saved g yes) (List.mem_cons_of_mem _ passed)
          _ le size (by rw [card_erase_of_mem fc]; have := card_pos.mpr ⟨_,fc⟩; omega) fin
        rintro b bs l r ⟨q,hq,bad⟩
        have prev : history u q := ⟨hq.1,fun t ht => hq.2 t (List.mem_cons_of_mem _ ht)⟩
        have nb : ¬b ⊆ P := fun t => bad (hq.1 _ _ t (prev.2 _ passed))
        refine mem_erase.mpr ⟨?_,tr b bs l r ⟨q,prev,bad⟩⟩
        intro eq
        exact bad (hq.1 _ _ (chain.2 b bs nb l a sa na (by omega) (by omega) eq)
          (hq.2 _ (by simp)))
      next no =>
        split
        next eq =>
          subst j
          have inj : Set.InjOn color (live s (history u) h) := by
            intro b hb d hd t
            obtain ⟨bs,be,bq⟩ := active.mp hb
            obtain ⟨ds,de,dq⟩ := active.mp hd
            exact eq_of_subset_of_card_le
              (chain.2 b bs (bq _ passed) be.ge d ds (dq _ passed) (by omega)
                (by omega) t) (by omega)
          have cap : (live s (history u) h).card ≤ C.card := by
            rw [← card_image_of_injOn inj]
            apply card_le_card
            intro y hy
            obtain ⟨b,hb,rfl⟩ := mem_image.mp hy
            obtain ⟨bs,be,bad⟩ := VSA.Width.mem.mp hb
            exact tr b bs be.ge (by omega) bad
          have small := weak (down u) (by omega : 2*(h-1)+1 ≤ s.card)
          rw [Nat.sub_add_cancel pos] at small
          have enough : (live s (history u) (h-1)).card ≤ n := by
            rcases room with z|⟨subP,hP⟩
            · omega
            obtain ⟨t,ts,te⟩ := exists_subset_card_eq hP
            have m' : a ∈ live s (history u) (h-1+1) := by rw [Nat.sub_add_cancel pos,← eq]; exact m
            have lt := strict (down u) (by omega : 2*(h-1)+1 ≤ s.card) ⟨a,m'⟩
              (Or.inr ⟨t,mem_powersetCard.mpr ⟨ts.trans subP,by omega⟩,
                fun k => (active.mp k).2.2 P passed ts⟩)
            rw [Nat.sub_add_cancel pos] at lt
            omega
          exact scanSpec _ _ _ g (by omega) (by omega) (Or.inl (by omega))
            (by omega) fun safe => ⟨sa,no,fun t st l => safe t st (by omega)⟩
        next ne =>
          exact ih (j-1) C _ g passed (fun t st l r => tr t st l (by omega))
            (by omega) (by omega) (by omega) fun safe =>
              ⟨sa,no,fun t st l => safe t st (by omega)⟩

theorem sweepSpec {P : Panel} {h : ℕ} {color : Panel → Panel}
    (chain : Chains s P h s.card color) (mid : 2*h ≤ s.card+1) (pos : 0 < h)
    (n j : ℕ) (C : Family) (best : Option Panel) (g : history u (prop f))
    (passed : P ∈ u) (tr : track s (history u) h j color C)
    (le : h ≤ j) (size : j ≤ s.card) (cost : C.card + (j+1-h) ≤ n)
    (fin : Safe s j (prop f) → Solves s (prop f) best) :
    Good s f n (sweep s f h n j u best) := by
  exact sweepCredit chain mid pos n j C best g passed tr le size 0 (by decide) (Or.inl rfl) cost fin

theorem startSweep (v : Valid s r (prop f)) (sub : a ⊆ s) (sz : a.card = j+1)
    (mid : s.card ≤ 2*j) (mid' : 2*j ≤ s.card+1) (pos : 0 < j) (yes : f a = true)
    (room : s.card.choose j + s.card ≤ n+2*j) :
    Good s f n (sweep s f j n s.card [a] none) := by
  obtain ⟨c,ch⟩ := chains a j mid pos s.card (by have := card_le_card sub; omega)
  have := outsideCount sub sz
  have hs := card_le_card sub
  apply sweepSpec ch mid' pos n _ (outside s a j) none (saved (u := []) ⟨v.1,by simp⟩ yes)
    (by simp) _ (by omega) le_rfl (by omega) (fun safe => safe s (Subset.refl _) le_rfl)
  rintro t st l r' ⟨q,g,bad⟩
  exact ch.1 t st (fun e => bad (g.1 _ _ e (g.2 _ (by simp)))) l r'

def highSearch (s : Panel) (f : Test) :=
  let d := s.card/2
  let k := s.card.choose d
  let t := takeSet s (d+1)
  push t (if f t then
    if s.card = 2*d then sweep s f d k s.card [t] none else
    let a := takeSet s (d+2)
    push a (if f a then sweep s f (d+1) (k-1) s.card [a] none
            else scan s f (k-1) (d+1) [t] (some a))
    else scan s f k d [] (some t))

theorem highSpec (v : Valid s r (prop f)) (big : 2 ≤ s.card) :
    Good s f (s.card.choose (s.card/2)+1) (highSearch s f) := by
  classical
  let d := s.card/2
  let t := takeSet s (d+1)
  obtain ⟨st,sz⟩ := takeSpec (by omega : d+1 ≤ s.card)
  change t.card = d+1 at sz
  have g : history [] (prop f) := ⟨v.1,by simp⟩
  unfold highSearch
  apply paidStep st
  split
  next yes =>
    split
    next even => exact startSweep v st sz (by omega) (by omega) (by omega) yes (by omega)
    next odd =>
      have sym : s.card.choose (d+1) = s.card.choose d := by
        rw [show d+1 = s.card-d by omega,Nat.choose_symm (by omega)]
      obtain ⟨sa,eq⟩ := takeSpec (by omega : d+2 ≤ s.card)
      have nz := Nat.choose_pos (by omega : d ≤ s.card)
      refine more (paidStep (n := s.card.choose d - 1) sa ?_) (by change s.card.choose d - 1 + 1 ≤ s.card.choose d; omega)
      split
      next pass => exact startSweep (j := d+1) v sa eq (by omega) (by omega) (by omega) pass (by omega)
      next no =>
        have miss : t ∉ live s (history [t]) (d+1) := fun h =>
          (active.mp h).2.2 t (by simp) (Subset.refl _)
        have am : t ∈ s.powersetCard (d+1) := mem_powersetCard.mpr ⟨st,sz⟩
        have lt := card_lt_card (show live s (history [t]) (d+1) ⊂ s.powersetCard (d+1)
          from ⟨filter_subset _ _,fun h => miss (h am)⟩)
        rw [card_powersetCard,sym] at lt
        exact scanSpec (s.card.choose d-1) (d+1) (some (takeSet s (d+2))) (u := [t]) (saved g yes) (by omega) (by omega) (Or.inr ⟨t,am,miss⟩)
          (by omega) fun safe => ⟨sa,no,fun x sx l => safe x sx (by omega)⟩
  next no =>
    exact scanSpec _ d (some t) g (by omega) (by omega) (Or.inl (by omega))
      ((card_le_card (filter_subset _ _)).trans (card_powersetCard _ _).le)
      fun safe => ⟨st,no,fun x sx l => safe x sx (by omega)⟩

def direct (s : Panel) (r : ℕ) (f : Test) : Result :=
  if s.card/2 ≤ r then highSearch s f else
    starSearch s (takeSet s r) f r (s.card.choose r+1) ∅

theorem directSpec (v : Valid s r (prop f)) (big : 2 ≤ s.card)
    (regime : 2 ≤ r ∨ s.card/2 ≤ r) :
    Good s f (width s.card r+1) (direct s r f) := by
  unfold direct width
  split
  next h => rw [min_eq_right h]; exact highSpec v big
  next h =>
    rw [min_eq_left (by omega : r ≤ s.card/2)]
    obtain ⟨sub,sz⟩ := takeSpec (by omega : r ≤ s.card)
    exact starSpec v (by omega) (by omega) _ sub sz _ _ (empty_subset _) (by simp) (by simp)
end VSA.Direct
#print axioms VSA.Direct.directSpec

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
  apply eq_empty_iff_forall_notMem.mpr
  intro t h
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

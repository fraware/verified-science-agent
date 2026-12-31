import Third
import Prefix

namespace VSA.Tickets
open VSA.Adaptive VSA.Width VSA.Search VSA.Direct VSA.Odd VSA.Mix Finset
variable {s x P X Y : Panel} {d r n : ℕ} {u : Log} {f : Test}

/-- The omitted panel affects the current layer only. It must never
be recorded as an actual pass when descending to a smaller layer. -/
def trim (s : Panel) (f : Test) (d : ℕ) (x P : Panel) : ℕ → Log → Result
  | 0, _ => ([],some P)
  | n+1, u =>
    match pick s (d+1) (x::u) with
    | none => ([],some P)
    | some a => push a (if f a then trim s f d x P n (a::u)
        else Direct.scan s f n d u (some a))

def Paid (s : Panel) (n : ℕ) (z : Result) :=
  (∀ a ∈ z.1, a ⊆ s) ∧ z.1.length ≤ n

set_option maxHeartbeats 800000 in
theorem trimSpec (mx : x ∈ s.powersetCard (d+1)) (ps : P ⊆ s) (pe : P.card = d+1+1)
    (fail : ¬ prop f P) (mid : 2*d ≤ s.card) (n : ℕ) (g : history u (prop f))
    (cost : (live s (history (x::u)) (d+1)).card ≤ n)
    (space : ∀ l : Log, (∀ a ∈ u, a ∈ l) → (live s (history l) d).Nonempty →
      (live s (history l) d).card + 2 ≤ (live s (history l) (d+1)).card) :
    Paid s n (trim s f d x P n u) ∧
      (Solves s (prop f) (trim s f d x P n u).2 ∨ Solves s (prop f) (some x)) := by
  induction n generalizing u
  all_goals
    have inc : (live s (history u) (d+1)).card ≤
        (live s (history (x::u)) (d+1)).card + 1 := by
      apply le_trans _ (card_insert_le x _)
      apply card_le_card
      intro t ht
      obtain ⟨ts,te,m⟩ := active.mp ht
      by_cases e : t = x
      · exact mem_insert.mpr (Or.inl e)
      refine mem_insert_of_mem (active.mpr ⟨ts,te,?_⟩)
      intro a ha
      rcases List.mem_cons.mp ha with h|h
      · subst a
        exact fun sub => e (eq_of_subset_of_card_le sub (by rw [te,(mem_powersetCard.mp mx).2]))
      exact m a h
    have finish (z : live s (history (x::u)) (d+1) = ∅) :
        Solves s (prop f) (some P) ∨ Solves s (prop f) (some x) := by
      have empty : live s (history u) d = ∅ := by
        by_contra no
        have := space u (fun _ h => h) (nonempty_iff_ne_empty.mpr no)
        rw [z,card_empty] at inc
        omega
      have safe := clear (down u) (by omega : d ≤ s.card) empty _ g
      by_cases yes : prop f x
      · have hist : history (x::u) (prop f) := saved g yes
        have ok := clear (down (x::u)) (by have := card_le_card ps; omega : d+1 ≤ s.card) z _ hist
        exact Or.inl ⟨ps,fail,fun t st lt => ok t st (by omega)⟩
      exact Or.inr ⟨(mem_powersetCard.mp mx).1,yes,fun t st lt => safe t st
        (by rw [(mem_powersetCard.mp mx).2] at lt; omega)⟩
  case zero => exact ⟨⟨by simp [trim],le_rfl⟩,finish (card_eq_zero.mp (Nat.eq_zero_of_le_zero cost))⟩
  case succ n ih =>
    rw [trim]
    cases e : pick s (d+1) (x::u) with
    | none => exact ⟨⟨by simp,Nat.zero_le _⟩,finish (absent e)⟩
    | some a =>
      have m := picked e
      obtain ⟨sa,sz,_⟩ := active.mp m
      split
      next yes =>
        have perm : history (x::a::u) = history (a::x::u) := by
          funext q
          simp [history,and_left_comm]
        obtain ⟨paid,hit⟩ := ih (saved g yes) (by rw [perm]; have := drop m; omega)
          (fun l h => space l (fun t ht => h t (List.mem_cons_of_mem _ ht)))
        exact ⟨⟨by simpa [push] using And.intro sa paid.1,Nat.succ_le_succ paid.2⟩,hit⟩
      next no =>
        have bd : (live s (history u) d).card ≤ n := by
          rcases (live s (history u) d).eq_empty_or_nonempty with z|ne
          · simp [z]
          have := space u (fun _ h => h) ne
          omega
        have ok := scanSpec n d (some a) g (by omega) (by omega) (Or.inl mid)
          bd (fun safe => ⟨sa,no,fun t st lt => safe t st (by omega)⟩)
        have h := paidStep sa ok
        exact ⟨⟨h.1,h.2.1⟩,Or.inl h.2.2⟩

def reduced (s : Panel) (d : ℕ) (X P x Y : Panel) (f : Test) : Result :=
  let W := s.card.choose d
  push X (if f X then push P (if f P then Direct.sweep s f (d+1) (W-2) s.card [P] none
    else trim s f d Y P (W-2) [X])
    else trim s f (d-1) x X (W-1) [])

theorem passSpec (odd : s.card = 2*d+1) (ps : P ⊆ s) (pe : P.card = d+1+1)
    (v : Valid s r (prop f)) (yes : f P = true) :
    Good s f (s.card.choose d-2) (Direct.sweep s f (d+1) (s.card.choose d-2) s.card [P] none) := by
  obtain ⟨c,ch⟩ := chains (s := s) P (d+1) (by omega) (by omega) s.card (by omega)
  have := outsideCount ps pe
  have eq := symmetry odd
  apply sweepCredit ch (by omega) (by omega) _ _ (outside s P (d+1)) none
    (saved (u := []) ⟨v.1,by simp⟩ yes) (by simp) _ (by omega) le_rfl 1 le_rfl
    (Or.inr ⟨ps,by omega⟩) (by omega) (fun safe => safe s (Finset.Subset.refl _) le_rfl)
  rintro t st l r' ⟨q,g,bad⟩
  exact ch.1 t st (fun e => bad (g.1 _ _ e (g.2 _ (by simp)))) l r'

theorem addPaid {a : Panel} {z : Result} (sa : a ⊆ s) (h : Paid s n z) :
    Paid s (n+1) (push a z) :=
  ⟨by simpa [push] using And.intro sa h.1,Nat.succ_le_succ h.2⟩

set_option maxHeartbeats 900000 in
theorem reducedSpec (odd : s.card = 2*d+1) (pos : 2 ≤ d) (v : Valid s r (prop f))
    (mx : x ∈ s.powersetCard d) (mX : X ∈ s.powersetCard (d+1))
    (my : Y ∈ s.powersetCard (d+1)) (diff : Y ≠ X)
    (ps : P ⊆ s) (pe : P.card = d+1+1) :
    Paid s (s.card.choose d) (reduced s d X P x Y f) ∧
    (Solves s (prop f) (reduced s d X P x Y f).2 ∨ Solves s (prop f) (some x) ∨
      Solves s (prop f) (some Y)) := by
  obtain ⟨xs,xe⟩ := mem_powersetCard.mp mX
  have large := outsideCount ps pe
  have eq := symmetry odd
  have hist : history [] (prop f) := ⟨v.1,by simp⟩
  unfold reduced
  dsimp only
  split
  next yes =>
    have len : s.card.choose d-2+1+1 = s.card.choose d := by omega
    split
    next pass =>
      have h := paidStep xs (paidStep ps (passSpec odd ps pe v pass))
      rw [len] at h
      exact ⟨⟨h.1,h.2.1⟩,Or.inl h.2.2⟩
    next fail =>
      have miss (l : Log) (m : X ∈ l) : X ∉ live s (history l) (d+1) :=
        fun h => (active.mp h).2.2 X m (Finset.Subset.refl _)
      have cost : (live s (history [Y,X]) (d+1)).card ≤ s.card.choose d-2 := by
        apply le_trans (b := (((s.powersetCard (d+1)).erase X).erase Y).card)
        · apply card_le_card
          intro t ht
          exact mem_erase.mpr ⟨fun e => (active.mp ht).2.2 Y (by simp) (by rw [e]; exact Finset.Subset.refl _),
            mem_erase.mpr ⟨fun e => miss [Y,X] (by simp) (e ▸ ht),(mem_filter.mp ht).1⟩⟩
        rw [card_erase_of_mem (mem_erase.mpr ⟨diff,my⟩),card_erase_of_mem mX,card_powersetCard]
        omega
      obtain ⟨bd,g⟩ := trimSpec my ps pe fail (by omega) _ (saved hist yes) cost
        (fun l inc ne => proper odd pos (down l) ne ⟨X,mX,miss l (inc _ (by simp))⟩)
      have h := addPaid xs (addPaid ps bd)
      rw [len] at h
      exact ⟨h,g.imp_right Or.inr⟩
  next no =>
    obtain ⟨j,rfl⟩ := Nat.exists_eq_succ_of_ne_zero (show d ≠ 0 by omega)
    have cost : (live s (history [x]) (j+1)).card ≤ s.card.choose (j+1)-1 := by
      apply le_trans (b := ((s.powersetCard (j+1)).erase x).card)
      · apply card_le_card
        intro t ht
        exact mem_erase.mpr ⟨fun e => (active.mp ht).2.2 x (by simp) (by rw [e]; exact Finset.Subset.refl _),
          (mem_filter.mp ht).1⟩
      rw [card_erase_of_mem mx,card_powersetCard]
    obtain ⟨bd,g⟩ := trimSpec mx xs xe no (by omega) _ hist cost
      (fun l _ ne => VSA.Middle.twoSpare (down l) (by omega) (by omega) ne)
    have h := addPaid xs bd
    rw [Nat.sub_add_cancel (Nat.choose_pos (by omega : j+1 ≤ s.card))] at h
    exact ⟨h,g.imp_right Or.inl⟩
end VSA.Tickets
#print axioms VSA.Tickets.reducedSpec

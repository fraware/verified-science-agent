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
      apply le_trans _ (card_insert_le x (live s (history (x::u)) (d+1)))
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
      change Paid s (n+1) (push a (if f a then trim s f d x P n (a::u)
        else Direct.scan s f n d u (some a))) ∧
        (Solves s (prop f) (push a (if f a then trim s f d x P n (a::u)
          else Direct.scan s f n d u (some a))).2 ∨ Solves s (prop f) (some x))
      split
      next yes =>
        have perm : history (x::a::u) = history (a::x::u) := by
          funext q
          simp [history,and_left_comm,and_assoc,and_comm]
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
          exact mem_erase.mpr ⟨fun e => (active.mp ht).2.2 Y (by simp) (by rw [e]),
            mem_erase.mpr ⟨fun e => miss [Y,X] (by simp) (e ▸ ht),mem_powersetCard.mpr ⟨(active.mp ht).1,(active.mp ht).2.1⟩⟩⟩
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
        exact mem_erase.mpr ⟨fun e => (active.mp ht).2.2 x (by simp) (by rw [e]),
          mem_powersetCard.mpr ⟨(active.mp ht).1,(active.mp ht).2.1⟩⟩
      rw [card_erase_of_mem mx,card_powersetCard]
    obtain ⟨bd,g⟩ := trimSpec mx xs xe no (by omega) _ hist cost
      (fun l _ ne => VSA.Middle.twoSpare (down l) (by omega) (by omega) ne)
    have h := addPaid xs bd
    rw [Nat.sub_add_cancel (Nat.choose_pos (by omega : j+1 ≤ s.card))] at h
    exact ⟨h,g.imp_right Or.inl⟩
end VSA.Tickets
#print axioms VSA.Tickets.reducedSpec


namespace VSA.Tickets
open VSA.Adaptive VSA.Width VSA.Search VSA.Direct Finset

inductive Seed where
  | full | short | guessLow | guessHigh
  deriving DecidableEq, Repr

/-- Draw uniformly by position, retaining all repeated tickets. -/
def deck (a b : ℕ) : List Seed :=
  List.replicate (3*a-b) .full ++ List.replicate (b-a) .short ++
  List.replicate (b-a) .guessLow ++ List.replicate (b-a) .guessHigh

def runSeed (s : Panel) (r : ℕ) (f : Test) (seed : Seed) : Result :=
  let d := s.card/2
  let x := takeSet s d
  match seed with
  | .full => VSA.Prefix.search s r f
  | .short => reduced s d (takeSet s (d+1)) (takeSet s (d+2)) x (s \ x) f
  | .guessLow => ([],some x)
  | .guessHigh => ([],some (s \ x))

theorem total (a b : ℕ) (lo : b ≤ 3*a) (hi : a ≤ b) : (deck a b).length = 2*b := by
  simp [deck]
  omega

theorem payout (a b : ℕ) (f : Seed → ℕ) : ((deck a b).map f).sum =
    (3*a-b)*f .full + (b-a)*f .short + (b-a)*f .guessLow + (b-a)*f .guessHigh := by
  simp [deck,List.sum_replicate,add_assoc]

noncomputable def point (s : Panel) (f : Test) (z : Result) : ℕ := by
  classical
  exact if Solves s (prop f) z.2 then 1 else 0

set_option maxHeartbeats 800000 in
theorem runSpec {s : Panel} {d r : ℕ} {f : Test} (odd : s.card = 2*d+1)
    (pos : 2 ≤ d) (rank : d+1 ≤ r) (v : Valid s r (prop f))
    (a b : ℕ) (lo : b ≤ 3*a) (hi : a ≤ b) :
    (∀ i, Paid s (s.card.choose d+1) (runSeed s r f i)) ∧
    2*a ≤ ((deck a b).map fun i => point s f (runSeed s r f i)).sum ∧
    ((deck a b).map fun i => (runSeed s r f i).1.length).sum + b ≤
      (2*s.card.choose d+3)*a := by
  classical
  let x := takeSet s d
  let X := takeSet s (d+1)
  have mx := mem_powersetCard.mpr (takeSpec (by omega : d ≤ s.card))
  have mX := mem_powersetCard.mpr (takeSpec (by omega : d+1 ≤ s.card))
  have xs : x ⊆ s := (mem_powersetCard.mp mx).1
  have xe : x.card = d := (mem_powersetCard.mp mx).2
  have my : s \ x ∈ s.powersetCard (d+1) :=
    mem_powersetCard.mpr ⟨sdiff_subset,by rw [card_sdiff xs]; omega⟩
  have diff : s \ x ≠ X := by
    intro e
    obtain ⟨j,hj⟩ := card_pos.mp (by omega : 0 < x.card)
    have h : j ∈ X := List.mem_toFinset.mpr
      (List.take_subset_take_left _ (Nat.le_succ d) (List.mem_toFinset.mp hj))
    rw [← e] at h
    exact (mem_sdiff.mp h).2 hj
  obtain ⟨ps,pe⟩ := takeSpec (by omega : d+2 ≤ s.card)
  have red := reducedSpec odd pos v mx mX my diff ps pe
  have exactT := VSA.Prefix.searchSpec (by omega) (by omega) v
  rw [width,show min r (s.card/2) = d by omega] at exactT
  let T := runSeed s r f
  have full : Good s f (s.card.choose d+1) (T .full) := exactT
  have short : Paid s (s.card.choose d) (T .short) := by
    simp only [T,runSeed,show s.card/2 = d by omega]
    exact red.1
  have hits : Solves s (prop f) (T .short).2 ∨ Solves s (prop f) (T .guessLow).2 ∨
      Solves s (prop f) (T .guessHigh).2 := by
    simp only [T,runSeed,show s.card/2 = d by omega]
    exact red.2
  refine ⟨?_,?_,?_⟩
  · intro i
    cases i with
    | full => exact ⟨full.1,full.2.1⟩
    | short => exact ⟨short.1,short.2.trans (Nat.le_succ _)⟩
    | guessLow => exact ⟨by simp [runSeed],Nat.zero_le _⟩
    | guessHigh => exact ⟨by simp [runSeed],Nat.zero_le _⟩
  · rw [payout]
    change 2*a ≤ (3*a-b)*point s f (T .full) + (b-a)*point s f (T .short) +
      (b-a)*point s f (T .guessLow) + (b-a)*point s f (T .guessHigh)
    have one : point s f (T .full) = 1 := if_pos full.2.2
    rw [one,mul_one]
    rcases hits with h|h|h
    · rw [show point s f (T .short) = 1 from if_pos h,mul_one]; omega
    · rw [show point s f (T .guessLow) = 1 from if_pos h,mul_one]; omega
    rw [show point s f (T .guessHigh) = 1 from if_pos h,mul_one]; omega
  rw [payout]
  change (3*a-b)*(T .full).1.length + (b-a)*(T .short).1.length + (b-a)*0 + (b-a)*0 + b ≤ _
  rw [mul_zero,add_zero,add_zero]
  have z : (3*a-b)+(b-a) = 2*a := by omega
  have h := congrArg (fun t => t * s.card.choose d) z
  have lim := Nat.mul_le_mul_left (3*a-b) full.2.1
  have lim' := Nat.mul_le_mul_left (b-a) short.2
  have g : (3*a-b)+b = 3*a := by omega
  change ((3*a-b)+(b-a))*s.card.choose d = 2*a*s.card.choose d at h
  linarith

end VSA.Tickets
#print axioms VSA.Tickets.runSpec

open VSA.Tickets in
#guard (deck 1 3).length == 6 &&
  (deck 1 3).all fun i =>
    (runSeed (Finset.range 5) 3 (fun t => decide (t.card ≤ 2)) i).1.length ≤ 10

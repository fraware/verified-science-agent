import Trim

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
  simp [deck,List.sum_replicate]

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
  dsimp only at h
  linarith

end VSA.Tickets
#print axioms VSA.Tickets.runSpec

open VSA.Tickets in
#guard (deck 1 3).length == 6 &&
  (deck 1 3).all fun i =>
    (runSeed (Finset.range 5) 3 (fun t => decide (t.card ≤ 2)) i).1.length ≤ 10

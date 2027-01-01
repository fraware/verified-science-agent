import SevenSeed
import Break

namespace VSA.Pruned.Seven
open VSA.Risk

theorem breakpoint {r : ℕ} (rank : 4 ≤ r) (p : ℝ) (hi : p ≤ 1) :
    Expected ground r p ((35+3/2)*p-1/2) ↔ 1 ≤ 27*p := by
  constructor
  · intro h
    have n : ground.card = 7 := Finset.card_range _
    have w : ground.card.choose 3 = 35 := by rw [n]; decide
    have v : ground.card.choose (3-1) = 21 := by rw [n]; decide
    have a := VSA.Breakpoint.necessary (s := ground) (d := 3) (by omega) (by decide) rank p
    rw [w,v] at a
    norm_num at a h
    linarith [a h]
  · intro lo
    exact (upperInterval rank p _ lo hi).mpr le_rfl

end VSA.Pruned.Seven
#print axioms VSA.Pruned.Seven.breakpoint

import Odd
import Three
import Coupled

namespace VSA.Odd
open VSA.Adaptive VSA.Risk

/-- Exact minimax expected query cost in the odd high-rank regime. -/
theorem exactExpected {s : Panel} {d r : ℕ} (odd : s.card = 2*d+1)
    (pos : 0 < d) (rank : d+1 ≤ r) (p c : ℝ) (lo : 1 ≤ 2*p) (hi : p ≤ 1) :
    Expected s r p c ↔ ((s.card.choose d : ℝ)+3/2)*p-1/2 ≤ c :=
  by
    refine ⟨lower odd pos rank p c,fun h => ?_⟩
    by_cases large : 2 ≤ d
    · exact upper odd large rank p c lo hi h
    have size : s.card = 3 := by omega
    rw [size,show d = 1 by omega,show Nat.choose 3 1 = 3 by decide] at h
    push_cast at h
    exact three size (by omega) p c (by linarith) hi (by linarith)

theorem exactThree {s : Panel} {r : ℕ} (size : s.card = 3) (rank : 2 ≤ r)
    (p c : ℝ) (lo : 1 ≤ 9*p) (hi : p ≤ 1) :
    Expected s r p c ↔ (9*p-1)/2 ≤ c := by
  refine ⟨fun h => ?_,three size rank p c lo hi⟩
  have b := lower (d := 1) (by omega : s.card = 2*1+1) (by decide) rank p c h
  rw [size,show Nat.choose 3 1 = 3 by decide] at b
  push_cast at b
  linarith

end VSA.Odd
#print axioms VSA.Odd.exactExpected
#print axioms VSA.Odd.exactThree

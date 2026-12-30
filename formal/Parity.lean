import Odd
import Coupled

namespace VSA.Odd
open VSA.Adaptive VSA.Risk

/-- Exact minimax expected query cost in the odd high-rank regime. -/
theorem exactExpected {s : Panel} {d r : ℕ} (odd : s.card = 2*d+1)
    (pos : 2 ≤ d) (rank : d+1 ≤ r) (p c : ℝ) (lo : 1 ≤ 2*p) (hi : p ≤ 1) :
    Expected s r p c ↔ ((s.card.choose d : ℝ)+3/2)*p-1/2 ≤ c :=
  ⟨lower odd (by omega) rank p c,upper odd pos rank p c lo hi⟩

end VSA.Odd
#print axioms VSA.Odd.exactExpected

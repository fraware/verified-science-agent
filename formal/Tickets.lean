import Trim

namespace VSA.Tickets
open VSA.Adaptive VSA.Search VSA.Direct

/-- An external uniform integer in [0,2b) selects a seed without rounding.
Impossible indices are excluded by the type. -/
def draw (a b : ℕ) (lo : b ≤ 3*a) (hi : a ≤ b) (i : Fin (2*b)) : Seed :=
  (deck a b).get ⟨i.val,by rw [total a b lo hi]; exact i.isLt⟩

def execute (s : Panel) (r : ℕ) (f : Test) (a b : ℕ)
    (lo : b ≤ 3*a) (hi : a ≤ b) (i : Fin (2*b)) : Result :=
  runSeed s r f (draw a b lo hi i)

theorem legalDraw {s : Panel} {d r : ℕ} {f : Test} (odd : s.card = 2*d+1)
    (pos : 2 ≤ d) (rank : d+1 ≤ r) (v : Valid s r (prop f))
    (a b : ℕ) (lo : b ≤ 3*a) (hi : a ≤ b) (i : Fin (2*b)) :
    Paid s (s.card.choose d+1) (execute s r f a b lo hi i) :=
  (runSpec odd pos rank v a b lo hi).1 _

-- The two omitted witnesses must be returned by their respective guesses.
#guard (execute (Finset.range 5) 3 (fun _ => true) 1 3 (by decide) (by decide) ⟨2,by decide⟩).2 ==
  some {0,1}
#guard (execute (Finset.range 5) 3 (fun _ => true) 1 3 (by decide) (by decide) ⟨4,by decide⟩).2 ==
  some {2,3,4}
#guard (execute (Finset.range 5) 3 (fun _ => true) 1 3 (by decide) (by decide) ⟨0,by decide⟩).2 ==
  none
#guard (execute (Finset.range 5) 3 (fun _ => false) 1 3 (by decide) (by decide) ⟨0,by decide⟩).2 ==
  some ∅

end VSA.Tickets
#print axioms VSA.Tickets.legalDraw

import UniformDeck

namespace VSA.Deck.K5
open VSA.Adaptive Finset

def tickets : List Ticket := [
  ⟨(.ask {0,2,4} (.ask {1,2,3,4} (.ask {0,1,2,3,4} (.leaf none) (.ask {0,1,2,3} (.ask {0,1,3,4} (.leaf (some {0,1,2,3,4})) (.leaf (some {0,1,3,4}))) (.leaf (some {0,1,2,3})))) (.ask {1,2,3} (.ask {1,2,4} (.ask {1,3,4} (.leaf (some {1,2,3,4})) (.leaf (some {1,3,4}))) (.leaf (some {1,2,4}))) (.ask {1,3} (.leaf (some {1,2,3})) (.leaf (some {1,3}))))) (.ask {0,2} (.ask {0,4} (.ask {1,3} (.ask {2,4} (.leaf (some {0,2,4})) (.leaf (some {2,4}))) (.leaf (some {1,3}))) (.ask {4} (.leaf (some {0,4})) (.leaf (some {4})))) (.ask {0} (.ask {2} (.ask {4} (.leaf (some {0,2})) (.leaf (some {4}))) (.leaf (some {2}))) (.ask ∅ (.leaf (some {0})) (.leaf (some ∅)))))), [(∅, none), ({0}, none), ({2}, none), ({4}, none), ({0,2}, none), ({1,3}, none), ({0,4}, none), ({2,4}, none), ({0,2,4}, none), ({1,2,3}, none), ({1,2,4}, none), ({1,3,4}, none), ({1,2,3,4}, none), ({0,1,2,3}, none), ({0,1,3,4}, none), ({0,1,2,3,4}, none)]⟩,
  ⟨(.ask {0,1,4} (.ask {0,2,3,4} (.ask {0,1,2,3,4} (.leaf none) (.ask {0,1,2,3} (.ask {1,2,3,4} (.leaf (some {0,1,2,3,4})) (.leaf (some {1,2,3,4}))) (.leaf (some {0,1,2,3})))) (.ask {0,2,3} (.ask {0,3,4} (.ask {2,3,4} (.leaf (some {0,2,3,4})) (.leaf (some {2,3,4}))) (.leaf (some {0,3,4}))) (.ask {2,3} (.leaf (some {0,2,3})) (.leaf (some {2,3}))))) (.ask {0,1} (.ask {1,4} (.ask {2,3} (.ask {0,4} (.leaf (some {0,1,4})) (.leaf (some {0,4}))) (.leaf (some {2,3}))) (.ask {4} (.leaf (some {1,4})) (.leaf (some {4})))) (.ask {1} (.ask {0} (.ask {4} (.leaf (some {0,1})) (.leaf (some {4}))) (.leaf (some {0}))) (.ask ∅ (.leaf (some {1})) (.leaf (some ∅)))))), [(∅, none), ({1}, none), ({0}, none), ({4}, none), ({0,1}, none), ({2,3}, none), ({1,4}, none), ({0,4}, none), ({0,1,4}, none), ({0,2,3}, none), ({0,3,4}, none), ({2,3,4}, none), ({0,2,3,4}, none), ({0,1,2,3}, none), ({1,2,3,4}, none), ({0,1,2,3,4}, none)]⟩,
  ⟨(.ask {0,1,3} (.ask {0,1,2,4} (.ask {0,1,2,3,4} (.leaf none) (.ask {0,2,3,4} (.ask {1,2,3,4} (.leaf (some {0,1,2,3,4})) (.leaf (some {1,2,3,4}))) (.leaf (some {0,2,3,4})))) (.ask {0,2,4} (.ask {0,1,4} (.ask {1,2,4} (.leaf (some {0,1,2,4})) (.leaf (some {1,2,4}))) (.leaf (some {0,1,4}))) (.ask {2,4} (.leaf (some {0,2,4})) (.leaf (some {2,4}))))) (.ask {0,3} (.ask {1,3} (.ask {2,4} (.ask {0,1} (.leaf (some {0,1,3})) (.leaf (some {0,1}))) (.leaf (some {2,4}))) (.ask {1} (.leaf (some {1,3})) (.leaf (some {1})))) (.ask {3} (.ask {0} (.ask {1} (.leaf (some {0,3})) (.leaf (some {1}))) (.leaf (some {0}))) (.ask ∅ (.leaf (some {3})) (.leaf (some ∅)))))), [(∅, none), ({3}, none), ({0}, none), ({1}, none), ({0,3}, none), ({2,4}, none), ({1,3}, none), ({0,1}, none), ({0,1,3}, none), ({0,2,4}, none), ({0,1,4}, none), ({1,2,4}, none), ({0,1,2,4}, none), ({0,2,3,4}, none), ({1,2,3,4}, none), ({0,1,2,3,4}, none)]⟩,
  ⟨(.ask {2,3,4} (.ask {0,1,2,3} (.ask {0,1,2,3,4} (.leaf none) (.ask {0,1,2,4} (.ask {0,1,3,4} (.leaf (some {0,1,2,3,4})) (.leaf (some {0,1,3,4}))) (.leaf (some {0,1,2,4})))) (.ask {0,1,2} (.ask {1,2,3} (.ask {0,1,3} (.leaf (some {0,1,2,3})) (.leaf (some {0,1,3}))) (.leaf (some {1,2,3}))) (.ask {0,1} (.leaf (some {0,1,2})) (.leaf (some {0,1}))))) (.ask {2,4} (.ask {3,4} (.ask {0,1} (.ask {2,3} (.leaf (some {2,3,4})) (.leaf (some {2,3}))) (.leaf (some {0,1}))) (.ask {3} (.leaf (some {3,4})) (.leaf (some {3})))) (.ask {4} (.ask {2} (.ask {3} (.leaf (some {2,4})) (.leaf (some {3}))) (.leaf (some {2}))) (.ask ∅ (.leaf (some {4})) (.leaf (some ∅)))))), [(∅, none), ({4}, none), ({2}, none), ({3}, none), ({2,4}, none), ({0,1}, none), ({3,4}, none), ({2,3}, none), ({2,3,4}, none), ({0,1,2}, none), ({1,2,3}, none), ({0,1,3}, none), ({0,1,2,3}, none), ({0,1,2,4}, none), ({0,1,3,4}, none), ({0,1,2,3,4}, none)]⟩,
  ⟨(.ask {0,1,2} (.ask {1,2,3,4} (.ask {0,1,3,4} (.ask {0,1,2,3} (.ask {0,1,2,4} (.leaf (some {0,2,3,4})) (.leaf (some {0,1,2,4}))) (.leaf (some {0,1,2,3}))) (.leaf (some {0,1,3,4}))) (.ask {1,3,4} (.ask {1,2,3} (.ask {1,2,4} (.leaf (some {2,3,4})) (.leaf (some {1,2,4}))) (.leaf (some {1,2,3}))) (.ask {3,4} (.leaf (some {1,3,4})) (.leaf (some {3,4}))))) (.ask {0,1} (.ask {0,2} (.ask {3,4} (.ask {1,2} (.leaf (some {0,1,2})) (.leaf (some {1,2}))) (.leaf (some {3,4}))) (.ask {2} (.leaf (some {0,2})) (.leaf (some {2})))) (.ask {0} (.ask {1} (.ask {2} (.leaf (some {0,1})) (.leaf (some {2}))) (.leaf (some {1}))) (.ask ∅ (.leaf (some {0})) (.leaf (some ∅)))))), [(∅, none), ({0}, none), ({1}, none), ({2}, none), ({0,1}, none), ({3,4}, none), ({0,2}, none), ({1,2}, none), ({0,1,2}, none), ({1,3,4}, none), ({1,2,3}, none), ({1,2,4}, none), ({2,3,4}, none), ({0,1,3,4}, some {1,2,3,4}), ({0,1,2,3}, some {1,2,3,4}), ({0,1,2,4}, some {1,2,3,4}), ({0,2,3,4}, some {1,2,3,4})]⟩,
  ⟨(.ask {1,3,4} (.ask {0,1,2,3} (.ask {0,2,3,4} (.ask {1,2,3,4} (.ask {0,1,3,4} (.leaf (some {0,1,2,4})) (.leaf (some {0,1,3,4}))) (.leaf (some {1,2,3,4}))) (.leaf (some {0,2,3,4}))) (.ask {0,1,2} (.ask {0,2,3} (.ask {1,2,3} (.leaf (some {0,1,3})) (.leaf (some {1,2,3}))) (.leaf (some {0,2,3}))) (.ask {0,2} (.ask {1,2} (.leaf (some {0,1,2})) (.leaf (some {1,2}))) (.ask {2} (.leaf (some {0,2})) (.leaf (some {2})))))) (.ask {1,3} (.ask {0,2} (.ask {3,4} (.ask {1,4} (.leaf (some {1,2})) (.leaf (some {1,4}))) (.leaf (some {3,4}))) (.ask {2} (.leaf (some {0,2})) (.leaf (some {2})))) (.ask {3} (.ask {2} (.ask {1} (.leaf (some {1,3})) (.leaf (some {1}))) (.leaf (some {2}))) (.ask ∅ (.leaf (some {3})) (.leaf (some ∅)))))), [(∅, none), ({3}, none), ({2}, none), ({1}, none), ({3,4}, none), ({0,2}, none), ({1,4}, none), ({1,3}, none), ({1,2}, none), ({0,2,3}, some {1,3,4}), ({1,2,3}, some {1,3,4}), ({0,1,3}, some {1,3,4}), ({0,1,2}, some {1,3,4}), ({0,2,3,4}, some {0,1,2,3}), ({1,2,3,4}, some {0,1,2,3}), ({0,1,3,4}, some {0,1,2,3}), ({0,1,2,4}, some {0,1,2,3})]⟩,
  ⟨(.ask {1,2,4} (.ask {0,3,4} (.ask {1,3,4} (.ask {0,2,4} (.ask {2,3,4} (.leaf (some {0,2,3})) (.leaf (some {2,3,4}))) (.leaf (some {0,2,4}))) (.leaf (some {1,3,4}))) (.ask {3,4} (.ask {0,3} (.leaf (some {0,3,4})) (.leaf (some {0,3}))) (.ask {3} (.leaf (some {3,4})) (.leaf (some {3}))))) (.ask {3,4} (.ask {1,2} (.ask {1,4} (.ask {0,3} (.leaf (some {2,4})) (.leaf (some {0,3}))) (.leaf (some {1,4}))) (.ask {2} (.leaf (some {1,2})) (.leaf (some {2})))) (.ask {4} (.ask {3} (.ask {2} (.leaf (some {3,4})) (.leaf (some {2}))) (.leaf (some {3}))) (.ask ∅ (.leaf (some {4})) (.leaf (some ∅)))))), [(∅, none), ({4}, none), ({3}, none), ({2}, none), ({1,4}, none), ({3,4}, none), ({0,3}, none), ({1,2}, none), ({2,4}, none), ({1,3,4}, some {1,2,4}), ({0,3,4}, some {1,2,4}), ({0,2,4}, some {1,2,4}), ({2,3,4}, some {1,2,4}), ({0,2,3}, some {1,2,4})]⟩,
  ⟨(.ask {1,2,3} (.ask {0,3,4} (.ask {0,2,3} (.ask {1,3,4} (.ask {0,1,3} (.leaf (some {0,1,4})) (.leaf (some {0,1,3}))) (.leaf (some {1,3,4}))) (.leaf (some {0,2,3}))) (.ask {0,3} (.ask {0,4} (.leaf (some {0,3,4})) (.leaf (some {0,4}))) (.ask {0} (.leaf (some {0,3})) (.leaf (some {0}))))) (.ask {0,3} (.ask {1,2} (.ask {2,3} (.ask {0,4} (.leaf (some {1,3})) (.leaf (some {0,4}))) (.leaf (some {2,3}))) (.ask {1} (.leaf (some {1,2})) (.leaf (some {1})))) (.ask {3} (.ask {0} (.ask {1} (.leaf (some {0,3})) (.leaf (some {1}))) (.leaf (some {0}))) (.ask ∅ (.leaf (some {3})) (.leaf (some ∅)))))), [(∅, none), ({3}, none), ({0}, none), ({1}, none), ({2,3}, none), ({0,3}, none), ({0,4}, none), ({1,2}, none), ({1,3}, none), ({0,2,3}, some {1,2,3}), ({0,3,4}, some {1,2,3}), ({1,3,4}, some {1,2,3}), ({0,1,3}, some {1,2,3}), ({0,1,4}, some {1,2,3})]⟩,
  ⟨(.ask {0,2,3} (.ask {0,1,4} (.ask {0,3,4} (.ask {0,1,2} (.ask {0,2,4} (.leaf (some {1,2,4})) (.leaf (some {0,2,4}))) (.leaf (some {0,1,2}))) (.leaf (some {0,3,4}))) (.ask {0,4} (.ask {1,4} (.leaf (some {0,1,4})) (.leaf (some {1,4}))) (.ask {4} (.leaf (some {0,4})) (.leaf (some {4}))))) (.ask {0,4} (.ask {2,3} (.ask {0,3} (.ask {1,4} (.leaf (some {0,2})) (.leaf (some {1,4}))) (.leaf (some {0,3}))) (.ask {2} (.leaf (some {2,3})) (.leaf (some {2})))) (.ask {0} (.ask {4} (.ask {2} (.leaf (some {0,4})) (.leaf (some {2}))) (.leaf (some {4}))) (.ask ∅ (.leaf (some {0})) (.leaf (some ∅)))))), [(∅, none), ({0}, none), ({4}, none), ({2}, none), ({0,3}, none), ({0,4}, none), ({1,4}, none), ({2,3}, none), ({0,2}, none), ({0,3,4}, some {0,2,3}), ({0,1,4}, some {0,2,3}), ({0,1,2}, some {0,2,3}), ({0,2,4}, some {0,2,3}), ({1,2,4}, some {0,2,3})]⟩]
def casesList : List (Panel × Audit) := [
  (∅, .done),
  ({0}, .done),
  ({1}, .done),
  ({0,1}, .done),
  ({2}, .done),
  ({0,2}, .done),
  ({1,2}, .done),
  ({0,1,2}, (.split {1,3,4} (.split {0,2,3} .done .done) (.split {1,2,4} .done .done))),
  ({3}, .done),
  ({0,3}, .done),
  ({1,3}, .done),
  ({0,1,3}, (.split {1,3,4} (.split {1,2,3} .done .done) .done)),
  ({2,3}, .done),
  ({0,2,3}, (.split {1,3,4} (.split {1,2,4} (.split {1,2,3} .done .done) .done) (.split {1,2,4} .done .done))),
  ({1,2,3}, (.split {1,3,4} .done (.split {1,2,4} .done .done))),
  ({0,1,2,3}, (.split {1,2,3,4} .done .done)),
  ({4}, .done),
  ({0,4}, .done),
  ({1,4}, .done),
  ({0,1,4}, (.split {1,2,3} (.split {0,2,3} .done (.split {1,3,4} .done .done)) .done)),
  ({2,4}, .done),
  ({0,2,4}, (.split {1,2,4} (.split {0,2,3} .done .done) (.split {0,2,3} .done .done))),
  ({1,2,4}, (.split {0,2,3} .done .done)),
  ({0,1,2,4}, (.split {1,2,3,4} (.split {0,1,2,3} .done .done) .done)),
  ({3,4}, .done),
  ({0,3,4}, (.split {1,2,4} (.split {1,2,3} (.split {0,2,3} .done (.split {1,3,4} .done .done)) .done) .done)),
  ({1,3,4}, (.split {1,2,4} (.split {1,2,3} .done .done) (.split {1,2,3} .done .done))),
  ({0,1,3,4}, (.split {1,2,3,4} (.split {0,1,2,3} .done .done) .done)),
  ({2,3,4}, (.split {1,2,4} .done .done)),
  ({0,2,3,4}, (.split {1,2,3,4} (.split {0,1,2,3} .done .done) (.split {0,1,2,3} .done .done))),
  ({1,2,3,4}, (.split {0,1,2,3} .done .done)),
  ({0,1,2,3,4}, .done)]

set_option maxHeartbeats 14000000
set_option maxRecDepth 8192

theorem certificate : verify (range 5) tickets 5 4 casesList = true := by
  decide +kernel

theorem optimal {r : ℕ} (rank : 4 ≤ r) (p : ℝ) :
    VSA.Middle.Capped (range 5) r 5 p ↔ 9*p ≤ 4 := by
  constructor
  · intro h
    have a := VSA.Band.obstruction (s := range 5) (d := 2) (by decide)
      (by decide) rank (k := 5) (by decide) p h
    have e : (5:ℕ).choose 2 = 10 := by decide
    have f : (5:ℕ).choose 4 = 5 := by decide
    norm_num [card_range,e,f] at a
    linarith
  intro b
  apply VSA.Deck.capped certificate
  have n : tickets.length = 9 := by decide +kernel
  rw [n]
  norm_num
  exact b

end VSA.Deck.K5
#print axioms VSA.Deck.K5.certificate
#print axioms VSA.Deck.K5.optimal

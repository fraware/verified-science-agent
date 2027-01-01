import MinimumDeck
import K4
import K5
import K6
import K24
import K27

namespace VSA.Deck
open VSA.Adaptive VSA.Middle Finset

namespace K4

/-- Uniform draw on the smallest possible number of tickets. -/
def draw (i : Fin 23) (f : Panel → Bool) := run tickets i f

theorem size {r : ℕ} (rank : 4 ≤ r) :
    Uniform (range 5) r 4 23 (8/23) ∧
    ∀ m, Uniform (range 5) r 4 m (8/23) → 23 ∣ m := by
  constructor
  · have g := realized (r := r) certificate
    have e : tickets.length = 23 := by decide +kernel
    rw [e] at g
    norm_num at g ⊢
    exact g
  intro m u
  apply multiple (a := 8) (b := 23) (by decide) (by decide)
    (s := range 5) (r := r) (k := 4)
  · norm_num
    exact u
  intro t cap
  norm_num
  exact (optimal rank t).mp cap

end K4

namespace K5

/-- Uniform draw on the smallest possible number of tickets. -/
def draw (i : Fin 9) (f : Panel → Bool) := run tickets i f

theorem size {r : ℕ} (rank : 4 ≤ r) :
    Uniform (range 5) r 5 9 (4/9) ∧
    ∀ m, Uniform (range 5) r 5 m (4/9) → 9 ∣ m := by
  constructor
  · have g := realized (r := r) certificate
    have e : tickets.length = 9 := by decide +kernel
    rw [e] at g
    norm_num at g ⊢
    exact g
  intro m u
  apply multiple (a := 4) (b := 9) (by decide) (by decide)
    (s := range 5) (r := r) (k := 5)
  · norm_num
    exact u
  intro t cap
  norm_num
  exact (optimal rank t).mp cap

end K5

namespace K6

/-- Uniform draw on the smallest possible number of tickets. -/
def draw (i : Fin 37) (f : Panel → Bool) := run tickets i f

theorem size {r : ℕ} (rank : 4 ≤ r) :
    Uniform (range 5) r 6 37 (20/37) ∧
    ∀ m, Uniform (range 5) r 6 m (20/37) → 37 ∣ m := by
  constructor
  · have g := realized (r := r) certificate
    have e : tickets.length = 37 := by decide +kernel
    rw [e] at g
    norm_num at g ⊢
    exact g
  intro m u
  apply multiple (a := 20) (b := 37) (by decide) (by decide)
    (s := range 5) (r := r) (k := 6)
  · norm_num
    exact u
  intro t cap
  norm_num
  exact (optimal rank t).mp cap

end K6

namespace K24

/-- Uniform draw on the smallest possible number of tickets. -/
def draw (i : Fin 3) (f : Panel → Bool) := run tickets i f

theorem size {r : ℕ} (rank : 4 ≤ r) :
    Uniform (range 7) r 24 3 (2/3) ∧
    ∀ m, Uniform (range 7) r 24 m (2/3) → 3 ∣ m := by
  constructor
  · have g := realized (r := r) certificate
    have e : tickets.length = 3 := by decide +kernel
    rw [e] at g
    norm_num at g ⊢
    exact g
  intro m u
  apply multiple (a := 2) (b := 3) (by decide) (by decide)
    (s := range 7) (r := r) (k := 24)
  · norm_num
    exact u
  intro t cap
  norm_num
  exact (optimal rank t).mp cap

end K24

namespace K27

/-- Uniform draw on the smallest possible number of tickets. -/
def draw (i : Fin 4) (f : Panel → Bool) := run tickets i f

theorem size {r : ℕ} (rank : 4 ≤ r) :
    Uniform (range 7) r 27 4 (3/4) ∧
    ∀ m, Uniform (range 7) r 27 m (3/4) → 4 ∣ m := by
  constructor
  · have g := realized (r := r) certificate
    have e : tickets.length = 4 := by decide +kernel
    rw [e] at g
    norm_num at g ⊢
    exact g
  intro m u
  apply multiple (a := 3) (b := 4) (by decide) (by decide)
    (s := range 7) (r := r) (k := 27)
  · norm_num
    exact u
  intro t cap
  norm_num
  exact (optimal rank t).mp cap

end K27

end VSA.Deck
#print axioms VSA.Deck.K4.size
#print axioms VSA.Deck.K5.size
#print axioms VSA.Deck.K6.size
#print axioms VSA.Deck.K24.size
#print axioms VSA.Deck.K27.size

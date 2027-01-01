import Runner
import MinimumDeck

namespace VSA.Frontier
open VSA.Adaptive VSA.Width VSA.Mix VSA.Risk VSA.Outcomes VSA.Deck VSA.Pruned Finset
noncomputable section
open Classical

variable {s : Panel} {d r n : ℕ}

/-- An observable specification. The index sampler is represented by its
    distribution. No assumption about a particular entropy source is made. -/
def Observed (s : Panel) (r : ℕ) (T : Fin n → Tree) (w : Fin n → ℝ) (p c : ℝ) :=
  ∀ q, Valid s r q → ∀ f : Panel → Bool, (∀ a ⊆ s, f a = true ↔ q a) →
    p ≤ (∑ i, w i * (if Solves s q (execute f (T i)).1 then (1:ℝ) else 0)) ∧
    (∑ i, w i * ((execute f (T i)).2 : ℝ)) ≤ c

theorem semantics (T : Fin n → Tree) (w : Fin n → ℝ) (p c : ℝ)
    (legalT : ∀ i, legal s (T i)) :
    Observed s r T w p c ↔ Success s r T w p ∧
      ∀ q, Valid s r q → (∑ i, w i * (queries q (T i) : ℝ)) ≤ c := by
  have same (q : Oracle) (f : Panel → Bool) (a : ∀ x ⊆ s, f x = true ↔ q x) (i : Fin n) :
      execute f (T i) = (play q (T i), queries q (T i)) :=
    Prod.ext (execution f q s a _ (legalT i)).1 (exactCalls f a _ (legalT i))
  constructor
  · intro h
    have both (q : Oracle) (v : Valid s r q) :
        p ≤ (∑ i, w i * score s q (T i)) ∧
        (∑ i, w i * (queries q (T i) : ℝ)) ≤ c := by
      let f : Panel → Bool := fun x => decide (q x)
      have a : ∀ x ⊆ s, f x = true ↔ q x := by simp [f]
      simpa only [same q f a,score] using h q v f a
    exact ⟨fun q v => (both q v).1,fun q v => (both q v).2⟩
  rintro ⟨hit,cost⟩ q v f a
  simpa only [same q f a,score] using And.intro (hit q v) (cost q v)

def Executable (s : Panel) (r : ℕ) (p c : ℝ) :=
  ∃ (m : ℕ) (T : Fin m → Tree) (w : Fin m → ℝ),
    (∀ i, legal s (T i)) ∧ (∀ i, 0 ≤ w i) ∧ (∑ i, w i) = 1 ∧ Observed s r T w p c

theorem expected (p c : ℝ) : Executable s r p c ↔ Expected s r p c := by
  constructor
  · rintro ⟨m,T,w,l,h,u,b⟩
    exact ⟨m,T,w,l,h,u,(semantics T w p c l).mp b⟩
  rintro ⟨m,T,w,l,h,u,b⟩
  exact ⟨m,T,w,l,h,u,(semantics T w p c l).mpr b⟩

/-- Universal obstruction, including when there is no known paid program. -/
theorem departure (odd : s.card = 2*d+1) (pos : 2 ≤ d) (rank : d+1 ≤ r)
    (p : ℝ) (attain : Executable s r p (((s.card.choose d : ℝ)+3/2)*p-1/2)) :
    1 ≤ (2*(s.card.choose d : ℝ)-2*(s.card.choose (d-1) : ℝ)-1)*p := by
  have h := VSA.Breakpoint.necessary odd pos rank p ((expected _ _).mp attain)
  linarith

/-- A single paid program of the stated size suffices for the entire interval.
    The existence of such a program is an explicit hypothesis. -/
theorem interval (odd : s.card = 2*d+1) (pos : 2 ≤ d) (rank : d+1 ≤ r)
    (H : Family) (nz : 0 < H.card)
    (eq : 2*(s.card.choose (d-1)+1) + H.card = 2*s.card.choose d)
    (plan : Win s (fun q => Valid s r q ∧ ∀ x ∈ H, ¬Solves s q (some x))
      (s.card.choose (d-1)+1+1))
    (p : ℝ) (hi : p ≤ 1) :
    Executable s r p (((s.card.choose d : ℝ)+3/2)*p-1/2) ↔
      1 ≤ ((H.card : ℝ)+1)*p := by
  constructor
  · intro a
    have e : 2*((s.card.choose (d-1) : ℝ)+1) + H.card = 2*(s.card.choose d : ℝ) := by
      exact_mod_cast eq
    have f : (H.card : ℝ)+1 = 2*(s.card.choose d : ℝ)-2*(s.card.choose (d-1) : ℝ)-1 := by
      linarith
    rw [f]
    exact departure odd pos rank p a
  intro lo
  exact (expected _ _).mpr ((insure odd pos rank H _ eq nz plan p _ lo hi).mpr le_rfl)

theorem nine {r : ℕ} (rank : 5 ≤ r) (p : ℝ)
    (h : Executable (range 9) r p ((126+3/2)*p-1/2)) : 1 ≤ 83*p := by
  have a := departure (s := range 9) (d := 4) (by decide) (by decide) rank p
  rw [card_range,show Nat.choose 9 4 = 126 by decide,
    show Nat.choose 9 (4-1) = 84 by decide] at a
  norm_num at a h
  exact a h

theorem eleven {r : ℕ} (rank : 6 ≤ r) (p : ℝ)
    (h : Executable (range 11) r p ((462+3/2)*p-1/2)) : 1 ≤ 263*p := by
  have a := departure (s := range 11) (d := 5) (by decide) (by decide) rank p
  rw [card_range,show Nat.choose 11 5 = 462 by decide,
    show Nat.choose 11 (5-1) = 330 by decide] at a
  norm_num at a h
  exact a h

end
end VSA.Frontier
#print axioms VSA.Frontier.semantics
#print axioms VSA.Frontier.expected
#print axioms VSA.Frontier.departure
#print axioms VSA.Frontier.interval
#print axioms VSA.Frontier.nine
#print axioms VSA.Frontier.eleven

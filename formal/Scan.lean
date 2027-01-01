import Orbit

namespace VSA.Outcomes
open VSA.Adaptive Finset

/-- A deterministic seed is executed with one Boolean reply per visited node. -/
def execute (q : Panel → Bool) : Tree → Option Panel × ℕ
  | .leaf x => (x, 0)
  | .ask a l r =>
    let z := if q a then execute q l else execute q r
    (z.1, z.2 + 1)

theorem execution (q : Panel → Bool) (p : Oracle) (s : Panel)
    (same : ∀ a ⊆ s, q a = true ↔ p a) (T : Tree) (ok : legal s T) :
    (execute q T).1 = play p T ∧ (execute q T).2 ≤ depth T := by
  induction T with
  | leaf => exact ⟨rfl,le_rfl⟩
  | ask a l r il ir =>
    obtain ⟨sub,hl,hr⟩ := ok
    simp only [execute,play,depth]
    by_cases h : p a
    · simp only [if_pos h,if_pos ((same a sub).mpr h)]
      exact ⟨(il hl).1,Nat.succ_le_succ ((il hl).2.trans (le_max_left _ _))⟩
    · simp only [if_neg h,if_neg (mt (same a sub).mp h)]
      exact ⟨(ir hr).1,Nat.succ_le_succ ((ir hr).2.trans (le_max_right _ _))⟩

/-- A scan of one layer, with an arbitrary fallback including a free guess. -/
def sweep (fallback : Option Panel) : List Panel → Tree
  | [] => .leaf fallback
  | a :: xs => .ask a (sweep fallback xs) (.leaf (some a))

theorem sweepHit (s : Panel) (q : Oracle) (fallback : Option Panel)
    (xs : List Panel) (x : Panel) (sol : Solves s q (some x))
    (layer : ∀ y ∈ xs, y ⊆ s ∧ y.card = x.card)
    (present : x ∈ xs ∨ fallback = some x) :
    Solves s q (play q (sweep fallback xs)) := by
  induction xs with
  | nil =>
    have e := present.resolve_left (by simp)
    rw [sweep,play,e]
    exact sol
  | cons y ys ih =>
    rw [sweep,play]
    split
    next h =>
      apply ih (fun z hz => layer z (List.mem_cons_of_mem _ hz))
      rcases present with m | e
      · rcases List.mem_cons.mp m with e | m
        · subst y
          exact (sol.2.1 h).elim
        · exact Or.inl m
      · exact Or.inr e
    next h =>
      obtain ⟨sub,eq⟩ := layer y (by simp)
      rw [play]
      exact ⟨sub,h,fun u hu lt => sol.2.2 u hu (lt.trans_eq eq)⟩

/-- For at least two ties, condition on the pivot. Outside the tied
    set it suffices to cover either of two fixed witnesses in that fiber.
    No assumption of two-transitivity is used. -/
theorem pairCover {A I : Type} [DecidableEq A] [Fintype I] (C M : Finset A)
    (x y : A) (hx : x ∈ M) (hy : y ∈ M) (ne : x ≠ y)
    (pivot : I → A) (inside : ∀ i, pivot i ∈ C)
    (w hit keep : I → ℝ) (pair : A → A → I → ℝ) (p : ℝ)
    (nn : ∀ i, 0 ≤ w i) (unit : ∑ i, w i = 1)
    (onM : ∀ i, pivot i ∈ M → keep i ≤ hit i)
    (offM : ∀ i, pivot i ∉ M → pair x y i ≤ hit i)
    (diag : ∀ a ∈ C, ∑ i : I with pivot i = a, w i * p ≤
      ∑ i : I with pivot i = a, w i * keep i)
    (two : ∀ a ∈ C, ∀ b ∈ M, ∀ c ∈ M, b ≠ c → a ≠ b → a ≠ c →
      ∑ i : I with pivot i = a, w i * p ≤
      ∑ i : I with pivot i = a, w i * pair b c i) :
    p ≤ ∑ i, w i * hit i := by
  have regroup (f : I → ℝ) :
      (∑ a ∈ C, ∑ i : I with pivot i = a, f i) = ∑ i, f i := by
    simp only [Finset.sum_filter]
    rw [sum_comm]
    simp [inside]
  have h (a : A) (ha : a ∈ C) :
      ∑ i : I with pivot i = a, w i * p ≤ ∑ i : I with pivot i = a, w i * hit i := by
    by_cases m : a ∈ M
    · refine (diag a ha).trans (sum_le_sum fun i hi => mul_le_mul_of_nonneg_left
        (onM i ?_) (nn i))
      rwa [(mem_filter.mp hi).2]
    · have ax : a ≠ x := fun e => m (e.symm ▸ hx)
      have ay : a ≠ y := fun e => m (e.symm ▸ hy)
      refine (two a ha x hx y hy ne ax ay).trans (sum_le_sum fun i hi =>
        mul_le_mul_of_nonneg_left (offM i ?_) (nn i))
      rwa [(mem_filter.mp hi).2]
  have total := Finset.sum_le_sum h
  rw [regroup,regroup,← sum_mul,unit,one_mul] at total
  exact total

end VSA.Outcomes
#print axioms VSA.Outcomes.execution
#print axioms VSA.Outcomes.sweepHit
#print axioms VSA.Outcomes.pairCover

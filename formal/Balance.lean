import Thin
import Risk

namespace VSA.Thin
open VSA.Mix VSA.Adaptive VSA.Width VSA.Risk Finset
noncomputable section
open Classical

/-- A zero-query seed only protects an actual minimum. -/
def Protected (s : Panel) (r : ℕ) (D : Family) (active : Bool) (q : Oracle) :=
  Valid s r q ∧ (if active then Target s r D true q
    else ∃ t ∈ D, Solves s q (some t))

theorem idle (s t : Panel) (r : ℕ) : Win s (Protected s r {t} false) 0 := by
  apply done (some t)
  intro q h
  simpa using h.2

theorem activeWin {s B : Panel} {E : Family} {r : ℕ}
    (bs : B ⊆ s) (sz : B.card = r) (star : Star s B r E) (d : Dense s r E)
    (hr : 2 ≤ r) (mid : 2*r ≤ s.card) :
    Win s (Protected s r E true) (E.card+1) :=
  grow (protect bs sz star d hr mid) le_rfl (fun _ h => h.2)

/-- Verify a balanced seed family and attain the baseline lower bound.
This statement does not assume the seeds have equal costs. -/
theorem expectedSharp {n : ℕ} (s : Panel) (r : ℕ)
    (D : Fin n → Family) (active : Fin n → Bool) (k : Fin n → ℕ)
    (w : Fin n → ℝ) (p : ℝ) (large : 2 ≤ s.card)
    (win : ∀ i, Win s (Protected s r (D i) (active i)) (k i))
    (pos : ∀ i, 0 ≤ w i) (unit : ∑ i, w i = 1)
    (mass : p ≤ ∑ i, if active i then w i else 0)
    (hit : ∀ t ∈ s.powersetCard r, p ≤ ∑ i, if t ∈ D i then w i else 0)
    (cost : (∑ i, w i * k i) ≤ ((width s.card r : ℝ)+2)*p-1)
    (c : ℝ) : Expected s r p c ↔ ((width s.card r : ℝ)+2)*p-1 ≤ c := by
  constructor
  · intro h
    linarith [Risk.lower s r p c large h]
  intro le
  unfold Win at win
  choose T legalT costT solves using win
  refine ⟨n,T,w,legalT,pos,unit,?_,?_⟩
  · intro q v
    have cmp (i) (h : Protected s r (D i) (active i) q) :
        w i * score s q (T i) = w i := by simp [score,solves i q h]
    have zero (i) : 0 ≤ w i * score s q (T i) := by
      unfold score
      split <;> simp [pos i]
    by_cases has : ∃ t ∈ s.powersetCard r, Solves s q (some t)
    · obtain ⟨t,mt,ok⟩ := has
      apply (hit t mt).trans
      apply sum_le_sum
      intro i _
      split
      next h =>
        apply le_of_eq
        symm
        apply cmp
        refine ⟨v,?_⟩
        split
        · exact ⟨v,fun _ => Or.inl ⟨t,h,ok.2.1⟩⟩
        exact ⟨t,h,ok⟩
      exact zero i
    apply mass.trans
    apply sum_le_sum
    intro i _
    split
    next h =>
      apply le_of_eq
      symm
      apply cmp
      refine ⟨v,?_⟩
      rw [if_pos h]
      refine ⟨v,fun safe => Or.inr ⟨rfl,fun t st sz => ?_⟩⟩
      by_contra bad
      have eq : t.card = r := by
        by_contra ne
        exact bad (safe t st (by omega))
      exact has ⟨t,mem_powersetCard.mpr ⟨st,eq⟩,st,bad,
        fun u hu lt => safe u hu (by omega)⟩
    exact zero i
  intro q _
  apply le_trans _ (cost.trans le)
  exact sum_le_sum fun i _ => mul_le_mul_of_nonneg_left
    (by exact_mod_cast (charges q (T i)).2.trans (costT i)) (pos i)
end
end VSA.Thin
#print axioms VSA.Thin.expectedSharp

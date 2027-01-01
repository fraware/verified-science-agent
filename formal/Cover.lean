import Pruned
import Band

namespace VSA.TicketCheck
open VSA.Adaptive VSA.Mix VSA.Middle VSA.Outcomes Finset

/-- Check the branches compatible with x being optimal and the optional pivot passing.
The list records equal-size failures, any one of which is a valid answer. -/
def protect (x : Panel) (clear : Option Panel) (seen : List Panel) : Tree → Bool
  | .leaf none => false
  | .leaf (some y) => decide (y = x ∨ y ∈ seen)
  | .ask a l t =>
    (decide (x ⊆ a) || protect x clear seen l) &&
    (decide (a.card < x.card ∨ clear = some a) ||
      protect x clear (if a.card = x.card then a :: seen else seen) t)

def feasible : Tree → Bool
  | .leaf o => o.isNone
  | .ask _ l _ => feasible l

noncomputable section
open Classical
variable {s : Panel} {q : Oracle} {r k : ℕ}

theorem correct (v : Valid s r q) (x : Panel) (sol : Solves s q (some x))
    (clear : Option Panel) (pass : ∀ a, clear = some a → q a)
    (seen : List Panel) (T : Tree) (leg : legal s T)
    (known : ∀ a ∈ seen, Solves s q (some a)) (ok : protect x clear seen T = true) :
    Solves s q (play q T) := by
  induction T generalizing seen with
  | leaf o =>
    cases o with
    | none => simp [protect] at ok
    | some y =>
      simp only [protect,decide_eq_true_eq] at ok
      rw [play]
      rcases ok with e|m
      · exact e.symm ▸ sol
      exact known _ m
  | ask a l t il it =>
    obtain ⟨sub,ll,lt⟩ := leg
    simp only [protect,Bool.and_eq_true,Bool.or_eq_true,decide_eq_true_eq] at ok
    rw [play]
    split
    next h => exact il seen ll known (ok.1.resolve_left fun xa => sol.2.1 (v.1 x a xa h))
    next h =>
      have no : ¬(a.card < x.card ∨ clear = some a) :=
        fun g => h (g.elim (sol.2.2 a sub) (pass a))
      refine it _ lt ?_ (ok.2.resolve_left no)
      split
      next eq =>
        intro y m
        rcases List.mem_cons.mp m with e|n
        · subst y
          exact ⟨sub,h,fun u hu le => sol.2.2 u hu (le.trans_eq eq)⟩
        exact known y n
      exact known

theorem feasibleSound (v : Valid s r q) (all : q s) (T : Tree)
    (leg : legal s T) (ok : feasible T = true) : Solves s q (play q T) := by
  induction T with
  | leaf o => cases o with
    | none => exact all
    | some a => simp [feasible] at ok
  | ask a l t il _ =>
    rw [play,if_pos (v.1 a s leg.1 all)]
    exact il leg.2.1 ok

def bit (b : Bool) : ℝ := if b then 1 else 0

theorem credit {T : Tree} {b : Bool} (h : b = true → Solves s q (play q T)) :
    bit b ≤ score s q T := by
  by_cases e : b = true
  · simp [bit,e,score,h e]
  simp [bit,e]
  exact (VSA.Band.limits s q T).1

variable {I : Type} [Fintype I]

/-- Every obligation is on panels, ordered pairs or the single feasible path.
There is no oracle quantifier in the certificate. -/
structure Ledger (s : Panel) (r k : ℕ) (T : I → Tree) (w : I → ℝ)
    (root : ℕ → I → Panel) (p : ℝ) : Prop where
  legalT : ∀ i, legal s (T i) ∧ depth (T i) ≤ k
  nn : ∀ i, 0 ≤ w i
  unit : ∑ i, w i = 1
  top : p ≤ ∑ i, w i * bit (feasible (T i))
  piv : ∀ j ≤ min s.card (r+1), ∀ i, root j i ∈ s.powersetCard j
  one : ∀ j ≤ min s.card (r+1), ∀ x ∈ s.powersetCard j,
    p ≤ ∑ i, w i * bit (protect x (if root j i = x then none else some (root j i)) [] (T i))
  diag : ∀ j ≤ min s.card (r+1), ∀ a ∈ s.powersetCard j,
    ∑ i : I with root j i = a, w i * p ≤
    ∑ i : I with root j i = a, w i * bit (protect (root j i) none [] (T i))
  two : ∀ j ≤ min s.card (r+1), ∀ a ∈ s.powersetCard j, ∀ b ∈ s.powersetCard j,
    ∀ c ∈ s.powersetCard j, b ≠ c → a ≠ b → a ≠ c →
    ∑ i : I with root j i = a, w i * p ≤
    ∑ i : I with root j i = a, w i * bit
      (protect b (some (root j i)) [] (T i) || protect c (some (root j i)) [] (T i))

theorem lottery {T : I → Tree} {w : I → ℝ} {root : ℕ → I → Panel} {p : ℝ}
    (h : Ledger s r k T w root p) : Capped s r k p := by
  refine ⟨I,inferInstance,T,w,h.legalT,h.nn,h.unit,?_⟩
  intro q v
  by_cases all : q s
  · apply h.top.trans
    exact sum_le_sum fun i _ => mul_le_mul_of_nonneg_left
      (credit (feasibleSound v all _ (h.legalT i).1)) (h.nn i)
  obtain ⟨x,sol,_⟩ := VSA.Pruned.least (Finset.Subset.refl s) all
  let j := x.card
  obtain ⟨u,us,bad,small⟩ := v.2 s (Finset.Subset.refl _) all
  have bound : j ≤ min s.card (r+1) :=
    le_min (card_le_card sol.1) ((le_of_not_gt fun g => bad (sol.2.2 u us g)).trans small)
  let C := s.powersetCard j
  let M := C.filter fun y => ¬q y
  have mx : x ∈ M := mem_filter.mpr ⟨mem_powersetCard.mpr ⟨sol.1,rfl⟩,sol.2.1⟩
  have sub : M ⊆ C := filter_subset _ _
  have win (y) (m : y ∈ M) : Solves s q (some y) := by
    obtain ⟨mc,no⟩ := mem_filter.mp m
    obtain ⟨ys,sz⟩ := mem_powersetCard.mp mc
    exact ⟨ys,no,fun a sa lt => sol.2.2 a sa (lt.trans_eq sz)⟩
  have safe (i : I) (out : root j i ∉ M) : q (root j i) :=
    of_not_not fun no => out (mem_filter.mpr ⟨h.piv j bound i,no⟩)
  by_cases tie : ∃ y ∈ M, x ≠ y
  · obtain ⟨y,my,ne⟩ := tie
    refine pairCover C M x y mx my ne (root j) (h.piv j bound) w
      (fun i => score s q (T i)) (fun i => bit (protect (root j i) none [] (T i)))
      (fun b c i => bit (protect b (some (root j i)) [] (T i) ||
        protect c (some (root j i)) [] (T i))) p h.nn h.unit ?_ ?_ (h.diag j bound) ?_
    · intro i m
      exact credit (correct v _ (win _ m) none (by simp) [] _ (h.legalT i).1 (by simp))
    · intro i out
      have pass : ∀ a, some (root j i) = some a → q a := by
        intro a e
        rw [← Option.some.inj e]
        exact safe i out
      apply credit
      intro ok
      simp only [Bool.or_eq_true] at ok
      rcases ok with yes|yes
      · exact correct v x sol _ pass [] _ (h.legalT i).1 (by simp) yes
      exact correct v y (win _ my) _ pass [] _ (h.legalT i).1 (by simp) yes
    intro a ma b mb c mc
    exact h.two j bound a ma b (sub mb) c (sub mc)
  apply (h.one j bound x (sub mx)).trans
  apply sum_le_sum
  intro i _
  refine mul_le_mul_of_nonneg_left (credit (correct v x sol _ ?_ [] _
    (h.legalT i).1 (by simp))) (h.nn i)
  intro a e
  split at e
  · contradiction
  next ne =>
    rw [← Option.some.inj e]
    exact safe i (fun m => tie ⟨_,m,Ne.symm ne⟩)

theorem matching {d : ℕ} (odd : s.card = 2*d+1) (pos : 2 ≤ d) (rank : d+1+1 ≤ r)
    (hk : 2 ≤ k) {T : I → Tree} {w : I → ℝ} {root : ℕ → I → Panel}
    (h : Ledger s r k T w root (2*(k : ℝ)*((k : ℝ)-1) /
      ((2*(s.card.choose d : ℝ)+1)*((k : ℝ)-1) + s.card.choose (d+1+1)+1))) (p : ℝ) :
    Capped s r k p ↔ ((2*(s.card.choose d : ℝ)+1)*((k : ℝ)-1) +
      s.card.choose (d+1+1)+1)*p ≤ 2*(k : ℝ)*((k : ℝ)-1) := by
  refine ⟨VSA.Band.obstruction odd pos rank hk p,fun le => ?_⟩
  have a : (2 : ℝ) ≤ k := by exact_mod_cast hk
  have b : (0 : ℝ) ≤ s.card.choose d := Nat.cast_nonneg _
  have nz' := add_pos_of_pos_of_nonneg
    (mul_pos (show 0 < 2*(s.card.choose d : ℝ)+1 by linarith)
      (show 0 < (k : ℝ)-1 by linarith)) (Nat.cast_nonneg (s.card.choose (d+1+1)))
  have nz := add_pos nz' (show (0 : ℝ) < 1 by norm_num)
  obtain ⟨J,inst,U,u,ok,nn,unit,hit⟩ := lottery h
  refine ⟨J,inst,U,u,ok,nn,unit,?_⟩
  intro q v
  exact ((le_div_iff₀ nz).mpr (by rw [mul_comm]; exact le)).trans (hit q v)

theorem noUniversalMatch : ¬ Capped (range 5) 4 2 (4/27) := by
  rintro ⟨J,inst,U,u,ok,nn,unit,hit⟩
  have b := counting (range 5) 4 2 U u nn unit _ hit (fun i => (ok i).2)
  have size : (pool (range 5) 4).card = 33 := by decide +kernel
  rw [size] at b
  norm_num at b

end
end VSA.TicketCheck
#print axioms VSA.TicketCheck.correct
#print axioms VSA.TicketCheck.lottery
#print axioms VSA.TicketCheck.matching
#print axioms VSA.TicketCheck.noUniversalMatch

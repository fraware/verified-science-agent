import Cover
import Mathlib.Algebra.BigOperators.Fin

namespace VSA.Deck
open VSA.Adaptive VSA.Mix VSA.Middle VSA.Outcomes VSA.TicketCheck Finset

structure Ticket where
  tree : Tree
  claims : List (Panel × Option Panel)

/-- A split is made by the verifier alone. It is never executed as a query. -/
inductive Audit where
  | done
  | split (a : Panel) (yes no : Audit)

def safe (s : Panel) : Tree → Bool
  | .leaf _ => true
  | .ask a l t => decide (a ⊆ s) && safe s l && safe s t

def validTicket (s : Panel) (k : ℕ) (u : Ticket) : Bool :=
  safe s u.tree && decide (depth u.tree ≤ k) &&
    u.claims.all fun c => protect c.1 c.2 [] u.tree

def marked (yes no : List Panel) (u : Ticket) : Bool :=
  u.claims.any fun c => decide (c.1 ∈ no) &&
    match c.2 with
    | none => true
    | some a => decide (a ∈ yes)

def count (f : Ticket → Bool) : List Ticket → ℕ
  | [] => 0
  | t :: ts => (if f t then 1 else 0) + count f ts

def test (s : Panel) (D : List Ticket) (h j : ℕ) (yes no : List Panel) : Audit → Bool
  | .done => decide (h ≤ count (marked yes no) D)
  | .split a l t => decide (a ⊆ s ∧ a.card = j) &&
      test s D h j (a::yes) no l && test s D h j yes (a::no) t

def verify (s : Panel) (D : List Ticket) (k h : ℕ) (casesList : List (Panel × Audit)) : Bool :=
  decide (0 < D.length) && D.all (validTicket s k) &&
  decide (h ≤ count (fun u => feasible u.tree) D) &&
  decide (∀ x ∈ s.powerset, (casesList.any fun e =>
    decide (x = e.1) && test s D h x.card [] [x] e.2) = true)

def run (D : List Ticket) (i : Fin D.length) (f : Panel → Bool) :=
  execute f (D.get i).tree

noncomputable section
open Classical
variable {s : Panel} {D : List Ticket} {r k h : ℕ} {q : Oracle}
  {casesList : List (Panel × Audit)}

theorem safety (s : Panel) (T : Tree) : safe s T = true ↔ legal s T := by
  induction T <;> simp_all [safe,legal,and_assoc]

theorem facts {u : Ticket} (ok : validTicket s k u = true) :
    legal s u.tree ∧ depth u.tree ≤ k ∧
    ∀ c ∈ u.claims, protect c.1 c.2 [] u.tree = true := by
  simpa only [validTicket,Bool.and_eq_true,safety,decide_eq_true_eq,List.all_eq_true,and_assoc]
    using ok

theorem quota (f : Ticket → Bool) (ts : List Ticket)
    (win : ∀ u ∈ ts, f u = true → Solves s q (play q u.tree)) :
    (count f ts : ℝ) ≤ ∑ i : Fin ts.length, score s q (ts.get i).tree := by
  induction ts with
  | nil => simp [count]
  | cons u us ih =>
    have tail := ih (fun t m => win t (List.mem_cons_of_mem _ m))
    have head : ((if f u then 1 else 0 : ℕ) : ℝ) ≤ score s q u.tree := by
      by_cases e : f u = true
      · simp [e,score,win u (by simp) e]
      simp only [if_neg e,Nat.cast_zero]
      exact (VSA.Band.limits _ _ _).1
    rw [count,Nat.cast_add]
    change _ ≤ ∑ i : Fin (us.length+1), score s q ((u::us).get i).tree
    rw [Fin.sum_univ_succ]
    exact add_le_add head tail

theorem checkCases (v : Valid s r q) (ok : ∀ u ∈ D, validTicket s k u = true)
    (x : Panel) (sol : Solves s q (some x)) (yes no : List Panel)
    (pass : ∀ a ∈ yes, q a) (hit : ∀ a ∈ no, Solves s q (some a))
    (A : Audit) (verified : test s D h x.card yes no A = true) :
    (h : ℝ) ≤ ∑ i : Fin D.length, score s q (D.get i).tree := by
  induction A generalizing yes no with
  | done =>
    have n : h ≤ count (marked yes no) D := by simpa [test] using verified
    apply (show (h : ℝ) ≤ count (marked yes no) D by exact_mod_cast n).trans
    apply quota
    intro u m good
    obtain ⟨leg,_,rules⟩ := facts (ok u m)
    simp only [marked,List.any_eq_true] at good
    obtain ⟨⟨a,b⟩,mc,e⟩ := good
    simp only [Bool.and_eq_true] at e
    have ma : a ∈ no := of_decide_eq_true e.1
    refine correct v a (hit a ma) b ?_ [] u.tree leg (by simp) (rules (a,b) mc)
    intro y eq
    subst b
    exact pass y (of_decide_eq_true e.2)
  | split a l t il it =>
    simp only [test,Bool.and_eq_true,decide_eq_true_eq] at verified
    obtain ⟨⟨⟨sub,eq⟩,left⟩,right⟩ := verified
    by_cases p : q a
    · exact il _ _ (by simpa using And.intro p pass) hit left
    have y : Solves s q (some a) := ⟨sub,p,fun z zs lt => sol.2.2 z zs (lt.trans_eq eq)⟩
    exact it _ _ pass (by simpa using And.intro y hit) right

theorem guaranteed (ok : verify s D k h casesList = true) (v : Valid s r q) :
    (h : ℝ) ≤ ∑ i : Fin D.length, score s q (D.get i).tree := by
  simp only [verify,Bool.and_eq_true,decide_eq_true_eq,List.all_eq_true] at ok
  obtain ⟨⟨⟨_,valid⟩,top⟩,casesOk⟩ := ok
  by_cases all : q s
  · apply (show (h : ℝ) ≤ count (fun u => feasible u.tree) D by exact_mod_cast top).trans
    exact quota _ _ fun u m => feasibleSound v all _ (facts (valid u m)).1
  obtain ⟨x,sol,_⟩ := VSA.Pruned.least (Finset.Subset.refl s) all
  have hit := casesOk x (mem_powerset.mpr sol.1)
  simp only [List.any_eq_true] at hit
  obtain ⟨⟨_,a⟩,_,e⟩ := hit
  simp only [Bool.and_eq_true] at e
  have g := e.2
  exact checkCases v valid x sol [] [x] (by simp) (by simpa using sol) a g

theorem operational (ok : verify s D k h casesList = true) (v : Valid s r q)
    (f : Panel → Bool) (agree : ∀ a ⊆ s, f a = true ↔ q a) :
    (∀ i, (run D i f).2 ≤ k ∧ (run D i f).1 = play q (D.get i).tree) ∧
    (h : ℝ) ≤ ∑ i : Fin D.length, if Solves s q (run D i f).1 then (1:ℝ) else 0 := by
  have good := guaranteed ok v
  simp only [verify,Bool.and_eq_true,List.all_eq_true] at ok
  have each (i : Fin D.length) :
      (run D i f).2 ≤ k ∧ (run D i f).1 = play q (D.get i).tree := by
    obtain ⟨l,c,_⟩ := facts (ok.1.1.2 _ (List.get_mem D i))
    have e := execution f q s agree _ l
    exact ⟨e.2.trans c,e.1⟩
  refine ⟨each,good.trans (le_of_eq (sum_congr rfl ?_))⟩
  intro i _
  rw [(each i).2]
  rfl

theorem capped (ok : verify s D k h casesList = true)
    (p : ℝ) (bound : (D.length : ℝ)*p ≤ h) : Capped s r k p := by
  have keep := ok
  simp only [verify,Bool.and_eq_true,decide_eq_true_eq,List.all_eq_true] at ok
  have pos : (0:ℝ) < D.length := by exact_mod_cast ok.1.1.1
  refine ⟨Fin D.length,inferInstance,fun i => (D.get i).tree,fun _ => (D.length : ℝ)⁻¹,
    ?_,fun _ => inv_nonneg.mpr pos.le,?_,?_⟩
  · intro i
    obtain ⟨l,c,_⟩ := facts (ok.1.1.2 _ (List.get_mem D i))
    exact ⟨l,c⟩
  · simp [sum_const,nsmul_eq_mul,mul_inv_cancel₀ pos.ne']
  intro q v
  rw [← mul_sum,← div_eq_inv_mul]
  apply (le_div_iff₀ pos).mpr
  rw [mul_comm]
  exact bound.trans (guaranteed keep v)

end
end VSA.Deck
#print axioms VSA.Deck.operational
#print axioms VSA.Deck.capped

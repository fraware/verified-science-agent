import UniformDeck
import Endpoint
import FiveSeed

namespace VSA.Deck
open VSA.Adaptive VSA.Pruned VSA.Risk VSA.Outcomes VSA.Mix Finset

/-- Index zero pays for search. All other indices are direct guesses. -/
def insured (P : Program) (xs : List Panel) (i : Fin (xs.length + 1)) : Tree :=
  Fin.cases (motive := fun _ => Tree) (compile none P) (fun j => .leaf (some (xs.get j))) i

def sample (P : Program) (xs : List Panel) (i : Fin (xs.length + 1))
    (f : Panel → Bool) := execute f (insured P xs i)

noncomputable section
open Classical
variable {s : Panel} {q : Oracle} {r k : ℕ}

theorem exactCalls (f : Panel → Bool) (agree : ∀ a ⊆ s, f a = true ↔ q a)
    (T : Tree) (ok : legal s T) : (execute f T).2 = queries q T := by
  induction T with
  | leaf => rfl
  | ask a l t il it =>
    obtain ⟨sub,ll,lt⟩ := ok
    by_cases h : q a
    · simp only [execute,queries,if_pos h,if_pos ((agree a sub).mpr h),il ll]
    simp only [execute,queries,if_neg h,if_neg (mt (agree a sub).mp h),it lt]

theorem uniform (P : Program) (xs : List Panel)
    (ok : check s (s.powerset \ xs.toFinset) (s.card+1) k P = true)
    (v : Valid s r q) (f : Panel → Bool) (agree : ∀ a ⊆ s, f a = true ↔ q a) :
    (∀ i, legal s (insured P xs i) ∧ (sample P xs i f).1 = play q (insured P xs i) ∧
      (sample P xs i f).2 = queries q (insured P xs i)) ∧
    (∃ i, Solves s q (sample P xs i f).1) ∧
    (∑ i, (sample P xs i f).2) ≤ k := by
  obtain ⟨l,c,g⟩ := sound (r := r) P _ _ _ none ok
  have good (i : Fin (xs.length+1)) : legal s (insured P xs i) := by
    refine Fin.cases ?_ (fun j => ?_) i
    · simpa [insured] using l
    simp [insured,legal]
  have calls (i) : (sample P xs i f).2 = queries q (insured P xs i) :=
    exactCalls f agree _ (good i)
  have out (i) : (sample P xs i f).1 = play q (insured P xs i) :=
    (execution f q s agree _ (good i)).1
  refine ⟨fun i => ⟨good i,out i,calls i⟩,?_,?_⟩
  · by_cases hit : ∃ a ∈ xs, Solves s q (some a)
    · obtain ⟨a,m,sol⟩ := hit
      obtain ⟨j,e⟩ := List.mem_iff_get.mp m
      refine ⟨j.succ,?_⟩
      rw [out]
      simpa only [insured,Fin.cases_succ,play,e] using sol
    refine ⟨0,?_⟩
    rw [out]
    simp only [insured,Fin.cases_zero]
    apply g q v rfl
    intro x sol _
    exact mem_sdiff.mpr ⟨mem_powerset.mpr sol.1,fun h => hit ⟨x,List.mem_toFinset.mp h,sol⟩⟩
  · simp only [calls,Fin.sum_univ_succ,insured,Fin.cases_zero,Fin.cases_succ,queries,
      sum_const_zero,add_zero]
    exact (charges q _).2.trans c

end

namespace FiveRun
open VSA.Pruned.Five

def guesses : List Panel := [{0,2},{1,2},{0,3},{3,4},{0,1,2},{0,2,3},{0,2,4},{0,3,4}]

theorem cert : check ground (ground.powerset \ guesses.toFinset) (ground.card+1) 7 witness = true := by
  have eq : guesses.toFinset = holes := by decide +kernel
  rw [eq]
  exact certificate

def draw (i : Fin 9) (f : Panel → Bool) := sample witness guesses i f

theorem guarantee {r : ℕ} {q : Oracle} (v : Valid ground r q) (f : Panel → Bool)
    (agree : ∀ a ⊆ ground, f a = true ↔ q a) :
    (∃ i, Solves ground q (draw i f).1) ∧ (∑ i, (draw i f).2) ≤ 7 :=
  (uniform witness guesses cert v f agree).2

end FiveRun

namespace SevenRun
open VSA.Pruned.Seven

def guesses : List Panel := [{1,2,4},{0,3,4},{0,3,5},{1,3,5},{0,1,3,5},{2,3,5},{1,2,3,5},{0,4,5},{1,4,5},{1,3,4,5},{2,3,4,5},{0,2,6},{0,3,6},{1,3,6},{0,1,3,6},{0,2,3,6},{0,1,4,6},{0,2,4,6},{2,3,4,6},{1,5,6},{2,5,6},{0,3,5,6},{1,3,5,6},{4,5,6},{1,4,5,6},{2,4,5,6}]

theorem cert : check ground (ground.powerset \ guesses.toFinset) (ground.card+1) 23 witness = true := by
  have eq : guesses.toFinset = holes := by decide +kernel
  rw [eq]
  exact certificate

def draw (i : Fin 27) (f : Panel → Bool) := sample witness guesses i f

theorem guarantee {r : ℕ} {q : Oracle} (v : Valid ground r q) (f : Panel → Bool)
    (agree : ∀ a ⊆ ground, f a = true ↔ q a) :
    (∃ i, Solves ground q (draw i f).1) ∧ (∑ i, (draw i f).2) ≤ 23 :=
  (uniform witness guesses cert v f agree).2

end SevenRun

end VSA.Deck
#print axioms VSA.Deck.exactCalls
#print axioms VSA.Deck.uniform
#print axioms VSA.Deck.FiveRun.guarantee
#print axioms VSA.Deck.SevenRun.guarantee

import Game
import Projection

namespace VSA.Distribution
open VSA.Adaptive VSA.Game VSA.Search VSA.Compiler Finset

def get (ts : List Tree) (i : ℕ) := ts[i]?.getD (.leaf none)
def payoff (s : Panel) (f : Test) (T : Tree) : ℚ := if check s f (run f T) then 1 else 0
def row (a : ℕ → ℚ) (b : ℚ) : Row Unit := ⟨∅,a,fun _ => b⟩

def constraints (s : Panel) (fs : List Test) (ts : List Tree) (p : ℚ) :=
  [row (fun _ => 1) 1,row (fun _ => -1) (-1)] ++
  (List.range ts.length).map (fun i => row (fun j => if i = j then -1 else 0) 0) ++
  fs.map fun f => row (fun j => -payoff s f (get ts j)) (-p)

def test (s : Panel) (fs : List Test) (ts : List Tree) (p : ℚ) : Bool :=
  accepts (VSA.Compiler.compile ts.length (constraints s fs ts p)) ∅ ()

def weights (s : Panel) (fs : List Test) (ts : List Tree) (p : ℚ) :=
  ∃ x : ℕ → ℝ, (∑ i ∈ range ts.length, x i) = 1 ∧ (∀ i < ts.length, 0 ≤ x i) ∧
    ∀ f ∈ fs, (p : ℝ) ≤ ∑ i ∈ range ts.length, x i * (payoff s f (get ts i) : ℝ)

theorem slackRow (a : ℕ → ℚ) (b : ℚ) (x : ℕ → ℝ) (n : ℕ) :
    0 ≤ slack (row a b) () x n ↔ (∑ i ∈ range n, x i * (a i : ℝ)) ≤ (b : ℝ) := by
  suffices h : slack (row a b) () x n = b - ∑ i ∈ range n, x i * (a i : ℝ) by
    rw [h,sub_nonneg]
  induction n with
  | zero => simp [slack,row]
  | succ n ih =>
    rw [slack,ih,sum_range_succ]
    simp only [row]
    ring

theorem testIff (s : Panel) (fs : List Test) (ts : List Tree) (p : ℚ) :
    test s fs ts p = true ↔ weights s fs ts p := by
  rw [test,VSA.Compiler.correct]
  unfold Fits weights
  apply exists_congr
  intro x
  simp only [constraints,List.forall_mem_append,List.forall_mem_cons,List.not_mem_nil,
    false_implies,implies_true,and_true,List.forall_mem_map,List.mem_range]
  constructor
  · rintro ⟨⟨⟨a,b⟩,c⟩,d⟩
    have le := (slackRow (fun _ => 1) 1 x _).mp (a (empty_subset _))
    have ge := (slackRow (fun _ => -1) (-1) x _).mp (b (empty_subset _))
    simp at le ge
    refine ⟨le_antisymm le ge,?_,?_⟩
    · intro i hi
      have h := (slackRow (fun j => if i = j then -1 else 0) 0 x _).mp (c i hi (empty_subset _))
      simpa [apply_ite (fun x : ℚ => (x : ℝ)),mul_ite,hi] using h
    intro f hf
    have h := (slackRow (fun j => -payoff s f (get ts j)) (-p) x _).mp (d f hf (empty_subset _))
    simpa using h
  rintro ⟨unit,pos,ok⟩
  refine ⟨⟨⟨fun _ => (slackRow _ _ _ _).mpr ?_,fun _ => (slackRow _ _ _ _).mpr ?_⟩,
    fun i hi _ => (slackRow _ _ _ _).mpr ?_⟩,fun f hf _ => (slackRow _ _ _ _).mpr ?_⟩
  · simp [unit]
  · simp [unit]
  · simpa [apply_ite (fun x : ℚ => (x : ℝ)),mul_ite,hi] using pos i hi
  simpa using ok f hf

def Mixed (s : Panel) (qs : List Panel) (fs : List Test) (k : ℕ) (p : ℚ) :=
  ∃ (n : ℕ) (T : ℕ → Tree) (w : ℕ → ℝ),
    (∀ i < n, allowed qs (T i) ∧ depth (T i) ≤ k) ∧
    (∑ i ∈ range n, w i) = 1 ∧ (∀ i < n, 0 ≤ w i) ∧
    ∀ f ∈ fs, (p : ℝ) ≤ ∑ i ∈ range n, w i * (payoff s f (T i) : ℝ)

def decideMixed (s : Panel) (qs : List Panel) (fs : List Test) (k : ℕ) (p : ℚ) :=
  test s fs (columns s qs fs k) p

theorem getMem {ts : List Tree} {i : ℕ} (h : i < ts.length) : get ts i ∈ ts := by
  simp [get,List.getElem?_eq_getElem h]

theorem complete (s : Panel) (qs : List Panel) (fs : List Test) (k : ℕ) (p : ℚ) :
    decideMixed s qs fs k p = true ↔ Mixed s qs fs k p := by
  classical
  rw [decideMixed,testIff]
  let ts := columns s qs fs k
  constructor
  · rintro ⟨w,u,g,h⟩
    exact ⟨ts.length,get ts,w,fun i hi => columnSound (getMem hi),u,g,h⟩
  rintro ⟨n,T,w,legal,unit,pos,ok⟩
  have rep (i : ℕ) (hi : i < n) : ∃ j < ts.length,
      ∀ f ∈ fs, (payoff s f (T i) : ℝ) ≤ (payoff s f (get ts j) : ℝ) := by
    obtain ⟨U,hu,h⟩ := dominates (fs := fs) (s := s) (legal i hi).1 (legal i hi).2
    obtain ⟨j,hj,e⟩ := List.mem_iff_getElem.mp (show U ∈ ts from hu)
    refine ⟨j,hj,?_⟩
    intro f hf
    have eq : get ts j = U := by simp [get,List.getElem?_eq_getElem hj,e]
    rw [eq]
    by_cases g : check s f (run f (T i)) = true
    · have h' := (checked _ _ _).mpr (h f hf ((checked _ _ _).mp g))
      simp [payoff,g,h']
    simp [payoff,g]
    split <;> simp
  choose! index bound better using rep
  let x := fun j => ∑ i ∈ range n, if index i = j then w i else 0
  change weights s fs ts p
  refine ⟨x,?_,?_,?_⟩
  · unfold x
    rw [sum_comm]
    apply Eq.trans _ unit
    exact sum_congr rfl fun i hi => by simp [bound i (mem_range.mp hi)]
  · intro j _
    apply sum_nonneg
    intro i hi
    split
    · exact pos i (mem_range.mp hi)
    exact le_rfl
  intro f hf
  apply (ok f hf).trans
  unfold x
  simp only [sum_mul]
  rw [sum_comm (s := range ts.length)]
  apply sum_le_sum
  intro i hi
  have lt := mem_range.mp hi
  simpa [ite_mul,bound i lt] using mul_le_mul_of_nonneg_left (better i lt f hf) (pos i lt)
end VSA.Distribution
#print axioms VSA.Distribution.complete

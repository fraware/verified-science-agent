import Risk

namespace VSA.Layered
open Finset
noncomputable section
open Classical

/-- Questions and output labels need no order or finiteness assumption.
A scored input and a priced reference are separate roles. -/
inductive Plan (Q A : Type) where
  | answer (a : A)
  | ask (q : Q) (yes no : Plan Q A)

variable {Q A U R : Type}

def reward (reply : U → Q → Bool) (gain : U → A → ℝ) (u : U) : Plan Q A → ℝ
  | .answer a => gain u a
  | .ask q l t => if reply u q then reward reply gain u l else reward reply gain u t

def bill (ref : R → Q → Bool) (fee : R → Q → ℝ) (i : R) : Plan Q A → ℝ
  | .answer _ => 0
  | .ask q l t => fee i q + if ref i q then bill ref fee i l else bill ref fee i t

def part {α : Type} (C : Finset α) (f : α → Q → Bool) (q : Q) (b : Bool) :=
  C.filter fun i => f i q = b

theorem separate {α : Type} (C : Finset α) (f : α → Q → Bool) (q : Q)
    (l t : α → ℝ) :
    (∑ i ∈ C, if f i q then l i else t i) =
      (∑ i ∈ part C f q true, l i) + ∑ i ∈ part C f q false, t i := by
  unfold part
  rw [sum_filter,sum_filter,← sum_add_distrib]
  apply sum_congr rfl
  intro i _
  cases f i q <;> simp

/-- A potential at each transcript bounds the residual reward after
deducting all reference fees. The two sets evolve independently. -/
def Certificate (reply : U → Q → Bool) (gain : U → A → ℝ)
    (ref : R → Q → Bool) (fee : R → Q → ℝ)
    (V : Finset U → Finset R → ℝ) :=
  (∀ C D a, (∑ u ∈ C, gain u a) ≤ V C D) ∧
  ∀ C D q, V (part C reply q true) (part D ref q true) +
    V (part C reply q false) (part D ref q false) ≤ V C D + ∑ i ∈ D, fee i q

variable {reply : U → Q → Bool} {gain : U → A → ℝ}
  {ref : R → Q → Bool} {fee : R → Q → ℝ} {V : Finset U → Finset R → ℝ}

theorem price (cert : Certificate reply gain ref fee V)
    (T : Plan Q A) (C : Finset U) (D : Finset R) :
    (∑ u ∈ C, reward reply gain u T) ≤ V C D + ∑ i ∈ D, bill ref fee i T := by
  induction T generalizing C D with
  | answer a => simpa [reward,bill] using cert.1 C D a
  | ask q l t il it =>
    simp only [reward,bill,sum_add_distrib]
    rw [separate C reply q,separate D ref q]
    linarith [il (part C reply q true) (part D ref q true),
      it (part C reply q false) (part D ref q false),cert.2 C D q]

/-- Completeness of the local test for a proposed potential that is
attained at every residual state. -/
theorem characterize (attained : ∀ C D, ∃ T : Plan Q A,
    (∑ u ∈ C, reward reply gain u T) = V C D + ∑ i ∈ D, bill ref fee i T) :
    Certificate reply gain ref fee V ↔ ∀ (T : Plan Q A) C D,
      (∑ u ∈ C, reward reply gain u T) ≤ V C D + ∑ i ∈ D, bill ref fee i T := by
  refine ⟨price,fun bound => ⟨?_,?_⟩⟩
  · intro C D a
    simpa [reward,bill] using bound (.answer a) C D
  intro C D q
  obtain ⟨l,hl⟩ := attained (part C reply q true) (part D ref q true)
  obtain ⟨t,ht⟩ := attained (part C reply q false) (part D ref q false)
  have h := bound (.ask q l t) C D
  simp only [reward,bill,sum_add_distrib] at h
  rw [separate C reply q,separate D ref q] at h
  linarith

variable {ι : Type} [Fintype ι]

theorem mixed (cert : Certificate reply gain ref fee V)
    (T : ι → Plan Q A) (w : ι → ℝ) (nn : ∀ i, 0 ≤ w i) (unit : ∑ i, w i = 1)
    (C : Finset U) (D : Finset R) (floor : U → ℝ) (cap : R → ℝ)
    (ok : ∀ u ∈ C, floor u ≤ ∑ i, w i * reward reply gain u (T i))
    (cost : ∀ j ∈ D, (∑ i, w i * bill ref fee j (T i)) ≤ cap j) :
    (∑ u ∈ C, floor u) ≤ V C D + ∑ j ∈ D, cap j := by
  have a := sum_le_sum ok
  have b := sum_le_sum cost
  rw [sum_comm (s := C)] at a
  rw [sum_comm (s := D)] at b
  have c := sum_le_sum (s := (univ : Finset ι)) fun i _ =>
    mul_le_mul_of_nonneg_left (price cert (T i) C D) (nn i)
  simp only [mul_add,mul_sum,sum_add_distrib] at c
  rw [← sum_mul,unit,one_mul] at c
  linarith

/-- Exact support criterion for a finite packing bound. Zero-weight
trees are excluded from the support condition. -/
theorem equality (C : Finset U) (w : ι → ℝ) (nn : ∀ i, 0 ≤ w i)
    (a : U → ι → ℝ) (floor : U → ℝ) (budget : ι → ℝ)
    (valid : ∀ u ∈ C, floor u ≤ ∑ i, w i * a u i)
    (charge : ∀ i, (∑ u ∈ C, a u i) ≤ budget i) :
    (∑ u ∈ C, floor u) = (∑ i, w i * budget i) ↔
      (∀ u ∈ C, (∑ i, w i * a u i) = floor u) ∧
      (∀ i, 0 < w i → (∑ u ∈ C, a u i) = budget i) := by
  have left := sum_le_sum valid
  have x (i : ι) (_ : i ∈ univ) := mul_le_mul_of_nonneg_left (charge i) (nn i)
  have right := sum_le_sum x
  have swap : (∑ u ∈ C, ∑ i, w i * a u i) = ∑ i, w i * ∑ u ∈ C, a u i := by
    simp only [mul_sum]
    rw [sum_comm]
  constructor
  · intro e
    have leq := le_antisymm left (swap.le.trans (right.trans e.ge))
    have req := le_antisymm right (e.ge.trans (left.trans swap.le))
    refine ⟨fun u h => ((sum_eq_sum_iff_of_le valid).mp leq u h).symm,fun i pos => ?_⟩
    exact mul_left_cancel₀ pos.ne' ((sum_eq_sum_iff_of_le x).mp req i (mem_univ _))
  rintro ⟨flat,tight⟩
  rw [sum_congr rfl (fun u m => (flat u m).symm),swap]
  apply sum_congr rfl
  intro i _
  rcases (nn i).eq_or_lt with z|p
  · rw [← z,zero_mul,zero_mul]
  rw [tight i p]

end
end VSA.Layered
#print axioms VSA.Layered.price
#print axioms VSA.Layered.characterize
#print axioms VSA.Layered.mixed
#print axioms VSA.Layered.equality

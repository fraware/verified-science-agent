import Mathlib.Data.Real.Basic
import Mathlib.Algebra.Order.BigOperators.Group.Finset
import Mathlib.Algebra.BigOperators.Ring.Finset
import Mathlib.Analysis.Convex.Radon
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.NormNum

/-! Local versus simultaneous feasibility for a finite collection of reports. -/
namespace VSA.Compatibility

variable {ι : Type} {d : ℕ}

def Fits {E : Type} (F : ι → Set E) (s : Finset ι) :=
  ∃ x, ∀ i ∈ s, x ∈ F i

def Local {E : Type} (F : ι → Set E) (s : Finset ι) (k : ℕ) :=
  ∀ t ⊆ s, t.card ≤ k → Fits F t

def Conflict {E : Type} (F : ι → Set E) (t : Finset ι) :=
  ¬ Fits F t ∧ ∀ u : Finset ι, u ⊂ t → Fits F u

section
variable {E : Type} [AddCommGroup E] [Module ℝ E] [FiniteDimensional ℝ E]
    {F : ι → Set E} {s : Finset ι}

theorem cutoff (hc : ∀ i ∈ s, Convex ℝ (F i)) :
    Fits F s ↔ Local F s (Module.finrank ℝ E + 1) := by
  constructor
  · rintro ⟨x,h⟩ t ht _
    exact ⟨x, fun i hi => h i (ht hi)⟩
  · intro h
    have eq (t : Finset ι) : Fits F t ↔ (⋂ i ∈ t, F i).Nonempty := by
      simp only [Fits, Set.Nonempty, Set.mem_iInter]
    exact (eq s).mpr (Convex.helly_theorem' hc fun t ht hn => (eq t).mp (h t ht hn))

/-- The obstruction spectrum characterizes every local test budget, including pairs.
The minimum is taken over subsets of this panel, not over arbitrary constraints. -/
theorem hidden_iff (hc : ∀ i ∈ s, Convex ℝ (F i)) (k : ℕ) :
    Local F s k ∧ ¬ Fits F s ↔
    (∃ t ⊆ s, Conflict F t ∧ t.card ≤ Module.finrank ℝ E + 1) ∧
    (∀ t ⊆ s, Conflict F t → k < t.card) := by
  classical
  have minimal (u : Finset ι) (hu : ¬ Fits F u) : ∃ t ⊆ u, Conflict F t := by
    let bad := u.powerset.filter (fun t => ¬ Fits F t)
    have mem (t : Finset ι) : t ∈ bad ↔ t ⊆ u ∧ ¬ Fits F t := by simp [bad]
    obtain ⟨t,ht,hm⟩ := bad.exists_min_image Finset.card ⟨u,(mem u).mpr ⟨by rfl,hu⟩⟩
    obtain ⟨sub,fail⟩ := (mem t).mp ht
    refine ⟨t,sub,fail,?_⟩
    intro v hv
    apply Classical.byContradiction
    intro hn
    exact not_le_of_gt (Finset.card_lt_card hv) (hm v ((mem v).mpr ⟨hv.1.trans sub,hn⟩))
  constructor
  · rintro ⟨hl,hn⟩
    obtain ⟨t,ht,hm⟩ := minimal s hn
    refine ⟨⟨t,ht,hm,?_⟩, fun u hu h => lt_of_not_ge fun le => h.1 (hl u hu le)⟩
    apply le_of_not_gt
    intro h
    apply hm.1
    apply (cutoff (F := F) (s := t) fun i hi => hc i (ht hi)).mpr
    intro u hu le
    exact hm.2 u ⟨hu, fun rev => not_le_of_gt h ((Finset.card_le_card rev).trans le)⟩
  · rintro ⟨⟨t,ht,hm,_⟩,big⟩
    constructor
    · intro u hu le
      apply Classical.byContradiction
      intro hn
      obtain ⟨v,hv,bad⟩ := minimal u hn
      exact not_le_of_gt (big v (hv.trans hu) bad) ((Finset.card_le_card hv).trans le)
    · rintro ⟨x,hx⟩
      exact hm.1 ⟨x,fun i hi => hx i (ht hi)⟩
end

abbrev Weights (d : ℕ) := Fin d → ℝ

/-- Last weight is 1 minus the sum of the explicit weights. -/
def Simplex (x : Weights d) := (∀ j, 0 ≤ x j) ∧ ∑ j, x j ≤ 1

structure Band (d : ℕ) where
  base : ℝ
  delta : Weights d
  lo : ℝ
  hi : ℝ

def Band.value (r : Band d) (x : Weights d) := r.base + ∑ j, x j * r.delta j

def Band.region (r : Band d) : Set (Weights d) :=
  {x | Simplex x ∧ r.lo ≤ r.value x ∧ r.value x ≤ r.hi}

theorem from_data (x data : Weights d) (last lo hi : ℝ) :
    (Band.mk last (fun j => data j - last) lo hi).value x =
      (1 - ∑ j, x j)*last + ∑ j, x j * data j := by
  simp only [Band.value, mul_sub, Finset.sum_sub_distrib, ← Finset.sum_mul]
  ring

theorem convex_region (r : Band d) : Convex ℝ r.region := by
  rintro x ⟨⟨hx,sx⟩,lx,ux⟩ y ⟨⟨hy,sy⟩,ly,uy⟩ a b ha hb hab
  have val : r.value (a • x + b • y) = a*r.value x + b*r.value y := by
    simp only [Band.value, Pi.add_apply, Pi.smul_apply, smul_eq_mul, add_mul, mul_assoc,
      Finset.sum_add_distrib, ← Finset.mul_sum]
    linarith only [congrArg (fun z => z*r.base) hab]
  refine ⟨⟨fun j => add_nonneg (mul_nonneg ha (hx j)) (mul_nonneg hb (hy j)),?_⟩,?_⟩
  · simp only [Pi.add_apply, Pi.smul_apply, smul_eq_mul, Finset.sum_add_distrib, ← Finset.mul_sum]
    linarith only [mul_le_mul_of_nonneg_left sx ha, mul_le_mul_of_nonneg_left sy hb,hab]
  · rw [val]
    constructor
    · linarith only [mul_le_mul_of_nonneg_left lx ha, mul_le_mul_of_nonneg_left ly hb,
        congrArg (fun z => z*r.lo) hab]
    · linarith only [mul_le_mul_of_nonneg_left ux ha, mul_le_mul_of_nonneg_left uy hb,
        congrArg (fun z => z*r.hi) hab]

theorem panel_cutoff (r : ι → Band d) (s : Finset ι) :
    Fits (fun i => (r i).region) s ↔ Local (fun i => (r i).region) s (d+1) := by
  simpa only [Module.finrank_pi, Fintype.card_fin] using
    (cutoff (s := s) (F := fun i => (r i).region) fun i _ => convex_region (r i))

/-- Each column is a scaled indicator. Even positive-width reports can force
inspection of every one of the d+1 metrics. None indexes the last dataset. -/
def cap (d : ℕ) : Option (Fin d) → Band d
  | none => ⟨d+2, fun _ => -((d:ℝ)+2), 0, 1⟩
  | some i => ⟨0, fun j => if i = j then (d:ℝ)+2 else 0, 0, 1⟩

lemma cap_some (i : Fin d) (x : Weights d) :
    (cap d (some i)).value x = x i * (d+2) := by
  simp [Band.value, cap, mul_ite]

lemma cap_none (x : Weights d) :
    (cap d none).value x = (d+2) - (∑ j, x j) * (d+2) := by
  simp [Band.value, cap, ← Finset.sum_mul, sub_eq_add_neg]
  ring

theorem sharp (d : ℕ) : Conflict (fun i => (cap d i).region) Finset.univ := by
  classical
  constructor
  · rintro ⟨x,h⟩
    have hu := (h none (Finset.mem_univ _)).2.2
    rw [cap_none] at hu
    have each (i : Fin d) : x i * (d+2) ≤ 1 := by
      rw [← cap_some]
      exact (h (some i) (Finset.mem_univ _)).2.2
    have total := Finset.sum_le_sum (s := Finset.univ) (fun i _ => each i)
    simp only [← Finset.sum_mul, Finset.sum_const, Finset.card_univ, Fintype.card_fin,
      nsmul_eq_mul, mul_one] at total
    change (d:ℝ)+2 - _ ≤ 1 at hu
    linarith
  · intro s hs
    obtain ⟨i,_,hi⟩ := Finset.exists_of_ssubset hs
    cases i with
    | none =>
      refine ⟨0, ?_⟩
      rintro (_|j) hj
      · exact (hi hj).elim
      · simp [Band.region, Simplex, cap_some, cap, Band.value]
    | some i =>
      let x : Weights d := fun j => if i = j then 1 else 0
      have total : ∑ j, x j = 1 := by simp [x]
      have hx : Simplex x := ⟨fun j => by simp [x]; split <;> norm_num, total.le⟩
      refine ⟨x,?_⟩
      rintro (_|j) hj
      · refine ⟨hx,?_⟩
        rw [cap_none,total]
        simp [cap]
      · have ne : i ≠ j := by rintro rfl; exact hi hj
        refine ⟨hx,?_⟩
        rw [cap_some]
        simp [x,ne,cap]
end VSA.Compatibility
#print axioms VSA.Compatibility.hidden_iff
#print axioms VSA.Compatibility.from_data
#print axioms VSA.Compatibility.panel_cutoff
#print axioms VSA.Compatibility.sharp

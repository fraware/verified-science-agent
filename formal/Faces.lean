import Mathlib.LinearAlgebra.FiniteDimensional.Lemmas
import Mathlib.LinearAlgebra.Dimension.RankNullity
import Mathlib.LinearAlgebra.Dimension.Constructions
import Mathlib.Data.Fintype.Sum
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.FieldSimp

namespace VSA.Faces
open Module
open scoped BigOperators
noncomputable section
open Classical
variable {X I J K : Type} [AddCommGroup X] [Module ℝ X]

/-- Coordinates are translated so the origin belongs to the target. -/
structure Row (X : Type) [AddCommGroup X] [Module ℝ X] where
  f : X →ₗ[ℝ] ℝ
  b : ℝ
  pos : 0 ≤ b

abbrev Sys (X I : Type) [AddCommGroup X] [Module ℝ X] := I → Row X
def Bound (A : Sys X I) (x : X) (d : ℝ) := ∀ i, (A i).f x ≤ d*(A i).b
def Tang (A : Sys X I) (x : X) := ∀ i, (A i).b = 0 → (A i).f x ≤ 0
def Core (A : Sys X I) : Submodule ℝ X where
  carrier := {x | ∀ i, (A i).b = 0 → (A i).f x = 0}
  zero_mem' := by simp
  add_mem' := by
    intro x y hx hy i h
    rw [map_add,hx i h,hy i h,add_zero]
  smul_mem' := by
    intro c x hx i h
    rw [map_smul,hx i h,smul_zero]

def Same (B : Sys X I) (A : Sys X J) (C : Sys X K) :=
  ∀ x, Bound B x 1 → (Bound A x 1 ↔ Bound C x 1)

def Centered (B : Sys X I) (A : Sys X J) :=
  ∀ x, Bound B x 1 → Bound A x 1 → x ∈ Core B ⊓ Core A

variable {B : Sys X I} {A : Sys X J} {C : Sys X K} {x : X} {d e : ℝ}

theorem mono (h : Bound A x d) (le : d ≤ e) : Bound A x e :=
  fun i => (h i).trans (mul_le_mul_of_nonneg_right le (A i).pos)

theorem scale (A : Sys X J) (x : X) (hd : 0 < d) :
    Bound A (d⁻¹ • x) 1 ↔ Bound A x d := by
  simp only [Bound,map_smul,smul_eq_mul,one_mul,inv_mul_le_iff₀ hd]

theorem transfer (h : Same B A C) (hd : 0 < d) (hb : Bound B x d) :
    Bound A x d ↔ Bound C x d := by
  rw [← scale A x hd,← scale C x hd]
  exact h _ ((scale B x hd).mpr hb)

theorem eventual [Fintype J] (h : Tang A x) : ∃ t : ℝ, 0 < t ∧ Bound A x t := by
  let v := fun j => max 0 ((A j).f x / (A j).b)
  have nn (j) : 0 ≤ v j := le_max_left _ _
  refine ⟨1 + ∑ j, v j,by linarith [Finset.sum_nonneg (s := Finset.univ) (fun j _ => nn j)],?_⟩
  intro j
  rcases (A j).pos.eq_or_lt with z|p
  · rw [← z,mul_zero]
    exact h j z.symm
  apply (div_le_iff₀ p).mp
  have le : v j ≤ ∑ k, v k := Finset.single_le_sum (f := v) (fun k _ => nn k) (Finset.mem_univ _)
  exact (le_max_right _ _).trans (show v j ≤ _ by linarith)

theorem along [Fintype I] [Fintype J] (u : Tang B x) (v : Tang A x) :
    ∃ t : ℝ, 0 < t ∧ Bound B x t ∧ Bound A x t := by
  obtain ⟨a,ha,ua⟩ := eventual u
  obtain ⟨b,_,vb⟩ := eventual v
  exact ⟨max a b,ha.trans_le (le_max_left _ _),mono ua (le_max_left _ _),mono vb (le_max_right _ _)⟩

theorem tight (h : Bound A x d) : Tang A x :=
  fun i e => by simpa [e] using h i

theorem coreTang (h : x ∈ Core A) : Tang A x := fun j hj => (h j hj).le

theorem radial (c : Centered B A) (hd : 0 < d) (hb : Bound B x d)
    (ha : Bound A x d) : x ∈ Core B ⊓ Core A := by
  have h := c _ ((scale B x hd).mpr hb) ((scale A x hd).mpr ha)
  simpa [smul_smul,hd.ne'] using (Core B ⊓ Core A).smul_mem d h

/-- On the target span the active alternative inequalities vanish. -/
theorem flat [Fintype I] [Fintype J] (h : Same B A C) (hx : x ∈ Core B ⊓ Core A) :
    x ∈ Core C := by
  have aux (y : X) (hy : y ∈ Core B ⊓ Core A) : Tang C y := by
    obtain ⟨t,ht,u,v⟩ := along (coreTang hy.1) (coreTang hy.2)
    exact tight ((transfer h ht u).mp v)
  intro j hj
  have neg := aux (-x) ((Core B ⊓ Core A).neg_mem hx) j hj
  rw [map_neg] at neg
  exact le_antisymm (aux x hx j hj) (neg_nonpos.mp neg)

/-- Uniformly decrease the right side when all nonimplicit rows are strict. -/
theorem decrease [Fintype J] (hd : 0 < d) (h : Tang A x)
    (strict : ∀ j, 0 < (A j).b → (A j).f x < d*(A j).b) :
    ∃ e, 0 < e ∧ e < d ∧ Bound A x e := by
  suffices ∀ S : Finset J, ∃ e, 0 < e ∧ e < d ∧ ∀ j ∈ S, (A j).f x ≤ e*(A j).b by
    simpa [Bound] using this Finset.univ
  intro S
  induction S using Finset.induction_on with
  | empty => exact ⟨d/2,by linarith,by linarith,by simp⟩
  | @insert j S _ ih =>
    obtain ⟨e,he,ed,old⟩ := ih
    rcases (A j).pos.eq_or_lt with z|p
    · refine ⟨e,he,ed,?_⟩
      intro i hi
      rcases Finset.mem_insert.mp hi with rfl|a
      · rw [← z,mul_zero]; exact h i z.symm
      exact old i a
    let a := (A j).f x / (A j).b
    refine ⟨max e a,he.trans_le (le_max_left _ _),
      max_lt ed ((div_lt_iff₀ p).mpr (strict j p)),?_⟩
    intro i hi
    rcases Finset.mem_insert.mp hi with rfl|m
    · exact (div_le_iff₀ p).mp (le_max_right _ _)
    exact (old i m).trans (mul_le_mul_of_nonneg_right (le_max_left _ _) (A i).pos)

end
end VSA.Faces

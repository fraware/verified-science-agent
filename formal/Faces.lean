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

def Restrict (A : Sys X J) (S : Finset J) : Sys X (↥S) := fun j => A j.val

def Covers (B : Sys X I) (A : Sys X J) (S : Finset J) :=
  ∀ x, x ∈ Core B ⊓ Core A → Bound B x 1 → Bound (Restrict A S) x 1 → Bound A x 1

structure Facets (B : Sys X I) (A : Sys X J) (S : Finset J) : Prop where
  cover : Covers B A S
  positive : ∀ j ∈ S, 0 < (A j).b
  privatePt : ∀ j ∈ S, ∃ x ∈ Core B ⊓ Core A, Bound B x 1 ∧ (A j).b < (A j).f x ∧
    ∀ k ∈ S, k ≠ j → (A k).f x ≤ (A k).b

theorem facets [Fintype J] (B : Sys X I) (A : Sys X J) : ∃ S, Facets B A S := by
  let D := Finset.univ.filter fun j => 0 < (A j).b
  let P := D.powerset.filter (Covers B A)
  have ok : D ∈ P := by
    refine Finset.mem_filter.mpr ⟨Finset.mem_powerset.mpr (Finset.Subset.refl _),?_⟩
    intro x hx _ h j
    rcases (A j).pos.eq_or_lt with z|p
    · rw [hx.2 j z.symm,← z,mul_zero]
    exact h ⟨j,Finset.mem_filter.mpr ⟨Finset.mem_univ _,p⟩⟩
  obtain ⟨S,hs,least⟩ := Finset.exists_min_image P Finset.card ⟨D,ok⟩
  obtain ⟨sub,cover⟩ := Finset.mem_filter.mp hs
  refine ⟨S,cover,fun j hj => (Finset.mem_filter.mp (Finset.mem_powerset.mp sub hj)).2,?_⟩
  intro j hj
  have n : ¬ Covers B A (S.erase j) := by
    intro h
    exact not_le.mpr (Finset.card_lt_card (Finset.erase_ssubset hj))
      (least _ (Finset.mem_filter.mpr ⟨Finset.mem_powerset.mpr
        ((Finset.erase_subset _ _).trans (Finset.mem_powerset.mp sub)),h⟩))
  unfold Covers at n
  push_neg at n
  obtain ⟨x,hx,b,h,bad⟩ := n
  refine ⟨x,hx,b,?_,?_⟩
  · by_contra! le
    apply bad
    apply cover x hx b
    rintro ⟨k,hk⟩
    by_cases e : k = j
    · subst k
      simpa [Restrict] using le
    exact h ⟨k,Finset.mem_erase.mpr ⟨e,hk⟩⟩
  exact fun k hk ne => by simpa [Restrict] using h ⟨k,Finset.mem_erase.mpr ⟨ne,hk⟩⟩

def Strict (A : Sys X J) (x : X) (d : ℝ) :=
  Tang A x ∧ ∀ j, 0 < (A j).b → (A j).f x < d*(A j).b

variable {S : Finset J}
theorem boundary (h : Facets B A S) (i : ↥S) :
    ∃ x ∈ Core B ⊓ Core A, Strict B x 1 ∧ Bound B x 1 ∧ Bound A x 1 ∧
      (A i.val).f x = (A i.val).b ∧
      ∀ j ∈ S, j ≠ i.val → (A j).f x < (A j).b := by
  obtain ⟨x,hx,b,lt,others⟩ := h.privatePt i.val i.property
  have pos := h.positive i.val i.property
  let t := (A i.val).b / (A i.val).f x
  have pt : 0 < t := div_pos pos (pos.trans lt)
  have st : t < 1 := (div_lt_one (pos.trans lt)).mpr lt
  have hit : (A i.val).f (t • x) = (A i.val).b := by
    rw [map_smul,smul_eq_mul,div_mul_cancel₀ _ (pos.trans lt).ne']
  have hb : Bound B (t • x) 1 := by
    intro j
    rw [map_smul,smul_eq_mul]
    exact (mul_le_mul_of_nonneg_left (b j) pt.le).trans (by nlinarith [(B j).pos])
  have g : t • x ∈ Core B ⊓ Core A := (Core B ⊓ Core A).smul_mem t hx
  have o (j) (hj : j ∈ S) (ne : j ≠ i.val) : (A j).f (t • x) < (A j).b := by
    rw [map_smul,smul_eq_mul]
    exact (mul_le_mul_of_nonneg_left (others j hj ne) pt.le).trans_lt
      (by nlinarith [h.positive j hj])
  refine ⟨_,g,⟨tight hb,?_⟩,hb,h.cover _ g hb ?_,hit,o⟩
  · intro j p
    rw [map_smul,smul_eq_mul]
    exact (mul_le_mul_of_nonneg_left (b j) pt.le).trans_lt (by nlinarith)
  rintro ⟨j,hj⟩
  simp only [Restrict,one_mul]
  by_cases e : j = i.val
  · subst j; exact hit.le
  exact (o j hj e).le

theorem contract [Fintype I] [Fintype J] (hd : 0 < d)
    (b : Strict B x d) (a : Strict A x d) :
    ∃ e, 0 < e ∧ e < d ∧ Bound B x e ∧ Bound A x e := by
  obtain ⟨u,hu,ud,hb⟩ := decrease hd b.1 b.2
  obtain ⟨v,_,vd,ha⟩ := decrease hd a.1 a.2
  exact ⟨max u v,hu.trans_le (le_max_left _ _),max_lt ud vd,
    mono hb (le_max_left _ _),mono ha (le_max_right _ _)⟩

theorem force [Fintype I] [Fintype J] [Fintype K] (h : Facets B A S)
    (eq : Same B A C) :
    ∃ f : ↥S → {j // (C j).b ≠ 0}, Function.Injective f := by
  choose y hy using boundary h
  have need (i : ↥S) : ∃ j : {j // (C j).b ≠ 0}, (C j.val).f (y i) = (C j.val).b := by
    obtain ⟨_,b,u,v,hit,_⟩ := hy i
    have hc := (eq _ u).mp v
    by_contra! n
    have strict : Strict C (y i) 1 := by
      refine ⟨tight hc,?_⟩
      intro j p
      exact lt_of_le_of_ne (hc j) (by rw [one_mul]; exact n ⟨j,p.ne'⟩)
    obtain ⟨e,he,lt,b',c'⟩ := contract one_pos b strict
    have bad := (transfer eq he b').mpr c' i.val
    nlinarith [h.positive _ i.property]
  choose f hf using need
  refine ⟨f,?_⟩
  intro i j e
  by_contra ne
  obtain ⟨xi,bi,_,ai,_,oi⟩ := hy i
  obtain ⟨xj,bj,_,aj,_,oj⟩ := hy j
  have g : y i + y j ∈ Core B ⊓ Core A := (Core B ⊓ Core A).add_mem xi xj
  have strict : Strict B (y i + y j) 2 := by
    refine ⟨coreTang g.1,?_⟩
    intro l p
    rw [map_add]
    linarith [bi.2 l p,bj.2 l p]
  have other : Strict (Restrict A S) (y i + y j) 2 := by
    constructor
    · exact fun l z => (g.2 l.val z).le
    rintro ⟨l,hl⟩ _
    simp only [Restrict,map_add]
    by_cases a : l = i.val
    · have b : l ≠ j.val := fun z => ne (Subtype.ext (a.symm.trans z))
      linarith [ai l,oj l hl b]
    linarith [aj l,oi l hl a]
  obtain ⟨d,hd,lt,b',a'⟩ := contract (by norm_num : (0:ℝ) < 2) strict other
  have ha := h.cover _ ((Core B ⊓ Core A).smul_mem d⁻¹ g)
    ((scale B _ hd).mpr b') ((scale _ _ hd).mpr a')
  have bad := (transfer eq hd b').mp ((scale _ _ hd).mp ha) (f j).val
  have fi := hf i
  rw [e] at fi
  rw [map_add,fi,hf j] at bad
  nlinarith [lt_of_le_of_ne (C (f j).val).pos (Ne.symm (f j).property)]

end
end VSA.Faces
#print axioms VSA.Faces.force

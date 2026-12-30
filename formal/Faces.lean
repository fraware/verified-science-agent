import Mathlib.Data.Real.Basic
import Mathlib.LinearAlgebra.Basis.VectorSpace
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

def H (B : Sys X I) (A : Sys X J) : Submodule ℝ (Core B) :=
  (Core A).comap (Core B).subtype
abbrev Gap (B : Sys X I) (A : Sys X J) := (Core B) ⧸ H B A
def Proper (B : Sys X I) (A : Sys X J) :=
  ∃ x, Bound B x 1 ∧ x ∉ Core B ⊓ Core A

variable [Fintype I] [Fintype J] [Fintype K] [FiniteDimensional ℝ X]

omit [Fintype J] in
theorem activeLower (c : Centered B A) (eq : Same B A C) (pr : Proper B A) :
    finrank ℝ (Gap B A) + 1 ≤ Fintype.card {j // (C j).b = 0} := by
  let T := {j // (C j).b = 0}
  have kill (u : Core B) (ok : Tang C u.val) : (H B A).mkQ u = 0 := by
    obtain ⟨t,ht,b,w⟩ := along (coreTang u.property) ok
    have hu := radial c ht b ((transfer eq ht b).mpr w)
    exact (Submodule.Quotient.mk_eq_zero _).mpr hu.2
  obtain ⟨j,hj⟩ : ∃ j, (C j).b = 0 := by
    by_contra! h
    obtain ⟨x,b,bad⟩ := pr
    obtain ⟨t,ht,u,v⟩ := along (tight b)
      (show Tang C x from fun i z => (h i z).elim)
    exact bad (radial c ht u ((transfer eq ht u).mpr v))
  obtain ⟨g,hg⟩ := (H B A).mkQ.exists_rightInverse_of_surjective (H B A).range_mkQ
  let L : Gap B A →ₗ[ℝ] (T → ℝ) :=
    LinearMap.pi fun i => (C i.val).f.comp ((Core B).subtype.comp g)
  have zero (u : Gap B A) (hu : ∀ i, L u i ≤ 0) : u = 0 := by
    have h := kill (g u) (fun i z => hu ⟨i,z⟩)
    exact (LinearMap.congr_fun hg u).symm.trans h
  have inj : Function.Injective L := by
    intro x y e
    exact sub_eq_zero.mp (zero (x-y) (by simp [map_sub,e]))
  have h := LinearMap.finrank_le_finrank_of_injective inj
  rw [Module.finrank_pi] at h
  rcases h.eq_or_lt with same|lt
  · have sur := (LinearMap.injective_iff_surjective_of_finrank_eq_finrank
      (f := L) (by rw [Module.finrank_pi,same])).mp inj
    obtain ⟨v,hv⟩ := sur (fun _ => -1)
    have z := zero v (by rw [hv]; intro; norm_num)
    have e := congrFun hv (⟨j,hj⟩ : T)
    simp [z] at e
  exact lt

def cost (B : Sys X I) (A : Sys X J) (S : Finset J) :=
  S.card + if Proper B A then finrank ℝ (Gap B A) + 1 else 0

theorem lower (h : Facets B A S) (c : Centered B A) (eq : Same B A C) :
    cost B A S ≤ Fintype.card K := by
  obtain ⟨f,inj⟩ := force h eq
  have b := Fintype.card_le_of_injective f inj
  rw [Fintype.card_coe] at b
  have e := Fintype.card_congr (Equiv.sumCompl fun j => (C j).b = 0)
  rw [Fintype.card_sum] at e
  rw [cost,← e,add_comm]
  apply Nat.add_le_add _ b
  split
  next p => exact activeLower c eq p
  exact Nat.zero_le _

omit [Fintype I] [Fintype J] in
/-- Coordinates of the quotient of the inherited face by the target
directions. Extend the coordinates arbitrarily outside the face. -/
theorem coordinates (B : Sys X I) (A : Sys X J) :
    ∃ L : X →ₗ[ℝ] (Fin (finrank ℝ (Gap B A)) → ℝ),
      ∀ x ∈ Core B, L x = 0 ↔ x ∈ Core A := by
  let e := (Module.finBasis ℝ (Gap B A)).equivFun
  obtain ⟨L,eq⟩ := (e.toLinearMap.comp (H B A).mkQ).exists_extend
  refine ⟨L,?_⟩
  intro x hx
  let u : Core B := ⟨x,hx⟩
  have le : L x = e ((H B A).mkQ u) := LinearMap.congr_fun eq u
  rw [le,map_eq_zero_iff e e.injective]
  exact Submodule.Quotient.mk_eq_zero _

def pack {D : Type} [Fintype D] (B : Sys X I) (L : X →ₗ[ℝ] (D → ℝ)) :
    Sys X (Option D) :=
  let Z := {i // (B i).b = 0}
  let l := fun j => (LinearMap.proj j).comp L
  fun k => ⟨match k with
    | some j => l j
    | none => -((∑ i : Z, (B i.val).f) + ∑ j, l j), 0, le_refl _⟩

omit [FiniteDimensional ℝ X] in
theorem packIff {D : Type} [Fintype D] (L : X →ₗ[ℝ] (D → ℝ))
    (b : Bound B x 1) : Bound (pack B L) x 1 ↔ x ∈ Core B ∧ L x = 0 := by
  let Z := {i // (B i).b = 0}
  have bz (i : Z) := tight b i.val i.property
  have zero : (pack B L none).f x =
      -((∑ i : Z, (B i.val).f x) + ∑ j, L x j) := by
    simp [pack,LinearMap.sum_apply,Z]
  constructor
  · intro h
    have l (j) : L x j ≤ 0 := by simpa [pack] using h (some j)
    have z := h none
    rw [zero,show (pack B L none).b = 0 from rfl,mul_zero] at z
    have a := Finset.sum_nonpos (s := Finset.univ) (fun i _ => bz i)
    have d := Finset.sum_nonpos (s := Finset.univ) (fun j _ => l j)
    constructor
    · intro i hi
      have u := Finset.single_le_sum (f := fun i : Z => -(B i.val).f x)
        (fun i _ => neg_nonneg.mpr (bz i)) (Finset.mem_univ (⟨i,hi⟩ : Z))
      rw [Finset.sum_neg_distrib] at u
      change -(B i).f x ≤ _ at u
      linarith [tight b i hi]
    ext j
    have u := Finset.single_le_sum (f := fun j => -L x j)
      (fun j _ => neg_nonneg.mpr (l j)) (Finset.mem_univ j)
    rw [Finset.sum_neg_distrib] at u
    change L x j = 0
    change -L x j ≤ -(∑ k, L x k) at u
    exact le_antisymm (l j) (by linarith only [z,a,u])
  rintro ⟨hb,hl⟩ (_|j)
  · rw [zero,Finset.sum_eq_zero (fun (i : Z) _ => hb i.val i.property),hl]
    simp [pack]
  simp [pack,hl]

omit [Fintype J] in
theorem synthesize (c : Centered B A) (h : Facets B A S) :
    ∃ (K : Type) (_ : Fintype K) (C : Sys X K), Same B A C ∧ Fintype.card K = cost B A S := by
  by_cases pr : Proper B A
  · obtain ⟨L,hl⟩ := coordinates B A
    let D := Option (Fin (finrank ℝ (Gap B A)))
    let R : Sys X (D ⊕ ↥S) := Sum.elim (pack B L) (Restrict A S)
    refine ⟨_,inferInstance,R,?_,?_⟩
    · intro x b
      constructor
      · intro a j
        have g := c x b a
        cases j with
        | inl i => exact (packIff L b).mpr ⟨g.1,(hl x g.1).mpr g.2⟩ i
        | inr i => exact a i.val
      intro r
      obtain ⟨u,v⟩ := (packIff L b).mp (fun j => r (.inl j))
      exact h.cover _ ⟨u,(hl x u).mp v⟩ b (fun j => r (.inr j))
    simp [cost,pr,D,add_comm]
  refine ⟨↥S,inferInstance,Restrict A S,?_,by simp [cost,pr]⟩
  intro x b
  have g : x ∈ Core B ⊓ Core A := by
    by_contra n
    exact pr ⟨x,b,n⟩
  exact ⟨fun a j => a j.val,h.cover x g b⟩

section Geometry
omit [FiniteDimensional ℝ X]

def Face (B : Sys X I) (D : Set X) :=
  (∀ x ∈ D, Bound B x 1) ∧
  (∀ x ∈ D, ∀ y ∈ D, ∀ t : ℝ, 0 ≤ t → t ≤ 1 → t • x + (1-t) • y ∈ D) ∧
  ∀ x y, Bound B x 1 → Bound B y 1 → ∀ t : ℝ, 0 < t → t < 1 →
    t • x + (1-t) • y ∈ D → x ∈ D

def inherited (B : Sys X I) : Set X := {x | Bound B x 1 ∧ x ∈ Core B}
def target (B : Sys X I) (A : Sys X J) : Set X := {x | Bound B x 1 ∧ Bound A x 1}

omit [Fintype I] in
theorem isFace (B : Sys X I) : Face B (inherited B) := by
  refine ⟨fun _ h => h.1,?_,?_⟩
  · intro x hx y hy t ht u
    refine ⟨?_,(Core B).add_mem ((Core B).smul_mem _ hx.2) ((Core B).smul_mem _ hy.2)⟩
    intro i
    rw [map_add,map_smul,map_smul,smul_eq_mul,smul_eq_mul]
    linarith [mul_le_mul_of_nonneg_left (hx.1 i) ht,
      mul_le_mul_of_nonneg_left (hy.1 i) (sub_nonneg.mpr u)]
  intro x y bx by' t ht u h
  refine ⟨bx,?_⟩
  intro i hi
  have e := h.2 i hi
  rw [map_add,map_smul,map_smul,smul_eq_mul,smul_eq_mul] at e
  apply le_antisymm (tight bx i hi)
  apply nonneg_of_mul_nonneg_right _ ht
  linarith [mul_nonpos_of_nonneg_of_nonpos (sub_nonneg.mpr u.le) (tight by' i hi)]

theorem leastFace (B : Sys X I) {D : Set X} (h : Face B D) (z : (0:X) ∈ D) :
    inherited B ⊆ D := by
  rintro x ⟨bx,hx⟩
  obtain ⟨t,ht,b⟩ := eventual (coreTang ((Core B).neg_mem hx))
  let a := 1/(t+1)
  have p : 0 < a := div_pos one_pos (by linarith)
  have l : a < 1 := (div_lt_one (by linarith : 0 < t+1)).mpr (by linarith)
  apply h.2.2 x _ bx ((scale B _ ht).mpr b) a p l
  have e : (1-a)*t⁻¹ = a := by
    unfold a
    field_simp
    ring
  rw [smul_smul,e,smul_neg,add_neg_cancel]
  exact z

theorem faceSpan (B : Sys X I) : Submodule.span ℝ (inherited B) = Core B := by
  apply le_antisymm (Submodule.span_le.mpr fun _ h => h.2)
  intro x hx
  obtain ⟨d,p,b⟩ := eventual (coreTang hx)
  have u : d⁻¹ • x ∈ inherited B :=
    ⟨(scale B _ p).mpr b,(Core B).smul_mem _ hx⟩
  simpa [smul_smul,p.ne'] using
    (Submodule.span ℝ (inherited B)).smul_mem d (Submodule.subset_span u)

theorem targetSpan (c : Centered B A) :
    Submodule.span ℝ (target B A) = Core B ⊓ Core A := by
  apply le_antisymm (Submodule.span_le.mpr fun x h => c x h.1 h.2)
  intro x hx
  obtain ⟨d,p,b,a⟩ := along (coreTang hx.1) (coreTang hx.2)
  have u : d⁻¹ • x ∈ target B A := ⟨(scale B _ p).mpr b,(scale A _ p).mpr a⟩
  simpa [smul_smul,p.ne'] using
    (Submodule.span ℝ (target B A)).smul_mem d (Submodule.subset_span u)
end Geometry

theorem gapRank (c : Centered B A) :
    finrank ℝ (Gap B A) + finrank ℝ (Submodule.span ℝ (target B A)) =
    finrank ℝ (Submodule.span ℝ (inherited B)) := by
  rw [targetSpan c,faceSpan]
  let e : H B A ≃ₗ[ℝ] ↥(Core B ⊓ Core A) :=
    { toFun := fun x => ⟨x.val.val,x.val.property,x.property⟩
      invFun := fun x => ⟨⟨x.val,x.property.1⟩,x.property.2⟩
      left_inv := fun _ => rfl
      right_inv := fun _ => rfl
      map_add' := fun _ _ => rfl
      map_smul' := fun _ _ => rfl }
  rw [← e.finrank_eq]
  exact (H B A).finrank_quotient_add_finrank

theorem dimensionDrop (c : Centered B A) :
    Proper B A ↔ finrank ℝ (Submodule.span ℝ (target B A)) <
      finrank ℝ (Submodule.span ℝ {x | Bound B x 1}) := by
  rw [targetSpan c]
  let U := Submodule.span ℝ {x | Bound B x 1}
  have sub : Core B ⊓ Core A ≤ U := by
    rw [← targetSpan c]
    exact Submodule.span_mono fun _ h => h.1
  constructor
  · rintro ⟨x,b,n⟩
    exact Submodule.finrank_lt_finrank_of_lt
      ⟨sub,fun h => n (h (Submodule.subset_span b))⟩
  intro lt
  by_contra! h
  have rev : U ≤ Core B ⊓ Core A := by
    apply Submodule.span_le.mpr
    intro x hx
    by_contra n
    exact h ⟨x,hx,n⟩
  exact not_le.mpr lt (Submodule.finrank_mono rev)

section Universal
omit [FiniteDimensional ℝ X]
def mid (x y : X) := (1/2:ℝ) • x + (1/2:ℝ) • y

/-- Finite averaging supplies a single point where only universal
equalities are tight, even if the set is unbounded or a singleton. -/
theorem center {D : Set X} (ne : D.Nonempty) (mix : ∀ x ∈ D, ∀ y ∈ D, mid x y ∈ D)
    (f : I → X →ₗ[ℝ] ℝ) (b : I → ℝ) (valid : ∀ x ∈ D, ∀ i, f i x ≤ b i) :
    ∃ z ∈ D, ∀ i, f i z = b i → ∀ x ∈ D, f i x = b i := by
  suffices ∀ S : Finset I, ∃ z ∈ D, ∀ i ∈ S, f i z = b i → ∀ x ∈ D, f i x = b i by
    simpa using this Finset.univ
  intro S
  induction S using Finset.induction_on with
  | empty => obtain ⟨z,hz⟩ := ne; exact ⟨z,hz,by simp⟩
  | @insert i S _ ih =>
    obtain ⟨z,hz,h⟩ := ih
    by_cases all : ∀ x ∈ D, f i x = b i
    · refine ⟨z,hz,?_⟩
      intro j hj
      rcases Finset.mem_insert.mp hj with rfl|a
      · exact fun _ => all
      exact h j a
    push_neg at all
    obtain ⟨y,hy,n⟩ := all
    refine ⟨_,mix z hz y hy,?_⟩
    intro j hj e
    simp only [mid,map_add,map_smul,smul_eq_mul] at e
    rcases Finset.mem_insert.mp hj with rfl|a
    · exact (n (by linarith [valid z hz j,valid y hy j])).elim
    exact h j a (by linarith [valid z hz j,valid y hy j])

structure ProperFace (T D : Set X) : Prop where
  sub : D ⊆ T
  ne : D.Nonempty
  proper : D ≠ T
  convex : ∀ x ∈ D, ∀ y ∈ D, ∀ t : ℝ, 0 ≤ t → t ≤ 1 → t • x + (1-t) • y ∈ D
  absorb : ∀ x ∈ T, ∀ y ∈ T, ∀ t : ℝ, 0 < t → t < 1 → t • x + (1-t) • y ∈ D → x ∈ D

def NewFacet (B : Sys X I) (A : Sys X J) (D : Set X) :=
  ProperFace (target B A) D ∧
  (∀ E, ProperFace (target B A) E → D ⊆ E → E = D) ∧
  ¬ ∃ i, 0 < (B i).b ∧ ∀ x ∈ D, (B i).f x = (B i).b

def edge (B : Sys X I) (A : Sys X J) (i : J) : Set X :=
  {x | x ∈ target B A ∧ (A i).f x = (A i).b}

omit [Fintype I] in
theorem convexBound (x y : X) (u : Bound B x 1) (v : Bound B y 1)
    (t : ℝ) (p : 0 ≤ t) (q : t ≤ 1) : Bound B (t • x + (1-t) • y) 1 := by
  intro i
  rw [map_add,map_smul,map_smul,smul_eq_mul,smul_eq_mul]
  linarith [mul_le_mul_of_nonneg_left (u i) p,mul_le_mul_of_nonneg_left (v i) (sub_nonneg.mpr q)]

omit [Fintype I] [Fintype J] in
theorem edgeFace (h : Facets B A S) (j : ↥S) :
    ProperFace (target B A) (edge B A j.val) := by
  obtain ⟨x,_,_,b,a,e,_⟩ := boundary h j
  refine ⟨fun _ h => h.1,⟨x,⟨b,a⟩,e⟩,?_,?_,?_⟩
  · intro eq
    have z : (0:X) ∈ target B A := ⟨fun i => by simpa using (B i).pos,
      fun i => by simpa using (A i).pos⟩
    have v := (show (0:X) ∈ edge B A j.val from eq.symm ▸ z).2
    rw [map_zero] at v
    exact (h.positive j.val j.property).ne v
  · intro x u y v t p q
    refine ⟨⟨convexBound x y u.1.1 v.1.1 t p q,convexBound x y u.1.2 v.1.2 t p q⟩,?_⟩
    rw [map_add,map_smul,map_smul,smul_eq_mul,smul_eq_mul,u.2,v.2]
    ring
  intro x u y v t p q w
  refine ⟨u,?_⟩
  have g := w.2
  rw [map_add,map_smul,map_smul,smul_eq_mul,smul_eq_mul] at g
  have le := u.2 j.val
  rw [one_mul] at le
  apply le.antisymm
  apply le_of_mul_le_mul_left _ p
  linarith [mul_le_mul_of_nonneg_left (v.2 j.val) (sub_nonneg.mpr q.le)]

theorem excludesZero (c : Centered B A) {D : Set X} (h : ProperFace (target B A) D) :
    (0:X) ∉ D := by
  intro z
  apply h.proper
  apply Set.Subset.antisymm h.sub
  intro x hx
  have hn := (Core B ⊓ Core A).neg_mem (c x hx.1 hx.2)
  obtain ⟨t,ht,b,a⟩ := along (coreTang hn.1) (coreTang hn.2)
  let r := 1/(t+1)
  have p : 0 < r := div_pos one_pos (by linarith)
  have l : r < 1 := (div_lt_one (by linarith : 0 < t+1)).mpr (by linarith)
  apply h.absorb x hx _ ⟨(scale B _ ht).mpr b,(scale A _ ht).mpr a⟩ r p l
  have e : (1-r)*t⁻¹ = r := by
    unfold r
    have tp : t+1 ≠ 0 := by linarith
    field_simp
    ring
  rw [smul_smul,e,smul_neg,add_neg_cancel]
  exact z

theorem faceCover (c : Centered B A) (h : Facets B A S) {D : Set X}
    (d : ProperFace (target B A) D) :
    (∃ i, 0 < (B i).b ∧ ∀ x ∈ D, (B i).f x = (B i).b) ∨
    ∃ j : ↥S, D ⊆ edge B A j.val := by
  let R : Sys X (I ⊕ ↥S) := Sum.elim B (Restrict A S)
  have mix (x) (hx : x ∈ D) (y) (hy : y ∈ D) : mid x y ∈ D := by
    simpa only [mid,show (1:ℝ)-1/2 = 1/2 by norm_num] using
      d.convex x hx y hy (1/2) (by norm_num) (by norm_num)
  have valid (x) (hx : x ∈ D) (i : I ⊕ ↥S) : (R i).f x ≤ (R i).b := by
    cases i with
    | inl i => simpa [R] using (d.sub hx).1 i
    | inr i => simpa [R,Restrict] using (d.sub hx).2 i.val
  obtain ⟨z,hz,univ⟩ := center d.ne mix (fun i => (R i).f) (fun i => (R i).b) valid
  have g := c z (d.sub hz).1 (d.sub hz).2
  apply Classical.byContradiction
  intro n
  have b : Strict B z 1 := by
    refine ⟨coreTang g.1,?_⟩
    intro i p
    rw [one_mul]
    apply lt_of_le_of_ne (valid z hz (.inl i))
    intro eq
    exact n (Or.inl ⟨i,p,univ (.inl i) eq⟩)
  have a : Strict (Restrict A S) z 1 := by
    refine ⟨fun j hj => (g.2 j.val hj).le,?_⟩
    intro j _
    rw [one_mul]
    apply lt_of_le_of_ne (valid z hz (.inr j))
    intro eq
    exact n (Or.inr ⟨j,fun x hx => ⟨d.sub hx,univ (.inr j) eq x hx⟩⟩)
  obtain ⟨t,p,q,u,v⟩ := contract one_pos b a
  have u' := (scale B z p).mpr u
  have v' := h.cover _ ((Core B ⊓ Core A).smul_mem _ g) u' ((scale _ z p).mpr v)
  have zero : (0:X) ∈ target B A := ⟨fun i => by simpa using (B i).pos,
    fun i => by simpa using (A i).pos⟩
  apply excludesZero c d
  apply d.absorb _ zero _ ⟨u',v'⟩ (1-t) (by linarith) (by linarith)
  simpa [smul_smul,p.ne'] using hz

theorem facetEquiv (c : Centered B A) (h : Facets B A S) :
    ∃ f : ↥S → Set X, Function.Injective f ∧ ∀ D, NewFacet B A D ↔ D ∈ Set.range f := by
  have unique (i j : ↥S) (sub : edge B A i.val ⊆ edge B A j.val) : i = j := by
    obtain ⟨x,_,_,b,a,e,o⟩ := boundary h i
    by_contra n
    exact (o j.val j.property (fun z => n (Subtype.ext z.symm))).ne
      (sub (show x ∈ edge B A i.val from ⟨⟨b,a⟩,e⟩)).2
  have fresh (i : ↥S) (E : Set X) (sub : edge B A i.val ⊆ E) :
      ¬ ∃ j, 0 < (B j).b ∧ ∀ x ∈ E, (B j).f x = (B j).b := by
    obtain ⟨x,_,l,b,a,e,_⟩ := boundary h i
    rintro ⟨j,p,t⟩
    have eq := t x (sub ⟨⟨b,a⟩,e⟩)
    linarith [l.2 j p]
  refine ⟨fun i => edge B A i.val,fun i j e => unique i j (le_of_eq e),?_⟩
  intro D
  constructor
  · rintro ⟨d,maximal,n⟩
    obtain ⟨j,s⟩ := (faceCover c h d).resolve_left n
    exact ⟨j,maximal _ (edgeFace h j) s⟩
  rintro ⟨i,rfl⟩
  refine ⟨edgeFace h i,?_,fresh i _ (Set.Subset.refl _)⟩
  intro E d sub
  obtain ⟨j,s⟩ := (faceCover c h d).resolve_left (fresh i E sub)
  have eq := unique i j (sub.trans s)
  subst j
  exact Set.Subset.antisymm s sub
end Universal

end
end VSA.Faces
#print axioms VSA.Faces.force
#print axioms VSA.Faces.lower
#print axioms VSA.Faces.synthesize
#print axioms VSA.Faces.isFace
#print axioms VSA.Faces.leastFace
#print axioms VSA.Faces.gapRank
#print axioms VSA.Faces.dimensionDrop
#print axioms VSA.Faces.facetEquiv

namespace VSA.Faces
open Classical
noncomputable section
variable {X I J K : Type} [AddCommGroup X] [Module ℝ X]

structure Raw (X I : Type) [AddCommGroup X] [Module ℝ X] where
  f : I → X →ₗ[ℝ] ℝ
  b : I → ℝ

def Holds (A : Raw X J) (z : X) := ∀ j, A.f j z ≤ A.b j
def Equivalent (B : Raw X I) (A : Raw X J) (C : Raw X K) :=
  ∀ x, Holds B x → (Holds A x ↔ Holds C x)
def translated (A : Raw X J) (z : X) (h : Holds A z) : Sys X J :=
  fun j => ⟨A.f j,A.b j - A.f j z,sub_nonneg.mpr (h j)⟩
def recover (C : Sys X K) (z : X) : Raw X K :=
  ⟨fun i => (C i).f,fun i => (C i).b + (C i).f z⟩

theorem shift (A : Raw X J) (z : X) (h : Holds A z) (x : X) :
    Bound (translated A z h) x 1 ↔ Holds A (x+z) := by
  simp [Bound,translated,Holds,le_sub_iff_add_le]

theorem back (C : Sys X K) (z x : X) :
    Bound C (x-z) 1 ↔ Holds (recover C z) x := by
  simp [Bound,Holds,recover,sub_le_iff_le_add]

theorem chooseCenter [Fintype I] [Fintype J] (B : Raw X I) (A : Raw X J)
    (ne : ∃ x, Holds B x ∧ Holds A x) :
    ∃ z, ∃ hb : Holds B z, ∃ ha : Holds A z,
      Centered (translated B z hb) (translated A z ha) := by
  let D := {x | Holds B x ∧ Holds A x}
  have avg {U : Type} (R : Raw X U) (x y : X) (u : Holds R x) (v : Holds R y) :
      Holds R (mid x y) := by
    intro i
    simp only [mid,map_add,map_smul,smul_eq_mul]
    linarith [u i,v i]
  have mix (x) (hx : x ∈ D) (y) (hy : y ∈ D) : mid x y ∈ D :=
    ⟨avg B x y hx.1 hy.1,avg A x y hx.2 hy.2⟩
  let f := Sum.elim B.f A.f
  let b := Sum.elim B.b A.b
  have valid (x) (hx : x ∈ D) (i : I ⊕ J) : f i x ≤ b i := by
    cases i with
    | inl i => exact hx.1 i
    | inr j => exact hx.2 j
  obtain ⟨z,hz,g⟩ := center (D := D) ne mix f b valid
  refine ⟨z,hz.1,hz.2,?_⟩
  intro x u v
  have h : x+z ∈ D := ⟨(shift B z hz.1 x).mp u,(shift A z hz.2 x).mp v⟩
  constructor
  · intro i e
    have eq : B.f i z = B.b i := (sub_eq_zero.mp e).symm
    have a : B.f i (x+z) = B.b i := g (.inl i) eq _ h
    rw [map_add,eq] at a
    exact add_right_cancel (a.trans (zero_add _).symm)
  intro j e
  have eq : A.f j z = A.b j := (sub_eq_zero.mp e).symm
  have a : A.f j (x+z) = A.b j := g (.inr j) eq _ h
  rw [map_add,eq] at a
  exact add_right_cancel (a.trans (zero_add _).symm)

def Minimum (B : Raw X I) (A : Raw X J) (n : ℕ) :=
  (∃ (K : Type) (_ : Fintype K) (C : Raw X K), Equivalent B A C ∧ Fintype.card K = n) ∧
  ∀ (K : Type) [Fintype K] (C : Raw X K), Equivalent B A C → n ≤ Fintype.card K

theorem minimum [Fintype I] [Fintype J] [FiniteDimensional ℝ X] (B : Raw X I) (A : Raw X J)
    (ne : ∃ x, Holds B x ∧ Holds A x) :
    ∃ z, ∃ hb : Holds B z, ∃ ha : Holds A z, ∃ S : Finset J,
      let U := translated B z hb
      let V := translated A z ha
      Centered U V ∧ Facets U V S ∧ Minimum B A (cost U V S) := by
  obtain ⟨z,b,a,c⟩ := chooseCenter B A ne
  obtain ⟨S,h⟩ := facets (translated B z b) (translated A z a)
  refine ⟨z,b,a,S,c,h,?_,?_⟩
  · obtain ⟨K,inst,C,eq,n⟩ := synthesize c h
    refine ⟨K,inst,recover C z,?_,n⟩
    intro x u
    have g := eq (x-z) ((shift B z b _).mpr (by simpa using u))
    rwa [shift,sub_add_cancel,back] at g
  intro K inst C eq
  have hz := (eq z b).mp a
  apply lower h c (C := translated C z hz)
  intro x u
  rw [shift,shift]
  exact eq _ ((shift B z b x).mp u)

theorem empty (B : Raw X I) (A : Raw X J) (bad : ¬∃ x, Holds B x ∧ Holds A x) :
    Minimum B A (if ∃ x, Holds B x then 1 else 0) := by
  split
  next h =>
    obtain ⟨x,hx⟩ := h
    refine ⟨⟨Unit,inferInstance,⟨fun _ => 0,fun _ => -1⟩,?_,by simp⟩,?_⟩
    · intro y hy
      exact iff_of_false (fun a => bad ⟨y,hy,a⟩) (by simp [Holds])
    intro K inst C eq
    by_contra! n
    have z := Fintype.card_eq_zero_iff.mp (by omega : Fintype.card K = 0)
    exact bad ⟨x,hx,(eq x hx).mpr (fun j => isEmptyElim j)⟩
  next h =>
    exact ⟨⟨Empty,inferInstance,⟨fun _ => 0,fun _ => 0⟩,
      fun x u => (h ⟨x,u⟩).elim,by simp⟩,fun _ _ _ _ => Nat.zero_le _⟩
end
end VSA.Faces
#print axioms VSA.Faces.minimum
#print axioms VSA.Faces.empty

namespace VSA.Faces
open Classical
noncomputable section
variable {X L I : Type} [AddCommGroup X] [Module ℝ X] [PartialOrder L]

/-- Group tests by their exact support. L may be the powerset of reports. -/
structure Rules (X L : Type) [AddCommGroup X] [Module ℝ X] where
  idx : L → Type
  finite : ∀ l, Fintype (idx l)
  rows : ∀ l, Raw X (idx l)

def passes (D : Raw X I) (R : Rules X L) (l : L) (x : X) :=
  Holds D x ∧ ∀ t ≤ l, Holds (R.rows t) x

def base (D : Raw X I) (R : Rules X L) (l : L) :
    Raw X (I ⊕ Σ t : {t : L // t < l}, R.idx t.val) :=
  ⟨Sum.elim D.f (fun p => (R.rows p.1.val).f p.2),
   Sum.elim D.b (fun p => (R.rows p.1.val).b p.2)⟩

theorem baseIff (D : Raw X I) (R : Rules X L) (l : L) (x : X) :
    Holds (base D R l) x ↔ Holds D x ∧ ∀ t < l, passes D R t x := by
  constructor
  · intro h
    have d : Holds D x := fun i => h (.inl i)
    exact ⟨d,fun _ lt => ⟨d,fun u le j => h (.inr ⟨⟨u,le.trans_lt lt⟩,j⟩)⟩⟩
  rintro ⟨d,h⟩ (i|⟨t,j⟩)
  · exact d i
  exact (h t.val t.property).2 _ le_rfl j

theorem passIff (D : Raw X I) (R : Rules X L) (l : L) (x : X) :
    passes D R l x ↔ Holds (base D R l) x ∧ Holds (R.rows l) x := by
  rw [baseIff]
  constructor
  · exact fun h => ⟨⟨h.1,fun t lt => ⟨h.1,fun u le => h.2 u (le.trans lt.le)⟩⟩,h.2 _ le_rfl⟩
  rintro ⟨⟨d,a⟩,b⟩
  refine ⟨d,?_⟩
  intro t le
  rcases le.eq_or_lt with rfl|lt
  · exact b
  exact (a t lt).2 _ le_rfl

theorem localIff [WellFoundedLT L] (D : Raw X I) (R T : Rules X L) :
    (∀ l x, passes D R l x ↔ passes D T l x) ↔
    ∀ l, Equivalent (base D R l) (R.rows l) (T.rows l) := by
  have inherited (l : L) (x : X)
      (h : ∀ t < l, passes D R t x ↔ passes D T t x) :
      Holds (base D R l) x ↔ Holds (base D T l) x := by
    rw [baseIff,baseIff]
    exact and_congr_right fun _ => forall_congr' fun t => forall_congr' (h t)
  constructor
  · intro h l x b
    have eq := h l x
    have g := (inherited l x (fun t _ => h t x)).mp b
    simpa only [passIff,b,g,true_and] using eq
  intro h l x
  refine wellFounded_lt.induction (C := fun t => passes D R t x ↔ passes D T t x) l ?_
  intro t ih
  rw [passIff,passIff,← inherited t x ih]
  exact and_congr_right (h t x)

def total [Fintype L] (R : Rules X L) : ℕ :=
  ∑ l, @Fintype.card (R.idx l) (R.finite l)

theorem sumMinimum [Fintype L] [WellFoundedLT L] (D : Raw X I) (R : Rules X L)
    (n : L → ℕ) (h : ∀ l, Minimum (base D R l) (R.rows l) (n l)) :
    (∃ T, (∀ l x, passes D R l x ↔ passes D T l x) ∧ total T = ∑ l, n l) ∧
    ∀ T, (∀ l x, passes D R l x ↔ passes D T l x) → (∑ l, n l) ≤ total T := by
  choose K inst C eq using fun l => (h l).1
  let T : Rules X L := ⟨K,inst,C⟩
  constructor
  · exact ⟨T,(localIff D R T).mpr (fun l => (eq l).1),
      Finset.sum_congr rfl fun l _ => (eq l).2⟩
  intro U hu
  exact Finset.sum_le_sum fun l _ =>
    by
      letI := U.finite l
      exact (h l).2 (U.idx l) (U.rows l) ((localIff D R U).mp hu l)
end
end VSA.Faces
#print axioms VSA.Faces.localIff
#print axioms VSA.Faces.sumMinimum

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
    <;> ring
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

end
end VSA.Faces
#print axioms VSA.Faces.force
#print axioms VSA.Faces.lower
#print axioms VSA.Faces.synthesize
#print axioms VSA.Faces.isFace
#print axioms VSA.Faces.leastFace
#print axioms VSA.Faces.gapRank
#print axioms VSA.Faces.dimensionDrop

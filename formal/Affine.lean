import Exact
import Mathlib.LinearAlgebra.Dual.Lemmas
import Mathlib.RingTheory.Polynomial.Basic

namespace VSA.Affine
open VSA.Adaptive VSA.Width Polynomial Module
noncomputable section
open Classical

variable {V : Type} [AddCommGroup V] [Module ℝ V] [FiniteDimensional ℝ V]

def accepts (b : Dual ℝ V) (f : ℕ → Dual ℝ V) (a : Panel) :=
  ∃ x : V, b x = 1 ∧ ∀ i ∈ a, f i x = 0

theorem criterion (b : Dual ℝ V) (f : ℕ → Dual ℝ V) (a : Panel) :
    accepts b f a ↔ b ∉ Submodule.span ℝ (f '' (a : Set ℕ)) := by
  let W := Submodule.span ℝ (f '' (a : Set ℕ))
  have mem (x : V) : x ∈ W.dualCoannihilator ↔ ∀ i ∈ a, f i x = 0 := by
    change x ∈ (W.dualCoannihilator : Set V) ↔ _
    unfold W
    rw [Submodule.coe_dualCoannihilator_span]
    simp
  have eq : W.dualCoannihilator.dualAnnihilator = W :=
    Subspace.dualCoannihilator_dualAnnihilator_eq
  change _ ↔ b ∉ W
  rw [← eq,Submodule.mem_dualAnnihilator]
  constructor
  · rintro ⟨x,h,g⟩ all
    exact one_ne_zero (h.symm.trans (all x ((mem x).mpr g)))
  intro h
  push_neg at h
  obtain ⟨x,hx,nz⟩ := h
  refine ⟨(b x)⁻¹ • x,by simp [nz],fun i hi => ?_⟩
  simp [(mem x).mp hx i hi]

theorem rankBound (s : Panel) (r : ℕ) (b : Dual ℝ V) (f : ℕ → Dual ℝ V)
    (bound : finrank ℝ V ≤ r+1) : Valid s r (accepts b f) := by
  constructor
  · rintro a t sub ⟨x,h,g⟩
    exact ⟨x,h,fun i hi => g i (sub hi)⟩
  intro a _ bad
  let v : ↥a → Dual ℝ V := fun i => f i.val
  obtain ⟨ι,z,inj,eq,li⟩ := exists_linearIndependent' ℝ v
  letI : Fintype ι := Fintype.ofInjective z inj
  let t := Finset.univ.image (fun i => (z i).val)
  have size := li.fintype_card_le_finrank
  rw [Subspace.dual_finrank_eq] at size
  refine ⟨t,?_,?_,Finset.card_image_le.trans (by rw [Finset.card_univ]; omega)⟩
  · intro j hj
    obtain ⟨i,_,rfl⟩ := Finset.mem_image.mp hj
    exact (z i).property
  have ea : Set.range v = f '' (a : Set ℕ) := by ext; simp [v]
  have et : Set.range (v ∘ z) = f '' (t : Set ℕ) := by ext; simp [t,v]
  rw [ea,et] at eq
  rwa [criterion,eq,← criterion]

abbrev Space (d : ℕ) := ↥(degreeLT ℝ (d+1))
def rows (d : ℕ) (i : ℕ) : Dual ℝ (Space d) :=
  (leval (Smallest.node i)).comp (degreeLT ℝ (d+1)).subtype
def target (d : ℕ) (c : ℝ) : Dual ℝ (Space d) :=
  (leval (0 : ℝ) - c • lcoeff ℝ d).comp (degreeLT ℝ (d+1)).subtype

theorem dimension (d : ℕ) : finrank ℝ (Space d) = d+1 := by
  rw [(degreeLTEquiv ℝ (d+1)).finrank_eq]
  simp

theorem degree (d : ℕ) (p : ℝ[X]) : p ∈ degreeLT ℝ (d+1) ↔ p.natDegree ≤ d := by
  rw [degreeLT_succ_eq_degreeLE,mem_degreeLE,natDegree_le_iff_degree_le]

theorem model (d : ℕ) (c : ℝ) : Smallest.fits d c = accepts (target d c) (rows d) := by
  funext a
  apply propext
  constructor
  · rintro ⟨p,h,e,g⟩
    exact ⟨⟨p,(degree d p).mpr h⟩,e,g⟩
  rintro ⟨p,h,g⟩
  exact ⟨p.val,(degree d _).mp p.property,h,g⟩

def systems (d : ℕ) : World := fun p =>
  ∃ (b : Dual ℝ (Space d)) (f : ℕ → Dual ℝ (Space d)), b ≠ 0 ∧ p = accepts b f

set_option maxHeartbeats 3000000 in
theorem affineExact (s : Panel) (d k : ℕ) (pos : 0 < d) (big : 2 ≤ s.card) :
    Win s (systems d) k ↔ width s.card d + 1 ≤ k := by
  letI : FiniteDimensional ℝ (Space d) := (degreeLTEquiv ℝ (d+1)).symm.finiteDimensional
  have unit : (1 : ℝ[X]) ∈ degreeLT ℝ (d+1) := (degree d _).mpr (by simp)
  let x : Space d := ⟨1,unit⟩
  have norm (c : ℝ) : target d c x = 1 := by
    change (1 : ℝ[X]).eval 0 - c * (1 : ℝ[X]).coeff d = 1
    simp [coeff_one,pos.ne']
  have nz (c : ℝ) : target d c ≠ 0 := by
    intro e
    have := norm c
    simp [e] at this
  apply sandwich s d k pos big
  · rintro p ⟨b,f,_,rfl⟩
    exact rankBound s d b f (dimension d).le
  let e := min d (s.card/2)
  have ed : e+1 ≤ d+1 := by unfold e; omega
  let restrict : (Fin (d+1) → ℝ) →ₗ[ℝ] (Fin (e+1) → ℝ) :=
    { toFun := fun f i => f (Fin.castLE ed i)
      map_add' := fun _ _ => rfl
      map_smul' := fun _ _ => rfl }
  let L : Space d →ₗ[ℝ] Space e :=
    (degreeLTEquiv ℝ (e+1)).symm.toLinearMap.comp
      (restrict.comp
        (degreeLTEquiv ℝ (d+1)).toLinearMap)
  have onto : Function.Surjective L := by
    intro y
    let a := (degreeLTEquiv ℝ (e+1)) y
    let b := fun i : Fin (d+1) => if h : i.val < e+1 then a ⟨i.val,h⟩ else 0
    refine ⟨(degreeLTEquiv ℝ (d+1)).symm b,?_⟩
    apply (degreeLTEquiv ℝ (e+1)).injective
    simp only [L,LinearMap.comp_apply,LinearEquiv.coe_coe,LinearEquiv.apply_symm_apply]
    ext i
    change b (Fin.castLE ed i) = a i
    simp [b]
  rintro p (⟨c,rfl⟩|rfl)
  · refine ⟨(target e c).comp L,fun i => (rows e i).comp L,?_,?_⟩
    · obtain ⟨q,h,_⟩ := (show accepts (target e c) (rows e) ∅ by
        rw [← model,Smallest.profile e (by unfold e; omega)]; simp; omega)
      obtain ⟨u,hu⟩ := onto q
      intro zero
      have hh := DFunLike.congr_fun zero u
      simp [hu,h] at hh
    change Smallest.fits e c = _
    rw [model]
    funext a
    apply propext
    constructor
    · rintro ⟨y,h,g⟩
      obtain ⟨u,rfl⟩ := onto y
      exact ⟨u,h,g⟩
    rintro ⟨u,h,g⟩
    exact ⟨L u,h,g⟩
  exact ⟨target d 0,fun _ => 0,nz 0,funext fun _ => propext
    ⟨fun _ => ⟨x,norm 0,fun _ _ => rfl⟩,fun _ => trivial⟩⟩
end
end VSA.Affine
#print axioms VSA.Affine.criterion
#print axioms VSA.Affine.affineExact

namespace VSA.Affine
open VSA.Adaptive VSA.Width Polynomial Module
noncomputable section

/-- Each world admits its own real affine realization, with one equation per label. -/
theorem family (w : World) (d : ℕ) :
    (∀ p, w p → systems d p) ↔
    ∀ p, w p → ∃ (b : Dual ℝ (Space d)) (f : ℕ → Dual ℝ (Space d)), b ≠ 0 ∧
      ∀ a : Panel, ¬p a ↔ b ∈ Submodule.span ℝ (f '' (a : Set ℕ)) := by
  classical
  letI : FiniteDimensional ℝ (Space d) := (degreeLTEquiv ℝ (d+1)).symm.finiteDimensional
  constructor
  · intro h p hp
    obtain ⟨b,f,nz,rfl⟩ := h p hp
    exact ⟨b,f,nz,fun a => by rw [criterion,not_not]⟩
  intro h p hp
  obtain ⟨b,f,nz,eq⟩ := h p hp
  refine ⟨b,f,nz,?_⟩
  funext a
  apply propext
  rw [criterion,← eq,not_not]

/-- A baseline with a minimum failure of size r+1 needs at least r dimensions. -/
theorem obstruction {s : Panel} {p : Oracle} {d r : ℕ} (rep : systems d p)
    (minimum : Smallest.Minimum p s (r+1)) : r ≤ d := by
  letI : FiniteDimensional ℝ (Space d) := (degreeLTEquiv ℝ (d+1)).symm.finiteDimensional
  obtain ⟨b,f,_,rfl⟩ := rep
  obtain ⟨⟨a,sub,bad,_⟩,safe⟩ := minimum
  obtain ⟨t,ta,fail,sz⟩ := (rankBound s d b f (dimension d).le).2 a sub bad
  by_contra h
  exact fail (safe t (ta.trans sub) (by omega))
end
end VSA.Affine
#print axioms VSA.Affine.family
#print axioms VSA.Affine.obstruction

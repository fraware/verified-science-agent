import Affine
import Compatibility

namespace VSA.Grouped
open VSA.Adaptive VSA.Width VSA.Affine Module
noncomputable section

def system (d : ℕ) : World := fun p =>
  ∃ (b : Dual ℝ (Space d)) (m : ℕ → ℕ) (f : ℕ → ℕ → Dual ℝ (Space d)), b ≠ 0 ∧
    ∀ a : Panel, p a ↔ ∃ x, b x = 1 ∧ ∀ i ∈ a, ∀ j < m i, 0 ≤ f i j x

theorem two (d : ℕ) (p : Oracle) (h : systems d p) : system d p := by
  obtain ⟨b,f,nz,rfl⟩ := h
  refine ⟨b,fun _ => 2,fun i j => if j = 0 then f i else -f i,nz,fun a => ?_⟩
  constructor
  · rintro ⟨x,e,g⟩
    refine ⟨x,e,fun i hi j _ => ?_⟩
    split <;> simp [g i hi]
  rintro ⟨x,e,g⟩
  refine ⟨x,e,fun i hi => ?_⟩
  have l := g i hi 0 (by decide)
  have u := g i hi 1 (by decide)
  simp at l u
  exact le_antisymm u l

theorem valid (s : Panel) (d : ℕ) (p : Oracle) (h : system d p) : Valid s d p := by
  classical
  letI : FiniteDimensional ℝ (Space d) := (Polynomial.degreeLTEquiv ℝ (d+1)).symm.finiteDimensional
  obtain ⟨b,m,f,nz,spec⟩ := h
  obtain ⟨z,hz⟩ := (show (1 : ℝ) ∈ LinearMap.range b by
    rw [Module.Dual.range_eq_top_of_ne_zero nz]; trivial)
  let F : ℕ → Set (LinearMap.ker b) := fun i =>
    {x | ∀ j < m i, 0 ≤ f i j (x.val+z)}
  have conv (i) : Convex ℝ (F i) := by
    intro x hx y hy a c ha hc eq j hj
    change 0 ≤ f i j ((a • x.val + c • y.val)+z)
    have id : (a • x.val + c • y.val)+z = a • (x.val+z)+c • (y.val+z) := by
      conv_lhs => rhs; rw [← one_smul ℝ z,← eq,add_smul]
      rw [smul_add,smul_add]
      abel
    rw [id,map_add,map_smul,map_smul]
    exact add_nonneg (mul_nonneg ha (hx j hj)) (mul_nonneg hc (hy j hj))
  have fits (a) : p a ↔ Compatibility.Fits F a := by
    rw [spec]
    constructor
    · rintro ⟨x,hx,g⟩
      refine ⟨⟨x-z,by rw [LinearMap.mem_ker,map_sub,hx,hz,sub_self]⟩,?_⟩
      intro i hi j hj
      change 0 ≤ f i j ((x-z)+z)
      rw [sub_add_cancel]
      exact g i hi j hj
    rintro ⟨x,g⟩
    exact ⟨x.val+z,by rw [map_add,hz,LinearMap.mem_ker.mp x.property,zero_add],g⟩
  have dim := Module.Dual.finrank_ker_add_one_of_ne_zero nz
  rw [dimension] at dim
  constructor
  · intro a t at' h
    obtain ⟨x,g⟩ := (fits t).mp h
    exact (fits a).mpr ⟨x,fun i hi => g i (at' hi)⟩
  intro a _ bad
  have fail := mt (fits a).mpr bad
  rw [Compatibility.cutoff (fun i _ => conv i)] at fail
  unfold Compatibility.Local at fail
  push_neg at fail
  obtain ⟨u,ua,sz,no⟩ := fail
  exact ⟨u,ua,mt (fits u).mp no,by omega⟩

theorem minimax (s : Panel) (d k : ℕ) (pos : 0 < d) (big : 2 ≤ s.card) :
    Win s (system d) k ↔ width s.card d + 1 ≤ k :=
  ⟨fun h => (affineExact s d k pos big).mp (grow h le_rfl (two d)),
    fun le => grow (uniform s d pos big) le (valid s d)⟩
end
end VSA.Grouped
#print axioms VSA.Grouped.minimax

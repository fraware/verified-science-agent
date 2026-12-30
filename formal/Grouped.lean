import Affine
import Halfspace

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
    by_cases h : j = 0 <;> simp [h,g i hi]
  rintro ⟨x,e,g⟩
  refine ⟨x,e,fun i hi => ?_⟩
  have l := g i hi 0 (by change 0 < 2; decide)
  have u := g i hi 1 (by change 1 < 2; decide)
  simp at l u
  exact le_antisymm u l

theorem valid (s : Panel) (d : ℕ) (p : Oracle) (h : system d p) : Valid s d p := by
  classical
  letI : FiniteDimensional ℝ (Space d) := (Polynomial.degreeLTEquiv ℝ (d+1)).symm.finiteDimensional
  obtain ⟨b,m,f,nz,spec⟩ := h
  exact helly s d p (dimension d) b m f nz spec

theorem minimax (s : Panel) (d k : ℕ) (pos : 0 < d) (big : 2 ≤ s.card) :
    Win s (system d) k ↔ width s.card d + 1 ≤ k :=
  ⟨fun h => (affineExact s d k pos big).mp (grow h le_rfl (two d)),
    fun le => grow (uniform s d pos big) le (valid s d)⟩
end
end VSA.Grouped
#print axioms VSA.Grouped.minimax

import FirstCaps
import Quartet

namespace VSA.Outcomes
open VSA.Middle VSA.Mix VSA.Adaptive VSA.Risk Finset
noncomputable section
open Classical

variable {s : Panel} {r k : ℕ}

/-- A quantitative obstruction even for an infimum over arbitrary finite seeds. -/
theorem firstRise {p c : ℝ} (h : Expected s r p c) :
    ((pool s r).card : ℝ)*p ≤ 1 + (((pool s r).card : ℝ)-1)*c := by
  obtain ⟨n,T,w,_,nn,unit,hit,cost⟩ := h
  let C := pool s r
  let N := (C.card : ℝ)
  have nz : 1 ≤ N := by
    have m : (none : Option Panel) ∈ C := by simp [C,pool]
    unfold N
    exact_mod_cast (show 1 ≤ C.card from card_pos.mpr ⟨_,m⟩)
  have each (i : Fin n) : (∑ a ∈ C, score s (uniqueCase a) (T i)) ≤
      1 + (N-1)*(queries (base r) (T i) : ℝ) := by
    cases T i with
    | leaf a =>
      simp only [queries,Nat.cast_zero,mul_zero,add_zero]
      have sub : (C.filter fun b => Solves s (uniqueCase b) a) ⊆ {a} := by
        intro b hb
        obtain ⟨m,ok⟩ := mem_filter.mp hb
        exact mem_singleton.mpr ((uniqueSpec b m).2 a ok).symm
      have le := card_le_card sub
      rw [card_singleton] at le
      simp only [score,play,← sum_filter,sum_const,nsmul_eq_mul,mul_one]
      exact_mod_cast le
    | ask x l u =>
      have bound : (∑ a ∈ C, score s (uniqueCase a) (.ask x l u)) ≤ ∑ _a ∈ C, (1:ℝ) := by
        apply sum_le_sum
        intro a _
        unfold score
        split <;> norm_num
      rw [sum_const,nsmul_eq_mul,mul_one] at bound
      have q : (1:ℝ) ≤ queries (base r) (.ask x l u) := by
        rw [queries]
        exact_mod_cast (Nat.le_add_left 1 _)
      have := mul_le_mul_of_nonneg_left q (sub_nonneg.mpr nz)
      change (∑ a ∈ C, score s (uniqueCase a) (.ask x l u)) ≤ N at bound
      linarith
  have a := sum_le_sum (s := C) fun u m => hit _ (uniqueSpec u m).1
  rw [sum_const,nsmul_eq_mul,sum_comm] at a
  have b := sum_le_sum (s := (univ : Finset (Fin n))) fun i _ =>
    mul_le_mul_of_nonneg_left (each i) (nn i)
  simp only [mul_add,mul_one,mul_sum,sum_add_distrib,unit] at b
  have d := mul_le_mul_of_nonneg_left (cost _ (baseValid s le_rfl)) (sub_nonneg.mpr nz)
  rw [Finset.mul_sum] at d
  simp only [mul_left_comm (N-1)] at d
  change N*p ≤ 1 + (N-1)*c
  exact a.trans (b.trans (by linarith))

variable {I G A : Type} [Fintype I] [Fintype G]

/-- Equivariant incidence counts on any finite transitive family. -/
theorem uniformIncidence (C : Finset A) (f : A → G → ℝ)
    (same : ∀ a ∈ C, ∀ b ∈ C, ∃ e : G ≃ G, ∀ g, f a g = f b (e g))
    (m : ℝ) (row : ∀ g, (∑ a ∈ C, f a g) = m) (x : A) (hx : x ∈ C) :
    (C.card : ℝ) * (∑ g, f x g) = (Fintype.card G : ℝ)*m := by
  have flat (a : A) (ha : a ∈ C) : (∑ g, f x g) = ∑ g, f a g := by
    obtain ⟨e,h⟩ := same x hx a ha
    exact (sum_congr rfl fun g _ => h g).trans (Equiv.sum_comp e (f a))
  calc
    _ = ∑ _a ∈ C, ∑ g, f x g := by rw [sum_const,nsmul_eq_mul]
    _ = ∑ a ∈ C, ∑ g, f a g := sum_congr rfl flat
    _ = _ := by rw [sum_comm]; simp [row]

/-- Interpolate between a singleton and a full tied layer. b is the
    average hit at the distinguished panel, c the mass on other panels. -/
theorem tiedLayer (N m b c p scoreAvg : ℝ) (lo : 1 ≤ m) (hi : m ≤ N)
    (single : N*p ≤ b+c) (full : p ≤ b) (size : 1 < N)
    (cover : m*(N-1)*b + (N-m)*c ≤ N*(N-1)*scoreAvg) : p ≤ scoreAvg := by
  have a := mul_le_mul_of_nonneg_left single (sub_nonneg.mpr hi)
  have d := mul_le_mul_of_nonneg_left full
    (mul_nonneg (show 0 ≤ N by linarith) (sub_nonneg.mpr lo))
  apply le_of_mul_le_mul_left _ (mul_pos (show 0 < N by linarith) (sub_pos.mpr size))
  linarith

/-- Product of a finite mode lottery with uniform relabelings. -/
theorem orbitCap (T : I → G → Tree) (w : I → ℝ) (p : ℝ)
    (pos : 0 < Fintype.card G) (nn : ∀ i, 0 ≤ w i) (unit : ∑ i, w i = 1)
    (ok : ∀ i g, legal s (T i g) ∧ depth (T i g) ≤ k)
    (cover : ∀ q, Valid s r q →
      (Fintype.card G : ℝ)*p ≤ ∑ i, w i * ∑ g, score s q (T i g)) :
    Capped s r k p := by
  let N := (Fintype.card G : ℝ)
  have nz : 0 < N := by unfold N; exact_mod_cast pos
  refine ⟨I × G,inferInstance,fun t => T t.1 t.2,fun t => N⁻¹ * w t.1,
    fun t => ok _ _,fun t => mul_nonneg (inv_nonneg.mpr nz.le) (nn _),?_,?_⟩
  · rw [Fintype.sum_prod_type]
    simp only [sum_const,card_univ,nsmul_eq_mul]
    change (∑ i, N * (N⁻¹ * w i)) = 1
    simp only [← mul_assoc,mul_inv_cancel₀ nz.ne',one_mul,unit]
  intro q v
  rw [Fintype.sum_prod_type]
  simp only [mul_assoc,← Finset.mul_sum]
  rw [← div_eq_inv_mul]
  exact (le_div_iff₀ nz).mpr (by rw [mul_comm]; exact cover q v)

end
end VSA.Outcomes
#print axioms VSA.Outcomes.firstRise
#print axioms VSA.Outcomes.uniformIncidence
#print axioms VSA.Outcomes.tiedLayer
#print axioms VSA.Outcomes.orbitCap

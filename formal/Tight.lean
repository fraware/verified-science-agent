import Third
import Layered
import Outputs

namespace VSA.Odd
open VSA.Adaptive VSA.Width VSA.Mix VSA.Thin VSA.Risk VSA.Middle Finset
noncomputable section
open Classical
variable {s : Panel} {d r : ℕ}

variable {ι : Type} [Fintype ι]

theorem saturation (odd : s.card = 2*d+1) (pos : 0 < d) (rank : d+1 ≤ r)
    (T : ι → Tree) (w : ι → ℝ) (nn : ∀ i, 0 ≤ w i) (unit : ∑ i, w i = 1)
    (p c : ℝ) (good : Success s r T w p)
    (cost : ∀ q, Valid s r q → (∑ i, w i * (queries q (T i) : ℝ)) ≤ c) :
    c = ((s.card.choose d : ℝ)+3/2)*p-1/2 ↔
      (∑ i, w i * queries (base d) (T i)) = c ∧
      (∑ i, w i * queries (base (d+1)) (T i)) = c ∧
      (∑ i, w i * score s emptyQ (T i)) = p ∧
      (∀ u ∈ tests s d, (∑ i, w i * score s (refQ s d u) (T i)) = p) ∧
      (∀ i, 0 < w i → tally s d (tests s d) (T i) + score s emptyQ (T i) =
        (queries (base d) (T i) : ℝ) + queries (base (d+1)) (T i) + 1) := by
  let B := fun i => (queries (base d) (T i) : ℝ) + queries (base (d+1)) (T i) + 1 -
    score s emptyQ (T i)
  have bd (i) : tally s d (tests s d) (T i) ≤ B i :=
    le_sub_iff_add_le.mpr (pair (by omega : d+1 < s.card) pos (T i)
      (tests s d) (Finset.Subset.refl _)).2
  have valid := fun u (m : u ∈ tests s d) => good _ (validQ rank m)
  have eq := VSA.Layered.equality (tests s d) w nn
    (fun u i => score s (refQ s d u) (T i)) (fun _ => p) B valid bd
  have a := sum_le_sum valid
  rw [sum_comm (s := tests s d)] at a
  have b := sum_le_sum (s := (univ : Finset ι)) fun i _ =>
    mul_le_mul_of_nonneg_left (bd i) (nn i)
  simp only [tally,mul_sum] at b
  have le := a.trans b
  have z := good _ (emptyValid s r)
  have l := cost _ (baseValid s (by omega : d ≤ r))
  have h := cost _ (baseValid s rank)
  have tot : (∑ _u ∈ tests s d, p) = (2*(s.card.choose d : ℝ)+2)*p := by
    rw [sum_const,nsmul_eq_mul,sizeTests odd pos]; push_cast <;> rfl
  have bill : (∑ i, w i * B i) =
      (∑ i, w i * queries (base d) (T i)) + (∑ i, w i * queries (base (d+1)) (T i)) + 1 -
      (∑ i, w i * score s emptyQ (T i)) := by
    simp only [B,mul_sub,mul_add,mul_one,sum_sub_distrib,sum_add_distrib,unit]
  constructor
  · intro price
    obtain ⟨flat,tight⟩ := eq.mp (by linarith)
    refine ⟨by linarith,by linarith,by linarith,flat,fun i m => ?_⟩
    exact eq_sub_iff_add_eq.mp (tight i m)
  rintro ⟨x,y,z',flat,tight⟩
  have e := eq.mpr ⟨flat,fun i m => eq_sub_iff_add_eq.mpr (tight i m)⟩
  linarith

theorem capSaturation {k : ℕ} (odd : s.card = 2*d+1) (pos : 0 < d) (rank : d+1 ≤ r)
    (T : ι → Tree) (w : ι → ℝ) (nn : ∀ i, 0 ≤ w i) (unit : ∑ i, w i = 1)
    (p : ℝ) (good : Success s r T w p) (hk : 0 < k) (cap : ∀ i, depth (T i) ≤ k) :
    ((s.card.choose d : ℝ)+1)*p = k ↔
      (∀ u ∈ tests s d, (∑ i, w i * score s (refQ s d u) (T i)) = p) ∧
      (∀ i, 0 < w i → tally s d (tests s d) (T i) = 2*(k : ℝ)) := by
  have each (i : ι) : tally s d (tests s d) (T i) ≤ 2*(k : ℝ) := by
    have h := pairSharp (by omega : d+1 < s.card) pos (T i) (tests s d) (Finset.Subset.refl _)
    have path (q : Oracle) : (queries q (T i) : ℝ) ≤ depth (T i) := by
      exact_mod_cast (charges q (T i)).2
    have b : (depth (T i) : ℝ) ≤ k := by exact_mod_cast cap i
    by_cases deep : 0 < depth (T i)
    · linarith [h.2.2 deep,path (base d),path (base (d+1))]
    have z : (depth (T i) : ℝ) = 0 := by exact_mod_cast (show depth (T i) = 0 by omega)
    have l : (1 : ℝ) ≤ k := by exact_mod_cast hk
    linarith [h.1,path (base d),path (base (d+1))]
  have eq := VSA.Layered.equality (tests s d) w nn
    (fun u i => score s (refQ s d u) (T i)) (fun _ => p) (fun _ => 2*(k : ℝ))
    (fun _ m => good _ (validQ rank m)) each
  rw [sum_const,nsmul_eq_mul,sizeTests odd pos,← sum_mul,unit,one_mul] at eq
  push_cast at eq
  exact Iff.trans (by constructor <;> intro h <;> linarith) eq
end
end VSA.Odd
#print axioms VSA.Odd.saturation
#print axioms VSA.Odd.capSaturation

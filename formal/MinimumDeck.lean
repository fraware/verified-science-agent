import UniformDeck

namespace VSA.Deck
open VSA.Adaptive VSA.Mix VSA.Middle Finset
noncomputable section
open Classical

/-- Uniform deterministic tickets, with repetitions allowed. -/
def Uniform (s : Panel) (r k n : ℕ) (p : ℝ) :=
  0 < n ∧ ∃ T : Fin n → Tree, (∀ i, legal s (T i) ∧ depth (T i) ≤ k) ∧
    ∀ q, Valid s r q → (n : ℝ)*p ≤ ∑ i, score s q (T i)

variable {s : Panel} {r k n : ℕ} {p : ℝ}

theorem finiteValue (h : Uniform s r k n p)
    (best : ∀ t : ℝ, Capped s r k t → t ≤ p) :
    ∃ m : ℕ, (n : ℝ)*p = m := by
  obtain ⟨pos,T,leg,hit⟩ := h
  let wins := fun q : Oracle => univ.filter (fun i : Fin n => Solves s q (play q (T i)))
  have count (q : Oracle) : (∑ i, score s q (T i)) = ((wins q).card : ℝ) := by
    unfold score wins
    rw [← sum_filter]
    simp
  let P := fun m : ℕ => ∃ q, Valid s r q ∧ (wins q).card = m
  have ex : ∃ m, P m := ⟨_,base 0,baseValid s (Nat.zero_le _),rfl⟩
  let m := Nat.find ex
  obtain ⟨q,v,eq⟩ := Nat.find_spec ex
  have nz : (0 : ℝ) < n := by exact_mod_cast pos
  have cap : Capped s r k ((m : ℝ)/n) := by
    refine ⟨Fin n,inferInstance,T,fun _ => (n : ℝ)⁻¹,leg,
      fun _ => inv_nonneg.mpr nz.le,?_,?_⟩
    · simp [sum_const,nsmul_eq_mul,mul_inv_cancel₀ nz.ne']
    intro a va
    have le : m ≤ (wins a).card := Nat.find_min' ex ⟨a,va,rfl⟩
    rw [← mul_sum,count,← div_eq_inv_mul]
    exact div_le_div_of_nonneg_right (by exact_mod_cast le) nz.le
  refine ⟨m,le_antisymm ?_ ?_⟩
  · have g := hit q v
    rw [count,eq] at g
    exact g
  rw [mul_comm]
  exact (div_le_iff₀ nz).mp (best _ cap)

theorem multiple {a b : ℕ} (pb : 0 < b) (cop : Nat.Coprime b a)
    (h : Uniform s r k n ((a : ℝ)/b))
    (best : ∀ t : ℝ, Capped s r k t → (b : ℝ)*t ≤ a) : b ∣ n := by
  have nz : (0 : ℝ) < b := by exact_mod_cast pb
  obtain ⟨m,eq⟩ := finiteValue h (fun t v => (le_div_iff₀ nz).mpr
    (by rw [mul_comm]; exact best t v))
  rw [← mul_div_assoc] at eq
  have e : n*a = m*b := by exact_mod_cast (div_eq_iff nz.ne').mp eq
  apply cop.dvd_of_dvd_mul_right
  rw [e]
  exact dvd_mul_left _ _

theorem realized {D : List Ticket} {a : ℕ} {L : List (Panel × Audit)}
    (ok : verify s D k a L = true) :
    Uniform s r k D.length ((a : ℝ)/D.length) := by
  have keep := ok
  simp only [verify,Bool.and_eq_true,decide_eq_true_eq,List.all_eq_true] at ok
  have pos := ok.1.1.1
  have nz : (0 : ℝ) < D.length := by exact_mod_cast pos
  refine ⟨pos,fun i => (D.get i).tree,?_,?_⟩
  · intro i
    obtain ⟨l,c,_⟩ := facts (ok.1.1.2 _ (List.get_mem D i))
    exact ⟨l,c⟩
  intro q v
  rw [mul_div_cancel₀ _ nz.ne']
  exact guaranteed keep v

end
end VSA.Deck
#print axioms VSA.Deck.finiteValue
#print axioms VSA.Deck.multiple
#print axioms VSA.Deck.realized

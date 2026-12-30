import Low
import Pairs

namespace VSA.Width
open VSA.Adaptive
noncomputable section

def hard (d : ℕ) : World := fun p => (∃ c, p = Smallest.fits d c) ∨ p = fun _ => True

theorem hardLower {s : Panel} {r n : ℕ} (big : r < s.card) (hr : 0 < r)
    (win : Win s (hard r) n) : s.card.choose r + 1 ≤ n := by
  obtain ⟨T,_,cost,ok⟩ := win
  have good (c : ℝ) : Solves s (Smallest.fits r c) (play (Smallest.fits r c) T) := ok _ (Or.inl ⟨c,rfl⟩)
  obtain ⟨a,ha⟩ := Finset.powersetCard_nonempty.mpr big.le
  obtain ⟨sub,eq⟩ := Finset.mem_powersetCard.mp ha
  obtain ⟨t,run,card⟩ := size (Smallest.sizes hr big sub eq).1 (good 0)
    (admissible s r hr 0).1
  apply le_trans _ ((pathCost (Smallest.fits r 0) T).trans cost)
  apply Smallest.exactLower r hr s
  · intro u hu
    obtain ⟨su,eu⟩ := Finset.mem_powersetCard.mp hu
    obtain ⟨v,other,cv⟩ := size (Smallest.sizes hr big su eu).2 (good _)
      (admissible s r hr _).1
    by_contra! h
    have e := indistinguishable _ _ T h
    rw [run,other] at e
    have := congrArg Finset.card (Option.some.inj e)
    omega
  by_contra! h
  have e := indistinguishable (Smallest.fits r 0) (fun _ => True) T
    (fun u hu => iff_true_intro (h u hu))
  have all := ok (fun _ => True) (Or.inr rfl)
  rw [← e,run] at all
  exact all.2.1 trivial

def width (n r : ℕ) := n.choose (min r (n/2))

theorem uniform (s : Panel) (r : ℕ) (pos : 0 < r) (big : 2 ≤ s.card) :
    Win s (Valid s r) (width s.card r+1) := by
  unfold width
  rcases le_or_gt (s.card/2) r with h|h
  · rw [min_eq_right h]
    exact high s r big
  rw [min_eq_left h.le]
  by_cases one : r = 1
  · subst r
    rw [Nat.choose_one_right]
    exact Pairs.rankOne s (by omega)
  exact low s r (by omega) (by omega)

theorem sandwich {w : World} (s : Panel) (r k : ℕ) (pos : 0 < r) (big : 2 ≤ s.card)
    (sub : ∀ p, w p → Valid s r p) (inc : ∀ p, hard (min r (s.card/2)) p → w p) :
    Win s w k ↔ width s.card r + 1 ≤ k :=
  ⟨fun win => hardLower (r := min r (s.card/2)) (by omega) (by omega)
    (grow win le_rfl inc),fun h => grow (uniform s r pos big) h sub⟩

theorem included {s : Panel} {d r : ℕ} (pos : 0 < d) (le : d ≤ r) :
    ∀ p, hard d p → Valid s r p := by
  rintro p (⟨c,rfl⟩|rfl)
  · obtain ⟨a,b⟩ := admissible s d pos c
    refine ⟨a,?_⟩
    intro u us bad
    obtain ⟨t,tu,f,sz⟩ := b u us bad
    exact ⟨t,tu,f,by omega⟩
  exact ⟨fun _ _ _ _ => trivial,fun _ _ n => (n trivial).elim⟩

theorem minimax (s : Panel) (r k : ℕ) (pos : 0 < r) (big : 2 ≤ s.card) :
    Win s (Valid s r) k ↔ width s.card r + 1 ≤ k :=
  sandwich s r k pos big (fun _ h => h) (included (by omega) (by omega))

theorem hardExact (s : Panel) (r k : ℕ) (pos : 0 < r) (big : 2 ≤ s.card) :
    Win s (hard (min r (s.card/2))) k ↔ width s.card r + 1 ≤ k :=
  sandwich s r k pos big (included (by omega) (by omega)) (fun _ h => h)

theorem threshold (s : Panel) (r : ℕ) (pos : 0 < r) (lt : r < s.card) :
    Win s (Valid s r) (s.card.choose r + 1) ↔ 2*r ≤ s.card+1 := by
  rw [minimax s r _ pos (by omega)]
  unfold width
  by_cases h : r ≤ s.card/2
  · rw [min_eq_left h]; omega
  rw [min_eq_right (by omega : s.card/2 ≤ r)]
  let i := s.card-r
  have sym : s.card.choose i = s.card.choose r := Nat.choose_symm lt.le
  constructor
  · intro cost
    by_contra no
    have step : s.card.choose i < s.card.choose (i+1) := by
      apply lt_of_mul_lt_mul_right _ (Nat.zero_le (i+1))
      rw [Nat.choose_succ_right_eq]
      exact Nat.mul_lt_mul_of_pos_left (by omega) (Nat.choose_pos (by omega))
    have := Nat.choose_le_middle (i+1) s.card
    omega
  intro le
  rw [← sym,show i = s.card/2 by omega]
end
end VSA.Width
#print axioms VSA.Width.minimax
#print axioms VSA.Width.hardExact
#print axioms VSA.Width.threshold

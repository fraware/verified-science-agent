import Tight

namespace VSA.Odd
open VSA.Adaptive VSA.Width VSA.Mix VSA.Thin VSA.Risk VSA.Middle Finset
noncomputable section
open Classical
variable {s : Panel} {d k : ℕ}

theorem subCap (big : d+1 < s.card) (pos : 0 < d) (hk : 0 < k)
    {C : Family} (sub : C ⊆ tests s d) {T : Tree} (cap : depth T ≤ k) :
    tally s d C T ≤ 2*(k : ℝ) := by
  have h := pairSharp big pos T C sub
  have path (q : Oracle) : (queries q T : ℝ) ≤ depth T := by
    exact_mod_cast (charges q T).2
  have b : (depth T : ℝ) ≤ k := by exact_mod_cast cap
  by_cases deep : 0 < depth T
  · linarith [h.2.2 deep,path (base d),path (base (d+1))]
  have z : (depth T : ℝ) = 0 := by exact_mod_cast (show depth T = 0 by omega)
  have l : (1 : ℝ) ≤ k := by exact_mod_cast hk
  linarith [h.1,path (base d),path (base (d+1))]

set_option maxHeartbeats 1200000 in
theorem forcedRoot (odd : s.card = 2*d+1) (pos : 0 < d) (hk : 0 < k)
    {a : Panel} {l t : Tree} (cap : depth (.ask a l t) ≤ k+1)
    (tight : tally s d (tests s d) (.ask a l t) = 2*((k : ℝ)+1)) :
    a.card = d+1 ∧
    tally s d (branch s d (tests s d) a True) l = (k : ℝ)+1 ∧
    tally s d (branch s d (tests s d) a False) t = (k : ℝ)+1 ∧
    queries (base (d+1)) l = k ∧ queries (base d) t = k := by
  have big : d+1 < s.card := by omega
  have sub := Finset.Subset.refl (tests s d)
  have ss (b : Prop) : branch s d (tests s d) a b ⊆ tests s d := filter_subset _ _
  rw [depth] at cap
  have dl : depth l ≤ k := by omega
  have dt : depth t ≤ k := by omega
  rw [fork] at tight
  have ha : a.card = d+1 := by
    by_contra no
    have sp := fun u (m : u ∈ tests s d) v (n : v ∈ tests s d)
      (x : ¬(refQ s d u a ↔ base d a)) (y : ¬(refQ s d v a ↔ base d a)) =>
        (off big pos m no x).trans (off big pos n no y).symm
    by_cases ok : base d a
    · have x := subCap big pos hk (ss True) dl
      have y := one (s := s) (d := d) _ t (opposite a False (by simp [ok]) sp)
      linarith
    have x := subCap big pos hk (ss False) dt
    have y := one (s := s) (d := d) _ l (opposite a True (by simp [ok]) sp)
    linarith
  obtain ⟨hl,ht⟩ := splitSparse big pos sub ha
  have x := single big pos _ l _ (ss True) hl
  have y := single big pos _ t _ (ss False) ht
  have ll : (queries (base (d+1)) l : ℝ) ≤ k := by
    exact_mod_cast (charges (base (d+1)) l).2.trans dl
  have tt : (queries (base d) t : ℝ) ≤ k := by
    exact_mod_cast (charges (base d) t).2.trans dt
  have el : (queries (base (d+1)) l : ℝ) = k := by linarith
  have et : (queries (base d) t : ℝ) = k := by linarith
  exact ⟨ha,by linarith,by linarith,by exact_mod_cast el,by exact_mod_cast et⟩
end
end VSA.Odd
#print axioms VSA.Odd.forcedRoot

import Mathlib.Data.Real.Basic
import Mathlib.Analysis.Convex.Radon
import Mathlib.Tactic.Linarith

/-! Which convex sets of achievable metric vectors admit universally sound pair tests? -/
namespace VSA.Median
open Set
variable {ι : Type} {S : Set (ι → ℝ)}

def mid (x y z : ℝ) := max (min x y) (min (max x y) z)

lemma between (x y z : ℝ) :
    mid x y z ∈ uIcc x y ∧ mid x y z ∈ uIcc x z ∧ mid x y z ∈ uIcc y z := by
  simp only [mid, mem_uIcc]
  rcases le_total x y with h|h
  · rw [min_eq_left h,max_eq_right h]
    rcases le_total y z with k|k
    · rw [min_eq_left k,max_eq_right h]
      exact ⟨.inl ⟨h,le_rfl⟩,.inl ⟨h,k⟩,.inl ⟨le_rfl,k⟩⟩
    rw [min_eq_right k]
    rcases le_total x z with l|l
    · rw [max_eq_right l]
      exact ⟨.inl ⟨l,k⟩,.inl ⟨l,le_rfl⟩,.inr ⟨le_rfl,k⟩⟩
    rw [max_eq_left l]
    exact ⟨.inl ⟨le_rfl,h⟩,.inr ⟨l,le_rfl⟩,.inr ⟨l,h⟩⟩
  · rw [min_eq_right h,max_eq_left h]
    rcases le_total x z with k|k
    · rw [min_eq_left k,max_eq_right h]
      exact ⟨.inr ⟨h,le_rfl⟩,.inl ⟨le_rfl,k⟩,.inl ⟨h,k⟩⟩
    rw [min_eq_right k]
    rcases le_total y z with l|l
    · rw [max_eq_right l]
      exact ⟨.inr ⟨l,k⟩,.inr ⟨le_rfl,k⟩,.inl ⟨l,le_rfl⟩⟩
    rw [max_eq_left l]
    exact ⟨.inr ⟨le_rfl,h⟩,.inr ⟨l,h⟩,.inr ⟨l,le_rfl⟩⟩

def Stable (S : Set (ι → ℝ)) :=
  ∀ x ∈ S, ∀ y ∈ S, ∀ z ∈ S, (fun i => mid (x i) (y i) (z i)) ∈ S

/-- Includes singleton checks via repeated indices. -/
def PairComplete (S : Set (ι → ℝ)) :=
  ∀ l u : ι → ℝ, (∀ i j, ∃ x ∈ S, x i ∈ Icc (l i) (u i) ∧ x j ∈ Icc (l j) (u j)) →
    ∃ x ∈ S, ∀ i, x i ∈ Icc (l i) (u i)

theorem glue [Fintype ι] (hs : S.Nonempty) (h : Stable S) : PairComplete S := by
  classical
  intro l u pairs
  have aux (s : Finset ι) : ∃ x ∈ S, ∀ i ∈ s, x i ∈ Icc (l i) (u i) := by
    induction s using Finset.strongInductionOn with
    | _ s ih =>
      by_cases big : 2 < s.card
      · obtain ⟨a,b,c,ha,hb,hc,ab,ac,bc⟩ := Finset.two_lt_card_iff.mp big
        obtain ⟨x,hx,px⟩ := ih _ (Finset.erase_ssubset ha)
        obtain ⟨y,hy,py⟩ := ih _ (Finset.erase_ssubset hb)
        obtain ⟨z,hz,pz⟩ := ih _ (Finset.erase_ssubset hc)
        refine ⟨_,h x hx y hy z hz,?_⟩
        intro i hi
        obtain ⟨xy,xz,yz⟩ := between (x i) (y i) (z i)
        by_cases ia : i = a
        · subst i
          exact uIcc_subset_Icc (py _ (Finset.mem_erase.mpr ⟨ab,hi⟩))
            (pz _ (Finset.mem_erase.mpr ⟨ac,hi⟩)) yz
        have xi := px _ (Finset.mem_erase.mpr ⟨ia,hi⟩)
        by_cases ib : i = b
        · subst i
          exact uIcc_subset_Icc xi (pz _ (Finset.mem_erase.mpr ⟨bc,hi⟩)) xz
        exact uIcc_subset_Icc xi (py _ (Finset.mem_erase.mpr ⟨ib,hi⟩)) xy
      · by_cases ne : s.Nonempty
        · obtain ⟨a,ha⟩ := ne
          by_cases two : (s.erase a).Nonempty
          · obtain ⟨b,hb⟩ := two
            obtain ⟨ba,bs⟩ := Finset.mem_erase.mp hb
            obtain ⟨x,hx,pa,pb⟩ := pairs a b
            refine ⟨x,hx,?_⟩
            intro i hi
            by_cases ia : i = a
            · exact ia.symm ▸ pa
            by_cases ib : i = b
            · exact ib.symm ▸ pb
            exact (big (Finset.two_lt_card_iff.mpr ⟨i,b,a,hi,bs,ha,ib,ia,ba⟩)).elim
          · obtain ⟨x,hx,pa,_⟩ := pairs a a
            refine ⟨x,hx,?_⟩
            intro i hi
            by_cases ia : i = a
            · exact ia.symm ▸ pa
            exact (two ⟨i,Finset.mem_erase.mpr ⟨ia,hi⟩⟩).elim
        · exact ⟨_,hs.choose_spec,fun i hi => (ne ⟨i,hi⟩).elim⟩
  obtain ⟨x,hx,p⟩ := aux Finset.univ
  exact ⟨x,hx,fun i => p _ (Finset.mem_univ i)⟩

private lemma anchor {x y z m : ι → ℝ} (hc : Convex ℝ S) (hx : x ∈ S)
    (hy : y ∈ S) (hz : z ∈ S) (i j : ι) (eq : m i = x i)
    (hi : m i ∈ uIcc (y i) (z i)) (hj : m j ∈ uIcc (x j) (y j))
    (hk : m j ∈ uIcc (x j) (z j)) : ∃ w ∈ S, w i = m i ∧ w j = m j := by
  rw [← segment_eq_uIcc] at hi
  obtain ⟨a,b,ha,hb,hab,he⟩ := hi
  let v := a • y + b • z
  have hv : v ∈ S := hc hy hz ha hb hab
  have vi : v i = m i := he
  have vj : v j ∈ uIcc (y j) (z j) := by
    rw [← segment_eq_uIcc]
    exact ⟨a,b,ha,hb,hab,rfl⟩
  have step : m j ∈ uIcc (x j) (v j) := by
    simp only [mem_uIcc] at hj hk vj ⊢
    rcases vj with h|h
    · rcases hj with g|g
      · exact .inl ⟨g.1,g.2.trans h.1⟩
      rcases hk with f|f
      · rw [le_antisymm g.2 f.1, ← mem_uIcc]
        exact left_mem_uIcc
      exact .inr ⟨h.2.trans f.1,f.2⟩
    · rcases hk with g|g
      · exact .inl ⟨g.1,g.2.trans h.1⟩
      rcases hj with f|f
      · rw [le_antisymm g.2 f.1, ← mem_uIcc]
        exact left_mem_uIcc
      exact .inr ⟨h.2.trans f.1,f.2⟩
  rw [← segment_eq_uIcc] at step
  obtain ⟨c,d,hc',hd,hcd,hdj⟩ := step
  refine ⟨_,hc hx hv hc' hd hcd,?_,hdj⟩
  simp only [Pi.add_apply, Pi.smul_apply, smul_eq_mul, vi, ← eq, ← add_mul, hcd, one_mul]

def Determined (S : Set (ι → ℝ)) :=
  ∀ m : ι → ℝ, (∀ i j, ∃ w ∈ S, w i = m i ∧ w j = m j) → m ∈ S

lemma singleton_tests (hp : PairComplete S) : Determined S := by
  intro m pair
  obtain ⟨v,hv,eq⟩ := hp m m (by simpa only [Icc_self,mem_singleton_iff] using pair)
  have e : v = m := funext fun i => le_antisymm (eq i).2 (eq i).1
  exact e ▸ hv

/-- In a convex feasible set, every two coordinates of a median are realizable.
Full pair completeness applied to singleton intervals then forces closure. -/
theorem necessary (hc : Convex ℝ S) (hp : Determined S) : Stable S := by
  intro x hx y hy z hz
  let m := fun i => mid (x i) (y i) (z i)
  have pair (i j : ι) : ∃ w ∈ S, w i = m i ∧ w j = m j := by
    obtain ⟨ij,ik,jk⟩ := between (x i) (y i) (z i)
    obtain ⟨p,q,r⟩ := between (x j) (y j) (z j)
    have cases : m i = x i ∨ m i = y i ∨ m i = z i := by
      unfold m mid
      simp only [max_def, min_def]
      split_ifs <;> simp
    rcases cases with a|a|a
    · exact anchor hc hx hy hz i j a jk p q
    · rw [uIcc_comm] at p
      exact anchor hc hy hx hz i j a ik p r
    · rw [uIcc_comm] at q r
      exact anchor hc hz hx hy i j a ij q r
  exact hp m pair

theorem projection_iff [Fintype ι] (hs : S.Nonempty) (hc : Convex ℝ S) :
    PairComplete S ↔ Determined S :=
  ⟨singleton_tests,fun h => glue hs (necessary hc h)⟩

theorem universal_iff [Fintype ι] (hs : S.Nonempty) (hc : Convex ℝ S) :
    PairComplete S ↔ Stable S := ⟨fun h => necessary hc (singleton_tests h), glue hs⟩

theorem hull_iff [Fintype ι] (A : Set (ι → ℝ)) (h : A.Nonempty) :
    PairComplete (convexHull ℝ A) ↔ Stable (convexHull ℝ A) :=
  universal_iff (h.mono (subset_convexHull ℝ A)) (convex_convexHull ℝ A)

/-- Failure of median closure has a counterexample even with point reports. -/
theorem counterexample (hc : Convex ℝ S) (bad : ¬ Stable S) :
    ∃ m : ι → ℝ, (∀ i j, ∃ w ∈ S, w i = m i ∧ w j = m j) ∧ m ∉ S := by
  have hn : ¬ Determined S := fun hp => bad (necessary hc hp)
  unfold Determined at hn
  obtain ⟨m,h⟩ := not_forall.mp hn
  exact ⟨m,_root_.not_imp.mp h⟩
end VSA.Median
#print axioms VSA.Median.projection_iff
#print axioms VSA.Median.universal_iff
#print axioms VSA.Median.hull_iff
#print axioms VSA.Median.counterexample

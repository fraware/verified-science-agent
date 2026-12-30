import Mathlib.Data.Real.Basic
import Mathlib.Algebra.Order.BigOperators.Group.Finset
import Mathlib.Algebra.BigOperators.Ring.Finset
import Mathlib.Analysis.Convex.Radon
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.NormNum

/-! Local versus simultaneous feasibility for a finite collection of reports. -/
namespace VSA.Compatibility

variable {ι : Type} {d : ℕ}

def Fits {E : Type} (F : ι → Set E) (s : Finset ι) :=
  ∃ x, ∀ i ∈ s, x ∈ F i

def Local {E : Type} (F : ι → Set E) (s : Finset ι) (k : ℕ) :=
  ∀ t ⊆ s, t.card ≤ k → Fits F t

def Conflict {E : Type} (F : ι → Set E) (t : Finset ι) :=
  ¬ Fits F t ∧ ∀ u : Finset ι, u ⊂ t → Fits F u

theorem minimalConflict {X : Type} {F : ι → Set X} {u : Finset ι} (hu : ¬ Fits F u) : ∃ t ⊆ u, Conflict F t := by
    classical
    let bad := u.powerset.filter (fun t => ¬ Fits F t)
    have mem (t : Finset ι) : t ∈ bad ↔ t ⊆ u ∧ ¬ Fits F t := by simp [bad]
    obtain ⟨t,ht,hm⟩ := bad.exists_min_image Finset.card ⟨u,(mem u).mpr ⟨by rfl,hu⟩⟩
    obtain ⟨sub,fail⟩ := (mem t).mp ht
    refine ⟨t,sub,fail,?_⟩
    intro v hv
    apply Classical.byContradiction
    intro hn
    exact not_le_of_gt (Finset.card_lt_card hv) (hm v ((mem v).mpr ⟨hv.1.trans sub,hn⟩))

section
variable {E : Type} [AddCommGroup E] [Module ℝ E] [FiniteDimensional ℝ E]
    {F : ι → Set E} {s : Finset ι}

theorem cutoff (hc : ∀ i ∈ s, Convex ℝ (F i)) :
    Fits F s ↔ Local F s (Module.finrank ℝ E + 1) := by
  constructor
  · rintro ⟨x,h⟩ t ht _
    exact ⟨x, fun i hi => h i (ht hi)⟩
  · intro h
    have eq (t : Finset ι) : Fits F t ↔ (⋂ i ∈ t, F i).Nonempty := by
      simp only [Fits, Set.Nonempty, Set.mem_iInter]
    exact (eq s).mpr (Convex.helly_theorem' hc fun t ht hn => (eq t).mp (h t ht hn))

/-- If only one constraint changes, the smallest obstruction cannot shrink.
Every new minimal obstruction contains an earlier one, provided the unchanged
panel fits. In particular every obstruction contains the changing index. -/
theorem nestedConflict {X : Type} {F G : ι → Set X} {s t : Finset ι} {j : ι}
    (stable : ∀ i ∈ s, i ≠ j → G i = F i)
    (relax : F j ⊆ G j) (base : ∃ x, ∀ i ∈ s, i ≠ j → x ∈ F i)
    (sub : t ⊆ s) (bad : Conflict G t) :
    ∃ u ⊆ t, Conflict F u ∧ j ∈ u := by
  classical
  have fail : ¬ Fits F t := by
    rintro ⟨x,h⟩
    apply bad.1
    refine ⟨x, fun i hi => ?_⟩
    by_cases e : i = j
    · subst i
      exact relax (h j hi)
    · rw [stable i (sub hi) e]
      exact h i hi
  obtain ⟨u,hu,conf⟩ := minimalConflict fail
  refine ⟨u,hu,conf,?_⟩
  by_contra hn
  obtain ⟨x,hx⟩ := base
  exact conf.1 ⟨x, fun i hi => hx i (sub (hu hi)) (by rintro rfl; exact hn hi)⟩

/-- At the first cap admitting a joint witness, at most d unchanged reports
already force that cap. The same subset works for every strictly smaller cap.
Here F includes the objective band as index j. -/
theorem criticalSubset {j : ι} {A : ℝ → ι → Set E} {r : ℝ}
    (conv : ∀ b, ∀ i ∈ s, Convex ℝ (A b i))
    (stable : ∀ b, ∀ i ∈ s, i ≠ j → A b i = A r i)
    (mono : ∀ a b, a ≤ b → A a j ⊆ A b j)
    (attain : Fits (A r) s) (below : ∀ b < r, ¬ Fits (A b) s) :
    ∃ t ⊆ s, j ∈ t ∧ t.card ≤ Module.finrank ℝ E + 1 ∧
      ∀ b, Fits (A b) t ↔ r ≤ b := by
  classical
  let small := s.powerset.filter (fun t => t.card ≤ Module.finrank ℝ E + 1)
  have mem (t : Finset ι) : t ∈ small ↔ t ⊆ s ∧ t.card ≤ Module.finrank ℝ E + 1 := by
    simp [small]
  have liftFits (t : Finset ι) (ht : t ⊆ s) (a b : ℝ) (ab : a ≤ b)
      (h : Fits (A a) t) : Fits (A b) t := by
    obtain ⟨x,hx⟩ := h
    refine ⟨x, fun i hi => ?_⟩
    by_cases e : i = j
    · subst i
      exact mono a b ab (hx j hi)
    · rw [stable b i (ht hi) e, ← stable a i (ht hi) e]
      exact hx i hi
  have fixed : ∃ t ∈ small, ∀ b < r, ¬ Fits (A b) t := by
    by_contra! h
    choose! b hb hf using h
    obtain ⟨u,hu,hm⟩ := small.exists_max_image b
      ⟨∅, (mem ∅).mpr ⟨Finset.empty_subset _, by simp⟩⟩
    apply below _ (hb u hu)
    apply (cutoff (conv (b u))).mpr
    intro t ht size
    have mt := (mem t).mpr ⟨ht,size⟩
    exact liftFits t ht _ _ (hm t mt) (hf t mt)
  obtain ⟨t,mt,fail⟩ := fixed
  obtain ⟨ht,size⟩ := (mem t).mp mt
  obtain ⟨x,hx⟩ := attain
  refine ⟨t,ht,?_,size,fun b => ⟨fun h => le_of_not_gt fun lt => fail b lt h,
    fun le => liftFits t ht r b le ⟨x,fun i hi => hx i (ht hi)⟩⟩⟩
  by_contra hn
  apply fail (r-1) (by linarith)
  refine ⟨x,fun i hi => ?_⟩
  rw [stable _ i (ht hi) (by rintro rfl; exact hn hi)]
  exact hx i (ht hi)

/-- The obstruction spectrum characterizes every local test budget, including pairs.
The minimum is taken over subsets of this panel, not over arbitrary constraints. -/
theorem hidden_iff (hc : ∀ i ∈ s, Convex ℝ (F i)) (k : ℕ) :
    Local F s k ∧ ¬ Fits F s ↔
    (∃ t ⊆ s, Conflict F t ∧ t.card ≤ Module.finrank ℝ E + 1) ∧
    (∀ t ⊆ s, Conflict F t → k < t.card) := by
  classical
  constructor
  · rintro ⟨hl,hn⟩
    obtain ⟨t,ht,hm⟩ := minimalConflict hn
    refine ⟨⟨t,ht,hm,?_⟩, fun u hu h => lt_of_not_ge fun le => h.1 (hl u hu le)⟩
    apply le_of_not_gt
    intro h
    apply hm.1
    apply (cutoff (F := F) (s := t) fun i hi => hc i (ht hi)).mpr
    intro u hu le
    exact hm.2 u ⟨hu, fun rev => not_le_of_gt h ((Finset.card_le_card rev).trans le)⟩
  · rintro ⟨⟨t,ht,hm,_⟩,big⟩
    constructor
    · intro u hu le
      apply Classical.byContradiction
      intro hn
      obtain ⟨v,hv,bad⟩ := minimalConflict hn
      exact not_le_of_gt (big v (hv.trans hu) bad) ((Finset.card_le_card hv).trans le)
    · rintro ⟨x,hx⟩
      exact hm.1 ⟨x,fun i hi => hx i (ht hi)⟩
end

abbrev Weights (d : ℕ) := Fin d → ℝ

/-- Last weight is 1 minus the sum of the explicit weights. -/
def Simplex (x : Weights d) := (∀ j, 0 ≤ x j) ∧ ∑ j, x j ≤ 1

structure Band (d : ℕ) where
  base : ℝ
  delta : Weights d
  lo : ℝ
  hi : ℝ

def Band.value (r : Band d) (x : Weights d) := r.base + ∑ j, x j * r.delta j

def Band.region (r : Band d) : Set (Weights d) :=
  {x | Simplex x ∧ r.lo ≤ r.value x ∧ r.value x ≤ r.hi}

theorem from_data (x data : Weights d) (last lo hi : ℝ) :
    (Band.mk last (fun j => data j - last) lo hi).value x =
      (1 - ∑ j, x j)*last + ∑ j, x j * data j := by
  simp only [Band.value, mul_sub, Finset.sum_sub_distrib, ← Finset.sum_mul]
  ring

theorem convex_region (r : Band d) : Convex ℝ r.region := by
  rintro x ⟨⟨hx,sx⟩,lx,ux⟩ y ⟨⟨hy,sy⟩,ly,uy⟩ a b ha hb hab
  have val : r.value (a • x + b • y) = a*r.value x + b*r.value y := by
    simp only [Band.value, Pi.add_apply, Pi.smul_apply, smul_eq_mul, add_mul, mul_assoc,
      Finset.sum_add_distrib, ← Finset.mul_sum]
    linarith only [congrArg (fun z => z*r.base) hab]
  refine ⟨⟨fun j => add_nonneg (mul_nonneg ha (hx j)) (mul_nonneg hb (hy j)),?_⟩,?_⟩
  · simp only [Pi.add_apply, Pi.smul_apply, smul_eq_mul, Finset.sum_add_distrib, ← Finset.mul_sum]
    linarith only [mul_le_mul_of_nonneg_left sx ha, mul_le_mul_of_nonneg_left sy hb,hab]
  · rw [val]
    constructor
    · linarith only [mul_le_mul_of_nonneg_left lx ha, mul_le_mul_of_nonneg_left ly hb,
        congrArg (fun z => z*r.lo) hab]
    · linarith only [mul_le_mul_of_nonneg_left ux ha, mul_le_mul_of_nonneg_left uy hb,
        congrArg (fun z => z*r.hi) hab]

theorem panel_cutoff (r : ι → Band d) (s : Finset ι) :
    Fits (fun i => (r i).region) s ↔ Local (fun i => (r i).region) s (d+1) := by
  simpa only [Module.finrank_pi, Fintype.card_fin] using
    (cutoff (s := s) (F := fun i => (r i).region) fun i _ => convex_region (r i))

/-- Each column is a scaled indicator. Even positive-width reports can force
inspection of every one of the d+1 metrics. None indexes the last dataset. -/
def cap (d : ℕ) : Option (Fin d) → Band d
  | none => ⟨d+2, fun _ => -((d:ℝ)+2), 0, 1⟩
  | some i => ⟨0, fun j => if i = j then (d:ℝ)+2 else 0, 0, 1⟩

lemma cap_some (i : Fin d) (x : Weights d) :
    (cap d (some i)).value x = x i * (d+2) := by
  simp [Band.value, cap, mul_ite]

lemma cap_none (x : Weights d) :
    (cap d none).value x = (d+2) - (∑ j, x j) * (d+2) := by
  simp [Band.value, cap, ← Finset.sum_mul, sub_eq_add_neg]
  ring

theorem sharp (d : ℕ) : Conflict (fun i => (cap d i).region) Finset.univ := by
  classical
  constructor
  · rintro ⟨x,h⟩
    have hu := (h none (Finset.mem_univ _)).2.2
    rw [cap_none] at hu
    have each (i : Fin d) : x i * (d+2) ≤ 1 := by
      rw [← cap_some]
      exact (h (some i) (Finset.mem_univ _)).2.2
    have total := Finset.sum_le_sum (s := Finset.univ) (fun i _ => each i)
    simp only [← Finset.sum_mul, Finset.sum_const, Finset.card_univ, Fintype.card_fin,
      nsmul_eq_mul, mul_one] at total
    change (d:ℝ)+2 - _ ≤ 1 at hu
    linarith
  · intro s hs
    obtain ⟨i,_,hi⟩ := Finset.exists_of_ssubset hs
    cases i with
    | none =>
      refine ⟨0, ?_⟩
      rintro (_|j) hj
      · exact (hi hj).elim
      · simp [Band.region, Simplex, cap_some, cap, Band.value]
    | some i =>
      let x : Weights d := fun j => if i = j then 1 else 0
      have total : ∑ j, x j = 1 := by simp [x]
      have hx : Simplex x := ⟨fun j => by simp [x]; split <;> norm_num, total.le⟩
      refine ⟨x,?_⟩
      rintro (_|j) hj
      · refine ⟨hx,?_⟩
        rw [cap_none,total]
        simp [cap]
      · have ne : i ≠ j := by rintro rfl; exact hi hj
        refine ⟨hx,?_⟩
        rw [cap_some]
        simp [x,ne,cap]

section Geometry
variable {V : Type} [AddCommGroup V] [Module ℝ V] [FiniteDimensional ℝ V]
  {F : ι → Set V} {s : Finset ι} {A : Set V}

/-- One achievable vector after deleting each report. -/
def Deletions (A : Set V) (F : ι → Set V) (s : Finset ι) (w : s → V) :=
  ∀ i, w i ∈ A ∧ ∀ j : s, j ≠ i → w i ∈ F j

omit [FiniteDimensional ℝ V] in
/-- All choices of deletion witnesses are independent, even when minimizers
are nonunique. Radon dependence would construct a joint witness. -/
theorem deletionIndependent (conv : ∀ j ∈ s, Convex ℝ (F j))
    (fail : ¬ Fits F s) {w : s → V} (hw : Deletions A F s w) :
    AffineIndependent ℝ w := by
  classical
  by_contra dep
  obtain ⟨I,p,h,k⟩ := Convex.radon_partition dep
  apply fail
  refine ⟨p,fun j hj => ?_⟩
  let i : s := ⟨j,hj⟩
  have side (J : Set s) (hi : i ∈ J) : convexHull ℝ (w '' Jᶜ) ⊆ F j := by
    rw [Convex.convexHull_subset_iff (conv j hj)]
    rintro _ ⟨l,hl,rfl⟩
    exact (hw l).2 i (fun e => hl (e ▸ hi))
  by_cases e : i ∈ I
  · exact side I e k
  · apply side Iᶜ e
    rwa [compl_compl]

omit [AddCommGroup V] [Module ℝ V] [FiniteDimensional ℝ V] in
theorem deletionExists (ne : A.Nonempty) (inside : ∀ j ∈ s, F j ⊆ A)
    (bad : Conflict F s) : ∃ w, Deletions A F s w := by
  classical
  have one (i : s) : ∃ x ∈ A, ∀ j : s, j ≠ i → x ∈ F j := by
    obtain ⟨x,hx⟩ := bad.2 _ (Finset.erase_ssubset i.property)
    by_cases h : (s.erase i.val).Nonempty
    · obtain ⟨j,hj⟩ := h
      exact ⟨x,inside j (Finset.mem_of_mem_erase hj) (hx j hj),
        fun l hl => hx _ (Finset.mem_erase.mpr ⟨fun e => hl (Subtype.ext e), l.property⟩)⟩
    obtain ⟨y,hy⟩ := ne
    exact ⟨y,hy,fun l hl => (h ⟨l.val,Finset.mem_erase.mpr
      ⟨fun e => hl (Subtype.ext e),l.property⟩⟩).elim⟩
  choose w hw hk using one
  exact ⟨w,fun i => ⟨hw i,hk i⟩⟩

/-- The effective dimension is measured inside the achievable set. -/
theorem rankCriterion (conv : ∀ j ∈ s, Convex ℝ (F j))
    (fail : ¬ Fits F s) {w : s → V} (hw : Deletions A F s w) :
    s.card ≤ Module.finrank ℝ (vectorSpan ℝ A) + 1 ∧
    (s.card = Module.finrank ℝ (vectorSpan ℝ A) + 1 ↔
      vectorSpan ℝ (Set.range w) = vectorSpan ℝ A) := by
  classical
  haveI : Nonempty s := by
    by_contra h
    exact fail ⟨0,fun j hj => (h ⟨⟨j,hj⟩⟩).elim⟩
  have ind := deletionIndependent conv fail hw
  have sub : vectorSpan ℝ (Set.range w) ≤ vectorSpan ℝ A := by
    apply vectorSpan_mono
    rintro _ ⟨i,rfl⟩
    exact (hw i).1
  rw [← Fintype.card_coe]
  refine ⟨?_,ind.vectorSpan_eq_of_le_of_card_eq_finrank_add_one sub,?_⟩
  · rw [← ind.finrank_vectorSpan_add_one]
    exact Nat.add_le_add_right (Submodule.finrank_mono sub) _
  · intro h
    rw [← h,ind.finrank_vectorSpan_add_one]

theorem tightIff (ne : A.Nonempty) (inside : ∀ j ∈ s, F j ⊆ A)
    (conv : ∀ j ∈ s, Convex ℝ (F j)) :
    Conflict F s ∧ s.card = Module.finrank ℝ (vectorSpan ℝ A) + 1 ↔
    ¬ Fits F s ∧ ∃ w, Deletions A F s w ∧ vectorSpan ℝ (Set.range w) = vectorSpan ℝ A := by
  classical
  constructor
  · rintro ⟨bad,size⟩
    obtain ⟨w,hw⟩ := deletionExists ne inside bad
    exact ⟨bad.1,w,hw,(rankCriterion conv bad.1 hw).2.mp size⟩
  rintro ⟨fail,w,hw,eq⟩
  refine ⟨⟨fail,?_⟩,(rankCriterion conv fail hw).2.mpr eq⟩
  intro t ht
  obtain ⟨i,hi,hn⟩ := Finset.exists_of_ssubset ht
  refine ⟨w ⟨i,hi⟩,fun j hj => (hw _).2 ⟨j,ht.1 hj⟩ ?_⟩
  intro e
  exact hn ((show j = i from congrArg Subtype.val e) ▸ hj)
end Geometry

/-- Independent global optimality check. A feasible witness for a superset
covers every one of its subsets. No completeness of a search trace assumed. -/
theorem coverMinimum {X : Type} {F : ι → Set X} {s t : Finset ι}
    (bad : ¬ Fits F t) (inside : t ⊆ s)
    (cover : ∀ u ⊆ s, u.card < t.card → ∃ v, u ⊆ v ∧ Fits F v) :
    Conflict F t ∧ ∀ u ⊆ s, ¬ Fits F u → t.card ≤ u.card := by
  have ok (u : Finset ι) (sub : u ⊆ s) (lt : u.card < t.card) : Fits F u := by
    obtain ⟨_,h,x,hx⟩ := cover u sub lt
    exact ⟨x,fun i hi => hx i (h hi)⟩
  exact ⟨⟨bad,fun u hu => ok u (hu.1.trans inside) (Finset.card_lt_card hu)⟩,
    fun u sub hn => le_of_not_gt fun lt => hn (ok u sub lt)⟩

/-- A negative combined slack excludes every candidate for the selected
reports, independently of the method that found the multipliers. -/
theorem dualFailure {X J : Type} [Fintype J] {F : ι → Set X} {s : Finset ι}
    (slack : J → X → ℝ) (price : J → ℝ) (hp : ∀ j, 0 ≤ price j)
    (valid : ∀ x, (∀ i ∈ s, x ∈ F i) → ∀ j, price j ≠ 0 → 0 ≤ slack j x)
    (strict : ∀ x, ∑ j, price j * slack j x < 0) : ¬ Fits F s := by
  rintro ⟨x,hx⟩
  apply not_le_of_gt (strict x)
  apply Finset.sum_nonneg
  intro j _
  by_cases e : price j = 0
  · rw [e,zero_mul]
  exact mul_nonneg (hp j) (valid x hx j e)
end VSA.Compatibility
#print axioms VSA.Compatibility.hidden_iff
#print axioms VSA.Compatibility.from_data
#print axioms VSA.Compatibility.panel_cutoff
#print axioms VSA.Compatibility.sharp
#print axioms VSA.Compatibility.nestedConflict
#print axioms VSA.Compatibility.criticalSubset
#print axioms VSA.Compatibility.deletionIndependent
#print axioms VSA.Compatibility.rankCriterion
#print axioms VSA.Compatibility.tightIff
#print axioms VSA.Compatibility.coverMinimum
#print axioms VSA.Compatibility.dualFailure

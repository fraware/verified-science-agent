import Mathlib.Tactic.NormNum
import Mathlib.Data.Real.Basic
import Mathlib.Analysis.Convex.Radon
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.Ring

namespace VSA.Regions
variable {I P J : Type} {s : Finset I} {R : Finset I → P → Prop}

def Minimal (R : Finset I → P → Prop) (u : Finset I) (p : P) :=
  ¬ R u p ∧ ∀ t : Finset I, t ⊂ u → R t p

def Represents (R : Finset I → P → Prop) (s : Finset I)
    (uses : J → Finset I) (ok : J → P → Prop) :=
  ∀ t ⊆ s, ∀ p, R t p ↔ ∀ j, uses j ⊆ t → ok j p

open scoped Classical in
noncomputable def essential (R : Finset I → P → Prop) (s : Finset I) :=
  s.powerset.filter fun u => ∃ p, Minimal R u p

theorem memEssential (u : Finset I) :
    u ∈ essential R s ↔ u ⊆ s ∧ ∃ p, Minimal R u p := by
  classical
  simp [essential]

theorem forced {uses : J → Finset I} {ok : J → P → Prop}
    (rep : Represents R s uses ok) {u : Finset I} {p : P}
    (sub : u ⊆ s) (h : Minimal R u p) :
    ∃ j, uses j = u ∧ ¬ ok j p := by
  classical
  have hn := mt (rep u sub p).mpr h.1
  push_neg at hn
  obtain ⟨j,hj,bad⟩ := hn
  refine ⟨j,Finset.Subset.antisymm hj ?_,bad⟩
  by_contra e
  exact bad ((rep _ (hj.trans sub) p).mp (h.2 _ ⟨hj,e⟩) j (by rfl))

/-- Minimum over arbitrary predicates with one conjunctive activation per rule. -/
theorem canonical (down : ∀ u ⊆ s, ∀ t ⊆ u, ∀ p, R u p → R t p) :
    Represents R s (fun j : essential R s => j.val) (fun j => R j.val) := by
  classical
  intro u hu p
  constructor
  · exact fun h j sub => down u hu _ sub p h
  intro h
  by_contra hn
  let bad := u.powerset.filter fun v => ¬ R v p
  have mem (v) : v ∈ bad ↔ v ⊆ u ∧ ¬ R v p := by simp [bad]
  obtain ⟨v,hv,b⟩ := bad.exists_min_image Finset.card ⟨u,(mem u).mpr ⟨by rfl,hn⟩⟩
  obtain ⟨sub,fail⟩ := (mem v).mp hv
  have small : Minimal R v p := by
    refine ⟨fail,?_⟩
    intro w hw
    by_contra e
    exact not_le_of_gt (Finset.card_lt_card hw) (b w ((mem w).mpr ⟨hw.1.trans sub,e⟩))
  exact fail (h ⟨v,(memEssential v).mpr ⟨sub.trans hu,p,small⟩⟩ sub)

theorem minimum [Fintype J] {uses : J → Finset I} {ok : J → P → Prop}
    (rep : Represents R s uses ok) :
    (essential R s).card ≤ Fintype.card J := by
  classical
  have sub : essential R s ⊆ Finset.univ.image uses := by
    intro u hu
    obtain ⟨h,p,b⟩ := (memEssential u).mp hu
    obtain ⟨j,e,_⟩ := forced rep h b
    exact Finset.mem_image.mpr ⟨j,Finset.mem_univ _,e⟩
  exact (Finset.card_le_card sub).trans Finset.card_image_le

/-- Two strict failures of one affine test cannot have a feasible midpoint.
Different minimal supports already force different rules. -/
theorem packing {K : Type} [Fintype K] [Fintype J]
    {uses : J → Finset I} {ok : J → P → Prop}
    (rep : Represents R s uses ok) (mid : P → P → P)
    (linear : ∀ j x y, ¬ ok j x → ¬ ok j y → ¬ ok j (mid x y))
    (u : K → Finset I) (p : K → P)
    (sub : ∀ i, u i ⊆ s) (bad : ∀ i, Minimal R (u i) (p i))
    (sep : ∀ i l, i ≠ l → u i = u l → R (u i) (mid (p i) (p l))) :
    Fintype.card K ≤ Fintype.card J := by
  classical
  choose f hf he using fun i => forced rep (sub i) (bad i)
  apply Fintype.card_le_of_injective f
  intro i l eq
  by_contra ne
  have same : u i = u l := by rw [← hf i,eq,hf l]
  have e : ¬ ok (f i) (p l) := by rw [eq]; exact he l
  exact linear _ _ _ (he i) e ((rep _ (sub i) _).mp (sep i l ne same)
    (f i) (by rw [hf i]))

/-- Local feasibility through k reports bounds all potential supports, even
when the parameter space is infinite. -/
theorem sizeBound (k : ℕ)
    (locality : ∀ u ⊆ s, ∀ p, (∀ t ⊆ u, t.card ≤ k → R t p) → R u p) :
    (essential R s).card ≤ ∑ j ∈ Finset.range (k+1), s.card.choose j := by
  classical
  have sub : essential R s ⊆ (Finset.range (k+1)).biUnion (fun j => s.powersetCard j) := by
    intro u hu
    obtain ⟨h,p,b⟩ := (memEssential u).mp hu
    refine Finset.mem_biUnion.mpr ⟨u.card,Finset.mem_range.mpr ?_,
      Finset.mem_powersetCard.mpr ⟨h,rfl⟩⟩
    by_contra! e
    apply b.1
    apply locality u h p
    intro t ht size
    exact b.2 t ⟨ht,fun rev => by have := Finset.card_le_card rev; omega⟩
  apply (Finset.card_le_card sub).trans
  simpa only [Finset.card_powersetCard] using
    (Finset.card_biUnion_le (s := Finset.range (k+1)) (t := fun j => s.powersetCard j))

/-- Duplicate each member of a sharp conflict m times. Every transversal
is minimal, and the achieved space and dimension are unchanged. -/
theorem transversals {X A B : Type} [Fintype A] [Fintype B]
    (F : A → Set X) (fail : ¬ ∃ x, ∀ a, x ∈ F a)
    (del : ∀ a, ∃ x, ∀ b, b ≠ a → x ∈ F b) :
    Fintype.card B ^ Fintype.card A ≤
    (essential (fun t : Finset (A × B) => fun _ : Unit =>
      ∃ x, ∀ j ∈ t, x ∈ F j.1) Finset.univ).card := by
  classical
  let graph := fun f : A → B => Finset.univ.image (fun a => (a,f a))
  have mem (f : A → B) (a : A) (b : B) : (a,b) ∈ graph f ↔ f a = b := by simp [graph]
  have inj : Function.Injective graph := by
    intro f g e
    funext a
    apply (mem f _ _).mp
    rw [e]
    exact (mem g _ _).mpr rfl
  rw [← Fintype.card_fun,← Finset.card_univ,← Finset.card_image_of_injective _ inj]
  apply Finset.card_le_card
  intro u hu
  obtain ⟨f,_,rfl⟩ := Finset.mem_image.mp hu
  refine (memEssential _).mpr ⟨Finset.subset_univ _,(),?_,?_⟩
  · rintro ⟨x,h⟩
    exact fail ⟨x,fun a => h (a,f a) ((mem f _ _).mpr rfl)⟩
  intro t ht
  obtain ⟨⟨a,b⟩,hm,hn⟩ := Finset.exists_of_ssubset ht
  obtain ⟨x,hx⟩ := del a
  refine ⟨x,?_⟩
  rintro ⟨c,d⟩ hd
  apply hx c
  intro e
  subst c
  have eq := ((mem f _ _).mp (ht.1 hd)).symm.trans ((mem f _ _).mp hm)
  exact hn (eq ▸ hd)

end VSA.Regions
#print axioms VSA.Regions.canonical
#print axioms VSA.Regions.minimum
#print axioms VSA.Regions.packing
#print axioms VSA.Regions.sizeBound
#print axioms VSA.Regions.transversals

namespace VSA.Aggregation

theorem pooled {n d l h : ℝ} (pos : 0 < d) :
    (l ≤ n/d ∧ n/d ≤ h) ↔ (l*d ≤ n ∧ n ≤ h*d) := by
  rw [le_div_iff₀ pos, div_le_iff₀ pos]

/-- For nonnegative loss, checking a root-mean-square interval amounts to
testing the mean square between squared thresholds. -/
theorem squareBand {v l h : ℝ} (hv : 0 ≤ v) (hl : 0 ≤ l) (hh : 0 ≤ h) :
    (l ≤ v ∧ v ≤ h) ↔ (l^2 ≤ v^2 ∧ v^2 ≤ h^2) := by
  constructor
  · rintro ⟨a,b⟩
    exact ⟨by nlinarith,by nlinarith⟩
  rintro ⟨a,b⟩
  constructor
  · by_contra! e
    nlinarith [mul_pos (sub_pos.mpr e) (show 0 < l+v by linarith)]
  · by_contra! e
    nlinarith [mul_pos (sub_pos.mpr e) (show 0 < v+h by linarith)]

variable {K : Type} [Fintype K]

/-- A shared latent box induces correlated affine shifts across reports.
Apply before projection for fixed witnesses, after for adaptive witnesses. -/
theorem worst (b : ℝ) (v : K → ℝ) :
    (∀ z : K → ℝ, (∀ i, -1 ≤ z i ∧ z i ≤ 1) → 0 ≤ b + ∑ i, v i * z i) ↔
      (∑ i, |v i|) ≤ b := by
  constructor
  · intro h
    let z := fun i => if v i < 0 then (1:ℝ) else -1
    have e : ∑ i, v i * z i = -∑ i, |v i| := by
      rw [← Finset.sum_neg_distrib]
      apply Finset.sum_congr rfl
      intro i _
      dsimp [z]
      split
      next n => rw [abs_of_neg n]; ring
      next n => rw [abs_of_nonneg (le_of_not_gt n)]; ring
    have t := h z (by intro i; dsimp [z]; split <;> constructor <;> norm_num)
    linarith
  · intro h z hz
    have e : -(∑ i, |v i|) ≤ ∑ i, v i * z i := by
      rw [← Finset.sum_neg_distrib]
      apply Finset.sum_le_sum
      intro i _
      rcases le_total 0 (v i) with u|u
      · rw [abs_of_nonneg u]
        linarith only [mul_le_mul_of_nonneg_left (hz i).1 u]
      · rw [abs_of_nonpos u]
        linarith only [mul_le_mul_of_nonpos_left (hz i).2 u]
    linarith
end VSA.Aggregation
#print axioms VSA.Aggregation.pooled
#print axioms VSA.Aggregation.squareBand
#print axioms VSA.Aggregation.worst

namespace VSA.Regions
variable {I P J : Type} {s : Finset I} {R : Finset I → P → Prop}

/-- Exact separation criterion. Rule selection decomposes by support even
if the allowed tests are restricted, for example to affine halfspaces. -/
theorem localCover (uses : J → Finset I) (ok : J → P → Prop)
    (down : ∀ u ⊆ s, ∀ t ⊆ u, ∀ p, R u p → R t p) :
    Represents R s uses ok ↔
      (∀ j, uses j ⊆ s → ∀ p, R (uses j) p → ok j p) ∧
      (∀ u ⊆ s, ∀ p, Minimal R u p → ∃ j, uses j = u ∧ ¬ ok j p) := by
  classical
  constructor
  · intro h
    exact ⟨fun j sub p r => (h _ sub p).mp r j (by rfl),
      fun _ sub _ b => forced h sub b⟩
  rintro ⟨valid,cover⟩ u hu p
  constructor
  · exact fun h j hj => valid j (hj.trans hu) p (down u hu _ hj p h)
  intro h
  by_contra hn
  let bad := u.powerset.filter fun v => ¬ R v p
  have mem (v) : v ∈ bad ↔ v ⊆ u ∧ ¬ R v p := by simp [bad]
  obtain ⟨v,hv,b⟩ := bad.exists_min_image Finset.card ⟨u,(mem u).mpr ⟨by rfl,hn⟩⟩
  obtain ⟨sub,fail⟩ := (mem v).mp hv
  have small : Minimal R v p := by
    refine ⟨fail,?_⟩
    intro w hw
    by_contra e
    exact not_le_of_gt (Finset.card_lt_card hw) (b w ((mem w).mpr ⟨hw.1.trans sub,e⟩))
  obtain ⟨j,eq,no⟩ := cover _ (sub.trans hu) _ small
  exact no (h j (by rw [eq]; exact sub))

/-- Robustness against any number of correlated factors. Each cut must have
nonnegative worst-case slack. No distributional or independence assumption. -/
theorem robustIff {K : Type} [Fintype K] (uses : J → Finset I)
    (b : J → ℝ) (v : J → K → ℝ) (T : Finset I → (K → ℝ) → Prop)
    (rep : Represents T s uses (fun j z => 0 ≤ b j + ∑ i, v j i * z i)) :
    (∀ z : K → ℝ, (∀ i, -1 ≤ z i ∧ z i ≤ 1) → T s z) ↔
      ∀ j, uses j ⊆ s → (∑ i, |v j i|) ≤ b j := by
  constructor
  · exact fun h j sub => (Aggregation.worst _ _).mp
      (fun z hz => (rep s (by rfl) z).mp (h z hz) j sub)
  · exact fun h z hz => (rep s (by rfl) z).mpr
      (fun j sub => (Aggregation.worst _ _).mpr (h j sub) z hz)

end VSA.Regions
#print axioms VSA.Regions.localCover
#print axioms VSA.Regions.robustIff

namespace VSA.Aggregation
theorem pooledWeights {K : Type} [Fintype K] (w a b : K → ℝ) (l h : ℝ)
    (hw : ∀ i, 0 ≤ w i) (unit : ∑ i, w i = 1) (pos : ∀ i, 0 < b i) :
    (l ≤ (∑ i, w i * a i)/(∑ i, w i * b i) ∧
      (∑ i, w i * a i)/(∑ i, w i * b i) ≤ h) ↔
    (0 ≤ ∑ i, w i * (a i - l*b i)) ∧ (0 ≤ ∑ i, w i * (h*b i - a i)) := by
  have somePos : ∃ i, 0 < w i := by
    by_contra! h
    have e := Finset.sum_nonpos (s := Finset.univ) (fun i _ => h i)
    linarith
  obtain ⟨k,hk⟩ := somePos
  have d : 0 < ∑ i, w i * b i :=
    Finset.sum_pos' (fun i _ => mul_nonneg (hw i) (pos i).le)
      ⟨k,Finset.mem_univ _,mul_pos hk (pos k)⟩
  rw [pooled d]
  simp only [mul_sub,Finset.sum_sub_distrib,sub_nonneg,Finset.mul_sum]
  simp only [mul_left_comm]
end VSA.Aggregation
#print axioms VSA.Aggregation.pooledWeights

namespace VSA.Oracle
open scoped Classical
variable {A B : Type} [Fintype A] [Nonempty A] [Fintype B]

/-- A scaled simplex. The empty set of exceptions gives the baseline.
Only constraints in E allow a positive coordinate, with cap one. -/
def feasible (E S : Finset (A × B)) : Prop :=
  ∃ x : A → ℝ, (∀ a, 0 ≤ x a) ∧ (∑ a, x a) = Fintype.card A ∧
    ∀ j ∈ S, x j.1 ≤ if j ∈ E then (1:ℝ) else 0

noncomputable def graph (f : A → B) : Finset (A × B) :=
  Finset.univ.image (fun a => (a,f a))

omit [Nonempty A] [Fintype B] in
theorem memGraph (f : A → B) (a : A) (b : B) :
    (a,b) ∈ graph f ↔ f a = b := by simp [graph]

omit [Fintype B] in
theorem baseline {S : Finset (A × B)} :
    feasible ∅ S ↔ ∃ a : A, ∀ b : B, (a,b) ∉ S := by
  constructor
  · rintro ⟨x,_,e,h⟩
    by_contra! full
    have le : ∑ a, x a ≤ 0 := by
      apply Finset.sum_nonpos
      intro a _
      obtain ⟨b,hb⟩ := full a
      simpa using h (a,b) hb
    have pos : (0:ℝ) < Fintype.card A := by exact_mod_cast Fintype.card_pos
    linarith
  rintro ⟨a,miss⟩
  refine ⟨fun i => if i = a then Fintype.card A else 0,?_,?_,?_⟩
  · intro i
    by_cases h : i = a <;> simp [h]
  · simp
  rintro ⟨i,b⟩ h
  have ne : i ≠ a := by rintro rfl; exact miss b h
  simp [ne]

omit [Fintype B] in
/-- A single transversal changes verdict. Even strict supersets retain the
baseline verdict, since one unrelaxed report forces a zero coordinate. -/
theorem flip (f : A → B) (S : Finset (A × B)) :
    feasible (graph f) S ↔ feasible ∅ S ∨ S = graph f := by
  constructor
  · rintro ⟨x,_,e,h⟩
    by_cases ok : feasible ∅ S
    · exact Or.inl ok
    right
    rw [baseline] at ok
    push_neg at ok
    have le (a : A) : x a ≤ 1 := by
      obtain ⟨b,hb⟩ := ok a
      have v := h (a,b) hb
      replace v : x a ≤ if (a,b) ∈ graph f then (1:ℝ) else 0 := v
      split at v <;> linarith
    have sub : S ⊆ graph f := by
      intro j hj
      by_contra no
      have zero := h j hj
      rw [if_neg no] at zero
      have lt : ∑ i, x i < ∑ _i : A, (1:ℝ) :=
        Finset.sum_lt_sum (fun i _ => le i)
          ⟨j.1,Finset.mem_univ _,lt_of_le_of_lt zero (by norm_num)⟩
      simp [e] at lt
    refine Finset.Subset.antisymm sub ?_
    rintro ⟨a,b⟩ hb
    obtain ⟨c,hc⟩ := ok a
    have eq := ((memGraph f a b).mp hb).symm.trans ((memGraph f a c).mp (sub hc))
    exact eq.symm ▸ hc
  rintro (⟨x,hx,e,h⟩|rfl)
  · refine ⟨x,hx,e,fun j hj => ?_⟩
    have z : x j.1 ≤ 0 := by simpa using h j hj
    split <;> linarith
  exact ⟨fun _ => 1,by simp,by simp,fun j hj => by simp [hj]⟩

/-- Q is the set queried on the baseline path of a deterministic exact
learner. Distinguishing each alternative forces all graph queries. -/
theorem queryLower (Q : Finset (Finset (A × B)))
    (distinguish : ∀ f : A → B, ∃ t ∈ Q, ¬ (feasible ∅ t ↔ feasible (graph f) t)) :
    Fintype.card B ^ Fintype.card A ≤ Q.card := by
  have inj : Function.Injective (graph (A := A) (B := B)) := by
    intro f g e
    funext a
    exact (memGraph f a (g a)).mp (by rw [e]; exact (memGraph g _ _).mpr rfl)
  rw [← Fintype.card_fun,← Finset.card_univ,← Finset.card_image_of_injective _ inj]
  apply Finset.card_le_card
  intro t ht
  obtain ⟨f,_,rfl⟩ := Finset.mem_image.mp ht
  obtain ⟨u,hu,ne⟩ := distinguish f
  by_cases e : u = graph f
  · exact e ▸ hu
  exact (ne (by rw [flip]; simp [e])).elim

end VSA.Oracle
#print axioms VSA.Oracle.baseline
#print axioms VSA.Oracle.flip
#print axioms VSA.Oracle.queryLower

namespace VSA.Oracle
variable {A B : Type} [Fintype A] [Nonempty A] [Fintype B]

omit [Fintype B] in
theorem different (f : A → B) :
    ¬ feasible ∅ (graph f) ∧ feasible (graph f) (graph f) := by
  refine ⟨?_,(flip f _).mpr (Or.inr rfl)⟩
  rw [baseline]
  rintro ⟨a,h⟩
  exact h (f a) ((memGraph f _ _).mpr rfl)

theorem recover {I : Type} (s : Finset I) (k : ℕ) (R T : Finset I → Prop)
    (r : ∀ u ⊆ s, R u ↔ ∀ v ⊆ u, v.card ≤ k → R v)
    (t : ∀ u ⊆ s, T u ↔ ∀ v ⊆ u, v.card ≤ k → T v)
    (small : ∀ u ⊆ s, u.card ≤ k → (R u ↔ T u)) :
    ∀ u ⊆ s, R u ↔ T u := by
  intro u hu
  rw [r u hu,t u hu]
  exact ⟨fun h v hv c => (small v (hv.trans hu) c).mp (h v hv c),
    fun h v hv c => (small v (hv.trans hu) c).mpr (h v hv c)⟩
end VSA.Oracle
#print axioms VSA.Oracle.different
#print axioms VSA.Oracle.recover

namespace VSA.Regions
/-- A nonnegative convex combination of normalized normals proves that
discarding a cut is safe throughout the nonnegative parameter orthant. -/
theorem combination {K J : Type} [Fintype K] [Fintype J]
    (a : J → K → ℝ) (b p : K → ℝ) (w : J → ℝ) (hw : ∀ j, 0 ≤ w j)
    (unit : ∑ j, w j = 1) (hp : ∀ i, 0 ≤ p i)
    (le : ∀ i, ∑ j, w j * a j i ≤ b i)
    (sat : ∀ j, 1 ≤ ∑ i, a j i * p i) : 1 ≤ ∑ i, b i * p i := by
  calc
    1 = ∑ j, w j * 1 := by simpa using unit.symm
    _ ≤ ∑ j, w j * (∑ i, a j i * p i) :=
      Finset.sum_le_sum fun j _ => mul_le_mul_of_nonneg_left (sat j) (hw j)
    _ = ∑ i, (∑ j, w j * a j i) * p i := by
      simp only [Finset.mul_sum,Finset.sum_mul,mul_assoc]
      rw [Finset.sum_comm]
    _ ≤ ∑ i, b i * p i :=
      Finset.sum_le_sum fun i _ => mul_le_mul_of_nonneg_right (le i) (hp i)
end VSA.Regions
#print axioms VSA.Regions.combination

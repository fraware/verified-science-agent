import Mathlib.LinearAlgebra.Lagrange
import Mathlib.Data.Nat.PrimeFin
import Mathlib.Data.Nat.Nth
import Mathlib.Algebra.BigOperators.Associated
import Mathlib.Data.Real.Basic
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.Ring

namespace VSA.Smallest
open Polynomial Lagrange
noncomputable section

def primeAt (i : ℕ) := Nat.nth Nat.Prime i
def node (i : ℕ) : ℝ := -(primeAt i : ℝ)
def code (s : Finset ℕ) : ℝ := ∏ i ∈ s, (primeAt i : ℝ)

theorem isPrime (i : ℕ) : (primeAt i).Prime :=
  Nat.nth_mem_of_infinite Nat.infinite_setOf_prime i

theorem nodes : Function.Injective node := by
  intro i j e
  apply (Nat.nth_strictMono Nat.infinite_setOf_prime).injective
  unfold node at e
  exact_mod_cast neg_injective e

theorem positive (s : Finset ℕ) : 0 < code s :=
  Finset.prod_pos fun i _ => by exact_mod_cast (isPrime i).pos

theorem codes : Function.Injective code := by
  have sub (s t : Finset ℕ) (e : code s = code t) : s ⊆ t := by
    have eq : ∏ i ∈ s, primeAt i = ∏ i ∈ t, primeAt i := by
      unfold code at e
      exact_mod_cast e
    intro i hi
    have dvd : primeAt i ∣ ∏ j ∈ t, primeAt j := eq ▸ Finset.dvd_prod_of_mem primeAt hi
    obtain ⟨j,hj,h⟩ := ((Nat.prime_iff.mp (isPrime i)).dvd_finset_prod_iff primeAt).mp dvd
    have eij := (Nat.prime_dvd_prime_iff_eq (isPrime i) (isPrime j)).mp h
    have ij : i = j := (Nat.nth_strictMono Nat.infinite_setOf_prime).injective eij
    exact ij.symm ▸ hj
  exact fun s t e => Finset.Subset.antisymm (sub s t e) (sub t s e.symm)

/-- In degree at most r the normalization eliminates the constant coefficient
when r is positive. Each selected report imposes one evaluation equation. -/
def fits (r : ℕ) (c : ℝ) (s : Finset ℕ) :=
  ∃ p : ℝ[X], p.natDegree ≤ r ∧ p.eval 0 - c * p.coeff r = 1 ∧
    ∀ i ∈ s, p.eval (node i) = 0

theorem zeroOn {p : ℝ[X]} {s : Finset ℕ} (h : ∀ i ∈ s, p.eval (node i) = 0)
    (lt : p.natDegree < s.card) : p = 0 := by
  apply eq_zero_of_natDegree_lt_card_of_eval_eq_zero p (f := fun i : s => node i.val)
  · exact nodes.comp Subtype.val_injective
  · exact fun i => h i.val i.property
  · simpa using lt

theorem constantTerm (s : Finset ℕ) : (nodal s node).eval 0 = code s := by
  simp [eval_nodal,code,node]

theorem top (s : Finset ℕ) : (nodal s node).coeff s.card = 1 := by
  simpa using (nodal_monic (s := s) (v := node)).coeff_natDegree

theorem rigid {p : ℝ[X]} {s : Finset ℕ} (pos : 0 < s.card)
    (deg : p.natDegree ≤ s.card) (h : ∀ i ∈ s, p.eval (node i) = 0) :
    p.eval 0 = p.coeff s.card * code s := by
  let q := p - p.coeff s.card • nodal s node
  have le : q.natDegree ≤ s.card :=
    (natDegree_sub_le _ _).trans (max_le deg ((natDegree_smul_le _ _).trans
      (le_of_eq (natDegree_nodal (s := s) (v := node)))))
  have z : q.coeff s.card = 0 := by simp [q,coeff_smul,top]
  have lt : q.natDegree < s.card := by
    rcases le.eq_or_lt with e|e
    · rw [← e] at z
      have q0 : q = 0 := by
        by_contra hn
        exact leadingCoeff_ne_zero.mpr hn ((coeff_natDegree).symm.trans z)
      simp [q0,pos]
    exact e
  have eq : q = 0 := zeroOn (s := s) (by
    intro i hi
    simp [q,eval_sub,eval_smul,h i hi,eval_nodal_at_node hi]) lt
  have ev := congrArg (fun f : ℝ[X] => f.eval 0) eq
  simpa [q,eval_sub,eval_smul,constantTerm,sub_eq_zero] using ev

theorem profile (r : ℕ) (hr : 0 < r) (c : ℝ) (s : Finset ℕ) :
    fits r c s ↔ s.card ≤ r ∧ (s.card = r → code s ≠ c) := by
  constructor
  · rintro ⟨p,deg,e,h⟩
    constructor
    · by_contra! big
      rw [zeroOn h (deg.trans_lt big)] at e
      simp at e
    · rintro rfl eq
      rw [rigid hr deg h,eq,mul_comm] at e
      linarith
  rintro ⟨le,sep⟩
  let q := nodal s node
  let d := code s - c*q.coeff r
  have hd : d ≠ 0 := by
    rcases le.eq_or_lt with eq|lt
    · have hq : q.coeff r = 1 := eq ▸ top s
      simpa [d,hq,sub_eq_zero] using sep eq
    · have hq : q.coeff r = 0 := coeff_eq_zero_of_natDegree_lt (by simpa [q] using lt)
      simpa [d,hq] using (positive s).ne'
  refine ⟨d⁻¹ • q,(natDegree_smul_le _ _).trans (by simpa [q] using le),?_,?_⟩
  · rw [eval_smul,coeff_smul,smul_eq_mul,smul_eq_mul,show q.eval 0 = code s from constantTerm s]
    calc
      _ = d⁻¹*d := by unfold d; ring
      _ = 1 := inv_mul_cancel₀ hd
  · intro i hi
    simp [q,eval_smul,eval_nodal_at_node hi]

theorem flip (r : ℕ) (hr : 0 < r) {t : Finset ℕ} (ht : t.card = r) (s : Finset ℕ) :
    fits r (code t) s ↔ fits r 0 s ∧ s ≠ t := by
  rw [profile r hr,profile r hr]
  have pos := (positive s).ne'
  constructor
  · exact fun h => ⟨⟨h.1,fun _ => pos⟩,fun e => h.2 ((congrArg Finset.card e).trans ht) (congrArg code e)⟩
  exact fun h => ⟨h.1.1,fun _ eq => h.2 (codes eq)⟩

/-- On the baseline transcript a correct minimum-size decision must
distinguish every hidden r-set. Each answer distinguishes at most one. -/
theorem lower (r : ℕ) (hr : 0 < r) (s : Finset ℕ) (Q : Finset (Finset ℕ))
    (dist : ∀ t ∈ s.powersetCard r, ∃ u ∈ Q, ¬ (fits r 0 u ↔ fits r (code t) u)) :
    s.card.choose r ≤ Q.card := by
  rw [← Finset.card_powersetCard]
  apply Finset.card_le_card
  intro t ht
  obtain ⟨u,hu,ne⟩ := dist t ht
  by_cases e : u = t
  · exact e ▸ hu
  exact (ne (by rw [flip r hr (Finset.mem_powersetCard.mp ht).2]; simp [e])).elim

end
end VSA.Smallest
#print axioms VSA.Smallest.codes
#print axioms VSA.Smallest.rigid
#print axioms VSA.Smallest.profile
#print axioms VSA.Smallest.flip
#print axioms VSA.Smallest.lower

namespace VSA.Smallest

def Minimum (P : Finset ℕ → Prop) (s : Finset ℕ) (k : ℕ) :=
  (∃ t ⊆ s, ¬ P t ∧ t.card = k) ∧ ∀ t ⊆ s, t.card < k → P t

theorem sizes {r : ℕ} (hr : 0 < r) {s t : Finset ℕ}
    (big : r < s.card) (sub : t ⊆ s) (ht : t.card = r) :
    Minimum (fits r 0) s (r+1) ∧ Minimum (fits r (code t)) s r := by
  obtain ⟨u,hu,eq⟩ := Finset.exists_subset_card_eq (show r+1 ≤ s.card from big)
  refine ⟨⟨⟨u,hu,?_,eq⟩,?_⟩,⟨⟨t,sub,?_,ht⟩,?_⟩⟩
  · rw [profile r hr,eq]
    simp
  · intro v _ h
    exact (profile r hr _ _).mpr ⟨Nat.le_of_lt_succ h,fun _ => (positive v).ne'⟩
  · simp [flip r hr ht]
  · intro v _ h
    exact (profile r hr _ _).mpr ⟨h.le,fun e => (h.ne e).elim⟩

/-- All feasible replies obtained by testing maximal avoiders of partial
conflict lists are already maximal for the true problem. -/
theorem maximal {P : Finset ℕ → Prop} {s a : Finset ℕ}
    (E : Finset (Finset ℕ)) (valid : ∀ e ∈ E, ∀ b, e ⊆ b → ¬ P b)
    (sat : P a) (maximalAvoid : ∀ b ⊆ s, a ⊂ b → ∃ e ∈ E, e ⊆ b) :
    P a ∧ ∀ b ⊆ s, a ⊂ b → ¬ P b := by
  refine ⟨sat,?_⟩
  intro b hb h
  obtain ⟨e,he,sub⟩ := maximalAvoid b hb h
  exact valid e he b sub

theorem covered {P : Finset ℕ → Prop} {s : Finset ℕ}
    (E : Finset (Finset ℕ)) (valid : ∀ e ∈ E, ∀ b, e ⊆ b → ¬ P b)
    (down : ∀ a b, a ⊆ b → P b → P a)
    (cover : ∀ a ⊆ s, (∀ e ∈ E, ¬ e ⊆ a) → ∃ b, a ⊆ b ∧ P b)
    (a : Finset ℕ) (ha : a ⊆ s) : P a ↔ ∀ e ∈ E, ¬ e ⊆ a := by
  refine ⟨fun h e he sub => valid e he a sub h,?_⟩
  intro h
  obtain ⟨b,sub,hb⟩ := cover a ha h
  exact down a b sub hb
end VSA.Smallest
#print axioms VSA.Smallest.sizes
#print axioms VSA.Smallest.maximal
#print axioms VSA.Smallest.covered

namespace VSA.Smallest

/-- One complete layer decides the threshold for all hereditary systems. -/
theorem threshold (P : Finset ℕ → Prop) (s : Finset ℕ) {r : ℕ} (h : r ≤ s.card)
    (down : ∀ a b, a ⊆ b → P b → P a) :
    (∀ t ∈ s.powersetCard r, P t) ↔ (∀ t ⊆ s, t.card ≤ r → P t) := by
  constructor
  · intro test t sub le
    obtain ⟨u,hu,eq⟩ := Finset.exists_subset_card_eq
      (show r - t.card ≤ (s \ t).card by rw [Finset.card_sdiff sub]; omega)
    apply down t (t ∪ u) Finset.subset_union_left
    apply test
    apply Finset.mem_powersetCard.mpr
    refine ⟨Finset.union_subset sub (hu.trans Finset.sdiff_subset),?_⟩
    have d : Disjoint t u := Finset.disjoint_left.mpr
      fun _ ht hx => (Finset.mem_sdiff.mp (hu hx)).2 ht
    rw [Finset.card_union_of_disjoint d,eq]
    omega
  intro test t ht
  exact test t (Finset.mem_powersetCard.mp ht).1 (Finset.mem_powersetCard.mp ht).2.le

theorem upper (P : Finset ℕ → Prop) (s : Finset ℕ) {r : ℕ} (h : r ≤ s.card)
    (down : ∀ a b, a ⊆ b → P b → P a)
    (helly : ∀ a ⊆ s, ¬ P a → ∃ t ⊆ a, ¬ P t ∧ t.card ≤ r+1)
    (test : ∀ t ∈ s.powersetCard r, P t) (bad : ¬ P s) :
    Minimum P s (r+1) := by
  have good := (threshold P s h down).mp test
  obtain ⟨t,ht,fail,le⟩ := helly s (Finset.Subset.refl _) bad
  have big : ¬ t.card ≤ r := fun small => fail (good t ht small)
  exact ⟨⟨t,ht,fail,by omega⟩,fun a ha lt => good a ha (Nat.le_of_lt_succ lt)⟩

end VSA.Smallest
#print axioms VSA.Smallest.threshold
#print axioms VSA.Smallest.upper

namespace VSA.Smallest

/-- Also distinguish the instance where every panel is feasible. -/
theorem exactLower (r : ℕ) (hr : 0 < r) (s : Finset ℕ) (Q : Finset (Finset ℕ))
    (dist : ∀ t ∈ s.powersetCard r, ∃ u ∈ Q, ¬ (fits r 0 u ↔ fits r (code t) u))
    (allFit : ∃ u ∈ Q, ¬ fits r 0 u) :
    s.card.choose r + 1 ≤ Q.card := by
  obtain ⟨u,hu,fail⟩ := allFit
  have bound : s.card.choose r ≤ (Q.erase u).card := by
    apply lower r hr s
    intro t ht
    obtain ⟨v,hv,ne⟩ := dist t ht
    refine ⟨v,Finset.mem_erase.mpr ⟨?_,hv⟩,ne⟩
    intro e
    subst v
    exact ne (by rw [flip r hr (Finset.mem_powersetCard.mp ht).2]; simp [fail])
  rw [← Finset.card_erase_add_one hu]
  exact Nat.add_le_add_right bound 1

/-- Each disjoint passing block pays for r further queries. The final
failure (if any) pays for extraction by furnishing a candidate. -/
theorem account {queries passed r total saved extra : ℕ}
    (blocks : passed * (r+1) ≤ saved) (budget : extra ≤ passed*r + 1)
    (cost : queries + saved ≤ passed + total + extra) :
    queries ≤ total + 1 := by
  rw [Nat.mul_add,Nat.mul_one] at blocks
  omega

theorem fallback {queries blocks star smaller total : ℕ}
    (budget : blocks + star + smaller ≤ total + 1)
    (cost : queries ≤ blocks + star + smaller) : queries ≤ total + 1 :=
  cost.trans budget

end VSA.Smallest
#print axioms VSA.Smallest.exactLower
#print axioms VSA.Smallest.account

namespace VSA.Smallest

/-- Helly with an open strict sublevel set supplies 'basis'. Strict
convexity supplies uniqueness. A maximal panel is determined by its basis. -/
theorem dualSize {X : Type} (s : Finset ℕ) (r : ℕ) (panels : Finset (Finset ℕ))
    (ok : Finset ℕ → X → Prop) (cost : X → ℝ)
    (down : ∀ a b x, a ⊆ b → ok b x → ok a x)
    (maximal : ∀ a ∈ panels, ∀ b ∈ panels, ∀ x, ok a x → ok b x → a = b)
    (unique : ∀ a x y, ok a x → ok a y →
      (∀ z, ok a z → cost x ≤ cost z) →
      (∀ z, ok a z → cost y ≤ cost z) → x = y)
    (basis : ∀ a ∈ panels, ∃ t ⊆ a, t ⊆ s ∧ t.card ≤ r ∧
      ∃ x, ok a x ∧ ∀ z, ok t z → cost x ≤ cost z) :
    panels.card ≤ (s.powerset.filter fun t => t.card ≤ r).card := by
  classical
  choose f hf using basis
  let g : ↥panels → Finset ℕ := fun a => f a.val a.property
  have mem (a : ↥panels) : g a ∈ (s.powerset.filter fun t => t.card ≤ r) :=
    Finset.mem_filter.mpr ⟨Finset.mem_powerset.mpr (hf a.val a.property).2.1,
      (hf a.val a.property).2.2.1⟩
  let F : ↥panels → ↥(s.powerset.filter fun t => t.card ≤ r) := fun a => ⟨g a,mem a⟩
  rw [← Fintype.card_coe,← Fintype.card_coe]
  apply Fintype.card_le_of_injective F
  intro a b eq
  have e : f a.val a.property = f b.val b.property := congrArg Subtype.val eq
  obtain ⟨sa,_,_,x,hx,mx⟩ := hf a.val a.property
  obtain ⟨sb,_,_,y,hy,my⟩ := hf b.val b.property
  rw [e] at sa mx
  have xy := unique _ x y (down _ _ _ sa hx) (down _ _ _ sb hy) mx my
  exact Subtype.ext (maximal _ a.property _ b.property x hx (xy.symm ▸ hy))

end VSA.Smallest
#print axioms VSA.Smallest.dualSize

namespace VSA.Smallest

/-- A deterministic adaptive protocol. The output is the minimum size
or none when every query is feasible. -/
inductive Tree where
  | answer (k : Option ℕ)
  | ask (s : Finset ℕ) (yes no : Tree)

noncomputable def play (P : Finset ℕ → Prop) : Tree → Finset (Finset ℕ) × Option ℕ := by
  classical
  exact Tree.rec (motive := fun _ => Finset (Finset ℕ) × Option ℕ) (fun k => (∅,k)) (fun s _ _ a b =>
    let next := if P s then a else b
    (insert s next.1, next.2))

theorem same (P R : Finset ℕ → Prop) (T : Tree)
    (agree : ∀ s ∈ (play P T).1, P s ↔ R s) :
    (play P T).2 = (play R T).2 := by
  classical
  induction T with
  | answer k => rfl
  | ask s yes no a b =>
    have e := agree s (by simp [play])
    by_cases h : P s
    · simp [play,h,e.mp h] at agree ⊢
      apply a
      intro t ht
      exact agree t ht
    · have n := mt e.mpr h
      simp [play,h,n] at agree ⊢
      apply b
      intro t ht
      exact agree t ht

theorem adaptive {s : Finset ℕ} {r : ℕ} (hr : 0 < r) (big : r < s.card) (T : Tree)
    (correct : ∀ c k, Minimum (fits r c) s k → (play (fits r c) T).2 = some k)
    (success : (play (fun _ => True) T).2 = none) :
    s.card.choose r + 1 ≤ (play (fits r 0) T).1.card := by
  classical
  obtain ⟨t,ht⟩ := Finset.powersetCard_nonempty.mpr big.le
  obtain ⟨sub,eq⟩ := Finset.mem_powersetCard.mp ht
  have base := correct 0 _ (sizes hr big sub eq).1
  apply exactLower r hr s
  · intro u hu
    obtain ⟨su,eu⟩ := Finset.mem_powersetCard.mp hu
    have other := correct (code u) _ (sizes hr big su eu).2
    by_contra! h
    have e := same (fits r 0) (fits r (code u)) T h
    rw [base,other] at e
    simp at e
  by_contra! h
  have e := same (fits r 0) (fun _ => True) T (fun u hu => iff_true_intro (h u hu))
  rw [base,success] at e
  contradiction

end VSA.Smallest
#print axioms VSA.Smallest.adaptive

namespace VSA.Smallest

/-- A rank-bounded hidden edge would survive in the query indexed by
its intersection with the known vertices. -/
theorem traceCover (P : Finset ℕ → Prop) (s v : Finset ℕ) (E : Finset (Finset ℕ))
    (k : ℕ) (down : ∀ a b, a ⊆ b → P b → P a)
    (test : ∀ t ⊆ v, t.card ≤ k → (∀ e ∈ E, ¬ e ⊆ t) → P (t ∪ (s \ v)))
    (u : Finset ℕ) (hu : u ⊆ s) (size : u.card ≤ k) (bad : ¬ P u) :
    ∃ e ∈ E, e ⊆ u := by
  by_contra! h
  have good := test (u ∩ v) Finset.inter_subset_right
    ((Finset.card_le_card Finset.inter_subset_left).trans size)
    (fun e he sub => h e he (sub.trans Finset.inter_subset_left))
  apply bad
  apply down _ _ _ good
  intro i hi
  by_cases hv : i ∈ v
  · exact Finset.mem_union.mpr (Or.inl (Finset.mem_inter.mpr ⟨hi,hv⟩))
  exact Finset.mem_union.mpr (Or.inr (Finset.mem_sdiff.mpr ⟨hu hi,hv⟩))

end VSA.Smallest
#print axioms VSA.Smallest.traceCover

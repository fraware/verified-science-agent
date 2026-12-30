import Mathlib.Tactic.Ring
import Mathlib.Data.Real.Basic
import Mathlib.Analysis.Convex.Radon
import Mathlib.Tactic.Linarith

/-! Labelled elimination. A label denotes a whole report, not a row.
The residual parameter type may include any remaining unknowns and budgets. -/
namespace VSA.Projection

variable {ι J B : Type} [DecidableEq ι]

/-- Every activation query uses the same finite collection of cuts. -/
structure Cut (ι B : Type) where
  uses : Finset ι
  rhs : B → ℝ

def Holds (C : J → Cut ι B) (s : Finset ι) (p : B) :=
  ∀ j, (C j).uses ⊆ s → 0 ≤ (C j).rhs p

/-- Eliminate t from a j * t ≤ rhs j. Invalid sign combinations are tautologies. -/
noncomputable def step (a : J → ℝ) (C : J → Cut ι B) :
    J ⊕ (J × J) → Cut ι B
  | .inl j => ⟨(C j).uses, fun p => if a j = 0 then (C j).rhs p else 0⟩
  | .inr (j,k) => ⟨(C j).uses ∪ (C k).uses, fun p =>
      if a j < 0 ∧ 0 < a k then a k * (C j).rhs p - a j * (C k).rhs p else 0⟩

theorem eliminate [Fintype J] (a : J → ℝ) (C : J → Cut ι B)
    (s : Finset ι) (p : B) :
    Holds (step a C) s p ↔ ∃ t : ℝ, ∀ j, (C j).uses ⊆ s → a j * t ≤ (C j).rhs p := by
  classical
  constructor
  · intro h
    let L := Finset.univ.filter (fun j => (C j).uses ⊆ s ∧ a j < 0)
    let U := Finset.univ.filter (fun j => (C j).uses ⊆ s ∧ 0 < a j)
    let v := fun j => (C j).rhs p / a j
    have pair (j k : J) (hj : j ∈ L) (hk : k ∈ U) : v j ≤ v k := by
      obtain ⟨sj,n⟩ := (Finset.mem_filter.mp hj).2
      obtain ⟨sk,m⟩ := (Finset.mem_filter.mp hk).2
      have e := h (.inr (j,k)) (Finset.union_subset sj sk)
      simp only [step, if_pos (And.intro n m)] at e
      unfold v
      rw [div_le_iff_of_neg n, div_mul_eq_mul_div, div_le_iff₀ m]
      linarith only [e]
    have between : ∃ t : ℝ, (∀ j ∈ L, v j ≤ t) ∧ ∀ k ∈ U, t ≤ v k := by
      by_cases hl : L.Nonempty
      · obtain ⟨j,hj,b⟩ := L.exists_max_image v hl
        exact ⟨_,b,fun k hk => pair j k hj hk⟩
      by_cases hu : U.Nonempty
      · obtain ⟨k,_,b⟩ := U.exists_min_image v hu
        exact ⟨_,fun j hj => (hl ⟨j,hj⟩).elim,b⟩
      exact ⟨0,fun j hj => (hl ⟨j,hj⟩).elim,fun k hk => (hu ⟨k,hk⟩).elim⟩
    obtain ⟨t,lo,hi⟩ := between
    refine ⟨t,fun j sj => ?_⟩
    rcases lt_trichotomy (a j) 0 with n|z|m
    · rw [mul_comm]
      exact (div_le_iff_of_neg n).mp (lo j (Finset.mem_filter.mpr ⟨Finset.mem_univ _,sj,n⟩))
    · simpa [step,z] using h (.inl j) sj
    · rw [mul_comm]
      exact (le_div_iff₀ m).mp (hi j (Finset.mem_filter.mpr ⟨Finset.mem_univ _,sj,m⟩))
  · rintro ⟨t,h⟩ (j|⟨j,k⟩) sub
    · simp only [step]
      split
      next z => simpa [z] using h j sub
      next => exact le_rfl
    · change (C j).uses ∪ (C k).uses ⊆ s at sub
      obtain ⟨sj,sk⟩ := Finset.union_subset_iff.mp sub
      simp only [step]
      split
      next signs =>
        linarith only [mul_le_mul_of_nonneg_left (h j sj) signs.2.le,
          mul_le_mul_of_nonpos_left (h k sk) signs.1.le]
      next => exact le_rfl

omit [DecidableEq ι] in
/-- A retained row can replace a removed one only where it is active.
The implication can be restricted to a designated parameter domain. -/
theorem prune {K : Type} (C : J → Cut ι B) (D : K → Cut ι B) (p : B)
    (keep : ∀ k, ∃ j, D k = C j)
    (cover : ∀ j, Holds D (C j).uses p → 0 ≤ (C j).rhs p)
    (s : Finset ι) : Holds C s p ↔ Holds D s p := by
  constructor
  · intro h k
    obtain ⟨j,hj⟩ := keep k
    rw [hj]
    exact h j
  · intro h j hj
    exact cover j fun k hk => h k (hk.trans hj)

omit [DecidableEq ι] in
/-- Exact minimum cardinality by scanning violated supports. -/
theorem minimum {C : J → Cut ι B} {s : Finset ι} {p : B} {j : J}
    (inside : (C j).uses ⊆ s) (bad : (C j).rhs p < 0)
    (least : ∀ k, (C k).uses ⊆ s → (C k).rhs p < 0 →
      (C j).uses.card ≤ (C k).uses.card) :
    (C j).uses ⊆ s ∧ ¬ Holds C (C j).uses p ∧
    ∀ t ⊆ s, ¬ Holds C t p → (C j).uses.card ≤ t.card := by
  refine ⟨inside,fun h => not_le_of_gt bad (h j (by rfl)),?_⟩
  intro t ht hn
  unfold Holds at hn
  push_neg at hn
  obtain ⟨k,hk,b⟩ := hn
  exact (least k (hk.trans ht) b).trans (Finset.card_le_card hk)


/-- Elimination certificates can be composed over arbitrary products.
The source is a predicate on active reports and parameters. Each stage
discharges one unrestricted real variable or checks a pruning implication. -/
inductive Certified {ι : Type} [DecidableEq ι] :
    {P K : Type} → (Finset ι → P → Prop) → (K → Cut ι P) → Prop
  | start {P K : Type} (C : K → Cut ι P) : Certified (Holds C) C
  | project {P K : Type} [Fintype K] {R : Finset ι → P × ℝ → Prop}
      {a : K → ℝ} {C : K → Cut ι P}
      (prev : Certified R (fun j => ⟨(C j).uses,
        fun z : P × ℝ => (C j).rhs z.1 - a j * z.2⟩ : K → Cut ι (P × ℝ))) :
      Certified (fun s p => ∃ t, R s (p,t)) (step a C)
  | reduce {P K L : Type} {R : Finset ι → P → Prop}
      {C : K → Cut ι P} {D : L → Cut ι P}
      (prev : Certified R C) (keep : ∀ l, ∃ k, D l = C k)
      (cover : ∀ p k, Holds D (C k).uses p → 0 ≤ (C k).rhs p) :
      Certified R D

theorem certifiedIff {R : Finset ι → B → Prop} {C : J → Cut ι B}
    (proof : Certified R C) : ∀ s p, R s p ↔ Holds C s p := by
  induction proof with
  | start => exact fun _ _ => Iff.rfl
  | project prev ih =>
    intro s p
    rw [eliminate]
    apply exists_congr
    intro t
    rw [ih]
    simp only [Holds, sub_nonneg]
  | reduce prev keep cover ih =>
    exact fun s p => (ih s p).trans (prune _ _ p keep (cover p) s)

/-- The whole failure family is the upward closure of violated supports.
Taking a minimum over these supports is exact even for shared labels. -/
theorem scan [Fintype J] {R : Finset ι → B → Prop} {C : J → Cut ι B}
    (proof : Certified R C) (s : Finset ι) (p : B) :
    ¬ R s p ↔ ∃ j, (C j).uses ⊆ s ∧ (C j).rhs p < 0 ∧
      ¬ R (C j).uses p ∧ ∀ t ⊆ s, ¬ R t p → (C j).uses.card ≤ t.card := by
  classical
  simp only [certifiedIff proof]
  constructor
  · intro hn
    let bad := Finset.univ.filter (fun j => (C j).uses ⊆ s ∧ (C j).rhs p < 0)
    have mem (j : J) : j ∈ bad ↔ (C j).uses ⊆ s ∧ (C j).rhs p < 0 := by simp [bad]
    unfold Holds at hn
    push_neg at hn
    obtain ⟨k,hk⟩ := hn
    obtain ⟨j,hj,b⟩ := bad.exists_min_image (fun l => (C l).uses.card) ⟨k,(mem k).mpr hk⟩
    obtain ⟨sub,neg⟩ := (mem j).mp hj
    exact ⟨j,sub,neg,(minimum (C := C) (j := j) sub neg
      (fun l h n => b l ((mem l).mpr ⟨h,n⟩))).2⟩
  · rintro ⟨j,sub,neg,_⟩ h
    exact not_le_of_gt neg (h j sub)


/-- The parameter cell for a minimal obstruction needs a strict violation
on exactly its support and weak satisfaction on all strictly smaller supports. -/
theorem cell {R : Finset ι → B → Prop} {C : J → Cut ι B}
    (proof : Certified R C) (s : Finset ι) (p : B) :
    (¬ R s p ∧ ∀ t : Finset ι, t ⊂ s → R t p) ↔
    (∃ j, (C j).uses = s ∧ (C j).rhs p < 0) ∧
      ∀ k, (C k).uses ⊂ s → 0 ≤ (C k).rhs p := by
  classical
  simp only [certifiedIff proof]
  constructor
  · rintro ⟨fail,smaller⟩
    have ok : ∀ k, (C k).uses ⊂ s → 0 ≤ (C k).rhs p :=
      fun k hk => smaller _ hk k (by rfl)
    unfold Holds at fail
    push_neg at fail
    obtain ⟨j,sub,neg⟩ := fail
    refine ⟨⟨j,Finset.Subset.antisymm sub ?_,neg⟩,ok⟩
    by_contra hn
    exact not_le_of_gt neg (ok j ⟨sub,hn⟩)
  · rintro ⟨⟨j,eq,neg⟩,ok⟩
    exact ⟨fun h => not_le_of_gt neg (h j (by rw [eq])),
      fun t ht k hk => ok k ⟨hk.trans ht.1,fun rev => ht.2 (rev.trans hk)⟩⟩


omit [DecidableEq ι] in
/-- Exact, local test for whether pruning preserves every subset query.
A proof on the full panel alone does not suffice. -/
theorem pruneIff {K : Type} (C : J → Cut ι B) (D : K → Cut ι B) (p : B)
    (keep : ∀ k, ∃ j, D k = C j) :
    (∀ s, Holds C s p ↔ Holds D s p) ↔
    ∀ j, Holds D (C j).uses p → 0 ≤ (C j).rhs p := by
  constructor
  · intro h j hj
    exact (h _).mpr hj j (by rfl)
  · intro cover s
    exact prune C D p keep cover s

/-- On the nonnegative orthant, smaller normalized coefficients yield a
stronger inequality with the same unit threshold. -/
theorem orthantDominance {K : Type} [Fintype K] (a b p : K → ℝ)
    (ab : ∀ k, a k ≤ b k) (hp : ∀ k, 0 ≤ p k)
    (h : 1 ≤ ∑ k, a k * p k) : 1 ≤ ∑ k, b k * p k :=
  h.trans (Finset.sum_le_sum fun k _ => mul_le_mul_of_nonneg_right (ab k) (hp k))

end VSA.Projection
#print axioms VSA.Projection.eliminate
#print axioms VSA.Projection.prune
#print axioms VSA.Projection.minimum
#print axioms VSA.Projection.certifiedIff
#print axioms VSA.Projection.scan
#print axioms VSA.Projection.cell
#print axioms VSA.Projection.pruneIff
#print axioms VSA.Projection.orthantDominance

namespace VSA.Compiler
open VSA.Projection

/-- Input coefficients above the declared dimension are ignored. The parameter
type is arbitrary. It can contain exact nonlinear features or latent factors. -/
structure Row (P : Type) where
  uses : Finset ℕ
  a : ℕ → ℚ
  b : P → ℚ

variable {P : Type}

def joinRows (k : ℕ) (u v : Row P) : Row P :=
  ⟨u.uses ∪ v.uses, fun i => v.a k * u.a i - u.a k * v.a i,
    fun p => v.a k * u.b p - u.a k * v.b p⟩

def dropVar (k : ℕ) (rs : List (Row P)) :=
  rs.filter (fun r => decide (r.a k = 0)) ++
    (rs.filter (fun r => decide (r.a k < 0))).flatMap fun u =>
      (rs.filter (fun r => decide (0 < r.a k))).map fun v => joinRows k u v

def compile : ℕ → List (Row P) → List (Row P)
  | 0, rs => rs
  | k+1, rs => compile k (dropVar k rs)

def accepts (rs : List (Row P)) (s : Finset ℕ) (p : P) : Bool :=
  rs.all fun r => decide (r.uses ⊆ s → 0 ≤ r.b p)

noncomputable def slack (r : Row P) (p : P) (x : ℕ → ℝ) : ℕ → ℝ
  | 0 => r.b p
  | n+1 => slack r p x n - r.a n * x n

def Fits (n : ℕ) (rs : List (Row P)) (s : Finset ℕ) (p : P) :=
  ∃ x : ℕ → ℝ, ∀ r ∈ rs, r.uses ⊆ s → 0 ≤ slack r p x n

theorem joinSlack (u v : Row P) (k n : ℕ) (p : P) (x : ℕ → ℝ) :
    slack (joinRows k u v) p x n =
    v.a k * slack u p x n - u.a k * slack v p x n := by
  induction n with
  | zero => simp [slack,joinRows]
  | succ n ih =>
    rw [slack,ih]
    simp only [slack]
    simp only [joinRows,Rat.cast_sub,Rat.cast_mul]
    ring

theorem slackPrefix (r : Row P) (p : P) (x y : ℕ → ℝ) (n : ℕ)
    (h : ∀ i < n, x i = y i) : slack r p x n = slack r p y n := by
  induction n with
  | zero => rfl
  | succ n ih =>
    rw [slack,slack,ih (fun i hi => h i (by omega)),h n (by omega)]

theorem dropIff (k : ℕ) (rs : List (Row P)) (s : Finset ℕ) (p : P) :
    Fits k (dropVar k rs) s p ↔ Fits (k+1) rs s p := by
  classical
  let J := {r : Row P // r ∈ rs}
  letI : Fintype J := Fintype.ofFinite _
  let a : J → ℝ := fun j => (j.val.a k : ℝ)
  let C : J → Cut ℕ (ℕ → ℝ) := fun j => ⟨j.val.uses,fun x => slack j.val p x k⟩
  have bridge (x : ℕ → ℝ) :
      (∀ r ∈ dropVar k rs, r.uses ⊆ s → 0 ≤ slack r p x k) ↔ Holds (step a C) s x := by
    constructor
    · rintro h (j|⟨j,l⟩) sub
      · simp only [step,C,a]
        split
        next z =>
          have e : j.val.a k = 0 := by exact_mod_cast z
          exact h _ (List.mem_append_left _ (List.mem_filter.mpr
            ⟨j.property,decide_eq_true e⟩)) sub
        next => exact le_rfl
      · simp only [step,C,a]
        split
        next signs =>
          have n : j.val.a k < 0 := by exact_mod_cast signs.1
          have m : 0 < l.val.a k := by exact_mod_cast signs.2
          rw [← joinSlack]
          apply h _ _ sub
          apply List.mem_append_right
          exact List.mem_flatMap.mpr ⟨_,List.mem_filter.mpr ⟨j.property,decide_eq_true n⟩,
            List.mem_map.mpr ⟨_,List.mem_filter.mpr ⟨l.property,decide_eq_true m⟩,rfl⟩⟩
        next => exact le_rfl
    · intro h r hr sub
      rcases List.mem_append.mp hr with hz|hp
      · obtain ⟨hr',z⟩ := List.mem_filter.mp hz
        have eq := of_decide_eq_true z
        simpa [step,C,a,eq] using h (.inl ⟨r,hr'⟩) sub
      · obtain ⟨u,hu,hv⟩ := List.mem_flatMap.mp hp
        obtain ⟨v,hvf,rfl⟩ := List.mem_map.mp hv
        obtain ⟨mu,nu⟩ := List.mem_filter.mp hu
        obtain ⟨mv,pv⟩ := List.mem_filter.mp hvf
        have n : (u.a k : ℝ) < 0 := by exact_mod_cast (of_decide_eq_true nu : u.a k < 0)
        have m : 0 < (v.a k : ℝ) := by exact_mod_cast (of_decide_eq_true pv : 0 < v.a k)
        rw [joinSlack]
        simpa [step,C,a,n,m] using h (.inr (⟨u,mu⟩,⟨v,mv⟩)) sub
  constructor
  · rintro ⟨x,hx⟩
    obtain ⟨t,ht⟩ := (eliminate a C s x).mp ((bridge x).mp hx)
    let y := Function.update x k t
    refine ⟨y,fun r hr sub => ?_⟩
    have e : slack r p y k = slack r p x k := slackPrefix _ _ _ _ _
      (fun i hi => Function.update_of_ne (ne_of_lt hi) _ _)
    rw [slack,e,show y k = t from Function.update_self _ _ _,sub_nonneg]
    exact ht ⟨r,hr⟩ sub
  · rintro ⟨x,hx⟩
    refine ⟨x,(bridge x).mpr ((eliminate a C s x).mpr ⟨x k,?_⟩)⟩
    intro j sub
    exact sub_nonneg.mp (hx j.val j.property sub)

/-- The executable rational verdict quantifies over unrestricted real witnesses. -/
theorem correct (n : ℕ) (rs : List (Row P)) (s : Finset ℕ) (p : P) :
    accepts (compile n rs) s p = true ↔ Fits n rs s p := by
  induction n generalizing rs with
  | zero =>
    simp only [compile,accepts,List.all_eq_true,decide_eq_true_eq,Fits,slack]
    constructor
    · intro h
      exact ⟨0,fun r hr sub => by exact_mod_cast h r hr sub⟩
    · rintro ⟨_,h⟩ r hr sub
      exact_mod_cast h r hr sub
  | succ k ih => rw [compile,ih,dropIff]

def sample : List (Row ℚ) :=
  [⟨{0},fun _ => 1,fun p => p⟩,⟨{1},fun _ => -1,fun _ => -1⟩]

#eval [accepts (compile 1 sample) {0,1} 0, accepts (compile 1 sample) {0,1} 1,
  accepts (compile 1 sample) {0} 0]
end VSA.Compiler
#print axioms VSA.Compiler.dropIff
#print axioms VSA.Compiler.correct

namespace VSA.Compiler
/-- A two-variable instance exercising crossed labels, correlated shifts,
zero coefficients and two rounds of generated cuts. -/
def two : List (Row (ℚ × ℚ)) :=
  [⟨{0}, fun i => if i = 0 then -1 else 0, fun p => p.1⟩,
   ⟨{1}, fun i => if i = 1 then -1 else 0, fun p => p.2⟩,
   ⟨{2}, fun _ => 1, fun _ => -1⟩]

#guard accepts (compile 2 two) {0,1,2} (0,0) == false
#guard accepts (compile 2 two) {0,1,2} (1/3,2/3) == true
#guard accepts (compile 2 two) {0,2} (0,0) == true
#guard accepts (compile 2 two) {0,1,2} (1/3,1/2) == false
end VSA.Compiler

namespace VSA.Compiler
-- BEGIN COMPILER FIXTURE
def archive : List (Row (ℚ × ℚ)) := [
  ⟨∅, fun i => ([(1/1), (1/1), (1/1)] : List ℚ)[i]?.getD 0, fun _ => (1/1)⟩,
  ⟨∅, fun i => ([(-1/1), (0/1), (0/1)] : List ℚ)[i]?.getD 0, fun _ => (0/1)⟩,
  ⟨∅, fun i => ([(0/1), (-1/1), (0/1)] : List ℚ)[i]?.getD 0, fun _ => (0/1)⟩,
  ⟨∅, fun i => ([(0/1), (0/1), (-1/1)] : List ℚ)[i]?.getD 0, fun _ => (0/1)⟩,
  ⟨{0}, fun i => ([(-3957442390491897/20000000000000000), (558836104162513/10000000000000000), (7200941926683/40000000000000)] : List ℚ)[i]?.getD 0, fun _ => (8402152080609/1000000000000000)⟩,
  ⟨{0}, fun i => ([(3957442390491897/20000000000000000), (-558836104162513/10000000000000000), (-7200941926683/40000000000000)] : List ℚ)[i]?.getD 0, fun _ => (-8302152080609/1000000000000000)⟩,
  ⟨{1}, fun i => ([(21794643554093649/100000000000000000), (106143275914452269/100000000000000000), (2278411338095911/25000000000000000)] : List ℚ)[i]?.getD 0, fun _ => (24195160285888769/100000000000000000)⟩,
  ⟨{1}, fun i => ([(-21794643554093649/100000000000000000), (-106143275914452269/100000000000000000), (-2278411338095911/25000000000000000)] : List ℚ)[i]?.getD 0, fun _ => (-24185160285888769/100000000000000000)⟩,
  ⟨{2}, fun i => ([(-483888077735901/100000000000000), (-430499696731567/100000000000000), (27629518508911/100000000000000)] : List ℚ)[i]?.getD 0, fun p => (-221389429092407/100000000000000) + p.1⟩,
  ⟨{2}, fun i => ([(483888077735901/100000000000000), (430499696731567/100000000000000), (-27629518508911/100000000000000)] : List ℚ)[i]?.getD 0, fun _ => (222389429092407/100000000000000)⟩,
  ⟨{3}, fun i => ([(830721855163573/100000000000000000), (-81033706665039/20000000000000000), (-33/32768)] : List ℚ)[i]?.getD 0, fun p => (111311798095703/100000000000000000) + p.2⟩,
  ⟨{3}, fun i => ([(-830721855163573/100000000000000000), (81033706665039/20000000000000000), (33/32768)] : List ℚ)[i]?.getD 0, fun _ => (-101311798095703/100000000000000000)⟩]
-- END COMPILER FIXTURE

def runArchive : Bool :=
  let cs := compile 3 archive
  let s : Finset ℕ := {0,1,2,3}
  !accepts cs {1,2,3} (0,0) &&
  accepts cs {1,2,3} (0,1/1000) && !accepts cs s (0,1/1000) &&
  accepts cs s (0,12/10000) && !accepts cs s (2/5,0) &&
  accepts cs s (1/2,0) && accepts cs s (1/4,6/10000)
#guard runArchive
end VSA.Compiler

namespace VSA.Minimize
open VSA.Compiler
abbrev Vec := ℕ → ℚ
abbrev Point := ℕ → ℝ
structure Model where
  dim : ℕ
  coeff : ℕ → Vec
  labels : ℕ → Finset ℕ
  frame : List (Vec × ℚ)

variable (M : Model)

def row (v : Vec) (b : ℚ) : Row Unit := ⟨∅,v,fun _ => b⟩
noncomputable def val (v : Vec) (x : Point) : ℝ :=
  ∑ k ∈ Finset.range M.dim, (v k : ℝ)*x k

/-- Fixed constraints have nonpositive right sides after homogenization.
Include -t ≤ -1 for the affine scale. -/
def Dom (x : Point) := ∀ d ∈ M.frame, val M d.1 x ≤ -(↑|d.2| : ℝ)
def Good (ids : List ℕ) (s : Finset ℕ) (x : Point) :=
  ∀ j ∈ ids, M.labels j ⊆ s → val M (M.coeff j) x ≤ 0
def Private (ids : List ℕ) (i : ℕ) (x : Point) :=
  Dom M x ∧ 0 < val M (M.coeff i) x ∧
  ∀ j ∈ ids, j ≠ i → M.labels j ⊆ M.labels i → val M (M.coeff j) x ≤ 0

def test (ids : List ℕ) (i : ℕ) : Bool :=
  let rows := (M.frame.map fun d => row d.1 (-|d.2|)) ++
    [row (fun k => -(M.coeff i k)) (-1)] ++
    ((ids.filter fun j => decide (j ≠ i ∧ M.labels j ⊆ M.labels i)).map
      fun j => row (M.coeff j) 0)
  accepts (compile M.dim rows) ∅ ()

def reduce : List ℕ → List ℕ → List ℕ
  | [], ids => ids
  | i::todo, ids => reduce todo (if test M ids i then ids else ids.filter (· != i))

def minimize (ids : List ℕ) := (reduce M ids ids).toFinset

theorem slackEq (v : Vec) (b : ℚ) (x : Point) (n : ℕ) :
    slack (row v b) () x n = (b : ℝ) - ∑ k ∈ Finset.range n, (v k : ℝ)*x k := by
  induction n with
  | zero => simp [slack,row]
  | succ n ih =>
    rw [slack,ih,Finset.sum_range_succ]
    simp only [row]
    ring

theorem linear (v : Vec) (x y : Point) (a b : ℝ) :
    val M v (fun k => a*x k + b*y k) = a*val M v x + b*val M v y := by
  simp only [val, Finset.mul_sum, ← Finset.sum_add_distrib]
  apply Finset.sum_congr rfl
  intro i _
  ring

theorem scale (v : Vec) (x : Point) (a : ℝ) :
    val M v (fun k => a*x k) = a*val M v x := by
  simpa using linear M v x x a 0

theorem scaledDom {x : Point} {a : ℝ} (h : Dom M x) (ha : 1 ≤ a) :
    Dom M (fun k => a*x k) := by
  intro d hd
  rw [scale]
  have z : (0:ℝ) ≤ ↑|d.2| := by exact_mod_cast abs_nonneg d.2
  nlinarith [h d hd]

theorem testIff (ids : List ℕ) (i : ℕ) :
    test M ids i = true ↔ ∃ x, Private M ids i x := by
  have neg (x : Point) :
      val M (fun k => -(M.coeff i k)) x = -val M (M.coeff i) x := by
    simp [val,neg_mul,Finset.sum_neg_distrib]
  unfold test
  rw [correct]
  unfold Fits
  simp only [List.forall_mem_append,List.forall_mem_map,List.forall_mem_singleton]
  simp only [List.mem_filter,decide_eq_true_eq,and_imp]
  constructor
  · rintro ⟨x,h⟩
    refine ⟨x,?_,?_,?_⟩
    · intro d hd
      have e := h.1.1 d hd (Finset.empty_subset _)
      simpa [slackEq,val] using e
    · have e := h.1.2 (Finset.empty_subset _)
      rw [slackEq, Rat.cast_neg, Rat.cast_one] at e
      have hneg := neg x
      unfold val at *
      linarith
    · intro j hj ne sub
      have e := h.2 j hj ne sub (Finset.empty_subset _)
      simpa [slackEq,val] using e
  rintro ⟨x,hx,pos,ok⟩
  let a := max 1 (val M (M.coeff i) x)⁻¹
  have ha : 1 ≤ a := le_max_left _ _
  let y : Point := fun k => a*x k
  refine ⟨y,⟨?_,?_⟩,?_⟩
  · intro d hd _
    simpa [slackEq,val,y] using scaledDom M hx ha d hd
  · intro _
    have bound : 1 ≤ a * val M (M.coeff i) x :=
      (inv_mul_cancel₀ pos.ne').symm.le.trans (mul_le_mul_of_nonneg_right (le_max_right _ _) pos.le)
    have hneg := neg y
    have e : val M (M.coeff i) y = a * val M (M.coeff i) x := scale M _ _ _
    rw [slackEq,Rat.cast_neg,Rat.cast_one]
    unfold val at *
    linarith
  · intro j hj ne sub _
    have le : val M (M.coeff j) y ≤ 0 := by
      unfold y
      rw [scale]
      exact mul_nonpos_of_nonneg_of_nonpos (by linarith) (ok j hj ne sub)
    simpa [slackEq,val] using le

theorem reduceSpec (todo ids : List ℕ) :
    reduce M todo ids ⊆ ids ∧
    (∀ s x, Dom M x → (Good M (reduce M todo ids) s x ↔ Good M ids s x)) ∧
    ∀ i ∈ reduce M todo ids, i ∈ todo → ∃ x, Private M (reduce M todo ids) i x := by
  induction todo generalizing ids with
  | nil => simp [reduce]
  | cons i todo ih =>
    rw [reduce]
    split
    next yes =>
      obtain ⟨sub,eq,priv⟩ := ih ids
      refine ⟨sub,eq,?_⟩
      intro j hj mem
      rcases List.mem_cons.mp mem with e|m
      · subst j
        obtain ⟨x,d,p,h⟩ := (testIff M ids i).mp yes
        exact ⟨x,d,p,fun k hk => h k (sub hk)⟩
      exact priv j hj m
    next no =>
      obtain ⟨sub,eq,priv⟩ := ih (ids.filter (· != i))
      refine ⟨fun _ h => (List.mem_filter.mp (sub h)).1,?_,?_⟩
      · intro s x d
        rw [eq s x d]
        constructor
        · intro good j hj hjsub
          by_cases e : j = i
          · subst j
            by_contra! p
            apply no
            apply (testIff M ids i).mpr
            exact ⟨x,d,p,fun k hk ne ss => good k
              (List.mem_filter.mpr ⟨hk,by simpa using ne⟩) (ss.trans hjsub)⟩
          exact good j (List.mem_filter.mpr ⟨hj,by simpa using e⟩) hjsub
        exact fun good j hj => good j (List.mem_filter.mp hj).1
      · intro j hj mem
        have ne : j ≠ i := by simpa using (List.mem_filter.mp (sub hj)).2
        exact priv j hj ((List.mem_cons.mp mem).resolve_left ne)

end VSA.Minimize
#print axioms VSA.Minimize.testIff
#print axioms VSA.Minimize.reduceSpec

namespace VSA.Minimize
variable (M : Model)

def Anchors (ids : List ℕ) :=
  ∀ i ∈ ids, ∃ z, Dom M z ∧ ∀ j ∈ ids, M.labels j ⊆ M.labels i →
    val M (M.coeff j) z ≤ -1

theorem addDom {x y : Point} {a : ℝ} (hx : Dom M x) (hy : Dom M y)
    (ha : 0 ≤ a) : Dom M (fun k => x k + a*y k) := by
  intro d hd
  have e := linear M d.1 x y 1 a
  simp only [one_mul] at e
  rw [e]
  have z : (0:ℝ) ≤ ↑|d.2| := by exact_mod_cast abs_nonneg d.2
  exact add_le_of_le_of_nonpos (hx d hd)
    (mul_nonpos_of_nonneg_of_nonpos ha ((hy d hd).trans (neg_nonpos.mpr z)))

def Mark (ids : List ℕ) (i : ℕ) (x : Point) :=
  Dom M x ∧ val M (M.coeff i) x = 1 ∧
  ∀ j ∈ ids, j ≠ i → M.labels j ⊆ M.labels i → val M (M.coeff j) x ≤ -1

theorem mark (ids : List ℕ) (h : Anchors M (reduce M ids ids))
    (i : ℕ) (hi : i ∈ reduce M ids ids) :
    ∃ x, Mark M (reduce M ids ids) i x := by
  obtain ⟨sub,_,priv⟩ := reduceSpec M ids ids
  obtain ⟨x,dx,pos,ok⟩ := priv i hi (sub hi)
  obtain ⟨z,dz,neg⟩ := h i hi
  let a := (1-val M (M.coeff i) z)/val M (M.coeff i) x
  have ha : 0 ≤ a := div_nonneg (by linarith [neg i hi (Finset.Subset.refl _)]) pos.le
  have e (v : Vec) : val M v (fun k => z k + a*x k) = val M v z + a*val M v x := by
    simpa using linear M v z x 1 a
  refine ⟨_,addDom M dz dx ha,?_,?_⟩
  · rw [e,show a * val M (M.coeff i) x = _ from div_mul_cancel₀ _ pos.ne']
    ring
  intro j hj ne ss
  rw [e]
  exact add_le_of_le_of_nonpos (neg j hj ss)
    (mul_nonpos_of_nonneg_of_nonpos ha (ok j hj ne ss))

/-- Competing tests need only be closed under addition on rejection.
Their coefficients and labels need not occur in the input. -/
theorem optimal {J : Type} [Fintype J] (ids : List ℕ)
    (h : Anchors M (reduce M ids ids)) (lab : J → Finset ℕ) (ok : J → Point → Prop)
    (closed : ∀ j x y, ¬ ok j x → ¬ ok j y → ¬ ok j (fun k => x k + y k))
    (eq : ∀ s x, Dom M x → (Good M ids s x ↔ ∀ j, lab j ⊆ s → ok j x)) :
    (minimize M ids).card ≤ Fintype.card J := by
  classical
  let I := ↥(minimize M ids)
  let out := reduce M ids ids
  have mem (i : I) : i.val ∈ out := List.mem_toFinset.mp i.property
  choose x hx using fun i : I => mark M ids h i.val (mem i)
  have iff' (s : Finset ℕ) (y : Point) (d : Dom M y) :=
    ((reduceSpec M ids ids).2.1 s y d).trans (eq s y d)
  have find (i : I) : ∃ j, lab j = M.labels i.val ∧ ¬ ok j (x i) := by
    have ng : ¬ Good M out (M.labels i.val) (x i) := by
      intro g
      linarith [g i.val (mem i) (Finset.Subset.refl _),(hx i).2.1]
    rw [show out = reduce M ids ids from rfl,iff' _ _ (hx i).1] at ng
    push_neg at ng
    obtain ⟨j,s,bad⟩ := ng
    refine ⟨j,Finset.Subset.antisymm s ?_,bad⟩
    by_contra n
    apply bad
    apply (iff' _ _ (hx i).1).mp _ j (Finset.Subset.refl _)
    intro k hk sk
    have ne : k ≠ i.val := by intro eqk; rw [eqk] at sk; exact n sk
    exact ((hx i).2.2 k hk ne (sk.trans s)).trans (by norm_num)
  choose f hf using find
  rw [← Fintype.card_coe]
  apply Fintype.card_le_of_injective f
  intro i j e
  by_contra ne
  have same := (hf i).1.symm.trans ((congrArg lab e).trans (hf j).1)
  have d : Dom M (fun k => x i k + x j k) := by
    simpa using addDom M (hx i).1 (hx j).1 (zero_le_one : (0:ℝ) ≤ 1)
  apply closed (f i) _ _ (hf i).2 (e.symm ▸ (hf j).2)
  apply (iff' (M.labels i.val) _ d).mp _ (f i) (hf i).1.le
  intro k hk sub
  have lin := linear M (M.coeff k) (x i) (x j) 1 1
  simp only [one_mul] at lin
  rw [lin]
  have bound (u : I) (su : M.labels k ⊆ M.labels u.val) :
      val M (M.coeff k) (x u) ≤ 1 := by
    by_cases b : k = u.val
    · rw [b,(hx u).2.1]
    linarith [(hx u).2.2 k hk b su]
  have sj := sub.trans same.le
  by_cases b : k = i.val
  · have c : k ≠ j.val := fun a => ne (Subtype.ext (b.symm.trans a))
    linarith [bound i sub,(hx j).2.2 k hk c sj]
  linarith [bound j sj,(hx i).2.2 k hk b sub]

end VSA.Minimize
#print axioms VSA.Minimize.mark
#print axioms VSA.Minimize.optimal

namespace VSA.Minimize
open VSA.Compiler
def certify (M : Model) (ids : List ℕ) : Bool :=
  ids.all fun i => accepts (compile M.dim (
    (M.frame.map fun d => row d.1 (-|d.2|)) ++
    ((ids.filter fun j => decide (M.labels j ⊆ M.labels i)).map
      fun j => row (M.coeff j) (-1)))) ∅ ()

theorem certifyIff (M : Model) (ids : List ℕ) :
    certify M ids = true ↔ Anchors M ids := by
  simp only [certify,List.all_eq_true,correct,Fits,List.forall_mem_append,
    List.forall_mem_map,List.mem_filter,decide_eq_true_eq,and_imp]
  unfold Anchors Dom
  simp [show ∀ v b x, slack (row v b) () x M.dim = (b : ℝ) - val M v x
    from fun v b x => slackEq v b x M.dim,sub_nonneg,show ∀ v b, (row v b).uses = ∅ from fun _ _ => rfl]

private def demo : Model where
  dim := 3
  labels := fun _ => {0}
  coeff := fun i k => if k = 2 then (if i = 2 then 2 else 1)
    else if k = i ∨ i = 2 then -1 else 0
  frame := [(fun k => if k = 2 then -1 else 0,1)]

#guard (minimize demo [0,1,2]).card == 2
#guard certify demo (reduce demo [0,1,2] [0,1,2])
end VSA.Minimize
#print axioms VSA.Minimize.certifyIff

namespace VSA.Minimize

def run (M : Model) (ids : List ℕ) : Finset ℕ × Bool :=
  let out := reduce M ids ids
  (out.toFinset, certify M out)

theorem runCorrect (M : Model) (ids : List ℕ) :
    (∀ s x, Dom M x → ((∀ j ∈ (run M ids).1, M.labels j ⊆ s →
      val M (M.coeff j) x ≤ 0) ↔ Good M ids s x)) ∧
    ((run M ids).2 = true → ∀ {J : Type} [Fintype J] (lab : J → Finset ℕ)
      (ok : J → Point → Prop),
      (∀ j x y, ¬ ok j x → ¬ ok j y → ¬ ok j (fun k => x k + y k)) →
      (∀ s x, Dom M x → (Good M ids s x ↔ ∀ j, lab j ⊆ s → ok j x)) →
      (run M ids).1.card ≤ Fintype.card J) := by
  constructor
  · intro s x d
    simpa only [run,List.mem_toFinset,Good] using (reduceSpec M ids ids).2.1 s x d
  intro flag J inst lab ok cl eq
  exact optimal M ids ((certifyIff M _).mp flag) lab ok cl eq

end VSA.Minimize
#print axioms VSA.Minimize.runCorrect

import Mathlib.Data.Real.Basic
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.NormNum
import Mathlib.Algebra.BigOperators.Ring.Finset
import Mathlib.Algebra.Order.BigOperators.Group.Finset

/-! Convex mixing of paired measurements with a common nonnegative weight.
    Coordinates in the application use units of 10⁻¹⁸ KL. -/
namespace VSA

abbrev Point := ℝ × ℝ

def blend (t : ℝ) (p q : Point) : Point :=
  ((1-t)*p.1 + t*q.1, (1-t)*p.2 + t*q.2)

/-- Finite convex combinations, including singleton and endpoint cases. -/
inductive Mix (s : List Point) : Point → Prop
  | atom {p} : p ∈ s → Mix s p
  | join {p q t} : Mix s p → Mix s q → 0 ≤ t → t ≤ 1 → Mix s (blend t p q)

def supports (d m b : ℝ) (p : Point) := m*p.1 + b ≤ d*p.2

/-- Completeness for a proposed affine inequality, with unrestricted slope. -/
theorem affine_iff (s : List Point) (d m b : ℝ) :
    (∀ p, Mix s p → supports d m b p) ↔ (∀ p ∈ s, supports d m b p) := by
  constructor
  · exact fun h p hp => h p (.atom hp)
  · intro h p hp
    induction hp with
    | atom ha => exact h _ ha
    | @join p q t _ _ ht hu ihp ihq =>
      unfold supports at *
      simp only [blend]
      linarith only [mul_le_mul_of_nonneg_left ihp (sub_nonneg.mpr hu),
                     mul_le_mul_of_nonneg_left ihq ht]

/-- Direct version for arbitrary real weights. No independence or positivity of data. -/
theorem weighted {ι : Type} (I : Finset ι) (w : ι → ℝ) (p : ι → Point)
    (d m b : ℝ) (nonneg : ∀ i ∈ I, 0 ≤ w i) (unit : ∑ i ∈ I, w i = 1)
    (bound : ∀ i ∈ I, supports d m b (p i)) :
    m * (∑ i ∈ I, w i * (p i).1) + b ≤ d * (∑ i ∈ I, w i * (p i).2) := by
  have hh : ∀ i ∈ I, m*(w i*(p i).1) + w i*b ≤ d*(w i*(p i).2) := by
    intro i hi
    have e := bound i hi
    unfold supports at e
    linarith only [mul_le_mul_of_nonneg_left e (nonneg i hi)]
  have total := Finset.sum_le_sum hh
  rw [Finset.sum_add_distrib, ← Finset.mul_sum, ← Finset.sum_mul, unit,
    one_mul, ← Finset.mul_sum] at total
  exact total

def InStrip (l u : ℝ) (p : Point) := l ≤ p.1 ∧ p.1 ≤ u

/-- A lower certificate applies at either boundary, even for negative slopes. -/
theorem strip_lower {s : List Point} {d m b l u v : ℝ}
    (hd : 0 < d) (bound : ∀ p ∈ s, supports d m b p)
    (hl : d*v ≤ m*l+b) (hu : d*v ≤ m*u+b)
    {p} (hp : Mix s p) (inside : InStrip l u p) : v ≤ p.2 := by
  have line := (affine_iff s d m b).mpr bound p hp
  unfold supports at line
  apply le_of_mul_le_mul_left _ hd
  rcases le_total 0 m with hm | hm
  · linarith only [hl, line, mul_le_mul_of_nonneg_left inside.1 hm]
  · linarith only [hu, line, mul_le_mul_of_nonpos_left inside.2 hm]

/-- Given certified attainable extrema, rectangle feasibility is exactly interval overlap. -/
theorem rectangle_iff {s : List Point} {l u a b : ℝ} {p q : Point}
    (hp : Mix s p) (hq : Mix s q) (ip : InStrip l u p) (iq : InStrip l u q)
    (extrema : ∀ r, Mix s r → InStrip l u r → p.2 ≤ r.2 ∧ r.2 ≤ q.2)
    (hab : a ≤ b) :
    (∃ r, Mix s r ∧ InStrip l u r ∧ a ≤ r.2 ∧ r.2 ≤ b) ↔ p.2 ≤ b ∧ a ≤ q.2 := by
  constructor
  · rintro ⟨r, hr, ir, ar, rb⟩
    exact ⟨(extrema r hr ir).1.trans rb, ar.trans (extrema r hr ir).2⟩
  · rintro ⟨pb, aq⟩
    by_cases h : a ≤ p.2
    · exact ⟨p,hp,ip,h,pb⟩
    have pos : 0 < q.2 - p.2 := by linarith
    let t := (a-p.2)/(q.2-p.2)
    have ht : 0 ≤ t := div_nonneg (by linarith) pos.le
    have hu : t ≤ 1 := (div_le_one pos).mpr (by linarith)
    have eq : (blend t p q).2 = a := by
      have e : t*(q.2-p.2) = a-p.2 := div_mul_cancel₀ _ pos.ne'
      simp only [blend]
      linarith only [e]
    refine ⟨blend t p q,.join hp hq ht hu,?_,eq.ge,eq.le.trans hab⟩
    unfold InStrip
    simp only [blend]
    constructor
    · linarith only [mul_le_mul_of_nonneg_left ip.1 (sub_nonneg.mpr hu),
                     mul_le_mul_of_nonneg_left iq.1 ht]
    · linarith only [mul_le_mul_of_nonneg_left ip.2 (sub_nonneg.mpr hu),
                     mul_le_mul_of_nonneg_left iq.2 ht]

-- BEGIN GENERATED
def archive : List Point := [
  (359308190356199760, 359308190356199760),
  (1060376674621348000, 1060376674621348000),
  (156922563111198150, 156922563111198150),
  (94559495193975410, 94559495193975410),
  (359308190356199760, 334041370059326660),
  (1060376674621348000, 1130183122539012400),
  (156922563111198150, 187619128912353360),
  (94559495193975410, 111351874219834460),
  (359308190356199760, 349393797202490250),
  (1060376674621348000, 1106597165466926000),
  (156922563111198150, 194216853068993400),
  (94559495193975410, 95989779018288190),
  (359308190356199760, 303737379149447100),
  (1060376674621348000, 1194079712419011000),
  (156922563111198150, 311221597408587460),
  (94559495193975410, 136014904928875550),
  (359308190356199760, 323344832682048800),
  (1060376674621348000, 1166831156285635000),
  (156922563111198150, 196534850664948750),
  (94559495193975410, 105398397141112310),
  (359308190356199760, 329215798272369460),
  (1060376674621348000, 1060445134241457000),
  (156922563111198150, 212242937344069500),
  (94559495193975410, 100235295247282850)]
-- END GENERATED

def D : ℝ := 701068484265148240
def M : ℝ := 756639295471900900
def B : ℝ := (D-M)*1060376674621348000
def L : ℝ := 440850000000000000
def U : ℝ := 440950000000000000
def top : ℝ := 347350000000000000
noncomputable def optimum : ℝ := (M*L+B)/D

set_option maxHeartbeats 2000000 in
theorem archive_line : ∀ p ∈ archive, supports D M B p := by
  intro p h
  simp only [archive, List.mem_cons, List.not_mem_nil, or_false] at h
  rcases h with H|H|H|H|H|H|H|H|H|H|H|H|H|H|H|H|H|H|H|H|H|H|H|H
  all_goals subst p; norm_num [supports, D, M, B]

theorem minimum_bound {p} (hp : Mix archive p) (inside : InStrip L U p) :
    optimum ≤ p.2 := by
  apply strip_lower (d := D) (by norm_num [D]) archive_line _ _ hp inside
  all_goals norm_num [optimum, D, L, U, M, B]

theorem incompatible {p} (hp : Mix archive p) (inside : InStrip L U p) :
    top < p.2 :=
  lt_of_lt_of_le (by norm_num [top, optimum, D, L, M, B]) (minimum_bound hp inside)

theorem attainable : ∃ p, Mix archive p ∧ InStrip L U p ∧ p.2 = optimum := by
  let a : Point := (359308190356199760,303737379149447100)
  let c : Point := (1060376674621348000,1060376674621348000)
  let t : ℝ := 81541809643800240 / D
  have ha : Mix archive a := .atom (by simp [archive,a])
  have hc : Mix archive c := .atom (by simp [archive,c])
  refine ⟨blend t a c,.join ha hc (by norm_num [t,D]) (by norm_num [t,D]),?_,?_⟩
  all_goals norm_num [InStrip, blend, a, c, t, optimum, D, M, L, U, B]

theorem all_real_weights {ι : Type} (I : Finset ι) (w : ι → ℝ) (p : ι → Point)
    (nonneg : ∀ i ∈ I, 0 ≤ w i) (unit : ∑ i ∈ I, w i = 1)
    (data : ∀ i ∈ I, p i ∈ archive)
    (baseline : L ≤ ∑ i ∈ I, w i * (p i).1) :
    optimum ≤ ∑ i ∈ I, w i * (p i).2 := by
  have h := weighted I w p D M B nonneg unit (fun i hi => archive_line _ (data i hi))
  have eq : D*optimum = M*L+B := by norm_num [optimum, D, M, L, B]
  apply le_of_mul_le_mul_left _ (show 0 < D by norm_num [D])
  linarith only [h,eq,mul_le_mul_of_nonneg_left baseline (show 0 ≤ M by norm_num [M])]

/-- Uniform enlargement of the two rounding intervals, in scaled coordinates. -/
def Expanded (s : List Point) (l u a b e : ℝ) : Prop :=
  ∃ p, Mix s p ∧ InStrip (l-e) (u+e) p ∧ a-e ≤ p.2 ∧ p.2 ≤ b+e

/-- Dual lower bound on enlargement for any nonnegative supporting slope.
    A contact at the enlarged lower x and upper y constraints proves sharpness. -/
theorem expansion_iff {s : List Point} {d m c l u a b r : ℝ}
    (hd : 0 < d) (hm : 0 ≤ m) (bound : ∀ p ∈ s, supports d m c p)
    (tight : m*l+c-d*b = (d+m)*r) (witness : Expanded s l u a b r) (e : ℝ) :
    Expanded s l u a b e ↔ r ≤ e := by
  constructor
  · rintro ⟨p,hp,inside,_,upper⟩
    have line := (affine_iff s d m c).mpr bound p hp
    unfold supports at line
    apply le_of_mul_le_mul_left _ (add_pos_of_pos_of_nonneg hd hm)
    linarith only [tight, line, mul_le_mul_of_nonneg_left inside.1 hm,
      mul_le_mul_of_nonneg_left upper hd.le]
  · intro h
    obtain ⟨p,hp,⟨hl,hu⟩,ha,hb⟩ := witness
    exact ⟨p,hp,⟨by linarith, by linarith⟩,by linarith,by linarith⟩

noncomputable def radius : ℝ := (M*L+B-D*top)/(D+M)
def bottom : ℝ := 347250000000000000

theorem exact_radius (e : ℝ) :
    Expanded archive L U bottom top e ↔ radius ≤ e := by
  apply expansion_iff (by norm_num [D] : 0 < D) (by norm_num [M] : 0 ≤ M) archive_line
  · norm_num [radius,D,M,L,B,top]
  · let a : Point := (359308190356199760,303737379149447100)
    let c : Point := (1060376674621348000,1060376674621348000)
    let t : ℝ := (L-radius-a.1)/D
    have ha : Mix archive a := .atom (by simp [archive,a])
    have hc : Mix archive c := .atom (by simp [archive,c])
    refine ⟨blend t a c,.join ha hc ?_ ?_,?_,?_,?_⟩
    all_goals norm_num [InStrip,blend,a,c,t,radius,D,M,L,U,B,top,bottom]

#print axioms expansion_iff
#print axioms exact_radius
#print axioms affine_iff
#print axioms rectangle_iff
#print axioms all_real_weights
#print axioms incompatible
#print axioms attainable

/-- The positive part of the weight change, equal to total variation for
    probability vectors. The two distributions are on the same index set. -/
def moved {ι : Type} (s : Finset ι) (w v : ι → ℝ) :=
  ∑ i ∈ s, max (w i - v i) 0

theorem moved_eq_half {ι : Type} (s : Finset ι) (w v : ι → ℝ)
    (hw : ∑ i ∈ s, w i = 1) (hv : ∑ i ∈ s, v i = 1) :
    moved s w v = (∑ i ∈ s, |w i - v i|) / 2 := by
  have eq : ∀ i ∈ s, 2 * max (w i - v i) 0 = |w i - v i| + (w i - v i) := by
    intro i _
    rcases le_total 0 (w i - v i) with h | h
    · rw [max_eq_left h, abs_of_nonneg h]
      linarith
    · rw [max_eq_right h, abs_of_nonpos h]
      linarith
  have h := Finset.sum_congr (show s = s from rfl) eq
  rw [← Finset.mul_sum, Finset.sum_add_distrib, Finset.sum_sub_distrib, hw, hv] at h
  unfold moved
  linarith

/-- A capped affine minorant gives a price per unit of moved probability.
    The actual score may exceed the cap, which matters for the six-run panel. -/
theorem shift_bound {ι : Type} (s : Finset ι) (w v : ι → ℝ) (p : ι → Point)
    (m b lo cap : ℝ)
    (hw : ∑ i ∈ s, w i = 1) (hv : ∑ i ∈ s, v i = 1)
    (valid : ∀ i ∈ s, 0 ≤ w i ∧ 0 ≤ v i)
    (line : ∀ i ∈ s, m*(p i).1+b ≤ (p i).2 ∧ m*(p i).1+b ≤ cap ∧ lo ≤ (p i).2) :
    m*(∑ i ∈ s, w i*(p i).1)+b ≤
      (∑ i ∈ s, v i*(p i).2) + moved s w v * (cap-lo) := by
  have h : ∀ i ∈ s, m*(w i*(p i).1)+w i*b ≤
      v i*(p i).2 + (w i-v i)*lo + max (w i-v i) 0 * (cap-lo) := by
    intro i hi
    obtain ⟨a,c,d⟩ := line i hi
    obtain ⟨u,z⟩ := valid i hi
    rcases le_total (v i) (w i) with hvw | hwv
    · rw [max_eq_left (sub_nonneg.mpr hvw)]
      linarith only [mul_le_mul_of_nonneg_left a z,
        mul_le_mul_of_nonneg_left c (sub_nonneg.mpr hvw)]
    · rw [max_eq_right (sub_nonpos.mpr hwv)]
      linarith only [mul_le_mul_of_nonneg_left a u,
        mul_le_mul_of_nonneg_left d (sub_nonneg.mpr hwv)]
  have total := Finset.sum_le_sum h
  rw [Finset.sum_add_distrib, ← Finset.mul_sum, ← Finset.sum_mul, hw, one_mul,
      Finset.sum_add_distrib, Finset.sum_add_distrib, ← Finset.sum_mul,
      Finset.sum_sub_distrib, hw, hv, sub_self, zero_mul, add_zero, ← Finset.sum_mul] at total
  exact total

/-- Each atom is an allowed dataset/run pair. Both marginals use that universe. -/
def ShiftFit (rows : List Point) (e : ℝ) : Prop :=
  ∃ (s : Finset ℕ) (p : ℕ → Point) (w v : ℕ → ℝ),
    (∀ i ∈ s, p i ∈ rows) ∧ (∀ i ∈ s, 0 ≤ w i ∧ 0 ≤ v i) ∧
    (∑ i ∈ s, w i = 1) ∧ (∑ i ∈ s, v i = 1) ∧
    L ≤ ∑ i ∈ s, w i*(p i).1 ∧ (∑ i ∈ s, w i*(p i).1) ≤ U ∧
    bottom ≤ ∑ i ∈ s, v i*(p i).2 ∧ (∑ i ∈ s, v i*(p i).2) ≤ top ∧
    moved s w v ≤ e

theorem shift_iff {rows : List Point} {m b lo cap r : ℝ}
    (hm : 0 ≤ m) (gap : lo < cap)
    (line : ∀ p ∈ rows, m*p.1+b ≤ p.2 ∧ m*p.1+b ≤ cap ∧ lo ≤ p.2)
    (tight : r*(cap-lo) = m*L+b-top) (attain : ShiftFit rows r) (e : ℝ) :
    ShiftFit rows e ↔ r ≤ e := by
  constructor
  · rintro ⟨s,p,w,v,data,valid,hw,hv,hl,_,_,ht,cost⟩
    have h := shift_bound s w v p m b lo cap hw hv valid (fun i hi => line _ (data i hi))
    apply le_of_mul_le_mul_right _ (sub_pos.mpr gap)
    linarith only [tight, h, ht, mul_le_mul_of_nonneg_left hl hm,
      mul_le_mul_of_nonneg_right cost (sub_nonneg.mpr gap.le)]
  · intro h
    obtain ⟨s,p,w,v,a,b',c,d,f,g,j,k,z⟩ := attain
    exact ⟨s,p,w,v,a,b',c,d,f,g,j,k,z.trans h⟩

def runFour := (archive.drop 16).take 4

noncomputable def fixedShift : ℝ :=
  64937668712881491966126474168500 / 930171319503530858934270071116957
noncomputable def relaxedShift : ℝ :=
  38902879257326432809817260267900 / 846379982572986018826732012578427

/-- Witness moves mass from dino to moons, leaving circle unchanged. -/
def three (a b c : ℝ) (i : ℕ) := if i = 0 then a else if i = 1 then b else c

def inputs (c d u : ℝ) (i : ℕ) : Point :=
  (three 359308190356199760 1060376674621348000 94559495193975410 i, three c d u i)

noncomputable def dinoShare : ℝ := 1019272620547503 / 8763356053314353

set_option maxHeartbeats 3000000 in
theorem fixed_shift_iff (e : ℝ) : ShiftFit runFour e ↔ fixedShift ≤ e := by
  let m : ℝ := 21087158090089655 / 17526712106628706
  let b := 1166831156285635000 - m*1060376674621348000
  apply shift_iff (m := m) (b := b) (lo := 105398397141112310) (cap := 1166831156285635000)
  · norm_num [m]
  · norm_num
  · intro p h
    simp [runFour, archive] at h
    rcases h with h|h|h|h
    all_goals subst p; norm_num [m,b]
  · norm_num [fixedShift,m,b,L,top]
  · refine ⟨{0,1,2}, inputs 323344832682048800 1166831156285635000 105398397141112310,
      three (1-dinoShare) dinoShare 0,
      three (1-dinoShare) (dinoShare-fixedShift) fixedShift, ?_,?_,?_,?_,?_,?_,?_,?_,?_⟩
    · simp [inputs,three,runFour,archive]
    all_goals norm_num [moved,inputs,three,dinoShare,fixedShift,L,U,top,bottom,
      Finset.sum_insert, max_def]

set_option maxHeartbeats 5000000 in
theorem relaxed_shift_iff (e : ℝ) : ShiftFit archive e ↔ relaxedShift ≤ e := by
  let m : ℝ := M / D
  let b := 1060376674621348000 - m*1060376674621348000
  apply shift_iff (m := m) (b := b) (lo := 94559495193975410) (cap := 1060376674621348000)
  · norm_num [m,M,D]
  · norm_num
  · intro p h
    simp only [archive, List.mem_cons, List.not_mem_nil, or_false] at h
    rcases h with h|h|h|h|h|h|h|h|h|h|h|h|h|h|h|h|h|h|h|h|h|h|h|h
    all_goals subst p; norm_num [m,b,M,D]
  · norm_num [relaxedShift,m,b,M,D,L,top]
  · refine ⟨{0,1,2}, inputs 303737379149447100 1060376674621348000 94559495193975410,
      three (1-dinoShare) dinoShare 0,
      three (1-dinoShare) (dinoShare-relaxedShift) relaxedShift, ?_,?_,?_,?_,?_,?_,?_,?_,?_⟩
    · simp [inputs,three,archive]
    all_goals norm_num [moved,inputs,three,dinoShare,relaxedShift,L,U,top,bottom,
      Finset.sum_insert, max_def]

#print axioms moved_eq_half
#print axioms shift_bound
#print axioms fixed_shift_iff
#print axioms relaxed_shift_iff

/-- Simultaneous one-sided constraints with ONE common vector of weights.
    Encode an upper endpoint by negating the corresponding row and target. -/
theorem panel_exclusion {ι κ : Type} (tasks : Finset ι) (rows : Finset κ)
    (a : κ → ι → ℝ) (b c : κ → ℝ) (bound : ℝ)
    (nonneg : ∀ j ∈ rows, 0 ≤ c j)
    (columns : ∀ i ∈ tasks, (∑ j ∈ rows, c j * a j i) ≤ bound)
    (strict : bound < ∑ j ∈ rows, c j * b j) :
    ¬ ∃ w : ι → ℝ, (∀ i ∈ tasks, 0 ≤ w i) ∧ (∑ i ∈ tasks, w i = 1) ∧
        ∀ j ∈ rows, b j ≤ ∑ i ∈ tasks, w i * a j i := by
  rintro ⟨w, hw, unit, fit⟩
  apply (not_le_of_gt strict)
  calc
    _ ≤ ∑ j ∈ rows, c j * ∑ i ∈ tasks, w i * a j i :=
      Finset.sum_le_sum fun j hj => mul_le_mul_of_nonneg_left (fit j hj) (nonneg j hj)
    _ = ∑ i ∈ tasks, w i * ∑ j ∈ rows, c j * a j i := by
      simp only [Finset.mul_sum]
      rw [Finset.sum_comm]
      exact Finset.sum_congr rfl fun i _ => Finset.sum_congr rfl fun j _ => mul_left_comm _ _ _
    _ ≤ ∑ i ∈ tasks, w i * bound :=
      Finset.sum_le_sum fun i hi => mul_le_mul_of_nonneg_left (columns i hi) (hw i hi)
    _ = bound := by rw [← Finset.sum_mul, unit, one_mul]

/-- Joint budget for symmetric interval expansion e and moved mass t. -/
def Joint (rows : List Point) (e t : ℝ) : Prop :=
  ∃ (s : Finset ℕ) (p : ℕ → Point) (w v : ℕ → ℝ),
    (∀ i ∈ s, p i ∈ rows) ∧ (∀ i ∈ s, 0 ≤ w i ∧ 0 ≤ v i) ∧
    (∑ i ∈ s, w i = 1) ∧ (∑ i ∈ s, v i = 1) ∧
    L-e ≤ ∑ i ∈ s, w i*(p i).1 ∧ (∑ i ∈ s, w i*(p i).1) ≤ U+e ∧
    bottom-e ≤ ∑ i ∈ s, v i*(p i).2 ∧ (∑ i ∈ s, v i*(p i).2) ≤ top+e ∧
    moved s w v ≤ t

theorem joint_necessary {rows : List Point} {m b lo cap e t : ℝ}
    (hm : 0 ≤ m) (gap : lo ≤ cap)
    (line : ∀ p ∈ rows, m*p.1+b ≤ p.2 ∧ m*p.1+b ≤ cap ∧ lo ≤ p.2)
    (fit : Joint rows e t) :
    m*L+b-top ≤ (m+1)*e+(cap-lo)*t := by
  obtain ⟨s,p,w,v,data,valid,hw,hv,hl,_,_,ht,cost⟩ := fit
  have h := shift_bound s w v p m b lo cap hw hv valid (fun i hi => line _ (data i hi))
  linarith only [h,ht,mul_le_mul_of_nonneg_left hl hm,
    mul_le_mul_of_nonneg_right cost (sub_nonneg.mpr gap)]

theorem joint_mono {rows : List Point} {e t f u : ℝ}
    (h : Joint rows e t) (he : e ≤ f) (ht : t ≤ u) : Joint rows f u := by
  obtain ⟨s,p,w,v,a,b,c,d,i,j,k,l,z⟩ := h
  exact ⟨s,p,w,v,a,b,c,d,by linarith,by linarith,by linarith,by linarith,z.trans ht⟩

/-- Move t from dino to moons. No run or dataset is added to the archive. -/
theorem joint_witness {rows : List Point} {c d u e t q : ℝ}
    (data : ∀ i ∈ ({0,1,2} : Finset ℕ), inputs c d u i ∈ rows)
    (he : 0 ≤ e) (ht : 0 ≤ t) (hq : t ≤ q) (h1 : q ≤ 1)
    (hx : (1-q)*359308190356199760 + q*1060376674621348000 = L-e)
    (hy : (1-q)*c+(q-t)*d+t*u = top+e) : Joint rows e t := by
  refine ⟨{0,1,2}, inputs c d u, three (1-q) q 0, three (1-q) (q-t) t,
    data, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
  · have hq0 := ht.trans hq
    norm_num [three, sub_nonneg.mpr h1, sub_nonneg.mpr hq, ht, hq0]
  · norm_num [three, Finset.sum_insert]
  · norm_num [three, Finset.sum_insert]
  · norm_num [inputs,three,Finset.sum_insert] <;> linarith
  · have hlu : L ≤ U := by norm_num [L,U]
    norm_num [inputs,three,Finset.sum_insert] <;> linarith
  · have hbt : bottom ≤ top := by norm_num [bottom,top]
    norm_num [inputs,three,Finset.sum_insert] <;> linarith
  · norm_num [inputs,three,Finset.sum_insert] <;> linarith
  · have eq : q-(q-t) = t := by linarith
    norm_num [moved,three,Finset.sum_insert,eq,max_eq_left ht,max_eq_right (neg_nonpos.mpr ht)]

/-- A saturated affine lower bound and witnesses on its entire segment suffice. -/
theorem joint_segment {rows : List Point} {m b lo cap R S : ℝ}
    (hm : 0 ≤ m) (gap : lo < cap) (pos : 0 < R)
    (line : ∀ p ∈ rows, m*p.1+b ≤ p.2 ∧ m*p.1+b ≤ cap ∧ lo ≤ p.2)
    (hr : (m+1)*R = m*L+b-top) (hs : (cap-lo)*S = m*L+b-top)
    (segment : ∀ z : ℝ, 0 ≤ z → z ≤ 1 → Joint rows (z*R) ((1-z)*S))
    {e t : ℝ} (he : 0 ≤ e) (ht : 0 ≤ t) :
    Joint rows e t ↔ m*L+b-top ≤ (m+1)*e+(cap-lo)*t := by
  refine ⟨joint_necessary hm gap.le line, ?_⟩
  intro h
  by_cases a : R ≤ e
  · have j := segment 1 zero_le_one le_rfl
    simp only [one_mul,sub_self,zero_mul] at j
    exact joint_mono j a ht
  · let z := e/R
    have hz : z*R = e := div_mul_cancel₀ _ pos.ne'
    apply joint_mono (segment z (div_nonneg he pos.le) ((div_le_one pos).mpr (le_of_not_ge a))) hz.le
    apply le_of_mul_le_mul_left _ (sub_pos.mpr gap)
    linarith only [h,hs,congrArg (fun x : ℝ => z*x) hr,congrArg (fun x : ℝ => z*x) hs,
      congrArg (fun x : ℝ => (m+1)*x) hz]

noncomputable def fixedRadius : ℝ :=
  1298753374257629839322529483370000 / 38613870196718361

set_option maxHeartbeats 6000000 in
theorem fixed_frontier {e t : ℝ} (he : 0 ≤ e) (ht : 0 ≤ t) :
    Joint runFour e t ↔
      fixedRadius * fixedShift ≤ e * fixedShift + t * fixedRadius := by
  let m : ℝ := 21087158090089655 / 17526712106628706
  let b := 1166831156285635000 - m*1060376674621348000
  have hj : Joint runFour e t ↔ m*L+b-top ≤ (m+1)*e+
      (1166831156285635000-105398397141112310)*t := by
    refine joint_segment (lo := 105398397141112310) (cap := 1166831156285635000) (R := fixedRadius) (S := fixedShift)
      (by norm_num [m]) (by norm_num) (by norm_num [fixedRadius]) ?_ ?_ ?_ ?_ he ht
    · intro p h
      simp [runFour,archive] at h
      rcases h with h|h|h|h
      all_goals subst p; norm_num [m,b]
    · norm_num [m,b,fixedRadius,L,top]
    · norm_num [m,b,fixedShift,L,top]
    · intro z hz hu
      apply joint_witness (c := 323344832682048800) (d := 1166831156285635000)
        (u := 105398397141112310) (q := dinoShare-z*(fixedRadius/701068484265148240))
      · simp [inputs,three,runFour,archive]
      all_goals norm_num [dinoShare,fixedRadius,fixedShift,L,top]
      all_goals linarith
  rw [hj]
  norm_num [m,b,fixedRadius,fixedShift,L,top]
  constructor <;> intro h <;> linarith

set_option maxHeartbeats 8000000 in
theorem relaxed_frontier {e t : ℝ} (he : 0 ≤ e) (ht : 0 ≤ t) :
    Joint archive e t ↔ radius * relaxedShift ≤ e * relaxedShift + t * radius := by
  let m : ℝ := M / D
  let b := 1060376674621348000 - m*1060376674621348000
  have hj : Joint archive e t ↔ m*L+b-top ≤ (m+1)*e+
      (1060376674621348000-94559495193975410)*t := by
    refine joint_segment (lo := 94559495193975410) (cap := 1060376674621348000) (R := radius) (S := relaxedShift)
      (by norm_num [m,M,D]) (by norm_num) (by norm_num [radius,M,D,L,B,top]) ?_ ?_ ?_ ?_ he ht
    · intro p h
      simp only [archive, List.mem_cons, List.not_mem_nil, or_false] at h
      rcases h with h|h|h|h|h|h|h|h|h|h|h|h|h|h|h|h|h|h|h|h|h|h|h|h
      all_goals subst p; norm_num [m,b,M,D]
    · norm_num [m,b,M,D,radius,L,top,B]
    · norm_num [m,b,M,D,relaxedShift,L,top]
    · intro z hz hu
      apply joint_witness (c := 303737379149447100) (d := 1060376674621348000)
        (u := 94559495193975410) (q := dinoShare-z*(radius/701068484265148240))
      · simp [inputs,three,archive]
      all_goals norm_num [dinoShare,radius,M,D,L,B,relaxedShift,top]
      all_goals linarith
  rw [hj]
  norm_num [m,b,radius,M,D,L,B,relaxedShift,top]
  constructor <;> intro h <;> linarith

#print axioms panel_exclusion
#print axioms fixed_frontier
#print axioms relaxed_frontier

def tasks4 : Finset ℕ := {0,1,2,3}

def atRun (r i : ℕ) : Point := (archive.drop (4*r+i)).headD (0,0)

def reported (w : ℕ → ℝ) (r : ℕ) : ℝ :=
  ∑ i ∈ tasks4, w i * (atRun r i).2

/-- All four KL intervals use the identical dataset weights. -/
def PanelFit (single : ℕ) (e : ℝ) : Prop :=
  ∃ w : ℕ → ℝ, (∀ i ∈ tasks4, 0 ≤ w i) ∧ (∑ i ∈ tasks4, w i = 1) ∧
    L-e ≤ reported w 0 ∧ reported w 0 ≤ U+e ∧
    bottom-e ≤ reported w 4 ∧ reported w 4 ≤ top+e ∧
    422050000000000000-e ≤ reported w single ∧ reported w single ≤ 422150000000000000+e ∧
    393350000000000000-e ≤ reported w 3 ∧ reported w 3 ≤ 393450000000000000+e

set_option maxHeartbeats 6000000 in
theorem panel_lower {single : ℕ} {e : ℝ} (he : 0 ≤ e) (h : PanelFit single e) :
    fixedRadius ≤ e := by
  obtain ⟨w,hw,unit,hl,hu,hb,ht,_⟩ := h
  have data : ∀ i ∈ tasks4, atRun 4 i ∈ runFour ∧ (atRun 4 i).1 = (atRun 0 i).2 := by
    norm_num [tasks4,atRun,runFour,archive,List.headD]
  have eq : (∑ i ∈ tasks4, w i*(atRun 4 i).1) = reported w 0 := by
    exact Finset.sum_congr rfl fun i hi => congrArg (fun x : ℝ => w i*x) (data i hi).2
  have fit : Joint runFour e 0 := by
    refine ⟨tasks4,atRun 4,w,w,fun i hi => (data i hi).1,
      fun i hi => ⟨hw i hi,hw i hi⟩,unit,unit,?_,?_,hb,ht,?_⟩
    · rw [eq]; exact hl
    · rw [eq]; exact hu
    · simp [moved]
  have bound := (fixed_frontier he le_rfl).mp fit
  rw [zero_mul,add_zero] at bound
  exact le_of_mul_le_mul_right bound (by norm_num [fixedShift])

noncomputable def panelWeights : ℕ → ℝ :=
  three (35975195772674575/38613870196718361) (2638674424043786/38613870196718361) 0

set_option maxHeartbeats 9000000 in
theorem panel_radius {single : ℕ} (choice : single = 1 ∨ single = 2)
    {e : ℝ} (he : 0 ≤ e) : PanelFit single e ↔ fixedRadius ≤ e := by
  refine ⟨panel_lower he, fun h => ?_⟩
  refine ⟨panelWeights, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
  all_goals rcases choice with rfl | rfl
  all_goals norm_num [reported,tasks4,Finset.sum_insert,atRun,archive,List.headD,
    panelWeights,three,L,U,top,bottom,fixedRadius] at h ⊢
  all_goals linarith

#print axioms panel_radius
end VSA

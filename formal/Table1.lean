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
end VSA

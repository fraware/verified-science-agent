import Mathlib.Tactic.Tauto
import Mathlib.Analysis.SpecialFunctions.Log.Basic
import Mathlib.Data.Finset.Lattice.Fold
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.Ring

namespace VSA.Pool
abbrev Box := ℚ × ℚ

def root (x : ℚ) (k : ℕ) : ℕ → Box
  | 0 => (min 1 x,max 1 x)
  | fuel+1 =>
    let p := root x k fuel
    let m := (p.1+p.2)/2
    if m^(k+1) ≤ x then (m,p.2) else (p.1,m)

theorem encloses (x : ℚ) (hx : 0 < x) (k fuel : ℕ) :
    let p := root x k fuel
    0 < p.1 ∧ 0 < p.2 ∧ p.1^(k+1) ≤ x ∧ x ≤ p.2^(k+1) := by
  induction fuel with
  | zero =>
    simp only [root]
    refine ⟨lt_min one_pos hx,one_pos.trans_le (le_max_left _ _),?_,?_⟩
    · have h := pow_le_one₀ (le_min zero_le_one hx.le) (min_le_left (1:ℚ) x) (n := k)
      rw [pow_succ]
      exact (mul_le_of_le_one_left (le_min zero_le_one hx.le) h).trans (min_le_right _ _)
    rw [pow_succ]
    exact (le_max_right _ _).trans (le_mul_of_one_le_left
      (hx.le.trans (le_max_right _ _)) (one_le_pow₀ (le_max_left _ _)))
  | succ f ih =>
    obtain ⟨a,b,c,d⟩ := ih
    simp only [root]
    split
    next h => exact ⟨by dsimp; linarith,b,h,d⟩
    next h => exact ⟨a,by dsimp; linarith,c,(not_le.mp h).le⟩

def logs (k fuel : ℕ) (x : ℚ) : Box :=
  let p := root x k fuel
  ((k+1:ℚ)*(1-p.1⁻¹),(k+1:ℚ)*(p.2-1))

theorem logSpec (k fuel : ℕ) {x : ℚ} (hx : 0 < x) :
    ((logs k fuel x).1 : ℝ) ≤ Real.log x ∧ Real.log x ≤ ((logs k fuel x).2 : ℝ) := by
  obtain ⟨a,b,c,d⟩ := encloses x hx k fuel
  let p := root x k fuel
  have ha : 0 < (p.1 : ℝ) := by exact_mod_cast a
  have hb : 0 < (p.2 : ℝ) := by exact_mod_cast b
  have l := Real.log_le_log (pow_pos ha (k+1))
    (show (p.1 : ℝ)^(k+1) ≤ x by exact_mod_cast c)
  have u := Real.log_le_log (show (0:ℝ) < x by exact_mod_cast hx)
    (show (x : ℝ) ≤ (p.2 : ℝ)^(k+1) by exact_mod_cast d)
  rw [Real.log_pow] at l u
  have h := Real.log_le_sub_one_of_pos (inv_pos.mpr ha)
  rw [Real.log_inv] at h
  have low : 1 - (p.1 : ℝ)⁻¹ ≤ Real.log p.1 := by linarith
  have both := And.intro
    ((mul_le_mul_of_nonneg_left low (Nat.cast_nonneg (α := ℝ) (k+1))).trans l)
    (u.trans (mul_le_mul_of_nonneg_left (Real.log_le_sub_one_of_pos hb)
      (Nat.cast_nonneg (α := ℝ) (k+1))))
  simpa [logs,p] using both

def term (k f : ℕ) (x y : Box) : Box :=
  let a := (logs k f (x.1/y.2)).1
  let b := (logs k f (x.2/y.1)).2
  (min (x.1*a) (x.2*a), max (x.1*b) (x.2*b))

theorem termSpec (k f : ℕ) {x y : Box} {p q : ℝ}
    (l : 0 < x.1) (m : 0 < y.1) (a : x.1 ≤ p) (b : p ≤ x.2)
    (c : y.1 ≤ q) (d : q ≤ y.2) :
    ((term k f x y).1 : ℝ) ≤ p*Real.log (p/q) ∧
    p*Real.log (p/q) ≤ ((term k f x y).2 : ℝ) := by
  have ll : (0:ℝ) < x.1 := by exact_mod_cast l
  have mm : (0:ℝ) < y.1 := by exact_mod_cast m
  have hp := ll.trans_le a
  have hq := mm.trans_le c
  have lo := (logSpec k f (div_pos l (show 0 < y.2 by exact_mod_cast hq.trans_le d))).1
  have hi := (logSpec k f (div_pos (show 0 < x.2 by exact_mod_cast hp.trans_le b) m)).2
  rw [Rat.cast_div] at lo hi
  have le := lo.trans (Real.log_le_log (div_pos ll (hq.trans_le d)) (div_le_div₀ hp.le a hq d))
  have ge := (Real.log_le_log (div_pos hp hq) (div_le_div₀ (hp.le.trans b) b mm c)).trans hi
  simp only [term,Rat.cast_min,Rat.cast_max,Rat.cast_mul]
  constructor
  · apply le_trans _ (mul_le_mul_of_nonneg_left le hp.le)
    rcases le_total 0 (((logs k f (x.1/y.2)).1) : ℝ) with h|h
    · exact (min_le_left _ _).trans (mul_le_mul_of_nonneg_right a h)
    exact (min_le_right _ _).trans (mul_le_mul_of_nonpos_right b h)
  · apply le_trans (mul_le_mul_of_nonneg_left ge hp.le)
    rcases le_total 0 (((logs k f (x.2/y.1)).2) : ℝ) with h|h
    · exact (mul_le_mul_of_nonneg_right b h).trans (le_max_right _ _)
    exact (mul_le_mul_of_nonpos_right a h).trans (le_max_left _ _)

variable {I J : Type} [Fintype I] [DecidableEq I]

abbrev Cell (I J : Type) := I → J → ℚ
def InCell (v : Cell I J) (p : J → ℝ) :=
  ∃ w : I → ℝ, (∀ i, 0 ≤ w i) ∧ (∑ i, w i) = 1 ∧
    ∀ j, (∑ i, w i * (v i j : ℝ)) = p j

def child (v : Cell I J) (a b : I) : Cell I J :=
  fun i j => if i = a then (v a j + v b j)/2 else v i j

noncomputable def shift (w : I → ℝ) (a b : I) (t : ℝ) :=
  fun i => w i + (if i = a then t else 0) - (if i = b then t else 0)

theorem shiftSum (w f : I → ℝ) (a b : I) (t : ℝ) :
    (∑ i, shift w a b t i * f i) = (∑ i, w i*f i) + t*f a - t*f b := by
  simp [shift,sub_mul,add_mul,Finset.sum_add_distrib,Finset.sum_sub_distrib,ite_mul]

theorem mass (w : I → ℝ) (a b : I) (t : ℝ) (h : ∑ i, w i = 1) :
    ∑ i, shift w a b t i = 1 := by
  simpa [h] using shiftSum w (fun _ => 1) a b t

theorem changeVertex (v : Cell I J) (w : I → ℝ) (a b : I) (j : J) :
    (∑ i, w i*(child v a b i j : ℝ)) = (∑ i, w i*(v i j : ℝ)) +
      w a * ((v b j : ℝ) - v a j)/2 := by
  have eq (i : I) : w i*(child v a b i j : ℝ) = w i*(v i j : ℝ) +
      (if i = a then w a * ((v b j : ℝ) - v a j)/2 else 0) := by
    by_cases h : i = a
    · subst i; simp [child]; ring
    simp [child,h]
  simp_rw [eq]
  rw [Finset.sum_add_distrib]
  simp

theorem embed {v : Cell I J} {p : J → ℝ} {a b : I} (ne : a ≠ b)
    (h : InCell (child v a b) p) : InCell v p := by
  obtain ⟨w,z,s,m⟩ := h
  refine ⟨shift w a b (-(w a/2)),?_,mass _ _ _ _ s,?_⟩
  · intro i
    by_cases e : i = a
    · subst i; simp [shift,ne]; linarith [z a]
    by_cases f : i = b
    · subst i; simp [shift,Ne.symm ne]; linarith [z a,z b]
    simpa [shift,e,f] using z i
  intro j
  rw [shiftSum w (fun i => (v i j : ℝ)),← m,changeVertex]
  ring

theorem part (v : Cell I J) (p : J → ℝ) (w : I → ℝ) (z : ∀ i, 0 ≤ w i)
    (s : ∑ i, w i = 1) (m : ∀ j, ∑ i, w i*(v i j : ℝ) = p j)
    (a b : I) (ne : a ≠ b) (le : w a ≤ w b) : InCell (child v a b) p := by
  refine ⟨shift w a b (w a),?_,mass _ _ _ _ s,?_⟩
  · intro i
    by_cases e : i = a
    · subst i; simp [shift,ne]; linarith [z a]
    by_cases f : i = b
    · subst i; simpa [shift,Ne.symm ne] using sub_nonneg.mpr le
    simpa [shift,e,f] using z i
  intro j
  rw [changeVertex,shiftSum w (fun i => (v i j : ℝ)),← m]
  simp [shift,ne]
  ring

theorem splitIff (v : Cell I J) (p : J → ℝ) {a b : I} (ne : a ≠ b) :
    InCell v p ↔ InCell (child v a b) p ∨ InCell (child v b a) p := by
  constructor
  · rintro ⟨w,z,s,m⟩
    exact (le_total (w a) (w b)).imp (part v p w z s m a b ne)
      (part v p w z s m b a ne.symm)
  exact fun h => h.elim (embed ne) (embed ne.symm)

variable [Nonempty I] [Fintype J]

section
omit [DecidableEq I]

def limits (v : Cell I J) (j : J) : Box :=
  (Finset.univ.inf' Finset.univ_nonempty (fun i => v i j),
   Finset.univ.sup' Finset.univ_nonempty (fun i => v i j))

def Positive (v : Cell I J) := ∀ i j, 0 < v i j

omit [Fintype J] in
theorem enclose {v : Cell I J} {p : J → ℝ} (pos : Positive v)
    (h : InCell v p) (j : J) :
    0 < (limits v j).1 ∧ ((limits v j).1 : ℝ) ≤ p j ∧ p j ≤ (limits v j).2 := by
  obtain ⟨w,z,s,m⟩ := h
  have l (i : I) : (limits v j).1 ≤ v i j :=
    Finset.inf'_le (fun i => v i j) (Finset.mem_univ _)
  have u (i : I) : v i j ≤ (limits v j).2 :=
    Finset.le_sup' (fun i => v i j) (Finset.mem_univ _)
  constructor
  · obtain ⟨i,_,e⟩ := Finset.exists_mem_eq_inf' Finset.univ_nonempty (fun i => v i j)
    exact (pos i j).trans_eq e.symm
  rw [← m]
  constructor
  · have g := Finset.sum_le_sum (s := Finset.univ) fun i _ =>
      mul_le_mul_of_nonneg_left (show ((limits v j).1 : ℝ) ≤ v i j by exact_mod_cast l i) (z i)
    rwa [← Finset.sum_mul,s,one_mul] at g
  have g := Finset.sum_le_sum (s := Finset.univ) fun i _ =>
    mul_le_mul_of_nonneg_left (show (v i j : ℝ) ≤ (limits v j).2 by exact_mod_cast u i) (z i)
  rwa [← Finset.sum_mul,s,one_mul] at g

abbrev Panel (I J : Type) := Cell I (Bool × J)
noncomputable def KL (p : Bool × J → ℝ) :=
  ∑ j, p (true,j) * Real.log (p (true,j) / p (false,j))

def bounds (k f : ℕ) (v : Panel I J) : Box :=
  let t := fun j => term k f (limits v (true,j)) (limits v (false,j))
  (∑ j, (t j).1,∑ j, (t j).2)

theorem sound (k f : ℕ) {v : Panel I J} {p : Bool × J → ℝ} (pos : Positive v)
    (h : InCell v p) :
    ((bounds k f v).1 : ℝ) ≤ KL p ∧ KL p ≤ ((bounds k f v).2 : ℝ) := by
  have g (j : J) := termSpec k f (enclose pos h (true,j)).1
    (enclose pos h (false,j)).1 (enclose pos h (true,j)).2.1 (enclose pos h (true,j)).2.2
    (enclose pos h (false,j)).2.1 (enclose pos h (false,j)).2.2
  simp only [bounds,KL,Rat.cast_sum]
  exact ⟨Finset.sum_le_sum fun j _ => (g j).1,Finset.sum_le_sum fun j _ => (g j).2⟩
end

inductive Verdict where
  | yes | no | unknown
  deriving DecidableEq, Repr

open Verdict
def merge : Verdict → Verdict → Verdict
  | yes, _ | _, yes => yes
  | no, no => no
  | _, _ => unknown

def Hit (v : Panel I J) (band : Box) :=
  ∃ p, InCell v p ∧ band.1 ≤ KL p ∧ KL p ≤ band.2

def Right (v : Panel I J) (band : Box) : Verdict → Prop
  | yes => Hit v band
  | no => ¬ Hit v band
  | unknown => True

omit [Nonempty I] [Fintype J] in
theorem vertex (v : Cell I J) (i : I) : InCell v (fun j => (v i j : ℝ)) := by
  refine ⟨fun l => if l = i then 1 else 0,?_,by simp,?_⟩
  · intro l; dsimp only; split <;> norm_num
  intro j
  simp [ite_mul]

omit [Fintype I] [Nonempty I] [Fintype J] in
theorem childPos {v : Cell I J} (pos : Positive v) (a b : I) :
    Positive (child v a b) := by
  intro i j
  rw [child]
  split
  · exact div_pos (add_pos (pos a j) (pos b j)) (by norm_num)
  exact pos i j

omit [Nonempty I] in
theorem mergeSpec {v : Panel I J} {band : Box} {a b : I} (ne : a ≠ b)
    {l r : Verdict} (hl : Right (child v a b) band l)
    (hr : Right (child v b a) band r) : Right v band (merge l r) := by
  have e : Hit v band ↔ Hit (child v a b) band ∨ Hit (child v b a) band := by
    simp only [Hit,splitIff v _ ne,or_and_right,exists_or]
  cases l <;> cases r <;> simp only [Right,merge,e] at * <;> tauto

def inside (b t : Box) : Bool := decide (b.1 ≤ t.1 ∧ t.2 ≤ b.2)
def outside (b t : Box) : Bool := decide (t.2 < b.1 ∨ b.2 < t.1)

def corners (k f : ℕ) (v : Panel I J) (b : Box) : Bool :=
  decide (∃ i : I, inside b (bounds k f (fun _ : Unit => v i)) = true)

def check (k f : ℕ) (edge : ℕ → I × I) (b : Box) : ℕ → Panel I J → Verdict
  | 0, v => if outside b (bounds k f v) then no else if corners k f v b then yes else unknown
  | n+1, v =>
    if outside b (bounds k f v) then no else if corners k f v b then yes else
      let (a,c) := edge n
      if a = c then unknown else
        merge (check k f edge b n (child v a c)) (check k f edge b n (child v c a))

omit [DecidableEq I] in
theorem exclude {v : Panel I J} (k f : ℕ) (b : Box) (pos : Positive v)
    (h : outside b (bounds k f v) = true) : ¬Hit v b := by
  rintro ⟨p,hp,u,w⟩
  obtain ⟨l,r⟩ := sound k f pos hp
  rcases of_decide_eq_true h with a|a
  · exact (not_lt.mpr (u.trans r)) (by exact_mod_cast a)
  exact (not_lt.mpr (l.trans w)) (by exact_mod_cast a)

omit [Nonempty I] in
theorem includeCorner {v : Panel I J} (k f : ℕ) (b : Box) (pos : Positive v)
    (h : corners k f v b = true) : Hit v b := by
  simp only [corners,inside,decide_eq_true_eq] at h
  obtain ⟨i,lo,hi⟩ := h
  let u := fun _ : Unit => v i
  obtain ⟨l,r⟩ := sound k f (show Positive u from fun _ => pos i) (vertex u ())
  exact ⟨_,vertex v i,le_trans (by exact_mod_cast lo) l,r.trans (by exact_mod_cast hi)⟩

theorem correct (k f : ℕ) (edge : ℕ → I × I) (b : Box) (n : ℕ) (v : Panel I J)
    (pos : Positive v) : Right v b (check k f edge b n v) := by
  induction n generalizing v with
  | zero =>
    rw [check]
    split
    next h => exact exclude k f b pos h
    split
    next h => exact includeCorner k f b pos h
    trivial
  | succ n ih =>
    rw [check]
    split
    next h => exact exclude k f b pos h
    split
    next h => exact includeCorner k f b pos h
    dsimp only
    split
    · trivial
    next ne => exact mergeSpec ne (ih _ (childPos pos _ _)) (ih _ (childPos pos _ _))

end VSA.Pool
#print axioms VSA.Pool.logSpec
#print axioms VSA.Pool.termSpec
#print axioms VSA.Pool.splitIff
#print axioms VSA.Pool.correct

namespace VSA.Pool
private def examplePanel : Panel Bool Bool := fun i j =>
  if j.1 then (if i = j.2 then 9/10 else 1/10) else 1/2
private def exampleEdge (_ : ℕ) := (true,false)
#guard check 3 8 exampleEdge (0,0) 0 examplePanel == Verdict.unknown
#guard check 3 8 exampleEdge (0,0) 1 examplePanel == Verdict.yes
#guard check 3 8 exampleEdge (10,11) 1 examplePanel == Verdict.no
end VSA.Pool

namespace VSA.Pool
theorem width (x : ℚ) (k n : ℕ) :
    (root x k n).2 - (root x k n).1 = (max 1 x - min 1 x)/2^n := by
  induction n with
  | zero => simp [root]
  | succ n ih =>
    have eq : (max 1 x - min 1 x)/2^(n+1) = ((max 1 x - min 1 x)/2^n)/2 := by rw [pow_succ]; ring
    rw [eq]
    simp only [root]
    split <;> linarith

end VSA.Pool
#print axioms VSA.Pool.width

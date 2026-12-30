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
  simp only [shift,if_pos rfl,if_neg ne]
  ring

theorem splitIff (v : Cell I J) (p : J → ℝ) {a b : I} (ne : a ≠ b) :
    InCell v p ↔ InCell (child v a b) p ∨ InCell (child v b a) p := by
  constructor
  · rintro ⟨w,z,s,m⟩
    exact (le_total (w a) (w b)).imp (part v p w z s m a b ne)
      (part v p w z s m b a ne.symm)
  exact fun h => h.elim (embed ne) (embed ne.symm)

end VSA.Pool
#print axioms VSA.Pool.logSpec
#print axioms VSA.Pool.termSpec
#print axioms VSA.Pool.splitIff

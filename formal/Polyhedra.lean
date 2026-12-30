import Projection
import Adaptive

namespace VSA.Polyhedra
open VSA.Adaptive VSA.Projection
noncomputable section
abbrev Point := ℕ → ℝ
structure Row where
  c : ℝ
  v : ℕ → ℝ

def eval (a : Row) : ℕ → Point → ℝ
  | 0, _ => a.c
  | n+1, x => eval a n x - a.v n * x n

def combine (α β : ℝ) (a b : Row) : Row :=
  ⟨α*a.c+β*b.c,fun i => α*a.v i+β*b.v i⟩

theorem linear (a b : Row) (α β : ℝ) (n : ℕ) (x : Point) :
    eval (combine α β a b) n x = α*eval a n x+β*eval b n x := by
  induction n with
  | zero => rfl
  | succ n ih => rw [eval,ih,eval,eval]; simp only [combine]; ring

/-- Finite nonnegative combinations, without any closure operation. -/
inductive Cone (G : Row → Prop) : Row → Prop
  | zero : Cone G ⟨0,fun _ => 0⟩
  | row {a} : G a → Cone G a
  | add {a b α β} : 0 ≤ α → 0 ≤ β → Cone G a → Cone G b → Cone G (combine α β a b)

theorem nonneg {G : Row → Prop} {a : Row} (h : Cone G a) (n : ℕ) (x : Point)
    (ok : ∀ b, G b → 0 ≤ eval b n x) : 0 ≤ eval a n x := by
  induction h with
  | zero => induction n <;> simp_all [eval]
  | row h => exact ok _ h
  | add u v _ _ l r => rw [linear]; exact add_nonneg (mul_nonneg u l) (mul_nonneg v r)

def merge {J : Type} (f : J → Row) (n : ℕ) : J ⊕ J × J → Row
  | .inl j => if (f j).v n = 0 then f j else ⟨0,fun _ => 0⟩
  | .inr (j,k) => if (f j).v n < 0 ∧ 0 < (f k).v n then
      combine ((f k).v n) (-(f j).v n) (f j) (f k) else ⟨0,fun _ => 0⟩

theorem zeroEval (n : ℕ) (x : Point) : eval ⟨0,fun _ => 0⟩ n x = 0 := by
  induction n <;> simp_all [eval]

theorem cut {J : Type} [Fintype J] (f : J → Row) (n : ℕ) (x : Point) :
    (∀ i, 0 ≤ eval (merge f n i) n x) ↔ ∃ t : ℝ, ∀ j, (f j).v n * t ≤ eval (f j) n x := by
  let C : J → Cut ℕ Point := fun j => ⟨∅,eval (f j) n⟩
  have h := eliminate (fun j => (f j).v n) C ∅ x
  simp only [Holds,C,Finset.empty_subset,forall_const] at h
  rw [← h]
  apply forall_congr'
  rintro (j|⟨j,k⟩)
  · simp only [merge,step,Finset.empty_subset,forall_const]
    split <;> simp [zeroEval]
  simp only [merge,step,Finset.empty_union,Finset.empty_subset,forall_const]
  split <;> simp [zeroEval,linear,sub_eq_add_neg]

theorem prefixValue (a : Row) (n : ℕ) (x : Point) (t : ℝ) :
    eval a n (Function.update x n t) = eval a n x := by
  suffices aux : ∀ i ≤ n, eval a i (Function.update x n t) = eval a i x from aux n le_rfl
  intro i
  induction i with
  | zero => exact fun _ => rfl
  | succ i ih =>
    intro h
    rw [eval,eval,ih (by omega),Function.update_of_ne (by omega : i ≠ n)]

theorem eliminateAll (n : ℕ) {G : Row → Prop} {J : Type} [Fintype J]
    (f : J → Row) (inCone : ∀ j, Cone G (f j))
    (flat : ∀ j i, n ≤ i → (f j).v i = 0)
    (bad : ¬∃ x : Point, ∀ j, 0 ≤ eval (f j) n x) :
    ∃ a, Cone G a ∧ a.c < 0 ∧ ∀ i, a.v i = 0 := by
  induction n generalizing J with
  | zero =>
    have h : ¬∀ j, 0 ≤ (f j).c := fun g => bad ⟨0,g⟩
    obtain ⟨j,hj⟩ := not_forall.mp h
    exact ⟨f j,inCone j,lt_of_not_ge hj,fun i => flat j i (Nat.zero_le _)⟩
  | succ n ih =>
    apply ih (merge f n)
    · rintro (j|⟨j,k⟩)
      · rw [merge]; split
        · exact inCone j
        exact .zero
      rw [merge]
      split
      next h => exact .add h.2.le (neg_nonneg.mpr h.1.le) (inCone j) (inCone k)
      exact .zero
    · rintro (j|⟨j,k⟩) i hi
      · rw [merge]
        split
        next h =>
          rcases eq_or_lt_of_le hi with rfl|lt
          · exact h
          exact flat j i lt
        rfl
      rw [merge]
      split
      · simp only [combine]
        rcases eq_or_lt_of_le hi with rfl|lt
        · ring
        simp [flat j i lt,flat k i lt]
      rfl
    rintro ⟨x,h⟩
    obtain ⟨t,ht⟩ := (cut f n x).mp h
    apply bad
    refine ⟨Function.update x n t,fun j => ?_⟩
    rw [eval,prefixValue,Function.update_self]
    exact sub_nonneg.mpr (ht j)

structure System (J : Type) (n : ℕ) where
  label : J → ℕ
  row : J → Row
  flat : ∀ j i, n ≤ i → (row j).v i = 0

variable {J : Type} [Fintype J] {n : ℕ}
def rows (M : System J n) (s : Panel) (a : Row) := ∃ j, M.label j ∈ s ∧ M.row j = a
def fits (M : System J n) (s : Panel) :=
  ∃ x : Point, ∀ j, M.label j ∈ s → 0 ≤ eval (M.row j) n x

theorem certificate (M : System J n) (s : Panel) :
    ¬fits M s ↔ ∃ a, Cone (rows M s) a ∧ a.c < 0 ∧ ∀ i, a.v i = 0 := by
  classical
  constructor
  · intro h
    apply eliminateAll n (fun j : {i // M.label i ∈ s} => M.row j.val)
      (fun j => .row ⟨j.val,j.property,rfl⟩) (fun j => M.flat j.val)
    exact fun ⟨x,g⟩ => h ⟨x,fun j hj => g ⟨j,hj⟩⟩
  rintro ⟨a,comb,neg,zero⟩ ⟨x,hx⟩
  have z : ∀ k, eval a k x = a.c := by
    intro k
    induction k <;> simp_all [eval]
  have ok := nonneg comb n x (by rintro _ ⟨j,hj,rfl⟩; exact hx j hj)
  rw [z] at ok
  exact not_lt.mpr ok neg

def realizes (n : ℕ) (single : Bool) (p : Oracle) :=
  ∃ (m : ℕ) (M : System (Fin m) n), (single = true → Function.Injective M.label) ∧ p = fits M

theorem classification (n : ℕ) (single : Bool) (p : Oracle) :
    realizes n single p ↔ ∃ (m : ℕ) (M : System (Fin m) n),
      (single = true → Function.Injective M.label) ∧
      ∀ s, ¬p s ↔ ∃ a, Cone (rows M s) a ∧ a.c < 0 ∧ ∀ i, a.v i = 0 := by
  classical
  constructor
  · rintro ⟨m,M,h,rfl⟩
    exact ⟨m,M,h,certificate M⟩
  rintro ⟨m,M,h,g⟩
  refine ⟨m,M,h,?_⟩
  funext s
  exact propext (not_iff_not.mp ((g s).trans (certificate M s).symm))
end
end VSA.Polyhedra
#print axioms VSA.Polyhedra.classification

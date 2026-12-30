import Risk

namespace VSA.Cert
open VSA.Adaptive VSA.Search VSA.Distribution Finset

def steps (f : Test) : Tree → ℕ
  | .leaf _ => 0
  | .ask a l r => (if f a then steps f l else steps f r)+1

def admissible (qs : List Panel) : Tree → Bool
  | .leaf _ => true
  | .ask a l r => decide (a ∈ qs) && admissible qs l && admissible qs r

theorem admissibleIff (qs : List Panel) (t : Tree) :
    admissible qs t = true ↔ allowed qs t := by
  induction t <;> simp_all [admissible,allowed,and_assoc]

def maximum {α : Type} (f : α → ℚ) (l : List α) : ℚ :=
  l.foldr (fun a z => max (f a) z) 0

theorem atMost {α : Type} (f : α → ℚ) {x : α} {l : List α} (h : x ∈ l) :
    f x ≤ maximum f l := by
  induction l with
  | nil => simp at h
  | cons a l ih =>
    change f x ≤ max (f a) (maximum f l)
    rcases List.mem_cons.mp h with e|m
    · exact le_max_of_le_left (le_of_eq (congrArg f e))
    exact le_max_of_le_right (ih m)

variable {m n : ℕ}

structure GameData (m : ℕ) where
  s : Panel
  qs : List Panel
  input : Fin m → Test

structure Prices (m : ℕ) where
  hit : Fin m → ℚ
  fee : Fin m → ℚ

def value (g : GameData m) (d : Prices m) (A : Finset (Fin m)) (t : Tree) :=
  ∑ i ∈ A, (d.hit i * payoff g.s (g.input i) t - d.fee i * steps (g.input i) t)

def terminals (s : Panel) := none :: (panels s).map some

def stop (g : GameData m) (d : Prices m) (A : Finset (Fin m)) :=
  maximum (fun a => value g d A (.leaf a)) (terminals g.s)

/-- Capped games spend one depth unit per split. With no cap, depth m
suffices because every informative question shrinks both successor sets. -/
def price (g : GameData m) (d : Prices m) : ℕ → Finset (Fin m) → ℚ
  | 0, A => stop g d A
  | k+1, A => max (stop g d A) (maximum (fun a =>
      price g d k (A.filter fun i => g.input i a) +
      price g d k (A.filter fun i => ¬g.input i a = true) -
      ∑ i ∈ A, d.fee i) g.qs)

theorem stopLe (g : GameData m) (d : Prices m) (A : Finset (Fin m)) (k : ℕ) :
    stop g d A ≤ price g d k A := by
  cases k
  · exact le_rfl
  rw [price]
  exact le_max_left _ _

theorem splitValue (g : GameData m) (d : Prices m) (A : Finset (Fin m))
    (a : Panel) (l r : Tree) :
    value g d A (.ask a l r) =
    value g d (A.filter fun i => g.input i a) l +
    value g d (A.filter fun i => ¬g.input i a = true) r - ∑ i ∈ A, d.fee i := by
  unfold value
  rw [sum_filter,sum_filter,← sum_add_distrib,← sum_sub_distrib]
  apply sum_congr rfl
  intro i _
  by_cases e : g.input i a = true <;> simp [steps,payoff,run,e] <;> ring

set_option maxHeartbeats 650000 in
theorem sound (g : GameData m) (d : Prices m) (pos : ∀ i, 0 ≤ d.fee i)
    (t : Tree) (ok : allowed g.qs t) (k : ℕ) (A : Finset (Fin m))
    (room : depth t ≤ k ∨ A.card ≤ k) :
    value g d A t ≤ price g d k A := by
  induction t generalizing A k with
  | leaf a =>
    apply le_trans _ (stopLe g d A k)
    by_cases h : a ∈ terminals g.s
    · exact atMost _ h
    cases a with
    | none => exact (h (by simp [terminals])).elim
    | some a =>
      have no : ¬a ⊆ g.s := by simpa [terminals,panel] using h
      -- Both the illegal answer and the empty state have zero credit.
      have z : value g d A (.leaf (some a)) = 0 := by
        simp [value,payoff,run,check,no,steps]
      rw [z]
      unfold stop maximum
      suffices hh : ∀ xs : List (Option Panel), (0 : ℚ) ≤ xs.foldr (fun a z => max (value g d A (.leaf a)) z) 0 from hh _
      intro xs
      induction xs with
      | nil => exact le_rfl
      | cons x xs ih => exact le_max_of_le_right ih
  | ask a l r il ir =>
    rw [splitValue]
    have fee : 0 ≤ ∑ i ∈ A, d.fee i := sum_nonneg fun i _ => pos i
    let B := A.filter fun i => g.input i a
    let C := A.filter fun i => ¬g.input i a = true
    have card : B.card + C.card = A.card := filter_card_add_filter_neg_card_eq_card _
    rw [depth] at room
    by_cases bz : B = ∅
    · have eq : C = A := eq_of_subset_of_card_le (filter_subset _ _) (by simp [bz] at card; omega)
      change value g d B l + value g d C r - _ ≤ _
      rw [bz,eq,show value g d ∅ l = 0 by simp [value],zero_add]
      exact (sub_le_self _ fee).trans (ir ok.2.2 k A (by omega))
    by_cases cz : C = ∅
    · have eq : B = A := eq_of_subset_of_card_le (filter_subset _ _) (by simp [cz] at card; omega)
      change value g d B l + value g d C r - _ ≤ _
      rw [cz,eq,show value g d ∅ r = 0 by simp [value],add_zero]
      exact (sub_le_self _ fee).trans (il ok.2.1 k A (by omega))
    have := card_pos.mpr (nonempty_iff_ne_empty.mpr bz)
    have := card_pos.mpr (nonempty_iff_ne_empty.mpr cz)
    cases k with
    | zero => omega
    | succ k =>
      rw [price]
      apply le_max_of_le_right
      exact le_trans (sub_le_sub (add_le_add (il ok.2.1 k B (by omega)) (ir ok.2.2 k C (by omega))) le_rfl)
        (atMost _ ok.1)

def primal (g : GameData m) (T : Fin n → Tree) (w : Fin n → ℚ) (k : ℕ) (p c : ℚ) :=
  decide ((∀ i, admissible g.qs (T i) = true ∧ depth (T i) ≤ k ∧ 0 ≤ w i) ∧
    (∑ i, w i) = 1 ∧ ∀ j, p ≤ ∑ i, w i * payoff g.s (g.input j) (T i) ∧
      (∑ i, w i * steps (g.input j) (T i)) ≤ c)

def dual (g : GameData m) (d : Prices m) (k : ℕ) (b : ℚ) :=
  decide ((∀ i, 0 ≤ d.hit i ∧ 0 ≤ d.fee i) ∧ price g d k univ ≤ b)


def Achieves (g : GameData m) (k : ℕ) (p c : ℝ) :=
  ∃ (n : ℕ) (T : Fin n → Tree) (w : Fin n → ℝ),
    (∀ i, allowed g.qs (T i) ∧ (depth (T i) ≤ k ∨ m ≤ k) ∧ 0 ≤ w i) ∧
    (∑ i, w i) = 1 ∧ ∀ j, p ≤ ∑ i, w i * (payoff g.s (g.input j) (T i) : ℝ) ∧
      (∑ i, w i * steps (g.input j) (T i)) ≤ c

theorem upper (g : GameData m) (T : Fin n → Tree) (w : Fin n → ℚ) (k : ℕ) (p c : ℚ)
    (h : primal g T w k p c = true) : Achieves g k p c := by
  obtain ⟨ok,u,b⟩ := of_decide_eq_true h
  refine ⟨n,T,fun i => (w i : ℝ),fun i =>
    ⟨(admissibleIff _ _).mp (ok i).1,Or.inl (ok i).2.1,by dsimp only; exact_mod_cast (ok i).2.2⟩,
    by dsimp only; exact_mod_cast u,fun j => ⟨?_,?_⟩⟩
  · dsimp only; exact_mod_cast (b j).1
  dsimp only; exact_mod_cast (b j).2

theorem lower (g : GameData m) (d : Prices m) (k : ℕ) (b : ℚ)
    (h : dual g d k b = true) (p c : ℝ) (mix : Achieves g k p c) :
    (∑ j, (d.hit j : ℝ)) * p - (∑ j, (d.fee j : ℝ)) * c ≤ b := by
  obtain ⟨pos,bd⟩ := of_decide_eq_true h
  obtain ⟨n,T,w,ok,u,goal'⟩ := mix
  have point (i) : (value g d univ (T i) : ℝ) ≤ b := by
    exact_mod_cast (sound g d (fun j => (pos j).2) (T i) (ok i).1 k univ
      (by simpa using (ok i).2.1)).trans bd
  apply le_trans _ (show (∑ i, w i * (value g d univ (T i) : ℝ)) ≤ b from
    calc
      _ ≤ ∑ i, w i * (b : ℝ) := sum_le_sum fun i _ =>
        mul_le_mul_of_nonneg_left (point i) (ok i).2.2
      _ = b := by rw [← sum_mul,u,one_mul])
  unfold value
  push_cast
  simp only [mul_sum]
  rw [sum_comm (s := (univ : Finset (Fin n))),sum_mul,sum_mul,← sum_sub_distrib]
  apply sum_le_sum
  intro j _
  apply le_trans (sub_le_sub
    (mul_le_mul_of_nonneg_left (goal' j).1 (show (0 : ℝ) ≤ d.hit j by exact_mod_cast (pos j).1))
    (mul_le_mul_of_nonneg_left (goal' j).2 (show (0 : ℝ) ≤ d.fee j by exact_mod_cast (pos j).2)))
  rw [mul_sum,mul_sum,← sum_sub_distrib]
  exact le_of_eq (sum_congr rfl fun _ _ => by ring)
end VSA.Cert
#print axioms VSA.Cert.lower
#print axioms VSA.Cert.upper

namespace VSA.Cert.Example
open VSA.Adaptive VSA.Search

def both : Panel := {0,1}
def table (j : Fin 6) : Test := fun a =>
  match j.val with
  | 0 => true
  | 1 => decide (¬both ⊆ a)
  | 2 => decide (0 ∉ a)
  | 3 => decide (1 ∉ a)
  | 4 => decide (a = ∅)
  | _ => false

def game : GameData 6 := ⟨both,[∅,{0},{1},both],table⟩
def strategy (i : Fin 4) : Tree :=
  let x := i.val % 2
  .ask {x}
    (if i.val < 2 then .ask both (.leaf none) (.leaf (some both))
     else .ask {1-x} (.leaf (if i.val = 2 then none else some both)) (.leaf (some {1-x})))
    (.ask ∅ (.leaf (some {x})) (.leaf (some ∅)))

def prices : Prices 6 := ⟨fun i => if i.val < 4 then 1 else 0,fun _ => 0⟩

-- Executable regression tests, independent of the proofs above.
#guard primal game strategy (fun _ => 1/4) 2 (3/4) 2
#guard dual game prices 2 3
#guard !(dual game prices 2 (299/100))
#guard !(primal game strategy (fun _ => 1/4) 2 (76/100) 2)
end VSA.Cert.Example

import Distribution
import Mix

namespace VSA.Risk
open VSA.Adaptive VSA.Game VSA.Search VSA.Distribution VSA.Mix VSA.Width Finset
noncomputable section
open Classical

def randomWin (s : Panel) (r b k : ℕ) (bad one : Bool) (p : ℚ) :=
  ∃ (n : ℕ) (T : ℕ → Tree) (w : ℕ → ℝ),
    (∀ i < n, allowed (menu s b) (T i) ∧ depth (T i) ≤ k) ∧
    (∑ i ∈ range n, w i) = 1 ∧ (∀ i < n, 0 ≤ w i) ∧
    ∀ q, Valid s r q → ((bad = true → ¬q s) ∧ (one = true → Unique s q)) →
      (p : ℝ) ≤ ∑ i ∈ range n, w i * score s q (T i)

theorem reward {s : Panel} {q : Oracle} {f : Test} (e : ∀ a ⊆ s, prop f a ↔ q a)
    (T : Tree) (l : legal s T) : (payoff s f T : ℝ) = score s q T := by
  unfold payoff score
  rw [← transfer e T l,← checked]
  split <;> simp

theorem finiteGame (s : Panel) (r b k : ℕ) (bad one : Bool) (p : ℚ) :
    decideMixed s (menu s b) (restrict s r (select s bad one)) k p = true ↔
      randomWin s r b k bad one p := by
  rw [VSA.Distribution.complete]
  have sub : ∀ a ∈ menu s b, a ⊆ s := fun _ h => panel.mp (List.mem_filter.mp h).1
  constructor
  · rintro ⟨n,T,w,ok,u,pos,g⟩
    refine ⟨n,T,w,ok,u,pos,?_⟩
    intro q v h
    obtain ⟨f,m,e⟩ := completeWorld v
    apply (g f (List.mem_filter.mpr ⟨m,(selectSpec s bad one f q e).mpr h⟩)).trans
    exact le_of_eq (sum_congr rfl fun i hi => by
      rw [reward e (T i) (menuLegal sub _ (ok i (mem_range.mp hi)).1)])
  rintro ⟨n,T,w,ok,u,pos,g⟩
  refine ⟨n,T,w,ok,u,pos,?_⟩
  intro f hf
  obtain ⟨m,h⟩ := List.mem_filter.mp hf
  have v : Valid s r (prop f) := soundWorld (ordered s r) (fun _ z =>
    of_decide_eq_true (List.mem_filter.mp (orderedMem.mp z)).2) f m
  have e : ∀ a ⊆ s, prop f a ↔ prop f a := fun _ _ => Iff.rfl
  apply (g _ v ((selectSpec _ _ _ _ _ e).mp h)).trans
  exact le_of_eq (sum_congr rfl fun i hi => by
    rw [reward e (T i) (menuLegal sub _ (ok i (mem_range.mp hi)).1)])

def queries (q : Oracle) : Tree → ℕ
  | .leaf _ => 0
  | .ask a l r => (if q a then queries q l else queries q r)+1

theorem charges (q : Oracle) (T : Tree) :
    (path q T).card ≤ queries q T ∧ queries q T ≤ depth T := by
  induction T with
  | leaf => simp [path,queries,depth]
  | ask a l r hl hr =>
    rw [path,queries,depth]
    split
    · exact ⟨(card_insert_le _ _).trans (Nat.succ_le_succ hl.1),
        Nat.succ_le_succ (hl.2.trans (le_max_left _ _))⟩
    exact ⟨(card_insert_le _ _).trans (Nat.succ_le_succ hr.1),
      Nat.succ_le_succ (hr.2.trans (le_max_right _ _))⟩

def Expected (s : Panel) (r : ℕ) (p cost : ℝ) :=
  ∃ (n : ℕ) (T : Fin n → Tree) (w : Fin n → ℝ),
    (∀ i, legal s (T i)) ∧ (∀ i, 0 ≤ w i) ∧ (∑ i, w i) = 1 ∧ Success s r T w p ∧
    ∀ q, Valid s r q → (∑ i, w i * (queries q (T i) : ℝ)) ≤ cost

theorem lower (s : Panel) (r : ℕ) (p cost : ℝ) (big : 2 ≤ s.card)
    (h : Expected s r p cost) : ((width s.card r : ℝ)+2)*p ≤ cost+1 := by
  obtain ⟨n,T,w,_,pos,u,g,bd⟩ := h
  apply (expected s r big T w pos u p g).trans
  apply add_le_add _ le_rfl
  apply le_trans _ (bd _ (baseValid s (min_le_left r (s.card/2))))
  exact sum_le_sum fun i _ => mul_le_mul_of_nonneg_left
    (by exact_mod_cast (charges _ (T i)).1) (pos i)

theorem upper (s : Panel) (r : ℕ) (big : 2 ≤ s.card) (pos : 0 < r)
    (p : ℝ) (lo : 0 ≤ p) (hi : p ≤ 1) :
    Expected s r p (p*((width s.card r : ℝ)+1)) := by
  obtain ⟨T,l,d,g⟩ := uniform s r pos big
  refine ⟨2,fun i => if i = 0 then T else .leaf none,fun i => if i = 0 then p else 1-p,?_,?_,?_,?_,?_⟩
  · intro i
    change legal s (if i = 0 then T else .leaf none)
    split
    · exact l
    trivial
  · intro i
    change 0 ≤ (if i = 0 then p else 1-p)
    split
    · exact lo
    exact sub_nonneg.mpr hi
  · simp [Fin.sum_univ_two]
  · intro q v
    simp [Fin.sum_univ_two,score,g q v]
    split <;> linarith
  intro q _
  simp [Fin.sum_univ_two,queries]
  apply mul_le_mul_of_nonneg_left _ lo
  exact_mod_cast (charges q T).2.trans d

theorem zeroError (s : Panel) (r : ℕ) (big : 2 ≤ s.card) (pos : 0 < r) (cost : ℝ) :
    Expected s r 1 cost ↔ (width s.card r : ℝ)+1 ≤ cost := by
  constructor
  · intro h
    linarith [lower s r 1 cost big h]
  intro le
  obtain ⟨n,T,w,l,h,u,g,bd⟩ := upper s r big pos 1 zero_le_one le_rfl
  exact ⟨n,T,w,l,h,u,g,fun q v => (bd q v).trans (by simpa using le)⟩
end
end VSA.Risk
#print axioms VSA.Risk.finiteGame
#print axioms VSA.Risk.zeroError
#print axioms VSA.Risk.upper
#print axioms VSA.Risk.lower

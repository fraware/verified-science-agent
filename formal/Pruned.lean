import Scan
import Many

namespace VSA.Pruned
open VSA.Adaptive VSA.Width VSA.Mix VSA.Thin VSA.Risk VSA.Middle VSA.Odd Finset

/-- A stop returns the latest negative reply, or feasibility before the first one. -/
inductive Program
  | stop
  | ask (a : Panel) (yes no : Program)

def compile (inc : Option Panel) : Program → Tree
  | .stop => .leaf inc
  | .ask a l t => .ask a (compile inc l) (compile (some a) t)

/-- Live obligations are possible minimum failures strictly better than the incumbent. -/
def check (s : Panel) (live : Family) (bound fuel : ℕ) : Program → Bool
  | .stop => decide (live = ∅)
  | .ask a l t => decide (a ⊆ s ∧ a.card ≤ bound ∧ 0 < fuel) &&
      check s (live.filter fun x => ¬x ⊆ a) bound (fuel-1) l &&
      check s (live.filter fun x => x.card < a.card) a.card (fuel-1) t

noncomputable section
open Classical
variable {s : Panel} {d r : ℕ}

def Held (s : Panel) (q : Oracle) (b : ℕ) : Option Panel → Prop
  | none => b = s.card+1
  | some a => a ⊆ s ∧ ¬q a ∧ b = a.card

theorem least {q : Oracle} {a : Panel} (sub : a ⊆ s) (bad : ¬q a) :
    ∃ x, Solves s q (some x) ∧ x.card ≤ a.card := by
  let D := s.powerset.filter fun x => ¬q x
  have ha : a ∈ D := mem_filter.mpr ⟨mem_powerset.mpr sub,bad⟩
  obtain ⟨x,hx,h⟩ := Finset.exists_min_image D Finset.card ⟨a,ha⟩
  obtain ⟨m,n⟩ := mem_filter.mp hx
  refine ⟨x,⟨mem_powerset.mp m,n,?_⟩,h a ha⟩
  intro u hu lt
  by_contra no
  exact (not_le.mpr lt) (h u (mem_filter.mpr ⟨mem_powerset.mpr hu,no⟩))

set_option maxHeartbeats 800000 in
theorem sound (P : Program) (L : Family) (b k : ℕ) (inc : Option Panel)
    (ok : check s L b k P = true) :
    legal s (compile inc P) ∧ depth (compile inc P) ≤ k ∧
    ∀ q, Valid s r q → Held s q b inc →
      (∀ x : Panel, Solves s q (some x) → x.card < b → x ∈ L) →
      Solves s q (play q (compile inc P)) := by
  induction P generalizing L b k inc with
  | stop =>
    have z : L = ∅ := by simpa [check] using ok
    refine ⟨trivial,Nat.zero_le _,?_⟩
    intro q _ hold cover
    have pass (u : Panel) (sub : u ⊆ s) (lt : u.card < b) : q u := by
      by_contra no
      obtain ⟨x,sol,le⟩ := least sub no
      exact not_mem_empty x (z ▸ cover x sol (lt_of_le_of_lt le lt))
    rw [compile,play]
    cases inc with
    | none => exact pass s (Finset.Subset.refl _) (by change b = s.card+1 at hold; omega)
    | some a =>
      obtain ⟨sub,no,e⟩ := hold
      exact ⟨sub,no,by rw [e] at pass; exact pass⟩
  | ask a l t il it =>
    simp only [check,Bool.and_eq_true,decide_eq_true_eq] at ok
    obtain ⟨⟨⟨sub,le,pos⟩,yes⟩,no⟩ := ok
    obtain ⟨ll,dl,gl⟩ := il _ _ _ inc yes
    obtain ⟨lt,dt,gt⟩ := it _ _ _ (some a) no
    rw [compile,depth]
    refine ⟨⟨sub,ll,lt⟩,by omega,?_⟩
    intro q v hold cover
    rw [play]
    split
    next h =>
      apply gl q v hold
      intro x sol small
      exact mem_filter.mpr ⟨cover x sol small,fun xa => sol.2.1 (v.1 x a xa h)⟩
    next h =>
      apply gt q v ⟨sub,h,rfl⟩
      intro x sol small
      exact mem_filter.mpr ⟨cover x sol (lt_of_lt_of_le small le),small⟩

theorem checked (P : Program) (H : Family) (k : ℕ)
    (ok : check s (s.powerset \ H) (s.card+1) k P = true) :
    Win s (fun q => Valid s r q ∧ ∀ x ∈ H, ¬Solves s q (some x)) k := by
  obtain ⟨l,c,g⟩ := sound (r := r) P _ _ _ none ok
  refine ⟨compile none P,l,c,?_⟩
  rintro q ⟨v,h⟩
  apply g q v rfl
  intro x sol _
  exact mem_sdiff.mpr ⟨mem_powerset.mpr sol.1,fun m => h x m sol⟩

theorem insure (odd : s.card = 2*d+1) (pos : 2 ≤ d) (rank : d+1 ≤ r)
    (H : Family) (m : ℕ) (eq : 2*m + H.card = 2*s.card.choose d) (nz : 0 < H.card)
    (plan : Win s (fun q => Valid s r q ∧ ∀ x ∈ H, ¬Solves s q (some x)) (m+1))
    (p c : ℝ) (lo : 1 ≤ ((H.card : ℝ)+1)*p) (hi : p ≤ 1) :
    Expected s r p c ↔ ((s.card.choose d : ℝ)+3/2)*p-1/2 ≤ c := by
  refine ⟨VSA.Odd.lower odd (by omega) rank p c,fun le => ?_⟩
  obtain ⟨U,lu,du,gu⟩ := uniform s r (by omega) (by omega)
  rw [width,show min r (s.card/2) = d by omega] at du
  obtain ⟨T,lt,dt,gt⟩ := plan
  let a := (1-p)/(H.card : ℝ)
  have nn : 0 ≤ a := div_nonneg (by linarith) (Nat.cast_nonneg _)
  have scale : (H.card : ℝ)*a = 1-p := by
    unfold a
    exact mul_div_cancel₀ _ (by exact_mod_cast nz.ne')
  have small : a ≤ p := (div_le_iff₀ (by exact_mod_cast nz : (0 : ℝ) < H.card)).mpr
    (by linarith)
  let B : Unit ⊕ (Unit ⊕ ↥H) → Tree := Sum.elim (fun _ => U)
    (Sum.elim (fun _ => T) (fun x => Tree.leaf (some x.val)))
  let weights : Unit ⊕ (Unit ⊕ ↥H) → ℝ := Sum.elim (fun _ => p-a)
    (Sum.elim (fun _ => a) (fun _ => a))
  apply reindex B weights
  · rintro (_ | (_ | x))
    · exact lu
    · exact lt
    trivial
  · rintro (_ | (_ | x))
    · exact sub_nonneg.mpr small
    · exact nn
    exact nn
  · simp [weights,Fintype.sum_sum_type,scale]
    linarith
  · intro q v
    let f := fun x : ↥H => a * score s q (.leaf (some x.val))
    have nonneg (x : ↥H) (_ : x ∈ univ) : 0 ≤ f x := by
      unfold f score
      split <;> simp [nn]
    have cover : a ≤ a * score s q T + ∑ x, f x := by
      by_cases good : ∀ x ∈ H, ¬Solves s q (some x)
      · have hit : score s q T = 1 := by simp [score,gt q ⟨v,good⟩]
        rw [hit,mul_one]
        exact le_add_of_nonneg_right (sum_nonneg nonneg)
      push_neg at good
      obtain ⟨x,hx,ok⟩ := good
      have b := single_le_sum nonneg (mem_univ (⟨x,hx⟩ : ↥H))
      have e : f ⟨x,hx⟩ = a := by simp [f,score,play,ok]
      rw [e] at b
      exact b.trans (le_add_of_nonneg_left (by unfold score; split <;> simp [nn]))
    have hit : score s q U = 1 := by simp [score,gu q v]
    simp only [B,weights,Fintype.sum_sum_type,Sum.elim_inl,Sum.elim_inr,Fintype.sum_unique,hit,mul_one]
    unfold f at cover
    linarith
  have fullBound := mul_le_mul_of_nonneg_left
    (show (depth U : ℝ) ≤ (s.card.choose d : ℝ)+1 by exact_mod_cast du) (sub_nonneg.mpr small)
  have e := mul_le_mul_of_nonneg_left
    (show (depth T : ℝ) ≤ (m : ℝ)+1 by exact_mod_cast dt) nn
  have size : 2*(m : ℝ) + H.card = 2*(s.card.choose d : ℝ) := by exact_mod_cast eq
  simp [B,weights,Fintype.sum_sum_type,depth]
  linarith [congrArg (fun x : ℝ => x*a) size]
end
end VSA.Pruned
#print axioms VSA.Pruned.sound
#print axioms VSA.Pruned.checked
#print axioms VSA.Pruned.insure

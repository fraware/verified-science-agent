import Quartet

namespace VSA.Outcomes
open VSA.Middle VSA.Mix VSA.Adaptive Finset

def bisect (s : Panel) (f : ℕ → Option Panel) : ℕ → ℕ → Tree
  | 0, lo => .leaf (f lo)
  | k+1, lo =>
    .ask ((f (lo + 2^k - 1)).getD s)
      (bisect s f k (lo + 2^k)) (bisect s f k lo)

def binaryRun (s : Panel) (f : ℕ → Option Panel) (q : Panel → Bool) : ℕ → ℕ → Option Panel
  | 0, lo => f lo
  | k+1, lo =>
    if q ((f (lo + 2^k - 1)).getD s) then binaryRun s f q k (lo + 2^k)
    else binaryRun s f q k lo

theorem binaryExec (s : Panel) (f : ℕ → Option Panel) (q : Panel → Bool) (k lo : ℕ) :
    binaryRun s f q k lo = play (fun a => q a = true) (bisect s f k lo) := by
  induction k generalizing lo with
  | zero => rfl
  | succ k ih => simp [binaryRun,bisect,play,ih]

noncomputable section
open Classical
variable {s : Panel} {k r : ℕ}

/-- The last output may denote feasibility. Every earlier output is a panel. -/
def Ordered (s : Panel) (f : ℕ → Option Panel) : ℕ → ℕ → Prop
  | 0, _ => True
  | k+1, lo =>
      Ordered s f k lo ∧ Ordered s f k (lo + 2^k) ∧
      ∃ x ⊆ s, f (lo + 2^k - 1) = some x ∧
        (∀ j, lo ≤ j → j < lo + 2^k → ∃ y ⊆ x, f j = some y) ∧
        ∀ j, lo + 2^k ≤ j → j < lo + 2^k + 2^k → x.card ≤ rank s (f j)

theorem bisectSpec {f : ℕ → Option Panel} (k lo : ℕ) (ord : Ordered s f k lo) :
    legal s (bisect s f k lo) ∧ depth (bisect s f k lo) = k ∧
    ∀ q, Valid s r q → ∀ i, lo ≤ i → i < lo + 2^k → Solves s q (f i) →
      Solves s q (play q (bisect s f k lo)) := by
  induction k generalizing lo with
  | zero =>
    refine ⟨trivial,rfl,fun _ _ i l u g => ?_⟩
    rw [pow_zero] at u
    have eq : i = lo := by omega
    subst i
    exact g
  | succ k ih =>
    rw [Ordered] at ord
    have pos : 0 < (2:ℕ)^k := pow_pos (by decide) _
    obtain ⟨left,right,x,xs,e,lower,higher⟩ := ord
    obtain ⟨ly,dy,gy⟩ := ih (lo + 2^k) right
    obtain ⟨ln,dn,gn⟩ := ih lo left
    rw [bisect,e]
    refine ⟨⟨xs,ly,ln⟩,by simp [depth,dy,dn],?_⟩
    intro q v i l u ok
    rw [pow_succ,mul_two] at u
    rw [play]
    change Solves s q (if q x then play q (bisect s f k (lo + 2^k)) else play q (bisect s f k lo))
    split
    next pass =>
      apply gy q v i _ (by omega) ok
      by_contra! h
      obtain ⟨y,yx,eq⟩ := lower i l (by omega)
      rw [eq] at ok
      exact ok.2.1 (v.1 _ _ yx pass)
    next bad =>
      by_cases before : i < lo + 2^k
      · exact gn q v i l before ok
      apply gn q v (lo + 2^k - 1) (by omega) (by omega)
      rw [e]
      have le := higher i (by omega) (by omega)
      cases eq : f i with
      | none =>
        rw [eq] at ok
        exact (bad (v.1 _ _ xs ok)).elim
      | some t =>
        rw [eq] at ok le
        change x.card ≤ t.card at le
        exact ⟨xs,bad,fun b bs lt => ok.2.2 b bs (lt.trans_le le)⟩

theorem chainCap {ι : Type} [Fintype ι] (f : ι → ℕ → Option Panel)
    (h : ∀ i, Ordered s (f i) k 0) (w : ι → ℝ)
    (nn : ∀ i, 0 ≤ w i) (unit : ∑ i, w i = 1) (p : ℝ)
    (balanced : ∀ a ∈ pool s r,
      p ≤ ∑ i, w i * (if ∃ j < 2^k, f i j = a then (1 : ℝ) else 0)) :
    Capped s r k p := by
  have spec := fun i => bisectSpec (r := r) k 0 (h i)
  refine ⟨ι,inferInstance,fun i => bisect s (f i) k 0,w,fun i =>
    ⟨(spec i).1,(spec i).2.1.le⟩,nn,unit,?_⟩
  intro p v
  have best : ∃ a ∈ pool s r, Solves s p a := by
    by_cases ok : p s
    · exact ⟨none,by simp [pool],ok⟩
    obtain ⟨a,sa,na,sz⟩ := v.2 s (Finset.Subset.refl _) ok
    let B := s.powerset.filter fun t => ¬p t
    have m : a ∈ B := mem_filter.mpr ⟨mem_powerset.mpr sa,na⟩
    obtain ⟨t,mt,least⟩ := B.exists_min_image Finset.card ⟨a,m⟩
    obtain ⟨ts,nt⟩ := mem_filter.mp mt
    have sub := mem_powerset.mp ts
    refine ⟨some t,(someMem t).mpr ⟨sub,(least a m).trans sz⟩,sub,nt,?_⟩
    intro u hu lt
    exact Classical.byContradiction fun ng =>
      not_lt.mpr (least u (mem_filter.mpr ⟨mem_powerset.mpr hu,ng⟩)) lt
  obtain ⟨a,ha,ok⟩ := best
  apply (balanced a ha).trans
  apply sum_le_sum
  intro i _
  apply mul_le_mul_of_nonneg_left _ (nn i)
  split
  next m =>
    obtain ⟨j,l,e⟩ := m
    have win := (spec i).2.2 p v j (Nat.zero_le _) (by omega) (e.symm ▸ ok)
    simp [score,win]
  unfold score
  split <;> norm_num
end
end VSA.Outcomes
#print axioms VSA.Outcomes.chainCap

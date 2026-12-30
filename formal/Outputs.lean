import Sample
import Promises

namespace VSA.Outcomes
open VSA.Adaptive VSA.Mix VSA.Promises Finset
noncomputable section
open Classical

def pool (s : Panel) (r : ℕ) :=
  insert (none : Option Panel) ((s.powerset.filter fun a => a.card ≤ r+1).image some)
def uniqueCase : Option Panel → Oracle
  | none => fun _ => True
  | some a => hidden a

variable {s : Panel} {r k : ℕ}

theorem someMem (a : Panel) : some a ∈ pool s r ↔ a ⊆ s ∧ a.card ≤ r+1 := by
  simp [pool]

theorem uniqueSpec (u : Option Panel) (h : u ∈ pool s r) :
    Valid s r (uniqueCase u) ∧ ∀ t, Solves s (uniqueCase u) t → t = u := by
  cases u with
  | none =>
    refine ⟨⟨fun _ _ _ _ => trivial,fun _ _ n => (n trivial).elim⟩,?_⟩
    rintro (_|a) g
    · rfl
    exact (g.2.1 trivial).elim
  | some a =>
    obtain ⟨sa,sz⟩ := (someMem a).mp h
    refine ⟨hiddenValid a sz,?_⟩
    rintro (_|t) g
    · exact (g sa).elim
    have le : t.card ≤ a.card := le_of_not_gt fun lt => g.2.2 a sa lt (Finset.Subset.refl _)
    exact congrArg some (eq_of_subset_of_card_le (show a ⊆ t from of_not_not g.2.1) le).symm

def labels : Tree → Finset (Option Panel)
  | .leaf t => {t}
  | .ask _ l r => labels l ∪ labels r

theorem leafCount (T : Tree) :
    (labels T).card ≤ 2^depth T ∧ ∀ p, play p T ∈ labels T := by
  induction T with
  | leaf => simp [labels,depth,play]
  | ask a l r il ir =>
    rw [depth,labels,pow_succ,mul_two]
    constructor
    · apply (card_union_le _ _).trans
      exact Nat.add_le_add (il.1.trans (Nat.pow_le_pow_right (by decide) (le_max_left _ _)))
        (ir.1.trans (Nat.pow_le_pow_right (by decide) (le_max_right _ _)))
    intro p
    rw [play]
    split
    · exact mem_union_left _ (il.2 p)
    exact mem_union_right _ (ir.2 p)

theorem counting {ι : Type} [Fintype ι] (s : Panel) (r k : ℕ) (T : ι → Tree) (w : ι → ℝ)
    (pos : ∀ i, 0 ≤ w i) (unit : ∑ i, w i = 1) (p : ℝ) (good : Success s r T w p)
    (cap : ∀ i, depth (T i) ≤ k) : ((pool s r).card : ℝ)*p ≤ (2:ℝ)^k := by
  have bound (i : ι) : (∑ a ∈ pool s r, score s (uniqueCase a) (T i)) ≤ (2:ℝ)^k := by
    unfold score
    rw [← sum_filter]
    have sub : ((pool s r).filter fun a => Solves s (uniqueCase a) (play (uniqueCase a) (T i))) ⊆
        labels (T i) := by
      intro a ha
      obtain ⟨m,h⟩ := mem_filter.mp ha
      have e := (leafCount (T i)).2 (uniqueCase a)
      rwa [(uniqueSpec a m).2 _ h] at e
    have := (card_le_card sub).trans ((leafCount _).1.trans (Nat.pow_le_pow_right (by decide) (cap i)))
    rw [sum_const,nsmul_eq_mul,mul_one]
    exact_mod_cast this
  have lo := sum_le_sum (s := pool s r) (fun u hu => good _ (uniqueSpec u hu).1)
  rw [sum_const,nsmul_eq_mul,sum_comm] at lo
  apply lo.trans
  have hi := sum_le_sum (s := (univ : Finset ι)) fun i _ =>
    mul_le_mul_of_nonneg_left (bound i) (pos i)
  rw [← sum_mul,unit,one_mul] at hi
  simpa only [mul_sum] using hi

def rank (s : Panel) : Option Panel → ℕ
  | none => s.card+1
  | some a => a.card

theorem cover (s : Panel) (r k : ℕ) (D : Finset (Option Panel)) (sub : D ⊆ pool s r)
    (eq : D.card = k+1) : Win s (fun p => Valid s r p ∧ ∃ a ∈ D, Solves s p a) k := by
  induction k generalizing D with
  | zero =>
    obtain ⟨a,rfl⟩ := card_eq_one.mp eq
    exact done a (by rintro p ⟨_,u,h,g⟩; rwa [← mem_singleton.mp h])
  | succ k ih =>
    obtain ⟨a,m,least⟩ := D.exists_min_image (rank s) (card_pos.mpr (by omega))
    cases a with
    | none =>
      have ss : D ⊆ {none} := by
        rintro (_|t) h
        · exact mem_singleton_self _
        have := least (some t) h
        have le := card_le_card ((someMem t).mp (sub h)).1
        simp only [rank] at this
        omega
      have := card_le_card ss
      rw [card_singleton] at this
      omega
    | some a =>
      have sa := ((someMem a).mp (sub m)).1
      apply query a sa
      · apply grow (ih (D.erase (some a)) ((erase_subset _ _).trans sub)
          (by rw [card_erase_of_mem m]; omega)) le_rfl
        rintro p ⟨⟨v,t,mt,ok⟩,h⟩
        exact ⟨v,t,mem_erase.mpr ⟨by rintro rfl; exact ok.2.1 h,mt⟩,ok⟩
      apply done (some a)
      rintro p ⟨⟨v,(_|t),mt,ok⟩,bad⟩
      · exact (bad (v.1 a s sa ok)).elim
      have le : a.card ≤ t.card := least _ mt
      exact ⟨sa,bad,fun u hu lt => ok.2.2 _ hu (lt.trans_le le)⟩

theorem guess (s : Panel) (r k : ℕ) (room : k+1 ≤ (pool s r).card) :
    let S := (pool s r).powersetCard (k+1)
    0 < S.card ∧ ∃ T : Finset (Option Panel) → Tree,
      (∀ D ∈ S, legal s (T D) ∧ depth (T D) ≤ k) ∧
      ∀ p, Valid s r p → (S.card : ℝ)*(k+1:ℕ) ≤
        ((pool s r).card : ℝ) * ∑ D ∈ S, score s p (T D) := by
  intro S
  have mk (D : Finset (Option Panel)) : ∃ t, D ∈ S →
      legal s t ∧ depth t ≤ k ∧ ∀ p, (Valid s r p ∧ ∃ a ∈ D, Solves s p a) →
        Solves s p (play p t) := by
    by_cases h : D ∈ S
    · obtain ⟨ds,de⟩ := mem_powersetCard.mp h
      obtain ⟨t,g⟩ := cover s r k D ds de
      exact ⟨t,fun _ => g⟩
    exact ⟨.leaf none,fun m => (h m).elim⟩
  choose T spec using mk
  refine ⟨card_pos.mpr (powersetCard_nonempty.mpr room),T,fun D m =>
    ⟨(spec D m).1,(spec D m).2.1⟩,?_⟩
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
  have count : (S.card : ℝ)*(k+1:ℕ) ≤
      ((pool s r).card : ℝ)*((S.filter fun D => a ∈ D).card : ℝ) := by
    exact_mod_cast VSA.Sample.frequency (pool s r) (k+1) ha
  apply count.trans
  apply mul_le_mul_of_nonneg_left _ (Nat.cast_nonneg _)
  have e : ((S.filter fun D => a ∈ D).card : ℝ) =
      ∑ D ∈ S, if a ∈ D then (1 : ℝ) else 0 := by rw [← sum_filter]; simp
  rw [e]
  apply sum_le_sum
  intro D hD
  by_cases z : a ∈ D
  · simp [z,score,(spec D hD).2.2 p ⟨v,a,z,ok⟩]
  simp [z,score]
  split <;> simp
end
end VSA.Outcomes
#print axioms VSA.Outcomes.counting
#print axioms VSA.Outcomes.guess

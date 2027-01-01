import FirstCaps
import Layered

namespace VSA.Outcomes
open VSA.Middle VSA.Mix VSA.Adaptive Finset

structure Row4 where
  root : Panel
  a : Panel
  b : Panel
  c : Panel
  last : Option Panel

def Row4.tree (u : Row4) : Tree :=
  .ask u.root (.ask u.c (.leaf u.last) (.leaf (some u.c)))
    (.ask u.a (.leaf (some u.b)) (.leaf (some u.a)))

def Row4.run (u : Row4) (q : Panel → Bool) : Option Panel :=
  if q u.root then (if q u.c then u.last else some u.c)
  else if q u.a then some u.b else some u.a

noncomputable section
open Classical
variable {s : Panel} {q : Oracle} {r k : ℕ}

def Row4.OK (u : Row4) (s : Panel) :=
  u.root ⊆ s ∧ u.a ⊆ u.root ∧ u.b ⊆ u.root ∧ u.c ⊆ s ∧
  u.a.card ≤ u.b.card ∧ u.root.card ≤ u.c.card ∧ u.c.card ≤ rank s u.last ∧
  (u.root.card = u.c.card → u.b = u.root)

theorem Row4.exec (u : Row4) (f : Panel → Bool) :
    u.run f = play (fun a => f a = true) u.tree := by
  simp [run,play,tree]

private theorem replaceAnswer {t : Panel} {a : Option Panel} (v : Valid s r q)
    (ok : Solves s q a) (ts : t ⊆ s) (bad : ¬q t) (le : t.card ≤ rank s a) :
    Solves s q (some t) ∧ t.card = rank s a := by
  cases a with
  | none => exact (bad (v.1 _ _ ts ok)).elim
  | some x =>
    change t.card ≤ x.card at le
    have eq := le_antisymm le (le_of_not_gt fun lt => bad (ok.2.2 t ts lt))
    exact ⟨⟨ts,bad,fun b bs lt => ok.2.2 b bs (lt.trans_le le)⟩,eq⟩

theorem Row4.spec (u : Row4) (h : u.OK s) :
    legal s u.tree ∧ depth u.tree = 2 ∧
      ∀ p, Valid s r p → ∀ t ∈ labels u.tree, Solves s p t → Solves s p (play p u.tree) := by
  obtain ⟨xs,ax,bx,cs,ab,xc,cl,tie⟩ := h
  have as' := ax.trans xs
  refine ⟨⟨xs,⟨cs,trivial,trivial⟩,⟨as',trivial,trivial⟩⟩,rfl,?_⟩
  intro p v t m good
  simp only [tree,labels,mem_union,mem_singleton] at m
  simp only [tree,play]
  by_cases pass : p u.root
  · rw [if_pos pass]
    rcases m with (e|e)|(e|e) <;> subst t
    · split
      · exact good
      next bad => exact (replaceAnswer v good cs bad cl).1
    · rw [if_neg good.2.1]
      exact good
    · exact (good.2.1 (v.1 _ _ bx pass)).elim
    exact (good.2.1 (v.1 _ _ ax pass)).elim
  rw [if_neg pass]
  have low : Solves s p (some u.b) ∨ Solves s p (some u.a) := by
    rcases m with high|low
    · have le : u.c.card ≤ rank s t := by rcases high with e|e <;> subst t; exact cl; exact le_rfl
      obtain ⟨ans,eq⟩ := replaceAnswer v good xs pass (xc.trans le)
      exact Or.inl (by rw [tie (le_antisymm xc (eq.symm ▸ le))]; exact ans)
    rcases low with e|e <;> subst t
    · exact Or.inl good
    exact Or.inr good
  rcases low with b|a
  · split
    · exact b
    next bad => exact (replaceAnswer v b as' bad ab).1
  rw [if_neg a.2.1]
  exact a

theorem quartetCap {ι : Type} [Fintype ι] (u : ι → Row4) (h : ∀ i, (u i).OK s)
    (w : ι → ℝ) (nn : ∀ i, 0 ≤ w i) (unit : ∑ i, w i = 1)
    (p : ℝ) (balanced : ∀ a ∈ pool s r,
      p ≤ ∑ i, w i * (if a ∈ labels (u i).tree then (1 : ℝ) else 0)) :
    Capped s r 2 p := by
  refine ⟨ι,inferInstance,fun i => (u i).tree,w,fun i =>
    ⟨((u i).spec (r := r) (h i)).1,((u i).spec (r := r) (h i)).2.1.le⟩,nn,unit,?_⟩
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
  next m => simp [score,((u i).spec (h i)).2.2 p v a m ok]
  unfold score
  split <;> norm_num

theorem leafRigidity {ι : Type} [Fintype ι] (T : ι → Tree) (w : ι → ℝ)
    (nn : ∀ i, 0 ≤ w i) (unit : ∑ i, w i = 1) (p : ℝ)
    (good : Success s r T w p) (cap : ∀ i, depth (T i) ≤ k)
    (tight : ((pool s r).card : ℝ)*p = (2:ℝ)^k)
    (Q : Option Panel → Oracle) (valid : ∀ a ∈ pool s r, Valid s r (Q a))
    (unique : ∀ a ∈ pool s r, ∀ b, Solves s (Q a) b → b = a) :
    ∀ i, 0 < w i → (labels (T i)).card = 2^k ∧
      ∀ a ∈ labels (T i), a ∈ pool s r ∧ Solves s (Q a) (play (Q a) (T i)) := by
  let F := fun i => (pool s r).filter fun a => Solves s (Q a) (play (Q a) (T i))
  have sub (i : ι) : F i ⊆ labels (T i) := by
    intro a ha
    obtain ⟨m,h⟩ := mem_filter.mp ha
    have e := (leafCount (T i)).2 (Q a)
    rwa [unique a m _ h] at e
  have size (i : ι) := (leafCount (T i)).1.trans (Nat.pow_le_pow_right (by decide) (cap i))
  have count (i : ι) : (∑ a ∈ pool s r, score s (Q a) (T i)) = ((F i).card : ℝ) := by
    unfold score F
    rw [← sum_filter,sum_const,nsmul_eq_mul,mul_one]
  have eq := VSA.Layered.equality (pool s r) w nn (fun u i => score s (Q u) (T i))
    (fun _ => p) (fun _ => (2:ℝ)^k) (fun _ m => good _ (valid _ m))
    (fun i => by rw [count]; change ((F i).card : ℝ) ≤ (2:ℝ)^k; exact_mod_cast (card_le_card (sub i)).trans (size i))
  rw [sum_const,nsmul_eq_mul,← sum_mul,unit,one_mul] at eq
  intro i hi
  have e := (eq.mp tight).2 i hi
  rw [count] at e
  change ((F i).card : ℝ) = (2:ℝ)^k at e
  have ec : (F i).card = 2^k := by exact_mod_cast e
  have same := eq_of_subset_of_card_le (sub i) ((size i).trans_eq ec.symm)
  rw [← same]
  exact ⟨ec,fun _ m => mem_filter.mp m⟩
end
end VSA.Outcomes
#print axioms VSA.Outcomes.quartetCap
#print axioms VSA.Outcomes.leafRigidity

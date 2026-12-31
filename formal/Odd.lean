import Thin
import Risk

namespace VSA.Odd
open VSA.Adaptive VSA.Width VSA.Mix VSA.Thin VSA.Risk Finset
noncomputable section
open Classical
variable {s : Panel} {w : World} {d r : ℕ}

def tests (s : Panel) (d : ℕ) :=
  insert ∅ (insert s (s.powersetCard d ∪ s.powersetCard (d+1)))

def refQ (s : Panel) (d : ℕ) (u : Panel) : Oracle :=
  if u = ∅ then base (d+1) else if u.card = d then alt s d u else alt s (d+1) u

def emptyQ : Oracle := fun _ => False

theorem emptyValid (s : Panel) (r : ℕ) : Valid s r emptyQ :=
  ⟨fun _ _ _ h => h,fun _ _ _ => ⟨∅,empty_subset _,id,by simp⟩⟩

theorem testCases {u : Panel} (hu : u ∈ tests s d) :
    u = ∅ ∨ u = s ∨ u ⊆ s ∧ (u.card = d ∨ u.card = d+1) := by
  simp only [tests,mem_insert,mem_union,mem_powersetCard] at hu
  tauto

theorem validQ (rank : d+1 ≤ r) {u : Panel} (hu : u ∈ tests s d) :
    Valid s r (refQ s d u) := by
  unfold refQ
  split
  · exact baseValid s rank
  next ne =>
    rcases testCases hu with h|h|⟨sub,sz⟩
    · contradiction
    · subst u
      split
      · exact altValid (by omega) (mem_insert_self _ _)
      exact altValid rank (mem_insert_self _ _)
    split
    next e => exact altValid (by omega) (mem_insert_of_mem (mem_powersetCard.mpr ⟨sub,e⟩))
    next e => exact altValid rank (mem_insert_of_mem (mem_powersetCard.mpr ⟨sub,sz.resolve_left e⟩))

def label (s : Panel) (d : ℕ) : Option Panel → Panel
  | none => s
  | some a => if a.card ≤ d+1 then a else ∅

theorem identify (big : d+1 < s.card) (_pos : 0 < d) {u : Panel}
    (hu : u ∈ tests s d) (a : Option Panel) (ok : Solves s (refQ s d u) a) :
    label s d a = u ∧ a ≠ some ∅ := by
  by_cases z : u = ∅
  · subst u
    rw [refQ,if_pos rfl] at ok
    cases a with
    | none => exact (not_le.mpr big ok).elim
    | some t =>
      have h : ¬t.card ≤ d+1 := ok.2.1
      refine ⟨by simp [label,h],?_⟩
      rintro e
      cases e
      simp at h
  by_cases e : u = s
  · subst u
    rw [refQ,if_neg z,if_neg (show s.card ≠ d by omega),alt,if_pos rfl] at ok
    cases a with
    | none => exact ⟨rfl,by simp⟩
    | some t => exact (ok.2.1 trivial).elim
  obtain ⟨us,sz⟩ := ((testCases hu).resolve_left z).resolve_left e
  have eq : refQ s d u = fun t => t.card ≤ u.card ∧ t ≠ u := by
    rcases sz with h|h
    · simp [refQ,z,h,alt,e,base]
    simp [refQ,z,h,alt,e,base]
  rw [eq] at ok
  cases a with
  | none => exact (not_le.mpr (show u.card < s.card by omega) ok.1).elim
  | some t =>
    have le : t.card ≤ u.card := le_of_not_gt fun h => (ok.2.2 u us h).2 rfl
    have same : t = u := Classical.byContradiction fun n => ok.2.1 ⟨le,n⟩
    subst t
    exact ⟨by simp [label,show u.card ≤ d+1 by omega],by simp [z]⟩

def tally (s : Panel) (d : ℕ) (C : Family) (T : Tree) :=
  ∑ u ∈ C, score s (refQ s d u) T

theorem one {s : Panel} {d : ℕ} (C : Family) (T : Tree) (small : C.card ≤ 1) : tally s d C T ≤ 1 := by
  have b : tally s d C T ≤ ∑ _u ∈ C, (1 : ℝ) :=
    sum_le_sum fun _ _ => by unfold score; split <;> simp
  apply b.trans
  simp only [sum_const,nsmul_eq_mul,mul_one]
  exact_mod_cast small

theorem atLeaf (big : d+1 < s.card) (pos : 0 < d) {C : Family}
    (sub : C ⊆ tests s d) (a : Option Panel) :
    tally s d C (.leaf a) + score s emptyQ (.leaf a) ≤ 1 := by
  let D := C.filter fun u => Solves s (refQ s d u) a
  have h (u) (m : u ∈ D) := identify big pos (sub (mem_filter.mp m).1) a (mem_filter.mp m).2
  have e : tally s d C (.leaf a) = (D.card : ℝ) := by
    unfold tally score D
    simp only [play,← sum_filter]
    simp
  rw [e]
  unfold score
  rw [play]
  split
  next ok =>
    have z : a = some ∅ := by
      cases a with
      | none => exact False.elim ok
      | some t =>
        have zero : t.card = 0 := by
          by_contra no
          exact ok.2.2 ∅ (empty_subset _) (by simp [Nat.pos_of_ne_zero no])
        rw [card_eq_zero.mp zero]
    have emp : D = ∅ := by
      by_contra n
      obtain ⟨u,m⟩ := nonempty_iff_ne_empty.mpr n
      exact (h u m).2 z
    simp [emp]
  have small : D.card ≤ 1 := card_le_one.mpr fun x hx y hy => (h x hx).1.symm.trans (h y hy).1
  rw [add_zero]
  exact_mod_cast small

def branch (s : Panel) (d : ℕ) (C : Family) (a : Panel) (b : Prop) :=
  C.filter fun u => (refQ s d u a ↔ b)

theorem branchMem {u a : Panel} {C : Family} {b : Prop} (m : u ∈ branch s d C a b) :
    u ∈ C ∧ (refQ s d u a ↔ b) := mem_filter.mp m

theorem fork (s : Panel) (d : ℕ) (C : Family) (a : Panel) (l t : Tree) :
    tally s d C (.ask a l t) = tally s d (branch s d C a True) l +
      tally s d (branch s d C a False) t := by
  unfold tally branch
  rw [sum_filter,sum_filter,← sum_add_distrib]
  apply sum_congr rfl
  intro u _
  by_cases h : refQ s d u a <;> simp [score,play,h]

def Sparse (s : Panel) (d : ℕ) (C : Family) (q : Oracle) :=
  ∀ a, ∀ u ∈ C, ∀ v ∈ C, ¬(refQ s d u a ↔ q a) → ¬(refQ s d v a ↔ q a) → u = v

theorem opposite {C : Family} {q : Oracle} (a : Panel) (b : Prop)
    (diff : ¬(q a ↔ b)) (sp : ∀ u ∈ C, ∀ v ∈ C, ¬(refQ s d u a ↔ q a) →
      ¬(refQ s d v a ↔ q a) → u = v) :
    (branch s d C a b).card ≤ 1 := by
  apply card_le_one.mpr
  intro u hu v hv
  obtain ⟨m,e⟩ := mem_filter.mp hu
  obtain ⟨n,f⟩ := mem_filter.mp hv
  exact sp u m v n (fun g => diff (g.symm.trans e)) (fun g => diff (g.symm.trans f))

theorem single (big : d+1 < s.card) (pos : 0 < d) (q : Oracle) (T : Tree)
    (C : Family) (sub : C ⊆ tests s d) (sp : Sparse s d C q) :
    tally s d C T ≤ (queries q T : ℝ) + 1 := by
  induction T generalizing C with
  | leaf a =>
    have := atLeaf big pos sub a
    have nn : 0 ≤ score s emptyQ (.leaf a) := by unfold score; split <;> simp
    simp only [queries,Nat.cast_zero]
    linarith
  | ask a l t il it =>
    have res (b : Prop) : Sparse s d (branch s d C a b) q :=
      fun x u m v n => sp x u (mem_filter.mp m).1 v (mem_filter.mp n).1
    have ss (b : Prop) : branch s d C a b ⊆ tests s d := (filter_subset _ _).trans sub
    rw [fork,queries]
    split
    next h =>
      have x := il _ (ss True) (res True)
      have y := one (s := s) (d := d) _ t (opposite a False (by simp [h]) (sp a))
      push_cast
      linarith
    next h =>
      have x := it _ (ss False) (res False)
      have y := one (s := s) (d := d) _ l (opposite a True (by simp [h]) (sp a))
      push_cast
      linarith

theorem off (big : d+1 < s.card) (_pos : 0 < d) {u : Panel} (hu : u ∈ tests s d)
    {a : Panel} (ha : a.card ≠ d+1) (diff : ¬(refQ s d u a ↔ base d a)) :
    u = if a.card ≤ d then a else s := by
  by_cases z : u = ∅
  · subst u
    rw [refQ,if_pos rfl] at diff
    change ¬(a.card ≤ d+1 ↔ a.card ≤ d) at diff
    exact (diff ⟨fun h => Nat.le_of_lt_succ (lt_of_le_of_ne h ha),fun h => Nat.le.step h⟩).elim
  by_cases e : u = s
  · subst u
    simp [refQ,z,alt,base,show s.card ≠ d by omega] at diff
    rw [if_neg (by omega)]
  have sz := (((testCases hu).resolve_left z).resolve_left e).2
  by_cases eq : a = u
  · subst a
    rw [if_pos (by omega)]
  simp only [refQ,if_neg z,alt,if_neg e,base] at diff
  split at diff <;> simp [eq] at diff
  omega

theorem band (big : d+1 < s.card) (pos : 0 < d) {u : Panel} (hu : u ∈ tests s d)
    {a : Panel} (ha : a.card = d+1) :
    refQ s d u a ↔ u.card ≠ d ∧ u ≠ a := by
  by_cases z : u = ∅
  · subst u
    have ne : (∅ : Panel) ≠ a := by intro e; subst a; simp at ha
    simp [refQ,base,ha,ne,pos.ne]
  by_cases e : u = s
  · subst u
    have ne : s ≠ a := fun h => by rw [h] at big; omega
    simp [refQ,z,alt,ne,show s.card ≠ d by omega]
  by_cases k : u.card = d
  · simp [refQ,z,k,alt,e,base,ha]
  simp [refQ,z,k,alt,e,base,ha,ne_comm]

set_option maxHeartbeats 800000 in
theorem splitSparse (big : d+1 < s.card) (pos : 0 < d) {C : Family}
    (sub : C ⊆ tests s d) {a : Panel} (ha : a.card = d+1) :
    Sparse s d (branch s d C a True) (base (d+1)) ∧
    Sparse s d (branch s d C a False) (base d) := by
  constructor
  · intro b u hu v hv x y
    obtain ⟨mu,eu⟩ := branchMem hu
    obtain ⟨mv,ev⟩ := branchMem hv
    have ku := ((band big pos (sub mu) ha).mp (eu.mpr trivial)).1
    have kv := ((band big pos (sub mv) ha).mp (ev.mpr trivial)).1
    have key (t : Panel) (_m : t ∈ C) (k : t.card ≠ d)
        (bad : ¬(refQ s d t b ↔ base (d+1) b)) : t = tag s (d+1) b := by
      by_cases z : t = ∅
      · simp [refQ,z] at bad
      simp only [refQ,if_neg z,if_neg k,alt,base] at bad
      unfold tag
      split at bad
      next e =>
        subst t
        rw [if_neg (show ¬b.card ≤ d+1 from fun h => bad ⟨fun _ => h,fun _ => trivial⟩)]
      next =>
        have le : b.card ≤ d+1 := Classical.byContradiction fun no =>
          bad ⟨And.left,fun h => (no h).elim⟩
        rw [if_pos le]
        exact Eq.symm (Classical.byContradiction fun h => bad ⟨And.left,fun g => ⟨g,h⟩⟩)
    exact (key u mu ku x).trans (key v mv kv y).symm
  intro b u hu v hv x y
  obtain ⟨mu,eu⟩ := branchMem hu
  obtain ⟨mv,ev⟩ := branchMem hv
  by_cases be : b.card = d+1
  · rw [band big pos (sub mu) be] at x
    rw [band big pos (sub mv) be] at y
    rw [band big pos (sub mu) ha] at eu
    rw [band big pos (sub mv) ha] at ev
    have no : ¬base d b := by unfold base; omega
    have f (i : Panel) (g : ¬(i.card ≠ d ∧ i ≠ b ↔ base d b))
        (k : i.card ≠ d ∧ i ≠ a ↔ False) : i = a := by
      by_contra n
      exact g ⟨fun h => (k.mp ⟨h.1,n⟩).elim,fun h => (no h).elim⟩
    exact (f u x eu).trans (f v y ev).symm
  exact (off big pos (sub mu) be x).trans (off big pos (sub mv) be y).symm

theorem pairSharp (big : d+1 < s.card) (pos : 0 < d) (T : Tree)
    (C : Family) (sub : C ⊆ tests s d) :
    tally s d C T ≤ (queries (base d) T : ℝ) + queries (base (d+1)) T + 1 ∧
    tally s d C T + score s emptyQ T ≤
      (queries (base d) T : ℝ) + queries (base (d+1)) T + 1 ∧
    (0 < depth T → tally s d C T ≤ (queries (base d) T : ℝ) + queries (base (d+1)) T) := by
  induction T generalizing C with
  | leaf a =>
    simp only [queries,Nat.cast_zero,zero_add]
    have := atLeaf big pos sub a
    have nn : 0 ≤ score s emptyQ (.leaf a) := by unfold score; split <;> simp
    exact ⟨by linarith,this,fun h => (Nat.lt_irrefl 0 h).elim⟩
  | ask a l t il it =>
    have ub : score s emptyQ (.ask a l t) ≤ 1 := by unfold score; split <;> simp
    suffices h : tally s d C (.ask a l t) ≤
        (queries (base d) (.ask a l t) : ℝ) + queries (base (d+1)) (.ask a l t) by
      exact ⟨by linarith,by linarith,fun _ => h⟩
    have ss (b : Prop) : branch s d C a b ⊆ tests s d := (filter_subset _ _).trans sub
    rw [fork,queries,queries]
    by_cases ha : a.card = d+1
    · obtain ⟨hl,ht⟩ := splitSparse big pos sub ha
      have x := single big pos _ l _ (ss True) hl
      have y := single big pos _ t _ (ss False) ht
      rw [if_neg (by unfold base; omega),if_pos (by unfold base; omega)]
      push_cast
      linarith
    have sp := fun u (m : u ∈ C) v (n : v ∈ C)
      (x : ¬(refQ s d u a ↔ base d a)) (y : ¬(refQ s d v a ↔ base d a)) =>
        (off big pos (sub m) ha x).trans (off big pos (sub n) ha y).symm
    by_cases ok : base d a
    · have h : base (d+1) a := by unfold base at ok ⊢; omega
      rw [if_pos ok,if_pos h]
      have x := (il _ (ss True)).1
      have y := one (s := s) (d := d) _ t (opposite a False (by simp [ok]) sp)
      push_cast
      linarith
    have h : ¬base (d+1) a := by unfold base at ok ⊢; omega
    rw [if_neg ok,if_neg h]
    have x := (it _ (ss False)).1
    have y := one (s := s) (d := d) _ l (opposite a True (by simp [ok]) sp)
    push_cast
    linarith

theorem pair (big : d+1 < s.card) (pos : 0 < d) (T : Tree)
    (C : Family) (sub : C ⊆ tests s d) :
    tally s d C T ≤ (queries (base d) T : ℝ) + queries (base (d+1)) T + 1 ∧
    tally s d C T + score s emptyQ T ≤
      (queries (base d) T : ℝ) + queries (base (d+1)) T + 1 := by
  have h := pairSharp big pos T C sub
  exact ⟨h.1,h.2.1⟩

theorem sizeTests (odd : s.card = 2*d+1) (pos : 0 < d) :
    (tests s d).card = 2*s.card.choose d+2 := by
  have eq : s.card.choose (d+1) = s.card.choose d := by
    conv_lhs => rw [← Nat.choose_symm (show d+1 ≤ s.card by omega)]
    rw [show s.card-(d+1) = d by omega]
  have dis : Disjoint (s.powersetCard d) (s.powersetCard (d+1)) := by
    apply disjoint_left.mpr
    intro a h g
    have := (mem_powersetCard.mp h).2
    have := (mem_powersetCard.mp g).2
    omega
  unfold tests
  rw [card_insert_of_not_mem,card_insert_of_not_mem,card_union_of_disjoint dis,
    card_powersetCard,card_powersetCard,eq]
  · omega
  · simp only [mem_union,mem_powersetCard]; omega
  simp only [mem_insert,mem_union,mem_powersetCard,card_empty]
  have ne : (∅ : Panel) ≠ s := fun e => by subst s; simp at odd
  simp [ne,pos.ne]

theorem lower (odd : s.card = 2*d+1) (pos : 0 < d) (rank : d+1 ≤ r)
    (p c : ℝ) (h : Expected s r p c) :
    ((s.card.choose d : ℝ)+3/2)*p-1/2 ≤ c := by
  obtain ⟨n,T,w,_,nonneg,unit,good,cost⟩ := h
  have a := sum_le_sum (s := tests s d) fun u m => good _ (validQ rank m)
  rw [sum_comm (s := tests s d),sum_const,nsmul_eq_mul,sizeTests odd pos] at a
  push_cast at a
  have e := good emptyQ (emptyValid s r)
  have b := sum_le_sum (s := (univ : Finset (Fin n))) fun i _ =>
    mul_le_mul_of_nonneg_left (pair (by omega : d+1 < s.card) pos (T i)
      (tests s d) (Finset.Subset.refl _)).2 (nonneg i)
  simp only [tally,mul_add,mul_one,mul_sum,sum_add_distrib,unit] at b
  linarith [cost _ (baseValid s (by omega : d ≤ r)),cost _ (baseValid s rank)]
end
end VSA.Odd
#print axioms VSA.Odd.pair
#print axioms VSA.Odd.lower

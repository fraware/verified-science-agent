import RootSplit
import Scan

namespace VSA.Breakpoint
open VSA.Adaptive VSA.Width VSA.Mix VSA.Thin VSA.Risk VSA.Odd VSA.Outcomes VSA.Promises Finset
noncomputable section
open Classical
variable {s : Panel} {d r : ℕ}

def Early (s : Panel) (d : ℕ) (q : Oracle) :=
  ∃ x : Panel, 0 < x.card ∧ x.card < d ∧ ∀ a, Solves s q a → a = some x

theorem accepts {u x : Panel} (hu : u ∈ tests s d) (lt : x.card < d) :
    refQ s d u x := by
  by_cases z : u = ∅
  · simp [refQ,z,base]; omega
  by_cases e : u = s
  · rw [refQ,if_neg z,e]; split <;> simp [alt]
  have size := (((testCases hu).resolve_left z).resolve_left e).2
  have ne : x ≠ u := by intro h; subst x; omega
  rw [refQ,if_neg z]
  split <;> rw [alt,if_neg e] <;> exact ⟨by unfold base; omega,ne⟩

theorem defect {x : Panel} (m : x ∈ s.powersetCard (d-1)) (pos : 2 ≤ d)
    (big : d < s.card) : Early s d (alt s (d-1) x) := by
  obtain ⟨sub,sz⟩ := mem_powersetCard.mp m
  have ne : x ≠ s := by intro e; subst x; omega
  refine ⟨x,by omega,by omega,?_⟩
  rw [alt,if_neg ne]
  rintro (_|a) h
  · exact (not_le.mpr (show d-1 < s.card by omega) h.1).elim
  have le : a.card ≤ d-1 := le_of_not_gt fun g =>
    (h.2.2 x sub (by omega)).2 rfl
  exact congrArg some (of_not_not fun n => h.2.1 ⟨le,n⟩)

/-- One extra winning reference removes the free last guess. -/
theorem extra (pos : 2 ≤ d) (big : d < s.card) (T : Tree)
    (all : ∀ x ∈ s.powersetCard (d-1), Solves s (alt s (d-1) x) (play (alt s (d-1) x) T))
    {C : Family} (sub : C ⊆ tests s d) (hit : 0 < tally s d C T) :
    s.card.choose (d-1) ≤ queries (base (d-1)) T := by
  let q := base (d-1)
  let f := fun a : Panel => if a.card ≤ d-1 then a else (play q T).getD s
  have inc : s.powersetCard (d-1) ⊆ (path q T).image f := by
    intro x m
    by_contra miss
    have neq (a) (ha : a ∈ path q T) : f a ≠ x := fun e => miss (mem_image.mpr ⟨a,ha,e⟩)
    have sz := (mem_powersetCard.mp m).2
    have ne : x ≠ s := by intro e; subst x; omega
    have run : play q T = play (alt s (d-1) x) T := by
      apply indistinguishable
      intro a ha
      rw [alt,if_neg ne]
      exact ⟨fun h => ⟨h,by simpa [f,show a.card ≤ d-1 from h] using neq a ha⟩,And.left⟩
    have out : play q T = some x := by
      rw [run]
      obtain ⟨y,_,_,ans⟩ := defect m pos big
      have g := all x m
      have e := ans _ g
      rw [e,alt,if_neg ne] at g
      have le : y.card ≤ d-1 := le_of_not_gt fun gt => (g.2.2 x (mem_powersetCard.mp m).1
        (by omega)).2 rfl
      exact e.trans (congrArg some (of_not_not fun n => g.2.1 ⟨le,n⟩))
    have low (a) (ha : a ∈ path q T) : a.card ≤ d-1 := by
      by_contra h
      exact neq a ha (by simp [f,h,out])
    have zero : tally s d C T = 0 := by
      apply sum_eq_zero
      intro u hu
      have same : play q T = play (refQ s d u) T :=
        indistinguishable _ _ _ (fun a ha =>
          iff_of_true (low a ha) (accepts (sub hu) (by have := low a ha; omega)))
      have ok := accepts (sub hu) (show x.card < d by omega)
      have bad : ¬Solves s (refQ s d u) (some x) := fun h => h.2.1 ok
      simp only [score,← same,out,if_neg bad]
    exact (ne_of_gt hit) zero
  rw [← card_powersetCard]
  exact (card_le_card inc).trans (card_image_le.trans (charges q T).1)

def Exact (s : Panel) (d : ℕ) (T : Tree) :=
  tally s d (tests s d) T + score s emptyQ T =
    (queries (base d) T : ℝ) + queries (base (d+1)) T + 1

def Useful (s : Panel) (d r : ℕ) (T : Tree) :=
  ∀ q, Valid s r q → Early s d q → Solves s q (play q T)

theorem hiddenHit {x : Panel} (pos : 2 ≤ d) (rank : d+1 ≤ r)
    (xs : x ⊆ s) (sz : x.card = 1) {T : Tree} (h : Useful s d r T) :
    play (hidden x) T = some x := by
  have m : some x ∈ pool s r := (someMem x).mpr ⟨xs,by omega⟩
  obtain ⟨v,u⟩ := uniqueSpec _ m
  exact u _ (h _ v ⟨x,by omega,by omega,u⟩)

set_option maxHeartbeats 1500000 in
theorem paid (odd : s.card = 2*d+1) (pos : 2 ≤ d) (rank : d+1 ≤ r)
    {a : Panel} {l t : Tree} (leg : legal s (.ask a l t))
    (tight : Exact s d (.ask a l t)) (useful : Useful s d r (.ask a l t)) :
    s.card.choose (d-1)+2 ≤ queries (base (d-1)) (.ask a l t) := by
  have big : d+1 < s.card := by omega
  have pd : 0 < d := by omega
  have sub := Finset.Subset.refl (tests s d)
  have ss (b : Prop) : branch s d (tests s d) a b ⊆ tests s d := filter_subset _ _
  have tight' := (pairSharp big pd (.ask a l t) _ sub).2.2
    (by rw [depth]; omega)
  have ub : score s emptyQ (.ask a l t) ≤ 1 := by unfold score; split <;> simp
  unfold Exact at tight
  have eq : tally s d (tests s d) (.ask a l t) =
      (queries (base d) (.ask a l t) : ℝ) + queries (base (d+1)) (.ask a l t) := by linarith
  rw [fork,queries,queries] at eq
  have size : a.card = d+1 := by
    by_contra no
    have sp := fun u (m : u ∈ tests s d) v (n : v ∈ tests s d)
      (x : ¬(refQ s d u a ↔ base d a)) (y : ¬(refQ s d v a ↔ base d a)) =>
        (off big pd m no x).trans (off big pd n no y).symm
    by_cases ok : base d a
    · have h : base (d+1) a := Nat.le.step ok
      rw [if_pos ok,if_pos h] at eq
      push_cast at eq
      have small := one (s := s) (d := d) _ t (opposite a False (by simp [ok]) sp)
      cases l with
      | ask x y z =>
        have := (pairSharp big pd (.ask x y z) _ (ss True)).2.2 (by rw [depth]; omega)
        linarith
      | leaf o =>
        have cnt : 1 < (s \ a).card := by
          rw [card_sdiff leg.1]; unfold base at ok; omega
        obtain ⟨x,m,y,n,ne⟩ := one_lt_card.mp cnt
        have out (i : ℕ) (mi : i ∈ s \ a) : o = some ({i} : Panel) := by
          obtain ⟨ins,na⟩ := mem_sdiff.mp mi
          have g := hiddenHit pos rank (singleton_subset_iff.mpr ins) (card_singleton _) useful
          have p : hidden {i} a := fun e => na (singleton_subset_iff.mp e)
          simpa only [play,if_pos p] using g
        exact ne (by simpa using (out x m).symm.trans (out y n))
    have h : ¬base (d+1) a := by unfold base at ok ⊢; omega
    rw [if_neg ok,if_neg h] at eq
    push_cast at eq
    have small := one (s := s) (d := d) _ l (opposite a True (by simp [ok]) sp)
    cases t with
    | ask x y z =>
      have := (pairSharp big pd (.ask x y z) _ (ss False)).2.2 (by rw [depth]; omega)
      linarith
    | leaf o =>
      obtain ⟨x,m,y,n,ne⟩ := one_lt_card.mp (show 1 < a.card by unfold base at ok; omega)
      have out (i : ℕ) (mi : i ∈ a) : o = some ({i} : Panel) := by
        have g := hiddenHit pos rank (singleton_subset_iff.mpr (leg.1 mi)) (card_singleton _) useful
        have p : ¬hidden {i} a := fun e => e (singleton_subset_iff.mpr mi)
        simpa only [play,if_neg p] using g
      exact ne (by simpa using (out x m).symm.trans (out y n))
  have neg : ¬base d a := by unfold base; omega
  have yes : base (d+1) a := by unfold base; omega
  have small : ¬base (d-1) a := by unfold base; omega
  rw [if_neg neg,if_pos yes] at eq
  push_cast at eq
  obtain ⟨hl,ht⟩ := splitSparse big pd sub size
  have left := single big pd _ l _ (ss True) hl
  have sat : tally s d (branch s d (tests s d) a False) t =
      (queries (base d) t : ℝ)+1 := by
    linarith [single big pd _ t _ (ss False) ht]
  have all (x) (m : x ∈ s.powersetCard (d-1)) :
      Solves s (alt s (d-1) x) (play (alt s (d-1) x) t) := by
    have ne : x ≠ s := by intro e; subst x; have := (mem_powersetCard.mp m).2; omega
    have g := useful (alt s (d-1) x) (altValid (by omega : d-1 ≤ r)
      (mem_insert_of_mem m)) (defect m pos (by omega))
    have no : ¬alt s (d-1) x a := by rw [alt,if_neg ne]; exact fun h => small h.1
    rwa [play,if_neg no] at g
  rw [queries,if_neg small]
  cases t with
  | leaf o =>
    obtain ⟨x,xs,xc⟩ := exists_subset_card_eq (show d-1 ≤ s.card by omega)
    have hx : x ∈ s.powersetCard (d-1) := mem_powersetCard.mpr ⟨xs,xc⟩
    obtain ⟨y,yp,yl,ans⟩ := defect hx pos (by omega)
    have e : o = some y := ans _ (all _ hx)
    have z : tally s d (branch s d (tests s d) a False) (.leaf o) = 0 := by
      apply sum_eq_zero
      intro u hu
      have no : ¬Solves s (refQ s d u) (some y) :=
        fun g => g.2.1 (accepts (ss False hu) yl)
      simp [score,play,e,no]
    rw [queries] at sat
    norm_num at sat
    linarith
  | ask b u v =>
    let C := branch s d (tests s d) a False
    have sub' (z : Prop) : branch s d C b z ⊆ tests s d := (filter_subset _ _).trans (ss False)
    have sp' (z : Prop) : Sparse s d (branch s d C b z) (base d) :=
      fun x i m j n => ht x i (mem_filter.mp m).1 j (mem_filter.mp n).1
    rw [fork,queries] at sat
    have hit : 0 < tally s d (branch s d C b False) v := by
      by_cases good : base d b
      · rw [if_pos good] at sat
        push_cast at sat
        have h := single big pd _ u _ (sub' True) (sp' True)
        unfold C at h ⊢
        linarith
      rw [if_neg good] at sat
      push_cast at sat
      have h := one (s := s) (d := d) (branch s d C b True) u (opposite b True (by simp [good]) (ht b))
      have nn : (0 : ℝ) ≤ queries (base d) v := Nat.cast_nonneg _
      unfold C at h ⊢
      linarith
    have nb : ¬base (d-1) b := by
      intro h
      have z : branch s d C b False = ∅ := by
        by_contra ne
        obtain ⟨i,mi⟩ := nonempty_iff_ne_empty.mpr ne
        exact (branchMem mi).2.mp (accepts (sub' False mi)
          (by unfold base at h; omega))
      rw [z,tally,sum_empty] at hit
      exact lt_irrefl _ hit
    have av (x) (m : x ∈ s.powersetCard (d-1)) :
        Solves s (alt s (d-1) x) (play (alt s (d-1) x) v) := by
      have ne : x ≠ s := by intro e; subst x; have := (mem_powersetCard.mp m).2; omega
      have no : ¬alt s (d-1) x b := by rw [alt,if_neg ne]; exact fun h => nb h.1
      simpa only [play,if_neg no] using all x m
    rw [queries,if_neg nb]
    exact Nat.succ_le_succ (Nat.succ_le_succ (extra pos (by omega) v av (sub' False) hit))

theorem pin {n : ℕ} (w f g : Fin n → ℝ) (nn : ∀ i, 0 ≤ w i)
    (le : ∀ i, 0 < w i → f i ≤ g i)
    (back : (∑ i, w i * g i) ≤ ∑ i, w i * f i)
    (i : Fin n) (hi : 0 < w i) : f i = g i := by
  have nonneg (j : Fin n) (_ : j ∈ univ) : 0 ≤ w j * (g j - f j) := by
    rcases (nn j).eq_or_lt with e|h
    · simp [← e]
    exact mul_nonneg h.le (sub_nonneg.mpr (le j h))
  have b := single_le_sum nonneg (mem_univ i)
  simp only [mul_sub,sum_sub_distrib] at b
  apply le_antisymm (le i hi)
  apply le_of_mul_le_mul_left _ hi
  linarith

theorem leafLoss {q : Oracle} (early : Early s d q) (a : Option Panel)
    (eq : Exact s d (.leaf a)) : score s q (.leaf a) = 0 := by
  obtain ⟨x,xp,xl,ans⟩ := early
  by_cases ok : Solves s q a
  · have e := ans a ok
    have z : tally s d (tests s d) (.leaf a) = 0 := by
      apply sum_eq_zero
      intro u hu
      have no : ¬Solves s (refQ s d u) (some x) := fun h => h.2.1 (accepts hu xl)
      simp [score,play,e,no]
    have bad : ¬Solves s emptyQ (some x) := fun h => h.2.2 ∅ (empty_subset _) (by simpa using xp)
    unfold Exact at eq
    rw [z,e] at eq
    simp [score,play,bad,queries] at eq
  simp [score,play,ok]

theorem emptyHit (big : d+1 < s.card) (pos : 0 < d)
    {a : Panel} {l t : Tree} (eq : Exact s d (.ask a l t)) :
    score s emptyQ (.ask a l t) = 1 := by
  have h := (pairSharp big pos (.ask a l t) (tests s d) (Finset.Subset.refl _)).2.2
    (by rw [depth]; omega)
  have ub : score s emptyQ (.ask a l t) ≤ 1 := by unfold score; split <;> simp
  unfold Exact at eq
  linarith

set_option maxHeartbeats 2400000 in
theorem necessary (odd : s.card = 2*d+1) (pos : 2 ≤ d) (rank : d+1 ≤ r)
    (p : ℝ) (h : Expected s r p (((s.card.choose d : ℝ)+3/2)*p-1/2)) :
    ((s.card.choose (d-1) : ℝ)+2)*p ≤ ((s.card.choose d : ℝ)+3/2)*p-1/2 := by
  obtain ⟨n,T,w,legalT,nn,unit,good,cost⟩ := h
  let A := fun i => tally s d (tests s d) (T i)
  let E := fun i => score s emptyQ (T i)
  let B := fun i => (queries (base d) (T i) : ℝ)
  let D := fun i => (queries (base (d+1)) (T i) : ℝ)
  have big : d+1 < s.card := by omega
  have pd : 0 < d := by omega
  have a := sum_le_sum (s := tests s d) fun u m => good _ (validQ rank m)
  rw [sum_comm (s := tests s d),sum_const,nsmul_eq_mul,sizeTests odd pd] at a
  push_cast at a
  simp only [← mul_sum] at a
  change (2*(s.card.choose d : ℝ)+2)*p ≤ ∑ i, w i * A i at a
  have e : p ≤ ∑ i, w i * E i := good _ (emptyValid s r)
  have b := cost _ (baseValid s (by omega : d ≤ r))
  have c := cost _ (baseValid s rank)
  change (∑ i, w i * B i) ≤ _ at b
  change (∑ i, w i * D i) ≤ _ at c
  have per (i : Fin n) : A i + E i ≤ B i + D i + 1 :=
    (pair big pd (T i) _ (Finset.Subset.refl _)).2
  have total := sum_le_sum (s := (univ : Finset (Fin n))) fun i _ =>
    mul_le_mul_of_nonneg_left (per i) (nn i)
  simp only [mul_add,mul_one,sum_add_distrib,unit] at total
  have upper : (∑ i, w i * E i) ≤ p := by linarith
  have tight (i : Fin n) (hi : 0 < w i) : Exact s d (T i) := by
    apply pin w (fun j => A j + E j) (fun j => B j + D j + 1) nn (fun j _ => per j) _ i hi
    simp only [mul_add,mul_one,sum_add_distrib,unit]
    linarith
  have sync (q : Oracle) (v : Valid s r q) (early : Early s d q) (i : Fin n) (hi : 0 < w i) :
      score s q (T i) = E i := by
    refine pin w (fun j => score s q (T j)) E nn ?_ (upper.trans (good q v)) i hi
    intro j hj
    have ex := tight j hj
    change score s q (T j) ≤ score s emptyQ (T j)
    cases ht : T j with
    | leaf a =>
      rw [ht] at ex
      rw [leafLoss early a ex]
      unfold score
      split <;> simp
    | ask x l t =>
      rw [ht] at ex
      rw [emptyHit big pd ex]
      unfold score
      split <;> simp
  obtain ⟨x,xs,xc⟩ := exists_subset_card_eq (show d-1 ≤ s.card by omega)
  have mx : x ∈ s.powersetCard (d-1) := mem_powersetCard.mpr ⟨xs,xc⟩
  let R := alt s (d-1) x
  have vr : Valid s r R := altValid (by omega : d-1 ≤ r) (mem_insert_of_mem mx)
  have er : Early s d R := defect mx pos (by omega)
  let K := (s.card.choose (d-1) : ℝ)+2
  have each (i : Fin n) : K * (w i * score s R (T i)) ≤
      w i * (queries (base (d-1)) (T i) : ℝ) := by
    rcases (nn i).eq_or_lt with zero|hi
    · simp [← zero]
    have ex := tight i hi
    have ok := legalT i
    have agree (q : Oracle) (v : Valid s r q) (early : Early s d q) :=
      sync q v early i hi
    unfold E at agree
    cases ht : T i with
    | leaf a =>
      rw [ht] at ex
      simp [leafLoss er a ex,queries]
    | ask y l t =>
      rw [ht] at ex ok
      have hit (q : Oracle) (v : Valid s r q) (early : Early s d q) :
          score s q (.ask y l t) = 1 := by
        have g := agree q v early
        rw [ht,emptyHit big pd ex] at g
        exact g
      have u : Useful s d r (.ask y l t) := by
        intro q v early
        have g := hit q v early
        unfold score at g
        split at g
        · assumption
        norm_num at g
      rw [hit R vr er,mul_one,mul_comm K]
      apply mul_le_mul_of_nonneg_left _ hi.le
      unfold K
      exact_mod_cast paid odd pos rank ok ex u
  have z := sum_le_sum (s := (univ : Finset (Fin n))) fun i _ => each i
  rw [← mul_sum] at z
  exact (mul_le_mul_of_nonneg_left (good R vr)
    (show 0 ≤ K by unfold K; exact add_nonneg (Nat.cast_nonneg _) (by norm_num))).trans
      (z.trans (cost _ (baseValid s (by omega : d-1 ≤ r))))

end
end VSA.Breakpoint
#print axioms VSA.Breakpoint.extra
#print axioms VSA.Breakpoint.paid
#print axioms VSA.Breakpoint.necessary

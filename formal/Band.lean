import RootSplit
import Retain

namespace VSA.Band
open VSA.Adaptive VSA.Width VSA.Mix VSA.Thin VSA.Risk VSA.Middle VSA.Odd Finset
noncomputable section
open Classical
variable {s : Panel} {j d r k : ℕ}

def layer (s : Panel) (j : ℕ) (T : Tree) :=
  ∑ x ∈ s.powersetCard j, score s (alt s j x) T

def topQ : Oracle := fun _ => True

theorem limits (s : Panel) (q : Oracle) (T : Tree) :
    0 ≤ score s q T ∧ score s q T ≤ 1 := by unfold score; split <;> norm_num

theorem nonneg (s : Panel) (j : ℕ) (T : Tree) : 0 ≤ layer s j T :=
  sum_nonneg fun _ _ => (limits _ _ _).1

theorem ans {x : Panel} (big : j < s.card) (m : x ∈ s.powersetCard j)
    {o : Option Panel} (sol : Solves s (alt s j x) o) : o = some x := by
  obtain ⟨sub,sz⟩ := mem_powersetCard.mp m
  have ne : x ≠ s := by intro e; subst x; omega
  rw [alt,if_neg ne] at sol
  cases o with
  | none => exact (not_le.mpr big sol.1).elim
  | some a =>
    have le : a.card ≤ j := le_of_not_gt fun h => (sol.2.2 x sub (by omega)).2 rfl
    exact congrArg some (of_not_not fun n => sol.2.1 ⟨le,n⟩)

theorem left {a : Panel} (big : j < s.card) (small : a.card < j) (l t : Tree) :
    layer s j (.ask a l t) = layer s j l := by
  apply sum_congr rfl
  intro x m
  have sz := (mem_powersetCard.mp m).2
  have pass : alt s j x a := by
    rw [alt,if_neg (show x ≠ s by intro e; subst x; omega)]
    exact ⟨small.le,by intro e; subst x; omega⟩
  simp only [score,play,if_pos pass]

theorem right {a : Panel} (big : j < s.card) (large : j < a.card) (l t : Tree) :
    layer s j (.ask a l t) = layer s j t := by
  apply sum_congr rfl
  intro x m
  have sz := (mem_powersetCard.mp m).2
  have fail : ¬alt s j x a := by
    rw [alt,if_neg (show x ≠ s by intro e; subst x; omega)]
    exact fun h => not_le.mpr large h.1
  simp only [score,play,if_neg fail]

theorem cut {a : Panel} (big : j < s.card) (eq : a.card = j) (sub : a ⊆ s) (l t : Tree) :
    layer s j (.ask a l t) ≤ layer s j l + score s (alt s j a) t := by
  have m : a ∈ s.powersetCard j := mem_powersetCard.mpr ⟨sub,eq⟩
  unfold layer
  rw [← sum_erase_add _ _ m,← sum_erase_add _ (fun x => score s (alt s j x) l) m]
  have no : ¬alt s j a a := by
    rw [alt,if_neg (show a ≠ s by intro e; subst a; omega)]
    exact fun h => h.2 rfl
  have same : score s (alt s j a) (.ask a l t) = score s (alt s j a) t := by
    simp only [score,play,if_neg no]
  rw [same]
  apply add_le_add _ le_rfl
  apply le_add_of_le_of_nonneg _ (limits _ _ _).1
  apply sum_le_sum
  intro x mx
  have sz := (mem_powersetCard.mp (mem_of_mem_erase mx)).2
  have pass : alt s j x a := by
    rw [alt,if_neg (show x ≠ s by intro e; subst x; omega)]
    exact ⟨eq.le,Ne.symm (mem_erase.mp mx).1⟩
  simp only [score,play,if_pos pass]
  exact le_rfl

theorem single (big : j < s.card) (q : Oracle) (safe : Safe s j q)
    (T : Tree) (leg : legal s T) (cap : depth T ≤ k) :
    layer s j T + score s q T ≤ (k : ℝ)+1 := by
  induction T generalizing k with
  | leaf o =>
    let F := (s.powersetCard j).filter fun x => Solves s (alt s j x) o
    have only (x) (m : x ∈ F) := ans big (mem_filter.mp m).1 (mem_filter.mp m).2
    have bound : F.card ≤ 1 := card_le_one.mpr fun x m y n =>
      Option.some.inj ((only x m).symm.trans (only y n))
    have cnt : layer s j (.leaf o) = (F.card : ℝ) := by
      unfold layer score F
      simp only [play,← sum_filter]
      simp
    rw [cnt]
    have nn : (0 : ℝ) ≤ k := Nat.cast_nonneg _
    by_cases h : Solves s q o
    · have z : F = ∅ := by
        by_contra ne
        obtain ⟨x,m⟩ := nonempty_iff_ne_empty.mpr ne
        obtain ⟨sub,sz⟩ := mem_powersetCard.mp (mem_filter.mp m).1
        rw [only x m] at h
        exact h.2.1 (safe x sub sz.le)
      rw [z,card_empty,Nat.cast_zero]
      linarith [(limits s q (.leaf o)).2]
    have no : score s q (.leaf o) = 0 := by simp [score,play,h]
    have le : (F.card : ℝ) ≤ 1 := by exact_mod_cast bound
    linarith
  | ask a l t il it =>
    obtain ⟨sub,ll,lt⟩ := leg
    rw [depth] at cap
    cases k with
    | zero => omega
    | succ k =>
      have u := il ll (show depth l ≤ k by omega)
      have v := it lt (show depth t ≤ k by omega)
      push_cast
      rcases lt_trichotomy a.card j with less|eq|more
      · rw [left big less]
        have e : score s q (.ask a l t) = score s q l := by
          simp only [score,play,if_pos (safe a sub less.le)]
        linarith
      · have e : score s q (.ask a l t) = score s q l := by
          simp only [score,play,if_pos (safe a sub eq.le)]
        linarith [cut big eq sub l t,(limits s (alt s j a) t).2]
      rw [right big more]
      linarith [(limits s q t).1,(limits s q (.ask a l t)).2]

theorem pure (big : j < s.card) (T : Tree) (leg : legal s T) (cap : depth T ≤ k) :
    layer s j T + score s topQ T ≤ (k : ℝ)+1 :=
  single big topQ (fun _ _ _ => trivial) T leg cap

theorem triple (big : j < s.card) (T : Tree) (cap : depth T ≤ k) :
    layer s j T + score s (base j) T + score s topQ T ≤ (k : ℝ)+1 := by
  have a := VSA.Mix.charge big T
  have out : s ∉ s.powersetCard j := by simp [mem_powersetCard,big.ne']
  have eq : alt s j s = topQ := by unfold topQ; rw [alt,if_pos rfl]
  rw [indices,sum_insert out,eq] at a
  have h : ((path (base j) T).card : ℝ) ≤ k := by
    exact_mod_cast (charges (base j) T).1.trans ((charges (base j) T).2.trans cap)
  unfold layer
  linarith

def high (s : Panel) (j : ℕ) (L : ℝ) (T : Tree) :=
  L * layer s j T + layer s (j+1) T + (L-1)*score s (base j) T + score s (base (j+1)) T + score s topQ T

theorem leaf (big : j+1 < s.card) {L : ℝ} (one : 1 ≤ L) (o : Option Panel) :
    high s j L (.leaf o) ≤ L := by
  have a := single (by omega : j < s.card) (base j) (fun _ _ h => h) (.leaf o)
    trivial (le_refl 0)
  have b := triple big (.leaf o) (le_refl 0)
  rw [Nat.cast_zero] at a b
  unfold high
  by_cases small : ∃ x : Panel, o = some x ∧ x.card = j
  · obtain ⟨x,rfl,sz⟩ := small
    have z : layer s (j+1) (.leaf (some x)) = 0 := by
      apply sum_eq_zero
      intro y m
      have no : ¬Solves s (alt s (j+1) y) (some x) := by
        intro h
        have eq := Option.some.inj (ans big m h)
        have := (mem_powersetCard.mp m).2
        subst y
        omega
      simp [score,play,no]
    have f : score s topQ (.leaf (some x)) = 0 := by
      have no : ¬Solves s topQ (some x) := fun h => h.2.1 trivial
      simp [score,play,no]
    have extra : score s (base (j+1)) (.leaf (some x)) = 0 := by
      have no : ¬Solves s (base (j+1)) (some x) := fun h =>
        h.2.1 (by unfold base; omega)
      simp [score,play,no]
    rw [z,f,extra]
    linarith [mul_le_mul_of_nonneg_left a (show 0 ≤ L by linarith),
      (limits s (base j) (.leaf (some x))).1]
  have z : layer s j (.leaf o) = 0 := by
    apply sum_eq_zero
    intro x m
    have no : ¬Solves s (alt s j x) o := fun h =>
      small ⟨x,ans (by omega) m h,(mem_powersetCard.mp m).2⟩
    simp [score,play,no]
  rw [z]
  linarith [mul_le_mul_of_nonneg_left (limits s (base j) (.leaf o)).2 (sub_nonneg.mpr one)]

theorem altSafe (s : Panel) (a : Panel) (eq : a.card = j+1) : Safe s j (alt s (j+1) a) := by
  intro b _ le
  unfold alt
  split
  · trivial
  exact ⟨le.step,by intro e; subst b; omega⟩

set_option maxHeartbeats 1400000 in
theorem highBound (big : j+1 < s.card) {L : ℝ} (one : 1 ≤ L)
    (room : (k : ℝ) ≤ L) (T : Tree) (leg : legal s T) (cap : depth T ≤ k) :
    high s j L T ≤ ((k : ℝ)+1)*L := by
  have nn : 0 ≤ L := by linarith
  induction T generalizing k with
  | leaf o =>
    linarith [leaf big one o,mul_nonneg (Nat.cast_nonneg k : (0 : ℝ) ≤ k) nn]
  | ask a l t il it =>
    obtain ⟨sub,ll,lt⟩ := leg
    rw [depth] at cap
    cases k with
    | zero => omega
    | succ k =>
      have dl : depth l ≤ k := by omega
      have dt : depth t ≤ k := by omega
      push_cast at room ⊢
      have h := il (show (k : ℝ) ≤ L by linarith) ll dl
      have v := it (show (k : ℝ) ≤ L by linarith) lt dt
      have e : score s topQ (.ask a l t) = score s topQ l := by simp [score,play,topQ]
      unfold high at h v ⊢
      rw [e]
      by_cases ok : a.card ≤ j
      · have g : score s (base j) (.ask a l t) = score s (base j) l := by
          simp only [score,play,if_pos (show base j a from ok)]
        have extra : score s (base (j+1)) (.ask a l t) = score s (base (j+1)) l := by
          simp only [score,play,if_pos (show base (j+1) a from ok.step)]
        rw [g,extra,left big (by omega)]
        rcases ok.eq_or_lt with eq|less
        · have u := cut (show j < s.card by omega) eq sub l t
          linarith [mul_le_mul_of_nonneg_left u nn,
            mul_le_mul_of_nonneg_left (limits s (alt s j a) t).2 nn]
        rw [left (show j < s.card by omega) less]
        linarith
      have g : score s (base j) (.ask a l t) = score s (base j) t := by
        simp only [score,play,if_neg (show ¬base j a from ok)]
      rw [g,right (show j < s.card by omega) (by omega)]
      by_cases eq : a.card = j+1
      · have u := single (show j < s.card by omega) _ (altSafe s a eq) t lt dt
        have b := single (show j < s.card by omega) (base j) (fun _ _ h => h) t lt dt
        have extra : score s (base (j+1)) (.ask a l t) = score s (base (j+1)) l := by
          simp only [score,play,if_pos (show base (j+1) a from eq.le)]
        rw [extra]
        linarith [cut big eq sub l t,triple big l dl,u,
          mul_le_mul_of_nonneg_left b (sub_nonneg.mpr one)]
      have extra : score s (base (j+1)) (.ask a l t) = score s (base (j+1)) t := by
        simp only [score,play,if_neg (show ¬base (j+1) a by unfold base; omega)]
      rw [extra,right big (by omega)]
      linarith [(limits s topQ l).2,(limits s topQ t).1]

def full (s : Panel) (d : ℕ) (L : ℝ) (T : Tree) :=
  L * layer s d T + high s (d+1) L T

theorem leafFull (big : d+1+1 < s.card) {L : ℝ} (one : 1 ≤ L) (o : Option Panel) :
    full s d L (.leaf o) ≤ L := by
  unfold full
  by_cases small : ∃ x : Panel, o = some x ∧ x.card = d
  · obtain ⟨x,rfl,sz⟩ := small
    have z (j : ℕ) (lo : d < j) (hi : j < s.card) : layer s j (.leaf (some x)) = 0 := by
      apply sum_eq_zero
      intro y m
      have no : ¬Solves s (alt s j y) (some x) := by
        intro h
        have eq := Option.some.inj (ans hi m h)
        have := (mem_powersetCard.mp m).2
        subst y
        omega
      simp [score,play,no]
    have f (q : Oracle) (ok : q x) : score s q (.leaf (some x)) = 0 := by
      have no : ¬Solves s q (some x) := fun h => h.2.1 ok
      simp [score,play,no]
    unfold high
    rw [z (d+1) (by omega) (by omega),z (d+1+1) (by omega) big,
      f (base (d+1)) (by unfold base; omega),f (base (d+1+1)) (by unfold base; omega),f topQ trivial]
    have a := pure (show d < s.card by omega) (.leaf (some x)) trivial (le_refl 0)
    rw [f topQ trivial,Nat.cast_zero] at a
    linarith [mul_le_mul_of_nonneg_left a (show 0 ≤ L by linarith)]
  have z : layer s d (.leaf o) = 0 := by
    apply sum_eq_zero
    intro x m
    have no : ¬Solves s (alt s d x) o := fun h =>
      small ⟨x,ans (by omega) m h,(mem_powersetCard.mp m).2⟩
    simp [score,play,no]
  rw [z,mul_zero,zero_add]
  exact leaf big one o

set_option maxHeartbeats 2200000 in
theorem fullBound (big : d+1+1 < s.card) {L : ℝ} (one : 1 ≤ L)
    (room : (k : ℝ) ≤ L+1) (T : Tree) (leg : legal s T) (cap : depth T ≤ k) :
    full s d L T ≤ (2*(k : ℝ))*L ∨ (k = 0 ∧ full s d L T ≤ L) := by
  have nn : 0 ≤ L := by linarith
  have bd : d < s.card := by omega
  have bh : d+1 < s.card := by omega
  induction T generalizing k with
  | leaf o =>
    by_cases z : k = 0
    · exact Or.inr ⟨z,leafFull big one o⟩
    have le : (1 : ℝ) ≤ k := by exact_mod_cast (show 1 ≤ k by omega)
    exact Or.inl (by linarith [leafFull big one o,mul_le_mul_of_nonneg_right le nn])
  | ask a l t il it =>
    obtain ⟨sub,ll,lt⟩ := leg
    rw [depth] at cap
    cases k with
    | zero => omega
    | succ k =>
      left
      have dl : depth l ≤ k := by omega
      have dt : depth t ≤ k := by omega
      push_cast at room ⊢
      have h := il (show (k : ℝ) ≤ L+1 by linarith) ll dl
      have v := it (show (k : ℝ) ≤ L+1 by linarith) lt dt
      have e : score s topQ (.ask a l t) = score s topQ l := by simp [score,play,topQ]
      unfold full high at h v ⊢
      rw [e]
      by_cases ok : a.card ≤ d+1
      · have g : score s (base (d+1)) (.ask a l t) = score s (base (d+1)) l := by
          simp only [score,play,if_pos (show base (d+1) a from ok)]
        have extra : score s (base (d+1+1)) (.ask a l t) = score s (base (d+1+1)) l := by
          simp only [score,play,if_pos (show base (d+1+1) a from ok.step)]
        rw [g,extra,left big (by omega)]
        rcases ok.eq_or_lt with eq|less
        · rw [right bd (by omega)]
          have low := single bd _ (altSafe s a eq) t lt dt
          have up := highBound big one (show (k : ℝ) ≤ L by linarith) l ll dl
          unfold high at up
          linarith [mul_le_mul_of_nonneg_left low nn,
            mul_le_mul_of_nonneg_left (cut bh eq sub l t) nn]
        rw [left bh less]
        have cost : layer s d (.ask a l t) ≤ layer s d l + 1 := by
          rcases (show a.card ≤ d by omega).eq_or_lt with eq|sm
          · linarith [cut bd eq sub l t,(limits s (alt s d a) t).2]
          rw [left bd sm]
          linarith
        have u := mul_le_mul_of_nonneg_left cost nn
        rcases h with h|⟨z,h⟩
        · linarith
        subst k
        norm_num
        linarith
      have g : score s (base (d+1)) (.ask a l t) = score s (base (d+1)) t := by
        simp only [score,play,if_neg (show ¬base (d+1) a from ok)]
      rw [g,right bd (by omega),right bh (by omega)]
      have cost : layer s (d+1+1) (.ask a l t) + score s (base (d+1+1)) (.ask a l t) + score s topQ l ≤
          layer s (d+1+1) t + score s (base (d+1+1)) t + score s topQ t + ((k : ℝ)+1) := by
        by_cases eq : a.card = d+1+1
        · have u := cut big eq sub l t
          have m : a ∈ s.powersetCard (d+1+1) := mem_powersetCard.mpr ⟨sub,eq⟩
          have le : score s (alt s (d+1+1) a) t ≤ layer s (d+1+1) t :=
            single_le_sum (fun x _ => (limits s (alt s (d+1+1) x) t).1) m
          simp only [show score s (base (d+1+1)) (.ask a l t) = score s (base (d+1+1)) l by
            simp only [score,play,if_pos (show base (d+1+1) a from eq.le)]]
          linarith [triple big l dl,(limits s topQ t).1,(limits s (base (d+1+1)) t).1]
        have extra : score s (base (d+1+1)) (.ask a l t) = score s (base (d+1+1)) t := by
          simp only [score,play,if_neg (show ¬base (d+1+1) a by unfold base; omega)]
        rw [extra,right big (by omega)]
        linarith [(limits s topQ l).2,(limits s topQ t).1,(Nat.cast_nonneg k : (0 : ℝ) ≤ k)]
      rcases v with v|⟨z,v⟩
      · linarith
      subst k
      norm_num at cost ⊢
      linarith

set_option maxHeartbeats 2400000 in
theorem obstruction (odd : s.card = 2*d+1) (pos : 2 ≤ d) (rank : d+1+1 ≤ r)
    (hk : 2 ≤ k) (p : ℝ) (h : Capped s r k p) :
    (((2*(s.card.choose d : ℝ)+1)*((k : ℝ)-1)) + s.card.choose (d+1+1)+1)*p ≤
      2*(k : ℝ)*((k : ℝ)-1) := by
  obtain ⟨I,inst,T,w,ok,nn,unit,good⟩ := h
  let L := (k : ℝ)-1
  have one : 1 ≤ L := by
    have e : (2 : ℝ) ≤ k := by exact_mod_cast hk
    unfold L
    linarith
  have non : 0 ≤ L := by linarith
  have pay (j : ℕ) (le : j ≤ r) :
      (s.card.choose j : ℝ)*p ≤ ∑ i, w i * layer s j (T i) := by
    have a := sum_le_sum (s := s.powersetCard j) fun x m =>
      good (alt s j x) (altValid le (mem_insert_of_mem m))
    rw [sum_comm (s := s.powersetCard j),sum_const,nsmul_eq_mul,card_powersetCard] at a
    simp only [← mul_sum] at a
    exact a
  have per (i : I) : full s d L (T i) ≤ 2*(k : ℝ)*L :=
    (fullBound (d := d) (by omega) one (k := k) (by unfold L; linarith) (T i)
      (ok i).1 (ok i).2).resolve_right (fun g => by omega)
  have total := sum_le_sum (s := (univ : Finset I)) fun i _ =>
    mul_le_mul_of_nonneg_left (per i) (nn i)
  rw [← sum_mul,unit,one_mul] at total
  have comm (a x y : ℝ) : x * (a*y) = a * (x*y) := mul_left_comm _ _ _
  simp only [full,high,mul_add,sum_add_distrib,comm L,comm (L-1),← mul_sum] at total
  have a := pay (d+1) (by omega)
  rw [symmetry odd] at a
  have f := good topQ (show Valid s r topQ from
    ⟨fun _ _ _ _ => trivial,fun _ _ no => (no trivial).elim⟩)
  have g := good _ (baseValid s (by omega : d+1 ≤ r))
  change ((2*(s.card.choose d : ℝ)+1)*L + s.card.choose (d+1+1)+1)*p ≤ 2*(k : ℝ)*L
  linarith [mul_le_mul_of_nonneg_left a non,
    mul_le_mul_of_nonneg_left (pay d (by omega)) non,
    pay (d+1+1) rank,good _ (baseValid s rank),mul_le_mul_of_nonneg_left g (sub_nonneg.mpr one)]

end
end VSA.Band
#print axioms VSA.Band.fullBound
#print axioms VSA.Band.obstruction

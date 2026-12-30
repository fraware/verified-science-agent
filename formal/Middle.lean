import Thin
import Balance

namespace VSA.Middle
open VSA.Adaptive VSA.Width VSA.Mix VSA.Thin VSA.Risk Finset
noncomputable section
open Classical
variable {s : Panel} {w : World} {j r : ℕ}

/-- A live lower layer forces two spare middle panels. At the smallest
cardinalities, count the union of two distinct upper neighborhoods. -/
theorem twoSpare (v : Down w) (mid : 2*(j+1) ≤ s.card) (pos : 0 < j)
    (ne : (live s w j).Nonempty) :
    (live s w j).card + 2 ≤ (live s w (j+1)).card := by
  let D := live s w j
  let E := live s w (j+1)
  change D.card + 2 ≤ E.card
  have inc : D.card * (j+2) ≤ E.card * (j+1) := by
    apply card_mul_le_card_mul (· ⊆ ·)
    · exact fun a h => le_trans (by omega : j+2 ≤ s.card-j) (incidence v h)
    intro b hb
    have eq := (VSA.Width.mem.mp hb).2.1
    apply (card_le_card (below (show D ⊆ s.powersetCard j from filter_subset _ _) eq)).trans
    simp [eq]
  by_contra! h
  have small : D.card ≤ j+1 := by
    have := inc.trans (Nat.mul_le_mul_right (j+1) (show E.card ≤ D.card+1 by omega))
    simp only [Nat.mul_add,Nat.add_mul,Nat.mul_one,one_mul,Nat.mul_two] at this
    omega
  obtain ⟨a,ha⟩ := ne
  have high : j+2 ≤ E.card := (show j+2 ≤ s.card-j by omega).trans
    ((incidence v ha).trans (card_le_card (filter_subset _ _)))
  obtain ⟨b,hb,c,hc,bc⟩ := one_lt_card.mp (show 1 < D.card by omega)
  obtain ⟨bs,be,_⟩ := VSA.Width.mem.mp hb
  obtain ⟨cs,ce,_⟩ := VSA.Width.mem.mp hc
  obtain ⟨x,xb,xc⟩ := Set.not_subset.mp (show ¬(b : Set ℕ) ⊆ c from
    fun sub => bc (eq_of_subset_of_card_le sub (by omega)))
  obtain ⟨i,hi⟩ := card_pos.mp (show 0 < ((s \ c).erase x).card by
    rw [card_erase_of_mem (mem_sdiff.mpr ⟨bs xb,xc⟩),card_sdiff cs,ce]; omega)
  obtain ⟨ix,ic⟩ := mem_erase.mp hi
  obtain ⟨isub,nc⟩ := mem_sdiff.mp ic
  have m : insert i c ∈ E := up v hc (subset_insert _ _) (insert_subset isub cs)
    (by rw [card_insert_of_not_mem nc,ce])
  have lt : (E.bipartiteAbove (· ⊆ ·) b).card < E.card := by
    apply card_lt_card
    refine ⟨filter_subset _ _,fun rev => ?_⟩
    exact xc ((mem_insert.mp (((mem_bipartiteAbove _).mp (rev m)).2 xb)).resolve_left ix.symm)
  have bound : s.card-j ≤ (E.bipartiteAbove (· ⊆ ·) b).card := incidence v hb
  omega

/-- Omit x. If all other middle panels pass, use the continuation. -/
theorem skipWith (v : Down w) (mid : 2*j ≤ s.card)
    (reserve : ∀ z : World, (∀ p, z p → w p) → Down z → (live s z j).Nonempty →
      (live s z j).card + 2 ≤ (live s z (j+1)).card)
    (x : Panel) (n : ℕ) (cost : ((live s w (j+1)).erase x).card ≤ n)
    (finish : ∃ ans, ∀ p, w p → Safe s j p →
      (∀ a ∈ (s.powersetCard (j+1)).erase x, p a) → Solves s p ans) :
    Win s w n := by
  induction n generalizing w with
  | zero =>
    have empty := card_eq_zero.mp (Nat.eq_zero_of_le_zero cost)
    have lower : live s w j = ∅ := by
      by_contra no
      have := reserve w (fun _ h => h) v (nonempty_iff_ne_empty.mpr no)
      have := card_le_card (show live s w (j+1) ⊆ {x} from by
        intro a ha
        exact mem_singleton.mpr (by
          by_contra ne
          exact not_mem_empty a (empty ▸ mem_erase.mpr ⟨ne,ha⟩)))
      rw [card_singleton] at this
      omega
    obtain ⟨ans,g⟩ := finish
    apply done ans
    intro p hp
    apply g p hp (clear v (by omega) lower p hp)
    intro a ha
    obtain ⟨ne,m⟩ := mem_erase.mp ha
    obtain ⟨sa,sz⟩ := mem_powersetCard.mp m
    by_contra bad
    exact not_mem_empty a (empty ▸ mem_erase.mpr ⟨ne,VSA.Width.mem.mpr ⟨sa,sz,p,hp,bad⟩⟩)
  | succ n ih =>
    by_cases slack : ((live s w (j+1)).erase x).card ≤ n
    · exact grow (ih v reserve slack finish) (by omega) (fun _ h => h)
    obtain ⟨a,ha⟩ := card_pos.mp (show 0 < ((live s w (j+1)).erase x).card by omega)
    obtain ⟨_,m⟩ := mem_erase.mp ha
    obtain ⟨sa,sz,_⟩ := VSA.Width.mem.mp m
    apply query a sa
    · apply ih (fun p h => v p h.1) (fun z sub => reserve z (fun p h => (sub p h).1))
      · apply Nat.le_of_lt_succ
        apply lt_of_lt_of_le _ cost
        apply card_lt_card
        constructor
        · intro b hb
          obtain ⟨ne,l⟩ := mem_erase.mp hb
          obtain ⟨bs,be,p,h,bad⟩ := VSA.Width.mem.mp l
          exact mem_erase.mpr ⟨ne,VSA.Width.mem.mpr ⟨bs,be,p,h.1,bad⟩⟩
        intro rev
        obtain ⟨_,_,p,h,bad⟩ := VSA.Width.mem.mp (mem_of_mem_erase (rev ha))
        exact bad h.2
      obtain ⟨ans,g⟩ := finish
      exact ⟨ans,fun p h => g p h.1⟩
    apply descend j _ (fun p h => v p h.1) (by omega) (by omega) (Or.inl (by omega))
      _ (solved sa sz.le fun _ h => h.2)
    apply le_trans (b := (live s w j).card)
    · apply card_le_card
      intro b hb
      obtain ⟨bs,be,p,h,bad⟩ := VSA.Width.mem.mp hb
      exact VSA.Width.mem.mpr ⟨bs,be,p,h.1,bad⟩
    rcases (live s w j).eq_empty_or_nonempty with z|ne
    · simp [z]
    have := reserve w (fun _ h => h) v ne
    by_cases hit : x ∈ live s w (j+1)
    · rw [card_erase_of_mem hit] at cost; omega
    rw [erase_eq_of_not_mem hit] at cost
    omega


theorem skipOne (v : Down w) (mid : 2*(j+1) ≤ s.card) (pos : 0 < j)
    (x : Panel) (n : ℕ) (cost : ((live s w (j+1)).erase x).card ≤ n)
    (finish : ∃ ans, ∀ p, w p → Safe s j p →
      (∀ a ∈ (s.powersetCard (j+1)).erase x, p a) → Solves s p ans) :
    Win s w n := by
  exact skipWith v (by omega) (fun _ _ vz => twoSpare vz mid pos) x n cost finish

theorem afterYes {P : Panel} {h n : ℕ} (even : s.card = 2*h)
    (pos : 0 < h) (sub : P ⊆ s) (sz : P.card = h+1) (v : Down w)
    (pass : ∀ p, w p → p P) (cost : s.card.choose h ≤ n+1) : Win s w n := by
  obtain ⟨f,c⟩ := chains P h even.le pos s.card (by omega)
  have := outsideCount sub sz
  apply sweepBudget c (by omega) (by omega) pos n s.card (outside s P h) v pass _
    (by omega) 1 le_rfl (Or.inr (Or.inl even.ge)) (by omega)
    ⟨none,fun _ _ g => g _ (Finset.Subset.refl _) le_rfl⟩
  rintro a sa l u ⟨p,hp,bad⟩
  exact c.1 a sa (fun e => bad (v p hp _ _ e (pass p hp))) l u

/-- P is a first query whose positive branch already saves one unit. -/
def Opening (s : Panel) (r d : ℕ) (P : Panel) :=
  P ⊆ s ∧ P.card = d+1 ∧ Win s (fun q => Valid s r q ∧ q P) (s.card.choose d - 1)

theorem lowOpening {d : ℕ} (hr : 2 ≤ d) (low : 2*d < s.card) :
    ∃ P, Opening s d d P := by
  obtain ⟨P,ps,sz⟩ := exists_subset_card_eq (by omega : d+1 ≤ s.card)
  obtain ⟨B,hb,be⟩ := exists_subset_card_eq
    (show d ≤ (s \ P).card by rw [card_sdiff ps]; omega)
  let E := outside s P d
  have bs := hb.trans sdiff_subset
  have keep (a : Panel) (sa : a ⊆ s) (eq : a.card = d)
      (h : ∃ i, a ⊆ insert i B) : a ∈ E := by
    refine outsideMem.mpr ⟨sa,eq,?_⟩
    obtain ⟨i,hi⟩ := h
    intro ap
    have sub : a ⊆ {i} := by
      intro x hx
      exact mem_singleton.mpr ((mem_insert.mp (hi hx)).resolve_right
        (fun m => (mem_sdiff.mp (hb m)).2 (ap hx)))
    have := card_le_card sub
    rw [card_singleton] at this
    omega
  have star : Star s B d E := by
    refine ⟨keep B bs be ⟨0,subset_insert _ _⟩,?_⟩
    intro i hi a ha
    obtain ⟨ab,ae⟩ := mem_powersetCard.mp ha
    exact keep a (ab.trans (insert_subset (mem_sdiff.mp hi).1 bs)) ae ⟨i,ab⟩
  have count : E.card + (d+1) = s.card.choose d := outsideCount ps sz
  refine ⟨P,ps,sz,grow (starWith B bs be star hr low.le (fun q => q P) ?_)
    (by omega) (fun _ h => h)⟩
  intro z val fin
  apply descend d _ (fun p h => (val p h).1.1) (by omega) (by omega) (Or.inl low.le) _ fin
  apply card_le_card
  intro a ha
  obtain ⟨sa,ae,p,h,bad⟩ := VSA.Width.mem.mp ha
  exact mem_inter.mpr ⟨ha,outsideMem.mpr ⟨sa,ae,
    fun sub => bad ((val p h).1.1 _ _ sub (val p h).2)⟩⟩

theorem opening (rank : 2 ≤ r) (large : 4 ≤ s.card)
    (regime : 2*r ≤ s.card ∨ s.card % 2 = 0) :
    ∃ P, Opening s r (min r (s.card/2)) P := by
  by_cases low : 2*r < s.card
  · rw [min_eq_left (by omega : r ≤ s.card/2)]
    exact lowOpening rank low
  rw [min_eq_right (by omega : s.card/2 ≤ r)]
  obtain ⟨P,ps,sz⟩ := exists_subset_card_eq (by omega : s.card/2+1 ≤ s.card)
  exact ⟨P,ps,sz,afterYes (by omega) (by omega) ps sz (fun _ h => h.1.1)
    (fun _ h => h.2) (by omega)⟩

theorem insureAll {P : Panel} (op : Opening s r (j+1) P)
    (mid : 2*(j+1) ≤ s.card) (pos : 0 < j) (x : Panel) (mx : x ∈ s.powersetCard (j+1)) :
    Win s (fun q => Valid s r q ∧ Covers s (j+1) ((s.powersetCard (j+1)).erase x) q)
      (s.card.choose (j+1)) := by
  have nz := Nat.choose_pos (by omega : j+1 ≤ s.card)
  rw [← Nat.sub_add_cancel nz]
  apply query P op.1
  · exact grow op.2.2 le_rfl (fun _ h => ⟨h.1.1,h.2⟩)
  apply skipOne (fun _ h => h.1.1.1) mid pos x
  · apply le_trans (b := ((s.powersetCard (j+1)).erase x).card)
    · apply card_le_card
      intro a ha
      obtain ⟨ne,m⟩ := mem_erase.mp ha
      exact mem_erase.mpr ⟨ne,(mem_filter.mp m).1⟩
    rw [card_erase_of_mem mx,card_powersetCard]
  refine ⟨some P,fun q h safe ok => ⟨op.1,h.2,?_⟩⟩
  intro t st lt
  exact h.1.2 safe ok t st (by have := op.2.1; omega)

theorem reindex {ι : Type} [Fintype ι] (T : ι → Tree) (w : ι → ℝ)
    {p c : ℝ} (l : ∀ i, legal s (T i)) (pos : ∀ i, 0 ≤ w i)
    (unit : ∑ i, w i = 1) (hit : Success s r T w p)
    (cost : ∑ i, w i * depth (T i) ≤ c) : Expected s r p c := by
  let e := (Fintype.equivFin ι).symm
  refine ⟨_,fun i => T (e i),fun i => w (e i),fun i => l _,fun i => pos _,
    (Equiv.sum_comp e w).trans unit,?_,?_⟩
  · intro q v
    exact (hit q v).trans (Equiv.sum_comp e (fun i => w i * score s q (T i))).symm.le
  intro q _
  apply le_trans _ ((Equiv.sum_comp e (fun i => w i * (depth (T i) : ℝ))).le.trans cost)
  exact sum_le_sum fun i _ => mul_le_mul_of_nonneg_left
    (by exact_mod_cast (charges q (T (e i))).2) (pos _)

set_option maxHeartbeats 800000 in
theorem mixOmissions (C : Family) (nz : 0 < C.card) (big : 2 ≤ s.card)
    (rank : 0 < r) (eq : C.card = width s.card r)
    (plan : ∀ x ∈ C, Win s (fun q => Valid s r q ∧ ¬Solves s q (some x)) C.card)
    (p c : ℝ) (lo : 1 ≤ 2*p) (hi : p ≤ 1) :
    Expected s r p c ↔ ((width s.card r : ℝ)+2)*p-1 ≤ c := by
  constructor
  · intro h
    linarith [Risk.lower s r p c big h]
  intro le
  obtain ⟨U,lu,du,gu⟩ := uniform s r rank big
  rw [← eq] at le du
  have h (x : ↥C) := plan x x.property
  unfold Win at h
  choose T lt dt gt using h
  let a := (1-p)/(C.card : ℝ)
  have nn : 0 ≤ a := div_nonneg (by linarith) (Nat.cast_nonneg _)
  have scale : (C.card : ℝ)*a = 1-p := by
    unfold a
    exact mul_div_cancel₀ _ (by exact_mod_cast nz.ne')
  let B : Unit ⊕ (↥C ⊕ ↥C) → Tree := Sum.elim (fun _ => U)
    (Sum.elim T (fun x => Tree.leaf (some x.val)))
  let w : Unit ⊕ (↥C ⊕ ↥C) → ℝ := Sum.elim (fun _ => 2*p-1)
    (Sum.elim (fun _ => a) (fun _ => a))
  apply reindex B w
  · rintro (_ | (x | x))
    · exact lu
    · exact lt _
    trivial
  · rintro (_ | (x | x))
    · change 0 ≤ 2*p-1
      linarith
    · exact nn
    exact nn
  · simp [w,Fintype.sum_sum_type,scale]
    linarith
  · intro q v
    have ge (x : ↥C) :
        a ≤ a*score s q (T x) + a*score s q (.leaf (some x.val)) := by
      by_cases good : Solves s q (some x.val)
      · simp [score,play,good]
        split <;> linarith
      simp [score,play,good,gt x q ⟨v,good⟩]
    have bound := sum_le_sum (s := (univ : Finset ↥C)) (fun x _ => ge x)
    rw [sum_add_distrib,sum_const,nsmul_eq_mul,card_univ,Fintype.card_coe,scale] at bound
    have hit : score s q U = 1 := by simp [score,gu q v]
    simp only [B,w,Fintype.sum_sum_type,Sum.elim_inl,Sum.elim_inr,Fintype.sum_unique,hit,mul_one]
    linarith
  have b := sum_le_sum (s := (univ : Finset ↥C)) (fun x _ =>
    mul_le_mul_of_nonneg_left (show (depth (T x) : ℝ) ≤ C.card by exact_mod_cast dt x) nn)
  rw [sum_const,nsmul_eq_mul,card_univ,Fintype.card_coe,← mul_assoc,scale] at b
  have d := mul_le_mul_of_nonneg_left
    (show (depth U : ℝ) ≤ (C.card : ℝ)+1 by exact_mod_cast du) (sub_nonneg.mpr lo)
  simp [B,w,Fintype.sum_sum_type,depth] at b ⊢
  linarith

theorem sharpExpected (rank : 2 ≤ r) (large : 4 ≤ s.card)
    (regime : 2*r ≤ s.card ∨ s.card % 2 = 0)
    (p c : ℝ) (lo : 1 ≤ 2*p) (hi : p ≤ 1) :
    Expected s r p c ↔ ((width s.card r : ℝ)+2)*p-1 ≤ c := by
  obtain ⟨P,op⟩ := opening rank large regime
  generalize he : min r (s.card/2) = d at op
  have size : 2 ≤ d := by omega
  have mid : 2*d ≤ s.card := by omega
  cases d with
  | zero => omega
  | succ j =>
    apply mixOmissions (s.powersetCard (j+1)) _ (by omega) (by omega) _ _ p c lo hi
    · rw [card_powersetCard]
      exact Nat.choose_pos (by omega)
    · rw [card_powersetCard,width,he]
    intro x hx
    rw [card_powersetCard]
    apply grow (insureAll op mid (by omega) x hx) le_rfl
    rintro q ⟨v,no⟩
    refine ⟨v,fun safe ok t st le => ?_⟩
    by_cases small : t.card ≤ j
    · exact safe t st small
    by_cases same : t = x
    · subst t
      by_contra fail
      exact no ⟨st,fail,fun u hu l => safe u hu (by omega)⟩
    exact ok t (mem_erase.mpr ⟨same,mem_powersetCard.mpr ⟨st,by omega⟩⟩)
/- Correlate a single truncated tree with guesses on exactly its omissions. -/
set_option maxHeartbeats 800000 in
theorem compensate (H : Family) (nz : 0 < H.card) (big : 2 ≤ s.card)
    (rank : 0 < r) (m : ℕ) (eq : m + H.card = width s.card r)
    (plan : Win s (fun q => Valid s r q ∧ ∀ x ∈ H, ¬Solves s q (some x)) (m+1))
    (p c : ℝ) (lo : 1 ≤ ((H.card : ℝ)+1)*p) (hi : p ≤ 1) :
    Expected s r p c ↔ ((width s.card r : ℝ)+2)*p-1 ≤ c := by
  constructor
  · intro h
    linarith [Risk.lower s r p c big h]
  intro le
  obtain ⟨U,lu,du,gu⟩ := uniform s r rank big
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
    <;> linarith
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
  have d := mul_le_mul_of_nonneg_left
    (show (depth U : ℝ) ≤ (width s.card r : ℝ)+1 by exact_mod_cast du) (sub_nonneg.mpr small)
  have e := mul_le_mul_of_nonneg_left
    (show (depth T : ℝ) ≤ (m : ℝ)+1 by exact_mod_cast dt) nn
  have size : (m : ℝ) + H.card = (width s.card r : ℝ) := by exact_mod_cast eq
  simp [B,weights,Fintype.sum_sum_type,depth]
  rw [← size] at d le
  linarith

/-- Every omitted set contains at least two labels outside the star center. -/
theorem holes (rank : 2 ≤ r) (mid : 2*r ≤ s.card) :
    ∃ B H, B ⊆ s ∧ B.card = r ∧ H ⊆ s.powersetCard r ∧ H.card = s.card-r-1 ∧
      Star s B r (s.powersetCard r \ H) := by
  obtain ⟨B,bs,sz⟩ := exists_subset_card_eq (show r ≤ s.card by omega)
  obtain ⟨C,cs,ce⟩ := exists_subset_card_eq
    (show r-1 ≤ (s \ B).card by rw [card_sdiff bs]; omega)
  have sub : C ⊆ s := fun _ h => (mem_sdiff.mp (cs h)).1
  let L := if r = 2 then (s \ B) \ C else s \ C
  have enough : s.card-r-1 ≤ L.card := by
    unfold L
    split
    · rw [card_sdiff cs,card_sdiff bs]; omega
    rw [card_sdiff sub]; omega
  obtain ⟨K,ks,ke⟩ := exists_subset_card_eq enough
  have prop (i) (hi : i ∈ K) : i ∈ s ∧ i ∉ C ∧ (r = 2 → i ∉ B) := by
    have h := ks hi
    unfold L at h
    split at h
    · obtain ⟨m,n⟩ := mem_sdiff.mp h
      exact ⟨(mem_sdiff.mp m).1,n,fun _ => (mem_sdiff.mp m).2⟩
    next ne => exact ⟨(mem_sdiff.mp h).1,(mem_sdiff.mp h).2,fun e => (ne e).elim⟩
  let H := K.image (fun i => insert i C)
  have inj : Set.InjOn (fun i => insert i C) K := by
    intro x hx y _ e
    have m : x ∈ insert y C := by rw [← show insert x C = insert y C from e]; exact mem_insert_self _ _
    exact (mem_insert.mp m).resolve_right (prop _ hx).2.1
  have far (t) (ht : t ∈ H) : 2 ≤ (t \ B).card := by
    obtain ⟨i,hi,rfl⟩ := mem_image.mp ht
    have inc : C ⊆ insert i C \ B := fun _ h =>
      mem_sdiff.mpr ⟨mem_insert_of_mem h,(mem_sdiff.mp (cs h)).2⟩
    by_cases two : r = 2
    · have lt := card_lt_card (show C ⊂ insert i C \ B from ⟨inc,fun rev =>
        (prop i hi).2.1 (rev (mem_sdiff.mpr ⟨mem_insert_self _ _,(prop i hi).2.2 two⟩))⟩)
      omega
    have := card_le_card inc
    omega
  refine ⟨B,H,bs,sz,?_,(card_image_of_injOn inj).trans ke,⟨?_,?_⟩⟩
  · intro t ht
    obtain ⟨i,hi,rfl⟩ := mem_image.mp ht
    exact mem_powersetCard.mpr ⟨insert_subset (prop _ hi).1 sub,
      by rw [card_insert_of_not_mem (prop _ hi).2.1]; omega⟩
  · exact mem_sdiff.mpr ⟨mem_powersetCard.mpr ⟨bs,sz⟩,fun h => by simpa using far B h⟩
  intro i hi t ht
  obtain ⟨ts,te⟩ := mem_powersetCard.mp ht
  refine mem_sdiff.mpr ⟨mem_powersetCard.mpr
    ⟨ts.trans (insert_subset (mem_sdiff.mp hi).1 bs),te⟩,fun h => ?_⟩
  have one : t \ B ⊆ {i} := by
    intro x hx
    obtain ⟨m,n⟩ := mem_sdiff.mp hx
    exact mem_singleton.mpr ((mem_insert.mp (ts m)).resolve_right n)
  have := card_le_card one
  rw [card_singleton] at this
  exact absurd (far t h) (by omega)

/-- Exact expected complexity down to reciprocal codimension. -/
theorem reciprocalExpected (rank : 2 ≤ r) (mid : 2*r ≤ s.card)
    (p c : ℝ) (lo : 1 ≤ ((s.card-r : ℕ) : ℝ)*p) (hi : p ≤ 1) :
    Expected s r p c ↔ ((width s.card r : ℝ)+2)*p-1 ≤ c := by
  obtain ⟨B,H,bs,sz,sub,size,star⟩ := holes rank mid
  let E := s.powersetCard r \ H
  have eq : E.card + H.card = width s.card r := by
    unfold E
    rw [card_sdiff_add_card_eq_card sub,card_powersetCard,width,min_eq_left (by omega : r ≤ s.card/2)]
  have count : (H.card : ℝ)+1 = ((s.card-r : ℕ) : ℝ) := by
    exact_mod_cast (show H.card + 1 = s.card-r by omega)
  rw [← count] at lo
  apply compensate H (by omega) (by omega) (by omega) E.card eq _ p c lo hi
  obtain ⟨j,rfl⟩ := Nat.exists_eq_succ_of_ne_zero (show r ≠ 0 by omega)
  have loss : (s.powersetCard (j+1) \ E).card < s.card-j-1 := by
    have inc : s.powersetCard (j+1) \ E ⊆ H := by
      intro t ht
      obtain ⟨m,n⟩ := mem_sdiff.mp ht
      exact Classical.byContradiction fun h => n (mem_sdiff.mpr ⟨m,h⟩)
    exact (card_le_card inc).trans_lt (by omega)
  have exp := spare mid (show E ⊆ s.powersetCard (j+1) from sdiff_subset) loss
  let G : World := fun q => ∀ x ∈ H, ¬Solves s q (some x)
  apply starWith B bs sz star rank mid G
  intro z val fin
  obtain ⟨ans,g⟩ := fin
  apply scan exp mid _ (fun p h => (val p h).1.1) le_rfl
  refine ⟨ans,fun q h safe ok => g q h ?_⟩
  intro t st le
  by_cases small : t.card ≤ j
  · exact safe t st small
  by_cases m : t ∈ H
  · by_contra fail
    exact (val q h).2 t m ⟨st,fail,fun u hu l => safe u hu (by omega)⟩
  exact ok t (mem_sdiff.mpr ⟨mem_powersetCard.mpr ⟨st,by omega⟩,m⟩)

end
end VSA.Middle
#print axioms VSA.Middle.twoSpare
#print axioms VSA.Middle.insureAll
#print axioms VSA.Middle.sharpExpected

#print axioms VSA.Middle.reciprocalExpected

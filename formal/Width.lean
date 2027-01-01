import Adaptive
import Mathlib.Combinatorics.Hall.Finite
import Mathlib.Combinatorics.Enumerative.DoubleCounting

namespace VSA.Width
open Finset VSA.Adaptive
noncomputable section
open Classical
variable {s : Panel} {w : World} {r j n : ℕ}

def live (s : Panel) (w : World) (j : ℕ) :=
  (s.powersetCard j).filter fun a => ∃ p, w p ∧ ¬p a

theorem mem {a : Panel} :
    a ∈ live s w j ↔ a ⊆ s ∧ a.card = j ∧ ∃ p, w p ∧ ¬p a := by
  simp only [live,mem_filter,mem_powersetCard,and_assoc]

def Down (w : World) := ∀ p, w p → ∀ a b, a ⊆ b → p b → p a

theorem up (v : Down w) {a b : Panel} (ha : a ∈ live s w j) (ab : a ⊆ b)
    (bs : b ⊆ s) (sz : b.card = n) : b ∈ live s w n := by
  obtain ⟨_,_,p,h,bad⟩ := mem.mp ha
  exact mem.mpr ⟨bs,sz,p,h,fun g => bad (v p h a b ab g)⟩

theorem project {a : Panel} (asub : a ⊆ s) (le : a.card ≤ j) (js : j ≤ s.card) :
    ∃ b ⊆ s, a ⊆ b ∧ b.card = j := by
  obtain ⟨t,ht,eq⟩ := exists_subset_card_eq
    (show j - a.card ≤ (s \ a).card by rw [card_sdiff asub]; omega)
  have d : Disjoint a t := disjoint_left.mpr
    fun _ h h' => (mem_sdiff.mp (ht h')).2 h
  exact ⟨a ∪ t,union_subset asub (ht.trans sdiff_subset),subset_union_left,by
    rw [card_union_of_disjoint d,eq]; omega⟩

theorem above {D : Family} {a : Panel} (sub : D ⊆ s.powersetCard (j+1))
    (sz : a.card = j) (_asub : a ⊆ s) :
    D.bipartiteAbove (· ⊆ ·) a ⊆ (s \ a).image (fun i => insert i a) := by
  intro b hb
  obtain ⟨bd,ab⟩ := (mem_bipartiteAbove _).mp hb
  obtain ⟨bs,eq⟩ := mem_powersetCard.mp (sub bd)
  obtain ⟨i,hi⟩ := card_pos.mp (show 0 < (b \ a).card by rw [card_sdiff ab]; omega)
  obtain ⟨ib,ia⟩ := mem_sdiff.mp hi
  exact mem_image.mpr ⟨i,mem_sdiff.mpr ⟨bs ib,ia⟩,
    eq_of_subset_of_card_le (insert_subset ib ab) (by rw [card_insert_of_not_mem ia]; omega)⟩

theorem degree {D : Family} {a : Panel} (sub : D ⊆ s.powersetCard (j+1))
    (sz : a.card = j) (asub : a ⊆ s) :
    (D.bipartiteAbove (· ⊆ ·) a).card ≤ s.card-j := by
  apply (card_le_card (above sub sz asub)).trans
  exact card_image_le.trans (by rw [card_sdiff asub,sz])

theorem incidence (v : Down w) {a : Panel} (h : a ∈ live s w j) :
    s.card-j ≤ ((live s w (j+1)).bipartiteAbove (· ⊆ ·) a).card := by
  obtain ⟨asub,sz,_⟩ := mem.mp h
  have inj : Set.InjOn (fun i => insert i a) (s \ a : Panel) := by
    intro x hx y hy e
    have m : x ∈ insert y a := by rw [← show insert x a = insert y a from e]; exact mem_insert_self x a
    exact (mem_insert.mp m).resolve_right (mem_sdiff.mp hx).2
  rw [← sz,← card_sdiff asub,← card_image_of_injOn inj]
  apply card_le_card
  intro b hb
  obtain ⟨i,hi,rfl⟩ := mem_image.mp hb
  obtain ⟨isub,ia⟩ := mem_sdiff.mp hi
  exact (mem_bipartiteAbove _).mpr ⟨up v h (subset_insert _ _) (insert_subset isub asub)
    (by rw [card_insert_of_not_mem ia]),subset_insert _ _⟩

theorem below {D : Family} {b : Panel} (sub : D ⊆ s.powersetCard j)
    (_eq : b.card = j+1) : D.bipartiteBelow (· ⊆ ·) b ⊆ b.powersetCard j := by
  intro a ha
  obtain ⟨ad,ab⟩ := (mem_bipartiteBelow _).mp ha
  exact mem_powersetCard.mpr ⟨ab,(mem_powersetCard.mp (sub ad)).2⟩

theorem weak (v : Down w) (le : 2*j+1 ≤ s.card) :
    (live s w j).card ≤ (live s w (j+1)).card := by
  apply le_of_mul_le_mul_right _ (show 0 < j+1 by omega)
  apply card_mul_le_card_mul (· ⊆ ·)
  · exact fun a h => le_trans (by omega : j+1 ≤ s.card-j) (incidence v h)
  intro b hb
  have eq := (mem.mp hb).2.1
  apply (card_le_card (below (show live s w j ⊆ s.powersetCard j from
    filter_subset _ _) eq)).trans
  simp [eq]

/-- At the two equal middle layers a previously passing set makes
the inequality strict. Pick a live panel closest to that set. -/
theorem boundary {D : Family} (sub : D ⊆ s.powersetCard (j+1))
    (ne : D.Nonempty) (miss : ∃ t ∈ s.powersetCard (j+1), t ∉ D) :
    ∃ b ∈ D, ∃ a ∈ b.powersetCard j, ∃ t ∈ s.powersetCard (j+1), a ⊆ t ∧ t ∉ D := by
  obtain ⟨u,hu,nu⟩ := miss
  obtain ⟨us,eu⟩ := mem_powersetCard.mp hu
  obtain ⟨b,hb,minimal⟩ := exists_min_image D (fun b => (b \ u).card) ne
  obtain ⟨bs,eb⟩ := mem_powersetCard.mp (sub hb)
  have diff : b ≠ u := fun e => nu (e ▸ hb)
  obtain ⟨i,ib,iu⟩ := Set.not_subset.mp (show ¬(b : Set ℕ) ⊆ u from
    fun h => diff (eq_of_subset_of_card_le h (by omega)))
  obtain ⟨l,lu,lb⟩ := Set.not_subset.mp (show ¬(u : Set ℕ) ⊆ b from
    fun h => diff.symm (eq_of_subset_of_card_le h (by omega)))
  let a := b.erase i
  have size : a.card = j := by rw [show a = b.erase i from rfl,card_erase_of_mem ib,eb]; omega
  refine ⟨b,hb,a,mem_powersetCard.mpr ⟨erase_subset _ _,size⟩,insert l a,
    mem_powersetCard.mpr ⟨insert_subset (us lu) ((erase_subset _ _).trans bs),
    by rw [card_insert_of_not_mem (show l ∉ a from fun h => lb (mem_of_mem_erase h)),size]⟩,
    subset_insert _ _,?_⟩
  intro h
  apply not_lt.mpr (minimal _ h)
  apply card_lt_card
  constructor
  · intro x hx
    obtain ⟨m,n⟩ := mem_sdiff.mp hx
    exact mem_sdiff.mpr ⟨mem_of_mem_erase ((mem_insert.mp m).resolve_left
      (fun e => n (e.symm ▸ lu))),n⟩
  intro rev
  have e := (mem_sdiff.mp (rev (mem_sdiff.mpr ⟨ib,iu⟩))).1
  exact (mem_insert.mp e).elim (fun z => lb (z ▸ ib)) (not_mem_erase _ _)

theorem strict (v : Down w) (le : 2*j+1 ≤ s.card)
    (ne : (live s w (j+1)).Nonempty)
    (slack : 2*j+1 < s.card ∨ ∃ t ∈ s.powersetCard (j+1), t ∉ live s w (j+1)) :
    (live s w j).card < (live s w (j+1)).card := by
  let D := live s w j
  let E := live s w (j+1)
  have ds : D ⊆ s.powersetCard j := filter_subset _ _
  have sub (b) (h : b ∈ E) := below ds (mem.mp h).2.1
  have bound (b) (h : b ∈ E) : (D.bipartiteBelow (· ⊆ ·) b).card ≤ j+1 :=
    (card_le_card (sub b h)).trans (by simp [(mem.mp h).2.1])
  have inc : D.card * (s.card-j) ≤ ∑ b ∈ E, (D.bipartiteBelow (· ⊆ ·) b).card := by
    rw [← sum_card_bipartiteAbove_eq_sum_card_bipartiteBelow]
    simpa using (sum_le_sum (s := D) fun a h => incidence v h)
  rcases slack with h|h
  · have g : D.card * (s.card-j) ≤ E.card*(j+1) :=
      inc.trans (by simpa using (sum_le_sum (s := E) bound))
    exact lt_of_mul_lt_mul_right (g.trans_lt (Nat.mul_lt_mul_of_pos_left
      (show j+1 < s.card-j by omega) (card_pos.mpr ne))) (Nat.zero_le _)
  obtain ⟨b,hb,a,ha,t,ht,at',nt⟩ := boundary (show E ⊆ s.powersetCard (j+1)
    from filter_subset _ _) ne h
  have small : (D.bipartiteBelow (· ⊆ ·) b).card < j+1 := by
    have ss : D.bipartiteBelow (· ⊆ ·) b ⊂ b.powersetCard j := by
      refine ⟨sub b hb,fun rev => nt ?_⟩
      exact up v ((mem_bipartiteBelow _).mp (rev ha)).1 at'
        (mem_powersetCard.mp ht).1 (mem_powersetCard.mp ht).2
    simpa [(mem.mp hb).2.1] using card_lt_card ss
  have lt : D.card*(s.card-j) < E.card*(j+1) :=
    inc.trans_lt (by simpa using (sum_lt_sum bound ⟨b,hb,small⟩))
  exact lt_of_mul_lt_mul_right ((Nat.mul_le_mul_left D.card
    (by omega : j+1 ≤ s.card-j)).trans_lt lt) (Nat.zero_le _)

def Finish (s : Panel) (w : World) (k : ℕ) :=
  ∃ ans, ∀ p, w p → Safe s k p → Solves s p ans

theorem solved {t : Panel} (ts : t ⊆ s) (sz : t.card ≤ j+1)
    (bad : ∀ p, w p → ¬p t) : Finish s w j :=
  ⟨some t, fun p h pass => ⟨ts,bad p h,fun u hu lt => pass u hu (by omega)⟩⟩

theorem clear (v : Down w) (size : j ≤ s.card) (e : live s w j = ∅)
    (p : Oracle) (h : w p) : Safe s j p := by
  intro t ht le
  obtain ⟨a,hs,ta,eq⟩ := project ht le size
  apply v p h t a ta
  by_contra n
  exact not_mem_empty a (e ▸ (mem.mpr ⟨hs,eq,p,h,n⟩ : a ∈ live s w j))

theorem spends {a : Panel} (ha : a ∈ live s w j) :
    (live s (fun p => w p ∧ p a) j).card < (live s w j).card := by
  apply card_lt_card
  refine ⟨?_,fun sub => ?_⟩
  · intro b h
    obtain ⟨u,t,p,hp,bad⟩ := mem.mp h
    exact mem.mpr ⟨u,t,p,hp.1,bad⟩
  obtain ⟨_,_,p,h,bad⟩ := mem.mp (sub ha)
  exact bad h.2

def capped (b : ℕ) : Tree → Prop
  | .leaf _ => True
  | .ask a l r => a.card ≤ b ∧ capped b l ∧ capped b r

def Limited (s : Panel) (w : World) (k b : ℕ) :=
  ∃ t, legal s t ∧ depth t ≤ k ∧ capped b t ∧ ∀ p, w p → Solves s p (play p t)

theorem stop {b : ℕ} (a : Option Panel) (ok : ∀ p, w p → Solves s p a) :
    Limited s w n b := ⟨.leaf a,trivial,Nat.zero_le _,trivial,ok⟩

theorem probe {b : ℕ} (a : Panel) (sub : a ⊆ s) (lim : a.card ≤ b)
    (yes : Limited s (fun p => w p ∧ p a) n b)
    (no : Limited s (fun p => w p ∧ ¬p a) n b) : Limited s w (n+1) b := by
  obtain ⟨l,hl,dl,cl,ol⟩ := yes
  obtain ⟨u,hu,du,cu,ou⟩ := no
  refine ⟨.ask a l u,⟨sub,hl,hu⟩,Nat.succ_le_succ (max_le dl du),⟨lim,cl,cu⟩,?_⟩
  intro p hp
  rw [play]
  split
  next h => exact ol p ⟨hp,h⟩
  next h => exact ou p ⟨hp,h⟩

theorem limitedDescend (j n b : ℕ) (cap : j ≤ b) (v : Down w) (size : j ≤ s.card)
    (mid : 2*j ≤ s.card+1)
    (slack : 2*j ≤ s.card ∨ ∃ t ∈ s.powersetCard j, t ∉ live s w j)
    (budget : (live s w j).card ≤ n) (finish : Finish s w j) : Limited s w n b := by
  induction n generalizing w j with
  | zero =>
    obtain ⟨ans,h⟩ := finish
    exact stop ans fun p hp => h p hp (clear v size (card_eq_zero.mp (by omega)) p hp)
  | succ n ih =>
    rcases (live s w j).eq_empty_or_nonempty with e|ne
    · obtain ⟨ans,h⟩ := finish
      exact stop ans fun p hp => h p hp (clear v size e p hp)
    obtain ⟨a,ha⟩ := ne
    obtain ⟨asub,eq,_⟩ := mem.mp ha
    apply probe a asub (by omega)
    · apply ih j cap (fun p h => v p h.1) size mid
        (Or.inr ⟨a,mem_powersetCard.mpr ⟨asub,eq⟩,?_⟩)
        (Nat.le_of_lt_succ ((spends ha).trans_le budget))
      · obtain ⟨ans,h⟩ := finish
        exact ⟨ans,fun p g => h p g.1⟩
      intro m
      obtain ⟨_,_,p,h,bad⟩ := mem.mp m
      exact bad h.2
    cases j with
    | zero =>
      exact stop (some a) fun _ h => ⟨asub,h.2,fun _ _ lt => by omega⟩
    | succ k =>
      have lt := strict v (by omega : 2*k+1 ≤ s.card) ⟨a,ha⟩ (slack.imp_left (by omega))
      apply ih k (by omega) (fun p h => v p h.1) (by omega) (by omega) (Or.inl (by omega))
        _ (solved asub eq.le fun _ h => h.2)
      apply le_trans _ (Nat.le_of_lt_succ (lt.trans_le budget))
      apply card_le_card
      intro t ht
      obtain ⟨u,t',p,h,bad⟩ := mem.mp ht
      exact mem.mpr ⟨u,t',p,h.1,bad⟩

theorem descend (j n : ℕ) (v : Down w) (size : j ≤ s.card)
    (mid : 2*j ≤ s.card+1)
    (slack : 2*j ≤ s.card ∨ ∃ t ∈ s.powersetCard j, t ∉ live s w j)
    (budget : (live s w j).card ≤ n) (finish : Finish s w j) : Win s w n := by
  obtain ⟨t,l,d,_,ok⟩ := limitedDescend j n j le_rfl v size mid slack budget finish
  exact ⟨t,l,d,ok⟩

def outside (s P : Panel) (k : ℕ) :=
  (s.powersetCard k).filter fun a => ¬a ⊆ P

theorem outsideMem {a P : Panel} :
    a ∈ outside s P j ↔ a ⊆ s ∧ a.card = j ∧ ¬a ⊆ P := by
  simp only [outside,mem_filter,mem_powersetCard,and_assoc]

theorem parent (P : Panel) (mid : s.card ≤ 2*j ∨ (P = ∅ ∧ s.card ≤ 2*j+1)) (pos : 0 < j) :
    ∃ f : Panel → Panel, Set.InjOn f (outside s P (j+1)) ∧
      ∀ a ∈ outside s P (j+1), f a ∈ outside s P j ∧ f a ⊆ a := by
  let D := outside s P (j+1)
  let N := fun a : ↥D => (outside s P j).bipartiteBelow (· ⊆ ·) a.val
  have large (a : ↥D) : j ≤ (N a).card := by
    obtain ⟨sub,eq,no⟩ := outsideMem.mp a.property
    obtain ⟨i,hi,ip⟩ := Set.not_subset.mp (show ¬(a.val : Set ℕ) ⊆ P from no)
    have inj : Set.InjOn a.val.erase (a.val.erase i) :=
      a.val.erase_injOn.mono (show (↑(a.val.erase i) : Set ℕ) ⊆ a.val from erase_subset _ _)
    have size : (a.val.erase i).card = j := by rw [card_erase_of_mem hi,eq]; omega
    apply le_trans (le_of_eq size.symm)
    rw [← card_image_of_injOn inj]
    apply card_le_card
    intro b hb
    obtain ⟨l,hl,rfl⟩ := mem_image.mp hb
    obtain ⟨ne,h⟩ := mem_erase.mp hl
    exact (mem_bipartiteBelow _).mpr ⟨outsideMem.mpr ⟨(erase_subset _ _).trans sub,
      by rw [card_erase_of_mem h,eq]; omega,fun he => ip (he (mem_erase.mpr ⟨ne.symm,hi⟩))⟩,
      erase_subset _ _⟩
  let q := max j (s.card-j)
  have lower (a : ↥D) : q ≤ (N a).card := by
    by_cases h : s.card ≤ 2*j
    · exact le_trans (by unfold q; omega : q ≤ j) (large a)
    obtain ⟨ep,bound⟩ := mid.resolve_left h
    obtain ⟨sub,eq,_⟩ := outsideMem.mp a.property
    apply le_trans (show q ≤ a.val.card by unfold q; omega)
    rw [← card_image_of_injOn a.val.erase_injOn]
    apply card_le_card
    intro b hb
    obtain ⟨l,hl,rfl⟩ := mem_image.mp hb
    have sz : (a.val.erase l).card = j := by rw [card_erase_of_mem hl,eq]; omega
    refine (mem_bipartiteBelow _).mpr ⟨outsideMem.mpr
      ⟨(erase_subset _ _).trans sub,sz,?_⟩,erase_subset _ _⟩
    intro inside
    have := card_le_card inside
    rw [ep,card_empty] at this
    omega
  have hall (U : Finset (↥D)) : U.card ≤ (U.biUnion N).card := by
    let V := U.image Subtype.val
    have vs : V ⊆ s.powersetCard (j+1) := by
      intro b hb
      obtain ⟨a,_,rfl⟩ := mem_image.mp hb
      exact (mem_filter.mp a.property).1
    have card : V.card = U.card := card_image_of_injective _ Subtype.val_injective
    rw [← card]
    apply le_of_mul_le_mul_right _ (show 0 < q by unfold q; omega)
    apply card_mul_le_card_mul' (· ⊆ ·)
    · intro b hb
      obtain ⟨a,ha,rfl⟩ := mem_image.mp hb
      apply (lower a).trans
      apply card_le_card
      exact fun _ h => (mem_bipartiteBelow _).mpr
        ⟨mem_biUnion.mpr ⟨a,ha,h⟩,((mem_bipartiteBelow _).mp h).2⟩
    intro b hb
    obtain ⟨a,_,h⟩ := mem_biUnion.mp hb
    obtain ⟨bs,sz,_⟩ := outsideMem.mp ((mem_bipartiteBelow _).mp h).1
    exact (degree vs sz bs).trans (le_max_right _ _)
  obtain ⟨f,inj,ok⟩ := (all_card_le_biUnion_card_iff_existsInjective' N).mp hall
  let g := fun a : Panel => if h : a ∈ D then f ⟨a,h⟩ else ∅
  refine ⟨g,?_,?_⟩
  · intro a ha b hb e
    have fa : a ∈ D := ha
    have fb : b ∈ D := hb
    simp only [g,dif_pos fa,dif_pos fb] at e
    exact congrArg Subtype.val (inj e)
  intro a ha
  have fa : a ∈ D := ha
  simp only [g,dif_pos fa]
  exact (mem_bipartiteBelow _).mp (ok ⟨a,fa⟩)

/-- Color all sets of sizes h through j outside P by nested
representatives in layer h. Equal colors form chains. -/
def Chains (s P : Panel) (h j : ℕ) (f : Panel → Panel) :=
  (∀ a ⊆ s, ¬a ⊆ P → h ≤ a.card → a.card ≤ j → f a ∈ outside s P h) ∧
  ∀ a ⊆ s, ¬a ⊆ P → h ≤ a.card → ∀ b ⊆ s, ¬b ⊆ P →
    a.card ≤ b.card → b.card ≤ j → f a = f b → a ⊆ b

theorem anchored (P : Panel) (h : ℕ) (mid : s.card ≤ 2*h ∨ (P = ∅ ∧ s.card ≤ 2*h+1)) (pos : 0 < h)
    (j : ℕ) (hj : h ≤ j) : ∃ f : Panel → Panel, (∀ a : Panel, a.card = h → f a = a) ∧ Chains s P h j f := by
  induction j, hj using Nat.le_induction with
  | base =>
    exact ⟨id,fun _ _ => rfl,⟨fun a sub no l u => outsideMem.mpr ⟨sub,le_antisymm u l,no⟩,
      fun _ _ _ _ _ _ _ _ _ eq => by change _ = _ at eq; exact le_of_eq eq⟩⟩
  | succ k hk ih =>
    obtain ⟨f,fix,c,g⟩ := ih
    obtain ⟨p,inj,ok⟩ := parent (s := s) (j := k) P
      (mid.imp (by omega) (fun u => ⟨u.1,by omega⟩)) (by omega)
    let t := fun a : Panel => if a.card = k+1 then f (p a) else f a
    refine ⟨t,?_,?_,?_⟩
    · intro a e
      simp only [t,if_neg (show a.card ≠ k+1 by omega),fix a e]
    · intro a sub no l u
      unfold t
      split
      next e =>
        obtain ⟨us,eq,nu⟩ := outsideMem.mp (ok a (outsideMem.mpr ⟨sub,e,no⟩)).1
        exact c _ us nu (by omega) eq.le
      next => exact c a sub no l (by omega)
    intro a sa na la b sb nb ab le eq
    by_cases be : b.card = k+1
    · have mb : b ∈ outside s P (k+1) := outsideMem.mpr ⟨sb,be,nb⟩
      obtain ⟨bs,bk,bn⟩ := outsideMem.mp (ok b mb).1
      by_cases ae : a.card = k+1
      · have ma : a ∈ outside s P (k+1) := outsideMem.mpr ⟨sa,ae,na⟩
        obtain ⟨as',ak,an⟩ := outsideMem.mp (ok a ma).1
        simp only [t,if_pos ae,if_pos be] at eq
        have sub := g _ as' an (by omega) _ bs bn (by omega) bk.le eq
        have e := inj ma mb (eq_of_subset_of_card_le sub (by omega))
        exact le_of_eq e
      simp only [t,if_neg ae,if_pos be] at eq
      exact (g _ sa na la _ bs bn (by omega) bk.le eq).trans (ok b mb).2
    have ae : a.card ≠ k+1 := by omega
    simp only [t,if_neg ae,if_neg be] at eq
    exact g _ sa na la _ sb nb ab (by omega) eq

theorem chains (P : Panel) (h : ℕ) (mid : s.card ≤ 2*h) (pos : 0 < h)
    (j : ℕ) (hj : h ≤ j) : ∃ f, Chains s P h j f := by
  obtain ⟨f,_,c⟩ := anchored (s := s) P h (Or.inl mid) pos j hj
  exact ⟨f,c⟩

def track (s : Panel) (w : World) (h j : ℕ) (f : Panel → Panel) (C : Family) :=
  ∀ t ⊆ s, h ≤ t.card → t.card ≤ j → (∃ p, w p ∧ ¬p t) → f t ∈ C

set_option maxHeartbeats 600000 in
theorem sweepBudget {P : Panel} {h : ℕ} {f : Panel → Panel}
    (chain : Chains s P h s.card f) (mid : 2*h ≤ s.card+1)
    (hs : h ≤ s.card) (pos : 0 < h) (n j : ℕ) (C : Family)
    (v : Down w) (passed : ∀ p, w p → p P)
    (tr : track s w h j f C) (le : h ≤ j)
    (save : ℕ) (one : save ≤ 1) (room : save = 0 ∨ 2*h ≤ s.card ∨ (P ⊆ s ∧ h ≤ P.card))
    (cost : C.card + (j+1-h) ≤ n+save) (finish : Finish s w j) : Win s w n := by
  induction n generalizing j C w with
  | zero =>
    have empty : C = ∅ := card_eq_zero.mp (by omega)
    obtain ⟨ans,g⟩ := finish
    apply done ans
    intro p hp
    apply g p hp
    intro b bs bj
    obtain ⟨a,sa,ba,eq⟩ := project bs bj (by omega : j ≤ s.card)
    apply v p hp b a ba
    by_contra fail
    have m := tr a sa (by omega) eq.le ⟨p,hp,fail⟩
    exact not_mem_empty _ (empty ▸ m)
  | succ n ih =>
    let U := s.powerset.filter fun t => h ≤ t.card ∧ t.card ≤ j ∧ ∃ p, w p ∧ ¬p t
    rcases U.eq_empty_or_nonempty with z|ne
    · obtain ⟨ans,g⟩ := finish
      apply done ans
      intro p hp
      apply g p hp
      intro b bs bj
      obtain ⟨a,asub,ba,eq⟩ := project bs (le_max_left b.card h)
        (max_le (card_le_card bs) hs)
      apply v p hp b a ba
      by_contra fail
      have u : a ∈ U := mem_filter.mpr ⟨mem_powerset.mpr asub,
        by omega,by omega,p,hp,fail⟩
      exact not_mem_empty a (z ▸ u)
    obtain ⟨a,ha,top⟩ := exists_max_image U Finset.card ne
    obtain ⟨sub,lo,hi,p,hp,fail⟩ := mem_filter.mp ha
    have sa := mem_powerset.mp sub
    have na : ¬ a ⊆ P := fun e => fail (v p hp a P e (passed p hp))
    have fc := tr a sa lo hi ⟨p,hp,fail⟩
    apply query a sa
    · apply ih j (C.erase (f a)) (fun p h => v p h.1) (fun p h => passed p h.1)
        _ le (by rw [card_erase_of_mem fc]; have := card_pos.mpr ⟨_,fc⟩; omega)
      · obtain ⟨ans,g⟩ := finish
        exact ⟨ans,fun p h => g p h.1⟩
      intro b bs l u bad
      obtain ⟨q,hq,nq⟩ := bad
      have b' : b ∈ U := mem_filter.mpr ⟨mem_powerset.mpr bs,l,u,q,hq.1,nq⟩
      refine mem_erase.mpr ⟨?_,tr b bs l u ⟨q,hq.1,nq⟩⟩
      intro eq
      have nb : ¬ b ⊆ P := fun e => nq (v q hq.1 b P e (passed q hq.1))
      exact nq (v q hq.1 b a (chain.2 _ bs nb l _ sa na (top b b') (card_le_card sa) eq) hq.2)
    · by_cases eq : j = h
      · subst j
        have inj : Set.InjOn f (live s w h) := by
          intro b hb d hd e
          obtain ⟨bs,be,q,hq,bq⟩ := mem.mp hb
          obtain ⟨ds,de,u,hu,du⟩ := mem.mp hd
          have nb : ¬ b ⊆ P := fun x => bq (v q hq b P x (passed q hq))
          have nd : ¬ d ⊆ P := fun x => du (v u hu d P x (passed u hu))
          exact eq_of_subset_of_card_le
            (chain.2 b bs nb be.ge d ds nd (by omega) (by omega) e) (by omega)
        have cap : (live s w h).card ≤ C.card := by
          rw [← card_image_of_injOn inj]
          apply card_le_card
          intro y hy
          obtain ⟨b,hb,rfl⟩ := mem_image.mp hy
          obtain ⟨bs,be,bad⟩ := mem.mp hb
          exact tr b bs be.ge be.le bad
        apply descend (h-1) n (fun p g => v p g.1) (by omega) (by omega)
          (Or.inl (by omega)) _ (solved sa (by omega) fun _ g => g.2)
        have small := weak v (by omega : 2*(h-1)+1 ≤ s.card)
        rw [Nat.sub_add_cancel pos] at small
        have enough : (live s w (h-1)).card ≤ n := by
          rcases room with z|even
          · omega
          have m : a ∈ live s w (h-1+1) :=
            mem.mpr ⟨sa,by omega,p,hp,fail⟩
          have slack : 2*(h-1)+1 < s.card ∨
              ∃ t ∈ s.powersetCard (h-1+1), t ∉ live s w (h-1+1) := by
            rcases even with e|⟨subP,sizeP⟩
            · exact Or.inl (by omega)
            obtain ⟨t,ts,te⟩ := exists_subset_card_eq sizeP
            refine Or.inr ⟨t,mem_powersetCard.mpr ⟨ts.trans subP,by omega⟩,?_⟩
            intro ht
            obtain ⟨_,_,q,hq,bad⟩ := mem.mp ht
            exact bad (v q hq t P ts (passed q hq))
          have lt := strict v (by omega : 2*(h-1)+1 ≤ s.card) ⟨a,m⟩ slack
          rw [Nat.sub_add_cancel pos] at lt
          omega
        apply le_trans _ enough
        apply card_le_card
        intro t ht
        obtain ⟨ts,te,q,hq,bad⟩ := mem.mp ht
        exact mem.mpr ⟨ts,te,q,hq.1,bad⟩
      apply ih (j-1) C (fun p g => v p g.1) (fun p g => passed p g.1)
        _ (by omega) (by omega) (solved sa (by omega) fun _ g => g.2)
      rintro t ts l u ⟨q,hq,bad⟩
      exact tr t ts l (by omega) ⟨q,hq.1,bad⟩

theorem upperSweep {P : Panel} {h : ℕ} {f : Panel → Panel}
    (chain : Chains s P h s.card f) (mid : 2*h ≤ s.card+1)
    (hs : h ≤ s.card) (pos : 0 < h) (n j : ℕ) (C : Family)
    (v : Down w) (passed : ∀ p, w p → p P)
    (tr : track s w h j f C) (le : h ≤ j)
    (cost : C.card + (j+1-h) ≤ n) (finish : Finish s w j) : Win s w n :=
  sweepBudget chain mid hs pos n j C v passed tr le 0 (by decide) (Or.inl rfl) cost finish

theorem outsideCount {P : Panel} (sub : P ⊆ s) (sz : P.card = j+1) :
    (outside s P j).card + (j+1) = s.card.choose j := by
  have e : outside s P j = s.powersetCard j \ P.powersetCard j := by
    ext a
    simp only [outsideMem,mem_sdiff,mem_powersetCard]
    tauto
  have le : P.powersetCard j ⊆ s.powersetCard j := by
    intro b hb
    obtain ⟨t,u⟩ := mem_powersetCard.mp hb
    exact mem_powersetCard.mpr ⟨t.trans sub,u⟩
  have eq := card_sdiff_add_card_eq_card le
  rw [e]
  simpa [sz] using eq

theorem afterPass {P : Panel} {h : ℕ} (sub : P ⊆ s) (sz : P.card = h+1)
    (mid : s.card ≤ 2*h) (mid' : 2*h ≤ s.card+1) (pos : 0 < h)
    (v : Down w) (pass : ∀ p, w p → p P)
    (cost : s.card.choose h + s.card ≤ n+2*h) : Win s w n := by
  obtain ⟨f,c⟩ := chains P h mid pos s.card (by have := card_le_card sub; omega)
  have := outsideCount sub sz
  have hs := card_le_card sub
  apply upperSweep c mid' (by omega) pos n s.card (outside s P h) v pass _
    (by omega) (by omega) ⟨none,fun _ _ g => g _ (Finset.Subset.refl _) le_rfl⟩
  rintro a sa l u ⟨p,hp,bad⟩
  exact c.1 a sa (fun e => bad (v p hp _ _ e (pass p hp))) l u

theorem high (s : Panel) (r : ℕ) (large : 2 ≤ s.card) :
    Win s (Valid s r) (s.card.choose (s.card/2)+1) := by
  let d := s.card/2
  obtain ⟨a,sa,_,ea⟩ := project (empty_subset s) (by simp : (∅ : Panel).card ≤ d+1) (by omega)
  apply query a sa
  · by_cases even : s.card = 2*d
    · exact afterPass sa ea (by omega) (by omega) (by omega)
        (fun _ hp => hp.1.1) (fun _ hp => hp.2) (by unfold d; omega)
    have sym : s.card.choose (d+1) = s.card.choose d := by
      rw [show d+1 = s.card-d by omega,Nat.choose_symm (by omega)]
    obtain ⟨P,ps,_,eq⟩ := project sa (show a.card ≤ d+2 by omega) (by omega)
    have nz := Nat.choose_pos (by omega : d ≤ s.card)
    change Win _ _ (s.card.choose d)
    rw [← Nat.sub_add_cancel nz]
    apply query P ps
    · exact afterPass ps eq (by omega) (by omega) (by omega)
        (fun _ hp => hp.1.1.1) (fun _ hp => hp.2) (by omega)
    have miss : a ∉ live s (fun p => (Valid s r p ∧ p a) ∧ ¬p P) (d+1) := by
      intro ha
      obtain ⟨_,_,p,h,bad⟩ := mem.mp ha
      exact bad h.1.2
    have am := mem_powersetCard.mpr ⟨sa,ea⟩
    apply descend (d+1) _ (fun _ hp => hp.1.1.1) (by omega) (by omega)
      (Or.inr ⟨a,am,miss⟩) _ (solved ps eq.le fun _ hp => hp.2)
    have lt := card_lt_card (show live s (fun p => (Valid s r p ∧ p a) ∧ ¬p P) (d+1)
        ⊂ s.powersetCard (d+1) from ⟨filter_subset _ _,fun h => miss (h am)⟩)
    rw [card_powersetCard,sym] at lt
    omega
  apply descend d _ (fun _ hp => hp.1.1) (by omega) (by omega) (Or.inl (by omega))
    _ (solved sa ea.le fun _ hp => hp.2)
  exact (card_le_card (filter_subset _ _)).trans (card_powersetCard _ _).le
end
end VSA.Width
#print axioms VSA.Width.high

import Frontier

namespace VSA.Stair
open VSA.Adaptive VSA.Width VSA.Pruned VSA.Frontier Finset
noncomputable section
open Classical

variable {s : Panel} {d r i j k : ℕ} {w : World} {F : ℕ → Family}

def Below (F : ℕ → Family) (w : World) (i : ℕ) :=
  (F i).filter fun a => ∃ q, w q ∧ ¬q a

def Chain (F : ℕ → Family) (j : ℕ) :=
  ∀ i < j, ∀ a ∈ F i, ∃ b ∈ F (i+1), a ⊆ b

theorem liftPath (chain : Chain F j) (ij : i ≤ j) {a : Panel} (ha : a ∈ F i) :
    ∃ b ∈ F j, a ⊆ b ∧ ∀ t, i ≤ t → t ≤ j → ∃ x ∈ F t, a ⊆ x ∧ x ⊆ b := by
  induction j, ij using Nat.le_induction with
  | base =>
    refine ⟨a,ha,Finset.Subset.refl _,?_⟩
    intro t l h
    obtain rfl : i = t := by omega
    exact ⟨a,ha,Finset.Subset.refl _,Finset.Subset.refl _⟩
  | succ j ij ih =>
    obtain ⟨b,hb,ab,g⟩ := ih (fun t l => chain t (by omega))
    obtain ⟨c,hc,bc⟩ := chain j (by omega) b hb
    refine ⟨c,hc,ab.trans bc,?_⟩
    intro t l h
    by_cases e : t = j+1
    · subst t
      exact ⟨c,hc,ab.trans bc,Finset.Subset.refl _⟩
    obtain ⟨x,m,u,v⟩ := g t l (by omega)
    exact ⟨x,m,u,v.trans bc⟩

def Fits (F : ℕ → Family) (w : World) (j k : ℕ) :=
  ∀ i ≤ j, (Below F w i).Nonempty → (Below F w i).card + j ≤ k+i

theorem descend (sub : ∀ i, F i ⊆ s.powersetCard i) (chain : Chain F j)
    (down : Down w) (fit : Fits F w j k) (inc : Panel) (sz : inc.card = j+1)
    (held : ∀ q, w q → Valid s r q ∧ inc ⊆ s ∧ ¬q inc)
    (cover : ∀ q, w q → ∀ x : Panel, Solves s q (some x) → x ∈ F x.card) :
    Win s w k := by
  induction k using Nat.strong_induction_on generalizing j w inc with
  | h k ih =>
    by_cases existsLive : ∃ i ≤ j, (Below F w i).Nonempty
    case neg =>
      apply done (some inc)
      intro q h
      obtain ⟨v,u,b⟩ := held q h
      refine ⟨u,b,?_⟩
      intro a m l
      by_contra no
      obtain ⟨x,g,e⟩ := least m no
      exact existsLive ⟨x.card,by omega,x,mem_filter.mpr ⟨cover q h x g,q,h,g.2.1⟩⟩
    let P := fun i => i ≤ j ∧ (Below F w i).Nonempty
    have ex : ∃ i, P i := existsLive
    obtain ⟨le,a,m⟩ := Nat.find_spec ex
    obtain ⟨ha,q,h,no⟩ := mem_filter.mp m
    obtain ⟨b,hb,_,g⟩ := liftPath chain le ha
    obtain ⟨bs,be⟩ := mem_powersetCard.mp (sub j hb)
    have pos := fit _ le ⟨a,m⟩
    have nz := card_pos.mpr (show (Below F w (Nat.find ex)).Nonempty from ⟨a,m⟩)
    cases k with
    | zero => omega
    | succ k =>
    apply query b bs
    · refine ih k (by omega) chain (fun p y => down p y.1) ?_ inc sz
        (fun p y => held p y.1) (fun p y => cover p y.1)
      intro i l ne
      let v : World := fun p => w p ∧ p b
      have u : Below F v i ⊆ Below F w i := by
        intro x hx
        obtain ⟨hx,p,y,z⟩ := mem_filter.mp hx
        exact mem_filter.mpr ⟨hx,p,y.1,z⟩
      have old := ne.mono u
      have ge : Nat.find ex ≤ i := Nat.find_min' ex ⟨l,old⟩
      obtain ⟨x,hx,ax,xb⟩ := g i ge l
      have live : x ∈ Below F w i :=
        mem_filter.mpr ⟨hx,q,h,fun y => no (down q h a x ax y)⟩
      have gone : x ∉ Below F v i := by
        intro y
        obtain ⟨_,p,hp,bad⟩ := mem_filter.mp y
        exact bad (down p hp.1 x b xb hp.2)
      have dec := card_lt_card (show Below F v i ⊂ Below F w i from
        ⟨u,fun rev => gone (rev live)⟩)
      change (Below F v i).card + j ≤ k+i
      have := fit i l old
      omega
    · cases j with
      | zero =>
        apply done (some b)
        intro p hp
        exact ⟨bs,hp.2,fun _ _ lt => by omega⟩
      | succ j =>
        refine ih k (by omega) (j := j) (fun i l => chain i (by omega)) (fun p y => down p y.1) ?_
          b be (fun p y => ⟨(held p y.1).1,bs,y.2⟩) (fun p y => cover p y.1)
        intro i l ne
        have u : Below F (fun p => w p ∧ ¬p b) i ⊆ Below F w i := by
          intro x hx
          obtain ⟨hx,p,y,z⟩ := mem_filter.mp hx
          exact mem_filter.mpr ⟨hx,p,y.1,z⟩
        have := fit i (by omega) (ne.mono u)
        have := card_le_card u
        omega


theorem projectFamily {A B : Family} {m : ℕ} (sub : A ⊆ B)
    (le : A.card ≤ m) (hi : m ≤ B.card) : ∃ T ⊆ B, A ⊆ T ∧ T.card = m := by
  obtain ⟨U,h,e⟩ := exists_subset_card_eq
    (show m-A.card ≤ (B \ A).card by rw [card_sdiff sub]; omega)
  have dis : Disjoint A U := disjoint_left.mpr fun _ a u => (mem_sdiff.mp (h u)).2 a
  exact ⟨A ∪ U,union_subset sub (h.trans sdiff_subset),subset_union_left,by
    rw [card_union_of_disjoint dis,e]; omega⟩

theorem extendStar {E : Family} {x m : ℕ} (sub : E ⊆ s.powersetCard i)
    (xs : x ∈ s) (lt : i < s.card) (sm : E.card ≤ m) (bg : m ≤ s.card.choose (i+1)) :
    ∃ D ⊆ s.powersetCard (i+1), D.card = m ∧
      (∀ a ∈ E, ∃ b ∈ D, a ⊆ b) ∧ (∀ a ∈ E, x ∉ a → insert x a ∈ D) := by
  have pick (a : Panel) (ha : a ∈ E) :
      ∃ b ∈ s.powersetCard (i+1), a ⊆ b ∧ (x ∉ a → insert x a = b) := by
    obtain ⟨u,v⟩ := mem_powersetCard.mp (sub ha)
    by_cases h : x ∈ a
    · obtain ⟨b,bs,ab,sz⟩ := project u (by omega : a.card ≤ i+1) lt
      exact ⟨b,mem_powersetCard.mpr ⟨bs,sz⟩,ab,fun n => (n h).elim⟩
    exact ⟨insert x a,mem_powersetCard.mpr ⟨insert_subset xs u,by rw [card_insert_of_not_mem h,v]⟩,
      subset_insert _ _,fun _ => rfl⟩
  choose! f hf using pick
  have u : E.image f ⊆ s.powersetCard (i+1) := by
    intro b hb
    obtain ⟨a,ma,rfl⟩ := mem_image.mp hb
    exact (hf a ma).1
  have lo : (E.image f).card ≤ m := card_image_le.trans sm
  obtain ⟨D,hD,ed,sz⟩ := projectFamily u lo (by rw [card_powersetCard]; exact bg)
  refine ⟨D,hD,sz,fun a ma => ⟨f a,ed (mem_image_of_mem f ma),(hf a ma).2.1⟩,?_⟩
  intro a ma no
  rw [(hf a ma).2.2 no]
  exact ed (mem_image_of_mem f ma)

def sizeAt (n d i : ℕ) :=
  if i = d ∨ i = d+1 then n.choose (d-1)+1 else n.choose i

def removed (d t i : ℕ) :=
  if t = d then 0 else
  if i = d then (t-1).choose (d-1) else
  if i = d+1 then (t-2).choose (d-1) else t.choose i

def Counts (n d : ℕ) : Prop :=
  ∀ t : Fin n, d ≤ t.val → ∀ i : Fin (t.val+1),
    sizeAt n d i.val + t.val + (t.val-d) ≤ n.choose (d-1)+1+i.val+removed d t.val i.val

instance (n d : ℕ) : Decidable (Counts n d) := by unfold Counts; infer_instance

def Pools (s : Panel) (d : ℕ) (D H : Family) (i : ℕ) :=
  if i = d then D else if i = d+1 then H else s.powersetCard i


variable {n t : ℕ}

theorem credit {x : ℕ} {A B : Family} (lift : ∀ a ∈ A, x ∉ a → insert x a ∈ B)
    (xs : x ∈ s) :
    (A.filter fun a => a ⊆ s.erase x).card ≤ (B.filter fun a => a ⊆ s).card := by
  let C := A.filter fun a => a ⊆ s.erase x
  have no (a) (h : a ∈ C) : x ∉ a := fun e => not_mem_erase x s ((mem_filter.mp h).2 e)
  have incl : C.image (insert x) ⊆ B.filter fun a => a ⊆ s := by
    intro b hb
    obtain ⟨a,m,rfl⟩ := mem_image.mp hb
    exact mem_filter.mpr ⟨lift a (mem_filter.mp m).1 (no a m),insert_subset xs ((mem_filter.mp m).2.trans (erase_subset _ _))⟩
  have inj : Set.InjOn (insert x : Panel → Panel) C := by
    intro a ha b hb e
    simpa [no a ha,no b hb] using congrArg (fun u : Panel => u.erase x) e
  have le := card_le_card incl
  rw [card_image_of_injOn inj] at le
  exact le

theorem plain {A : Panel} (u : A ⊆ range n) (i : ℕ) :
    ((range n).powersetCard i |>.filter fun a => a ⊆ A).card = A.card.choose i := by
  have e : ((range n).powersetCard i).filter (fun a => a ⊆ A) = A.powersetCard i := by
    ext a
    simp only [mem_filter,mem_powersetCard]
    exact ⟨fun h => ⟨h.2,h.1.2⟩,fun h => ⟨⟨h.1.trans u,h.2⟩,h.1⟩⟩
  rw [e,card_powersetCard]

theorem starCredit {D H : Family} (pos : 2 ≤ d) (dt : d < t) (tn : t ≤ n)
    (first : ∀ a ∈ (range n).powersetCard (d-1), 0 ∉ a → insert 0 a ∈ D)
    (second : ∀ a ∈ D, 1 ∉ a → insert 1 a ∈ H) (i : ℕ) :
    removed d t i ≤ ((Pools (range n) d D H i).filter fun a => a ⊆ range t).card := by
  have u : range t ⊆ range n := range_mono tn
  have a : 0 ∈ range t := mem_range.mpr (by omega)
  have b : 1 ∈ range t := mem_range.mpr (by omega)
  unfold removed Pools
  rw [if_neg (by omega : t ≠ d)]
  by_cases e : i = d
  · rw [if_pos e,if_pos e]
    have h := credit first a
    rw [plain ((erase_subset _ _).trans u),card_erase_of_mem a,card_range] at h
    exact h
  rw [if_neg e,if_neg e]
  by_cases f : i = d+1
  · rw [if_pos f,if_pos f]
    have m : 0 ∈ (range t).erase 1 := mem_erase.mpr ⟨by decide,a⟩
    have h := (credit first m).trans (credit second b)
    rw [plain ((erase_subset _ _).trans ((erase_subset _ _).trans u)),
      card_erase_of_mem m,card_erase_of_mem b,card_range] at h
    exact h
  rw [if_neg f,if_neg f,plain u,card_range]


set_option maxHeartbeats 1500000 in
theorem ascend (dn : d < n) (cnt : Counts n d)
    (sub : ∀ i, F i ⊆ (range n).powersetCard i) (chain : Chain F n)
    (sizes : ∀ i, (F i).card = sizeAt n d i)
    (creditAt : ∀ t, d < t → t ≤ n → ∀ i,
      removed d t i ≤ ((F i).filter fun a => a ⊆ range t).card)
    (dt : d ≤ t) (tn : t ≤ n) (budget : n.choose (d-1)+2 = k+(t-d))
    (ok : ∀ q, w q → Valid (range n) r q)
    (prior : d < t → ∀ q, w q → q (range t))
    (cover : ∀ q, w q → ∀ x : Panel, Solves (range n) q (some x) → x ∈ F x.card) :
    Win (range n) w k := by
  induction k using Nat.strong_induction_on generalizing t w with
  | h k ih =>
    by_cases stop : t = n
    · subst t
      exact done none (prior dn)
    have lt : t < n := by omega
    have chk (i : ℕ) (l : i ≤ t) :
        sizeAt n d i + t + (t-d) ≤ n.choose (d-1)+1+i+removed d t i :=
      cnt ⟨t,lt⟩ dt ⟨i,Nat.lt_succ_of_le l⟩
    have cap := chk 0 (Nat.zero_le _)
    have z : removed d t 0 ≤ sizeAt n d 0 := by
      by_cases e : t = d
      · simp [removed,e]
      rw [← sizes]
      exact (creditAt t (by omega) tn 0).trans (card_le_card (filter_subset _ _))
    cases k with
    | zero => omega
    | succ k =>
      have u : range (t+1) ⊆ range n := range_mono lt
      apply query _ u
      · exact ih k (by omega) (t := t+1) (by omega) lt (by omega)
          (fun q h => ok q h.1) (fun _ q h => h.2) (fun q h => cover q h.1)
      refine VSA.Stair.descend sub (j := t) (fun i l => chain i (by omega))
        (fun q h => (ok q h.1).1) ?_ (range (t+1)) (card_range _)
        (fun q h => ⟨ok q h.1,u,h.2⟩) (fun q h => cover q h.1)
      intro i l _
      let v : World := fun q => w q ∧ ¬q (range (t+1))
      have bound : (Below F v i).card + removed d t i ≤ (F i).card := by
        by_cases e : t = d
        · rw [show removed d t i = 0 by simp [removed,e],add_zero]
          exact card_le_card (filter_subset _ _)
        let C := (F i).filter fun a => a ⊆ range t
        have dis : Disjoint (Below F v i) C := by
          apply disjoint_left.mpr
          intro a ma ca
          obtain ⟨_,q,h,no⟩ := mem_filter.mp ma
          exact no ((ok q h.1).1 _ _ (mem_filter.mp ca).2 (prior (by omega) q h.1))
        have g := card_le_card (show Below F v i ∪ C ⊆ F i from
          union_subset (filter_subset _ _) (filter_subset _ _))
        rw [card_union_of_disjoint dis] at g
        exact (Nat.add_le_add_left (creditAt t (by omega) tn i) _).trans g
      rw [sizes] at bound
      change (Below F v i).card + t ≤ k+i
      have := chk i l
      omega


set_option maxHeartbeats 2400000 in
theorem exactLine (odd : n = 2*d+1) (pos : 2 ≤ d) (rank : d+1 ≤ r)
    (room : n.choose (d-1)+1 < n.choose d) (cnt : Counts n d)
    (p : ℝ) (hi : p ≤ 1) :
    Executable (range n) r p (((n.choose d : ℝ)+3/2)*p-1/2) ↔
      1 ≤ (2*(n.choose d : ℝ)-2*(n.choose (d-1) : ℝ)-1)*p := by
  let s := range n
  let m := n.choose (d-1)+1
  have sn : s.card = n := card_range _
  have ps (i : ℕ) : (s.powersetCard i).card = n.choose i := by rw [card_powersetCard,sn]
  have sym : n.choose (d+1) = n.choose d := by
    have g := Nat.choose_symm (by omega : d ≤ n)
    rw [show n-d = d+1 by omega] at g
    exact g
  obtain ⟨D,ds,dc,dl,df⟩ := extendStar (s := s) (i := d-1) (m := m)
    (Finset.Subset.refl _) (show 0 ∈ s from mem_range.mpr (by omega)) (by omega)
    (by rw [ps]; unfold m; omega) (by rw [sn,show d-1+1 = d by omega]; exact room.le)
  rw [show d-1+1 = d by omega] at ds
  obtain ⟨H,hs,hc,hl,hf⟩ := extendStar ds (show 1 ∈ s from mem_range.mpr (by omega))
    (by omega) dc.le (by rw [sn,sym]; exact room.le)
  let F := Pools s d D H
  have sub (i : ℕ) : F i ⊆ s.powersetCard i := by
    unfold F Pools
    split
    · subst i; exact ds
    split
    · subst i; exact hs
    exact Finset.Subset.refl _
  have sz (i : ℕ) : (F i).card = sizeAt n d i := by
    by_cases e : i = d
    · simp [F,Pools,sizeAt,e,dc,m]
    by_cases f : i = d+1
    · simp [F,Pools,sizeAt,f,hc,m]
    simp [F,Pools,sizeAt,e,f,ps]
  have ch : Chain F n := by
    intro i l a ha
    by_cases e : i+1 = d
    · have h : a ∈ s.powersetCard (d-1) := by
        rw [show d-1 = i by omega]
        exact sub i ha
      simpa [F,Pools,e] using dl a h
    by_cases f : i = d
    · subst i
      simpa [F,Pools] using hl a (by simpa [F,Pools] using ha)
    obtain ⟨u,v⟩ := mem_powersetCard.mp (sub i ha)
    obtain ⟨b,bs,ab,be⟩ := project u (by omega : a.card ≤ i+1) (by omega)
    refine ⟨b,?_,ab⟩
    rw [show F (i+1) = s.powersetCard (i+1) by simp [F,Pools,e,f]]
    exact mem_powersetCard.mpr ⟨bs,be⟩
  let holes := (s.powersetCard d \ D) ∪ (s.powersetCard (d+1) \ H)
  have he : holes.card = (n.choose d-m)+(n.choose d-m) := by
    have dis : Disjoint (s.powersetCard d \ D) (s.powersetCard (d+1) \ H) := by
      apply disjoint_left.mpr
      intro a h g
      have := (mem_powersetCard.mp (mem_sdiff.mp h).1).2
      have := (mem_powersetCard.mp (mem_sdiff.mp g).1).2
      omega
    unfold holes
    rw [card_union_of_disjoint dis,card_sdiff ds,card_sdiff hs,dc,hc,ps,ps,sym]
  have pl : Win s (fun q => Valid s r q ∧ ∀ x ∈ holes, ¬Solves s q (some x)) (m+1) := by
    refine ascend (d := d) (t := d) (by omega) cnt sub ch sz (fun t l h =>
      starCredit pos l h df hf) le_rfl (by omega) (by unfold m; omega)
      (fun q h => h.1) (fun u => ((Nat.lt_irrefl d) u).elim) ?_
    intro q h x g
    have a : x ∈ s.powersetCard x.card := mem_powersetCard.mpr ⟨g.1,rfl⟩
    unfold F Pools
    split
    next e =>
      exact Classical.byContradiction fun lost => h.2 x (mem_union_left _ (mem_sdiff.mpr ⟨mem_powersetCard.mpr ⟨g.1,e⟩,lost⟩)) g
    split
    next e =>
      exact Classical.byContradiction fun lost => h.2 x (mem_union_right _ (mem_sdiff.mpr ⟨mem_powersetCard.mpr ⟨g.1,e⟩,lost⟩)) g
    exact a
  have eq : 2*m+holes.card = 2*n.choose d := by unfold m at he ⊢; omega
  have a := interval (s := s) (d := d) (by omega) pos rank holes
    (by unfold m at he; omega) (by rw [sn]; exact eq) (by rw [sn]; exact pl) p hi
  rw [sn] at a
  have cast : 2*((n.choose (d-1) : ℝ)+1)+holes.card = 2*(n.choose d : ℝ) := by
    unfold m at eq
    exact_mod_cast eq
  rw [show 2*(n.choose d : ℝ)-2*(n.choose (d-1) : ℝ)-1 = holes.card+1 by linarith]
  exact a

set_option maxHeartbeats 4000000

theorem nine (rank : 5 ≤ r) (p : ℝ) (hi : p ≤ 1) :
    Executable (range 9) r p ((126+3/2)*p-1/2) ↔ 1 ≤ 83*p := by
  have h := exactLine (n := 9) (d := 4) (by decide) (by decide) rank (by decide)
    (by decide +kernel) p hi
  rw [show Nat.choose 9 4 = 126 by decide,show Nat.choose 9 (4-1) = 84 by decide] at h
  norm_num at h ⊢
  exact h

theorem eleven (rank : 6 ≤ r) (p : ℝ) (hi : p ≤ 1) :
    Executable (range 11) r p ((462+3/2)*p-1/2) ↔ 1 ≤ 263*p := by
  have h := exactLine (n := 11) (d := 5) (by decide) (by decide) rank (by decide)
    (by decide +kernel) p hi
  rw [show Nat.choose 11 5 = 462 by decide,show Nat.choose 11 (5-1) = 330 by decide] at h
  norm_num at h ⊢
  exact h

end
end VSA.Stair
#print axioms VSA.Stair.descend
#print axioms VSA.Stair.exactLine
#print axioms VSA.Stair.nine
#print axioms VSA.Stair.eleven

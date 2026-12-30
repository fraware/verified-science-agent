import Width

namespace VSA.Pairs
open Finset VSA.Adaptive VSA.Width
noncomputable section
open Classical
variable {s : Panel} {w : World} {A : ℕ → Panel} {m n k : ℕ}

structure Order (s : Panel) (A : ℕ → Panel) (n : ℕ) : Prop where
  mono : Monotone A
  sub : ∀ i, A i ⊆ s
  size : ∀ i, i ≤ n → (A i).card = i

theorem ordering (s : Panel) : ∃ A, Order s A s.card := by
  suffices aux : ∀ n ≤ s.card, ∃ A, Order s A n from aux _ le_rfl
  intro n
  induction n with
  | zero => exact fun _ => ⟨fun _ => ∅,fun _ _ _ => le_rfl,fun _ => empty_subset _,
      fun i hi => by simp [Nat.eq_zero_of_le_zero hi]⟩
  | succ n ih =>
    intro h
    obtain ⟨F,u⟩ := ih (by omega)
    obtain ⟨b,bs,ab,sz⟩ := project (u.sub n) (show (F n).card ≤ n+1 by rw [u.size n le_rfl]; omega) h
    refine ⟨fun i => if i ≤ n then F i else b,?_,?_,?_⟩
    · intro i j ij
      change (if i ≤ n then F i else b) ⊆ (if j ≤ n then F j else b)
      split <;> split
      · exact u.mono ij
      · exact (show F i ⊆ F n from u.mono (by omega)).trans ab
      · omega
      · exact le_rfl
    · intro i
      split
      · exact u.sub _
      · exact bs
    intro i hi
    split
    · exact u.size _ (by omega)
    · omega

def cap (m i : ℕ) := min (i/2*2) (2*m)
def Groups (A : ℕ → Panel) (m n : ℕ) (p : Oracle) :=
  (∀ i < m, p (A (2*i+2) \ A (2*i))) ∧ p (A n \ A (2*m))

theorem group {p : Oracle} (o : Order s A n) (v : Valid s 1 p)
    (g : Groups A m n p) (j : ℕ) (lt : j < n) :
    p (A (j+1) \ A (cap m j)) := by
  by_cases h : j < 2*m
  · apply v.1 _ _ _ (g.1 (j/2) (by omega))
    exact sdiff_subset_sdiff (o.mono (by omega)) (o.mono (by unfold cap; omega))
  apply v.1 _ _ _ g.2
  exact sdiff_subset_sdiff (o.mono (by omega)) (o.mono (by unfold cap; omega))

theorem single {p : Oracle} (o : Order s A n) (v : Valid s 1 p)
    (g : Groups A m n p) (i : ℕ) (le : i ≤ 2*m) (hi : i ≤ n)
    (a : Panel) (sub : a ⊆ A i) (sz : a.card = 1) : p a := by
  obtain ⟨x,rfl⟩ := card_eq_one.mp sz
  induction i with
  | zero =>
    have := card_le_card sub
    rw [o.size _ (Nat.zero_le _),card_singleton] at this
    omega
  | succ i ih =>
    by_cases h : x ∈ A i
    · exact ih (by omega) (by omega) (singleton_subset_iff.mpr h)
    apply v.1 _ _ _ (group o v g i hi)
    exact singleton_subset_iff.mpr (mem_sdiff.mpr ⟨singleton_subset_iff.mp sub,
      fun hx => h (o.mono (show cap m i ≤ i by unfold cap; omega) hx)⟩)

theorem edge {j : ℕ} (o : Order s A n) (lt : j < n) (cost : cap m j ≤ 2^k)
    (inv : ∀ p, w p → Valid s 1 p ∧ Safe s 1 p ∧ Groups A m n p ∧ p (A j) ∧ ¬p (A (j+1))) :
    Win s w k := by
  let a := A (cap m j)
  have ca : cap m j ≤ j := by unfold cap; omega
  have ab : A j ⊆ A (j+1) := o.mono (by omega)
  have diff : (A (j+1) \ A j).card = 1 := by
    rw [card_sdiff ab,o.size _ lt,o.size _ (by omega)]; omega
  obtain ⟨x,hx⟩ := card_eq_one.mp diff
  have mx := mem_sdiff.mp (show x ∈ A (j+1) \ A j by rw [hx]; simp)
  have sub : insert x a ⊆ s := (insert_subset mx.1
    (show a ⊆ A (j+1) from o.mono (by omega))).trans (o.sub _)
  have bad (p) (hp : w p) : ¬p (insert x a) := by
    obtain ⟨v,_,g,pass,fail⟩ := inv p hp
    obtain ⟨t,ts,nt,sz⟩ := v.2 _ (o.sub _) fail
    have xt : x ∈ t := by
      by_contra no
      apply nt (v.1 _ _ _ pass)
      intro y hy
      by_contra ny
      have e : y ∈ A (j+1) \ A j := mem_sdiff.mpr ⟨ts hy,ny⟩
      rw [hx,mem_singleton] at e
      exact no (e ▸ hy)
    have meet : ∃ y ∈ t, y ∈ a := by
      by_contra! h
      exact nt (v.1 _ _ (fun y hy => mem_sdiff.mpr ⟨ts hy,h y hy⟩) (group o v g j lt))
    obtain ⟨y,yt,ya⟩ := meet
    have ne : x ≠ y := fun e => mx.2 (o.mono ca (e.symm ▸ ya : x ∈ a))
    have eq := eq_of_subset_of_card_le (insert_subset xt (singleton_subset_iff.mpr yt))
      (by simp [ne]; omega)
    intro good
    apply nt
    rw [← eq]
    exact v.1 _ _ (insert_subset_insert x (singleton_subset_iff.mpr ya)) good
  have xs : ({x} : Panel) ⊆ insert x a := singleton_subset_iff.mpr (mem_insert_self _ _)
  rw [← zero_add k]
  apply pivot (r := 1) {x} (insert x a) k xs sub
  · rw [card_sdiff xs,card_singleton,card_insert_of_not_mem
      (show x ∉ a from fun h => mx.2 (o.mono ca h))]
    unfold a
    rw [o.size _ (by omega)]
    omega
  · exact fun p h => ⟨(inv p h).1,(inv p h).2.1 _ (xs.trans sub) (by simp),bad p h⟩
  intro c i xc ic ib
  have pair : insert i ({x} : Panel) ⊆ insert i c := insert_subset_insert _ xc
  apply done (some (insert i {x}))
  intro p h
  obtain ⟨v,safe,_⟩ := inv p h.1
  have ix : i ≠ x := fun e => ic (e.symm ▸ singleton_subset_iff.mp xc)
  refine ⟨pair.trans (ib.trans sub),?_,fun u hu lt' => safe u hu (by simp [ix] at lt'; omega)⟩
  obtain ⟨t,ts,nt,sz⟩ := v.2 _ (ib.trans sub) h.2.2
  have it : i ∈ t := by
    by_contra no
    exact nt (v.1 _ _ (fun y hy => (mem_insert.mp (ts hy)).resolve_left
      (fun e => no (e ▸ hy))) h.2.1)
  have xt : x ∈ t := by
    by_contra no
    apply nt (v.1 _ _ _ (inv p h.1).2.2.2.1)
    intro y hy
    exact o.mono ca ((mem_insert.mp (ib (ts hy))).resolve_left (fun e => no (e ▸ hy)))
  have eq := eq_of_subset_of_card_le (insert_subset it (singleton_subset_iff.mpr xt))
    (by simp [ix]; omega)
  rwa [eq]

inductive Plan (m n : ℕ) : ℕ → ℕ → ℕ → Prop
  | edge {a k} : a < n → cap m a ≤ 2^k → Plan m n a (a+1) k
  | ok {k} : Plan m n n (n+1) k
  | fork {a b k} (c : ℕ) : Plan m n a c k → Plan m n c b k → Plan m n a b (k+1)

theorem bounds {i j : ℕ} (pl : Plan m n i j k) : i < j ∧ j ≤ n+1 := by
  induction pl <;> omega

theorem execute {a b : ℕ} (o : Order s A n) (plan : Plan m n a b k)
    (inv : ∀ p, w p → Valid s 1 p ∧ Safe s 1 p ∧ Groups A m n p ∧ p (A a) ∧
      (if b ≤ n then ¬p (A b) else p (A n) → p s)) : Win s w k := by
  induction plan generalizing w with
  | edge lt cost =>
    apply edge o lt cost
    intro p hp
    simpa only [if_pos (show _+1 ≤ n from lt)] using inv p hp
  | ok =>
    apply done none
    intro p hp
    obtain ⟨_,_,_,pass,h⟩ := inv p hp
    rw [if_neg (by omega : ¬n+1 ≤ n)] at h
    exact h pass
  | fork c left right il ir =>
    have := bounds right
    apply query (A c) (o.sub _)
    · apply ir
      intro p hp
      obtain ⟨v,f,g,_,last⟩ := inv p hp.1
      exact ⟨v,f,g,hp.2,last⟩
    apply il
    intro p hp
    obtain ⟨v,f,g,pass,_⟩ := inv p hp.1
    exact ⟨v,f,g,pass,by rw [if_pos (by omega : c ≤ n)]; exact hp.2⟩

def extra (n : ℕ) := if n % 2 = 0 then 0 else if n = 5 then 3 else 5
def count (n : ℕ) := (n-extra n)/2

private theorem search4 : Plan 2 4 2 5 3 :=
  (.fork 3 (.edge (by decide) (by decide)) 
    (.fork 4 (.edge (by decide) (by decide)) .ok))
private theorem search5 : Plan 1 5 2 6 3 :=
  (.fork 4 
    (.fork 3 (.edge (by decide) (by decide)) (.edge (by decide) (by decide))) 
    (.fork 5 (.edge (by decide) (by decide)) .ok))
private theorem search6 : Plan 3 6 2 7 4 :=
  (.fork 5 
    (.fork 4 
    (.fork 3 (.edge (by decide) (by decide)) (.edge (by decide) (by decide))) (.edge (by decide) (by decide))) 
    (.fork 6 (.edge (by decide) (by decide)) .ok))
private theorem search7 : Plan 1 7 2 8 4 :=
  (.fork 5 
    (.fork 3 (.edge (by decide) (by decide)) 
    (.fork 4 (.edge (by decide) (by decide)) (.edge (by decide) (by decide)))) 
    (.fork 6 (.edge (by decide) (by decide)) 
    (.fork 7 (.edge (by decide) (by decide)) .ok)))
private theorem search9 : Plan 2 9 2 10 5 :=
  (.fork 6 
    (.fork 4 
    (.fork 3 (.edge (by decide) (by decide)) (.edge (by decide) (by decide))) 
    (.fork 5 (.edge (by decide) (by decide)) (.edge (by decide) (by decide)))) 
    (.fork 8 
    (.fork 7 (.edge (by decide) (by decide)) (.edge (by decide) (by decide))) 
    (.fork 9 (.edge (by decide) (by decide)) .ok)))
private theorem search10 : Plan 5 10 2 11 6 :=
  (.fork 7 
    (.fork 4 
    (.fork 3 (.edge (by decide) (by decide)) (.edge (by decide) (by decide))) 
    (.fork 6 
    (.fork 5 (.edge (by decide) (by decide)) (.edge (by decide) (by decide))) (.edge (by decide) (by decide)))) 
    (.fork 9 
    (.fork 8 (.edge (by decide) (by decide)) (.edge (by decide) (by decide))) 
    (.fork 10 (.edge (by decide) (by decide)) .ok)))
private theorem search11 : Plan 3 11 2 12 6 :=
  (.fork 8 
    (.fork 6 
    (.fork 4 
    (.fork 3 (.edge (by decide) (by decide)) (.edge (by decide) (by decide))) 
    (.fork 5 (.edge (by decide) (by decide)) (.edge (by decide) (by decide)))) 
    (.fork 7 (.edge (by decide) (by decide)) (.edge (by decide) (by decide)))) 
    (.fork 10 
    (.fork 9 (.edge (by decide) (by decide)) (.edge (by decide) (by decide))) 
    (.fork 11 (.edge (by decide) (by decide)) .ok)))
private theorem search12 : Plan 6 12 2 13 7 :=
  (.fork 8 
    (.fork 5 
    (.fork 3 (.edge (by decide) (by decide)) 
    (.fork 4 (.edge (by decide) (by decide)) (.edge (by decide) (by decide)))) 
    (.fork 6 (.edge (by decide) (by decide)) 
    (.fork 7 (.edge (by decide) (by decide)) (.edge (by decide) (by decide))))) 
    (.fork 11 
    (.fork 10 
    (.fork 9 (.edge (by decide) (by decide)) (.edge (by decide) (by decide))) (.edge (by decide) (by decide))) 
    (.fork 12 (.edge (by decide) (by decide)) .ok)))
private theorem search13 : Plan 4 13 2 14 7 :=
  (.fork 8 
    (.fork 5 
    (.fork 3 (.edge (by decide) (by decide)) 
    (.fork 4 (.edge (by decide) (by decide)) (.edge (by decide) (by decide)))) 
    (.fork 6 (.edge (by decide) (by decide)) 
    (.fork 7 (.edge (by decide) (by decide)) (.edge (by decide) (by decide))))) 
    (.fork 11 
    (.fork 9 (.edge (by decide) (by decide)) 
    (.fork 10 (.edge (by decide) (by decide)) (.edge (by decide) (by decide)))) 
    (.fork 12 (.edge (by decide) (by decide)) 
    (.fork 13 (.edge (by decide) (by decide)) .ok))))
private theorem search14 : Plan 7 14 2 15 8 :=
  (.fork 8 
    (.fork 5 
    (.fork 3 (.edge (by decide) (by decide)) 
    (.fork 4 (.edge (by decide) (by decide)) (.edge (by decide) (by decide)))) 
    (.fork 6 (.edge (by decide) (by decide)) 
    (.fork 7 (.edge (by decide) (by decide)) (.edge (by decide) (by decide))))) 
    (.fork 11 
    (.fork 9 (.edge (by decide) (by decide)) 
    (.fork 10 (.edge (by decide) (by decide)) (.edge (by decide) (by decide)))) 
    (.fork 13 
    (.fork 12 (.edge (by decide) (by decide)) (.edge (by decide) (by decide))) 
    (.fork 14 (.edge (by decide) (by decide)) .ok))))
private theorem search15 : Plan 5 15 2 16 8 :=
  (.fork 9 
    (.fork 5 
    (.fork 3 (.edge (by decide) (by decide)) 
    (.fork 4 (.edge (by decide) (by decide)) (.edge (by decide) (by decide)))) 
    (.fork 7 
    (.fork 6 (.edge (by decide) (by decide)) (.edge (by decide) (by decide))) 
    (.fork 8 (.edge (by decide) (by decide)) (.edge (by decide) (by decide))))) 
    (.fork 12 
    (.fork 10 (.edge (by decide) (by decide)) 
    (.fork 11 (.edge (by decide) (by decide)) (.edge (by decide) (by decide)))) 
    (.fork 14 
    (.fork 13 (.edge (by decide) (by decide)) (.edge (by decide) (by decide))) 
    (.fork 15 (.edge (by decide) (by decide)) .ok))))
private theorem search16 : Plan 8 16 2 17 9 :=
  (.fork 9 
    (.fork 5 
    (.fork 3 (.edge (by decide) (by decide)) 
    (.fork 4 (.edge (by decide) (by decide)) (.edge (by decide) (by decide)))) 
    (.fork 7 
    (.fork 6 (.edge (by decide) (by decide)) (.edge (by decide) (by decide))) 
    (.fork 8 (.edge (by decide) (by decide)) (.edge (by decide) (by decide))))) 
    (.fork 13 
    (.fork 11 
    (.fork 10 (.edge (by decide) (by decide)) (.edge (by decide) (by decide))) 
    (.fork 12 (.edge (by decide) (by decide)) (.edge (by decide) (by decide)))) 
    (.fork 15 
    (.fork 14 (.edge (by decide) (by decide)) (.edge (by decide) (by decide))) 
    (.fork 16 (.edge (by decide) (by decide)) .ok))))
private theorem search17 : Plan 6 17 2 18 9 :=
  (.fork 10 
    (.fork 6 
    (.fork 4 
    (.fork 3 (.edge (by decide) (by decide)) (.edge (by decide) (by decide))) 
    (.fork 5 (.edge (by decide) (by decide)) (.edge (by decide) (by decide)))) 
    (.fork 8 
    (.fork 7 (.edge (by decide) (by decide)) (.edge (by decide) (by decide))) 
    (.fork 9 (.edge (by decide) (by decide)) (.edge (by decide) (by decide))))) 
    (.fork 14 
    (.fork 12 
    (.fork 11 (.edge (by decide) (by decide)) (.edge (by decide) (by decide))) 
    (.fork 13 (.edge (by decide) (by decide)) (.edge (by decide) (by decide)))) 
    (.fork 16 
    (.fork 15 (.edge (by decide) (by decide)) (.edge (by decide) (by decide))) 
    (.fork 17 (.edge (by decide) (by decide)) .ok))))
private theorem search18 : Plan 9 18 2 19 10 :=
  (.fork 10 
    (.fork 6 
    (.fork 4 
    (.fork 3 (.edge (by decide) (by decide)) (.edge (by decide) (by decide))) 
    (.fork 5 (.edge (by decide) (by decide)) (.edge (by decide) (by decide)))) 
    (.fork 8 
    (.fork 7 (.edge (by decide) (by decide)) (.edge (by decide) (by decide))) 
    (.fork 9 (.edge (by decide) (by decide)) (.edge (by decide) (by decide))))) 
    (.fork 14 
    (.fork 12 
    (.fork 11 (.edge (by decide) (by decide)) (.edge (by decide) (by decide))) 
    (.fork 13 (.edge (by decide) (by decide)) (.edge (by decide) (by decide)))) 
    (.fork 16 
    (.fork 15 (.edge (by decide) (by decide)) (.edge (by decide) (by decide))) 
    (.fork 17 (.edge (by decide) (by decide)) 
    (.fork 18 (.edge (by decide) (by decide)) .ok)))))
private theorem search19 : Plan 7 19 2 20 10 :=
  (.fork 11 
    (.fork 6 
    (.fork 4 
    (.fork 3 (.edge (by decide) (by decide)) (.edge (by decide) (by decide))) 
    (.fork 5 (.edge (by decide) (by decide)) (.edge (by decide) (by decide)))) 
    (.fork 8 
    (.fork 7 (.edge (by decide) (by decide)) (.edge (by decide) (by decide))) 
    (.fork 9 (.edge (by decide) (by decide)) 
    (.fork 10 (.edge (by decide) (by decide)) (.edge (by decide) (by decide)))))) 
    (.fork 15 
    (.fork 13 
    (.fork 12 (.edge (by decide) (by decide)) (.edge (by decide) (by decide))) 
    (.fork 14 (.edge (by decide) (by decide)) (.edge (by decide) (by decide)))) 
    (.fork 17 
    (.fork 16 (.edge (by decide) (by decide)) (.edge (by decide) (by decide))) 
    (.fork 18 (.edge (by decide) (by decide)) 
    (.fork 19 (.edge (by decide) (by decide)) .ok)))))
theorem smallPlan (lo : 4 ≤ n) (hi : n < 20) (ne : n ≠ 8) :
    Plan (count n) n 2 (n+1) (n/2+1) := by
  by_cases e4 : n = 4
  · subst n; exact search4
  by_cases e5 : n = 5
  · subst n; exact search5
  by_cases e6 : n = 6
  · subst n; exact search6
  by_cases e7 : n = 7
  · subst n; exact search7
  by_cases e9 : n = 9
  · subst n; exact search9
  by_cases e10 : n = 10
  · subst n; exact search10
  by_cases e11 : n = 11
  · subst n; exact search11
  by_cases e12 : n = 12
  · subst n; exact search12
  by_cases e13 : n = 13
  · subst n; exact search13
  by_cases e14 : n = 14
  · subst n; exact search14
  by_cases e15 : n = 15
  · subst n; exact search15
  by_cases e16 : n = 16
  · subst n; exact search16
  by_cases e17 : n = 17
  · subst n; exact search17
  by_cases e18 : n = 18
  · subst n; exact search18
  by_cases e19 : n = 19
  · subst n; exact search19
  omega
private theorem startPlan : Plan 4 8 2 6 4 :=
  (.fork 4 (.fork 3 (.edge (by decide) (by decide)) (.edge (by decide) (by decide))) (.fork 5 (.edge (by decide) (by decide)) (.edge (by decide) (by decide))))
private theorem lastPlan : Plan 1 8 2 9 4 :=
  (.fork 5 (.fork 3 (.edge (by decide) (by decide)) (.fork 4 (.edge (by decide) (by decide)) (.edge (by decide) (by decide)))) (.fork 7 (.fork 6 (.edge (by decide) (by decide)) (.edge (by decide) (by decide))) (.fork 8 (.edge (by decide) (by decide)) .ok)))
private theorem fivePlan : Plan 2 5 2 5 3 :=
  (.fork 4 (.fork 3 (.edge (by decide) (by decide)) (.edge (by decide) (by decide))) (.edge (by decide) (by decide)))
private theorem threePlan : Plan 1 3 2 3 1 :=
  (.edge (by decide) (by decide))

def Paired (A : ℕ → Panel) (m : ℕ) (p : Oracle) :=
  ∀ i < m, p (A (2*i+2) \ A (2*i))

theorem first {p : Oracle} (o : Order s A n) (pos : 0 < m)
    (g : Paired A m p) : p (A 2) := by
  have h := g 0 pos
  rwa [show A (2*0) = ∅ from card_eq_zero.mp (o.size 0 (Nat.zero_le _)),sdiff_empty] at h

theorem safe {p : Oracle} (o : Order s A n) (eq : s.card = n)
    (v : Valid s 1 p) (g : Groups A m n p) (pos : 0 < m) : Safe s 1 p := by
  intro a sub sz
  by_cases z : a.card = 0
  · rw [card_eq_zero.mp z]
    exact v.1 _ _ (empty_subset _) (first o pos g.1)
  have size : a.card = 1 := by omega
  by_cases h : a ⊆ A (2*m)
  · exact single o v g (min (2*m) n) (by omega) (by omega) a (by
      rcases le_total (2*m) n with le|le
      · rwa [min_eq_left le]
      rw [min_eq_right le,eq_of_subset_of_card_le (o.sub n) (by rw [o.size n le_rfl,eq])]
      exact sub) size
  obtain ⟨i,rfl⟩ := card_eq_one.mp size
  apply v.1 _ _ _ g.2
  rw [eq_of_subset_of_card_le (o.sub n) (by rw [o.size n le_rfl,eq])]
  exact singleton_subset_iff.mpr (mem_sdiff.mpr ⟨singleton_subset_iff.mp sub,
    fun hi => h (singleton_subset_iff.mpr hi)⟩)

theorem eight (o : Order s A 8) (eq : s.card = 8)
    (inv : ∀ p, w p → Valid s 1 p ∧ Groups A 4 8 p) : Win s w 5 := by
  apply query (A 6) (o.sub _)
  · let B := fun i => A 8 \ A (8-i)
    have ord : Order s B 8 := by
      refine ⟨fun i j le => sdiff_subset_sdiff (Finset.Subset.refl _) (o.mono (by omega)),
        fun _ => sdiff_subset.trans (o.sub _),?_⟩
      intro i hi
      unfold B
      rw [card_sdiff (show A (8-i) ⊆ A 8 from o.mono (by omega)),o.size _ le_rfl,
        o.size _ (by omega)]
      omega
    apply execute ord lastPlan
    intro p hp
    obtain ⟨v,g⟩ := inv p hp.1
    have pb : p (B 2) := g.1 3 (by decide)
    refine ⟨v,safe o eq v g (by decide),⟨?_,?_⟩,pb,?_⟩
    · intro i hi
      rw [show i = 0 by omega]
      exact v.1 _ _ sdiff_subset pb
    · apply v.1 _ _ _ hp.2
      intro x hx
      obtain ⟨h,no⟩ := mem_sdiff.mp hx
      by_contra ng
      exact no (mem_sdiff.mpr ⟨(mem_sdiff.mp h).1,ng⟩)
    simp only [if_neg (by decide : ¬9 ≤ 8)]
    rw [eq_of_subset_of_card_le (ord.sub 8) (by rw [ord.size _ le_rfl,eq])]
    exact id
  apply execute o startPlan
  intro p hp
  obtain ⟨v,g⟩ := inv p hp.1
  exact ⟨v,safe o eq v g (by decide),g,first o (by decide : 0 < 4) g.1,
    by rw [if_pos (by decide : 6 ≤ 8)]; exact hp.2⟩

theorem complete (o : Order s A n) (eq : s.card = n) (lo : 4 ≤ n) (hi : n < 20)
    (inv : ∀ p, w p → Valid s 1 p ∧ Groups A (count n) n p) : Win s w (n/2+1) := by
  by_cases e : n = 8
  · subst n
    exact eight o eq inv
  have pos : 0 < count n := by unfold count extra; split_ifs <;> omega
  apply execute o (smallPlan lo hi e)
  intro p hp
  obtain ⟨v,g⟩ := inv p hp
  refine ⟨v,safe o eq v g pos,g,first o pos g.1,?_⟩
  rw [if_neg (by omega : ¬n+1 ≤ n),eq_of_subset_of_card_le (o.sub n)
    (by rw [o.size _ le_rfl,eq])]
  exact id

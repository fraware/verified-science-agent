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
      split <;> split
      · exact u.mono ij
      · next h _ => exact (show F i ⊆ F n from u.mono h).trans ab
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

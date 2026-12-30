import Direct
namespace VSA.Direct
open Finset VSA.Adaptive VSA.Search VSA.Width
variable {s a b : Panel} {f : Test} {n : ℕ}

def pivotRun (f : Test) (next : Panel → ℕ → Result) : ℕ → Panel → Panel → Result
  | 0, a, b => next a (first (b \ a))
  | k+1, a, b =>
    let c := a ∪ takeSet (b \ a) (min (2^k) (b \ a).card)
    push c (if f c then pivotRun f next k c b else pivotRun f next k a c)

theorem pivotSpec (next : Panel → ℕ → Result) (k : ℕ)
    (sub : a ⊆ b) (bs : b ⊆ s) (size : (b \ a).card ≤ 2^k)
    (yes : prop f a) (no : ¬ prop f b)
    (cont : ∀ c i, a ⊆ c → i ∉ c → insert i c ⊆ b →
      prop f c → ¬ prop f (insert i c) → Good s f n (next c i)) :
    Good s f (n+k) (pivotRun f next k a b) := by
  induction k generalizing a b with
  | zero =>
    have ne : ¬b ⊆ a := fun h => no ((Subset.antisymm sub h) ▸ yes)
    obtain ⟨ib,ia⟩ := mem_sdiff.mp (firstMem (sdiff_nonempty.mpr ne))
    have ss := insert_subset ib sub
    rw [card_sdiff sub,pow_zero] at size
    have eq := eq_of_subset_of_card_le ss (by rw [card_insert_of_not_mem ia]; omega)
    exact cont a _ (Subset.refl _) ia ss yes (by rwa [eq])
  | succ k ih =>
    let t := takeSet (b \ a) (min (2^k) (b \ a).card)
    obtain ⟨ht,eq⟩ := takeSpec (min_le_right (2^k) (b \ a).card)
    change t.card = _ at eq
    let c := a ∪ t
    have ac : a ⊆ c := subset_union_left
    have cb : c ⊆ b := union_subset sub (ht.trans sdiff_subset)
    have dis : Disjoint a t := disjoint_left.mpr fun _ h h' => (mem_sdiff.mp (ht h')).2 h
    have card : c.card = a.card + t.card := card_union_of_disjoint dis
    rw [card_sdiff sub] at eq
    rw [pow_succ,card_sdiff sub] at size
    rw [pivotRun]
    apply paidStep (cb.trans bs)
    split
    next h =>
      exact ih cb bs (by rw [card_sdiff cb]; omega) h no
        (fun d i cd id db => cont d i (ac.trans cd) id db)
    next h =>
      exact ih ac (cb.trans bs) (by rw [card_sdiff ac]; omega) yes h
        (fun d i ad id dc => cont d i ad id (dc.trans cb))

def locate (s : Panel) (f : Test) (k : ℕ) :=
  push s (if f s then ([],none) else
    pivotRun f (fun c i => pivotRun f (fun _ j => ([],some {i,j})) k {i} (insert i c)) k ∅ s)

theorem locateSpec (v : Valid s 1 (prop f)) (k : ℕ) (size : s.card ≤ 2^k)
    (safe : Safe s 1 (prop f)) : Good s f (k+k+1) (locate s f k) := by
  unfold locate
  apply paidStep (Subset.refl _)
  split
  next h => exact ⟨by simp,Nat.zero_le _,h⟩
  next h =>
    apply pivotSpec _ k (empty_subset _) (Subset.refl _) (by simpa using size)
      (safe _ (empty_subset _) (by simp)) h
    intro c i _ _ sub yes bad
    have isub := insert_subset_iff.mp sub
    refine more (pivotSpec (n := 0) _ k (singleton_subset_iff.mpr (mem_insert_self i c))
      sub ((card_le_card (sdiff_subset.trans sub)).trans size)
      (safe _ (singleton_subset_iff.mpr isub.1) (by simp)) bad ?_) (by simp)
    intro d j id jd dc good fail
    obtain ⟨t,ht,nt,sz⟩ := v.2 _ (dc.trans sub) fail
    have jt : j ∈ t := by
      by_contra miss
      exact nt (v.1 _ _ (fun x hx => (mem_insert.mp (ht hx)).resolve_left
        (fun e => miss (e ▸ hx))) good)
    have it : i ∈ t := by
      by_contra miss
      exact nt (v.1 _ _ (fun x hx => (mem_insert.mp (dc (ht hx))).resolve_left
        (fun e => miss (e ▸ hx))) yes)
    have ne : i ≠ j := fun e => jd (e ▸ (singleton_subset_iff.mp id))
    have eq : ({i,j} : Panel) = t := eq_of_subset_of_card_le
      (insert_subset it (singleton_subset_iff.mpr jt)) (by simp [ne]; omega)
    subst t
    exact ⟨by simp,le_rfl,ht.trans (dc.trans sub),nt,fun u hu l => safe u hu (by omega)⟩

def blocks (s : Panel) (f : Test) (k : ℕ) : ℕ → Panel → Log → Result
  | 0, _, _ => locate s f k
  | n+1, R, u =>
    if R = ∅ then locate s f k else
    let a := takeSet R (min 2 R.card)
    push a (if f a then blocks s f k n (R \ a) (a::u)
      else scan s f R.card 1 u (some a))

theorem blockSpec (v : Valid s 1 (prop f)) (big : 2 ≤ s.card) (k : ℕ)
    (size : s.card ≤ 2^k) (n : ℕ) (R : Panel) (u : Log) (rs : R ⊆ s)
    (fuel : R.card ≤ 2*n) (h : history u (prop f))
    (cover : ∀ i ∈ s, i ∉ R → ∃ t ∈ u, i ∈ t) :
    Good s f (max (R.card+1) (k+k+1+(R.card+1)/2)) (blocks s f k n R u) := by
  induction n generalizing R u with
  | zero =>
    have z : R = ∅ := card_eq_zero.mp (by omega)
    have safe : Safe s 1 (prop f) := by
      apply clear (down u) (by omega) _ _ h
      ext t
      simp
      intro m
      obtain ⟨ts,sz,no⟩ := active.mp m
      obtain ⟨i,rfl⟩ := card_eq_one.mp sz
      obtain ⟨a,ma,ia⟩ := cover i (singleton_subset_iff.mp ts) (by simp [z])
      exact no a ma (singleton_subset_iff.mpr ia)
    exact more (locateSpec v k size safe) (by omega)
  | succ n ih =>
    rw [blocks]
    split
    next z =>
      have safe : Safe s 1 (prop f) := by
        apply clear (down u) (by omega) _ _ h
        ext t
        simp
        intro m
        obtain ⟨ts,sz,no⟩ := active.mp m
        obtain ⟨i,rfl⟩ := card_eq_one.mp sz
        obtain ⟨a,ma,ia⟩ := cover i (singleton_subset_iff.mp ts) (by simp [z])
        exact no a ma (singleton_subset_iff.mpr ia)
      exact more (locateSpec v k size safe) (by omega)
    next nz =>
      let a := takeSet R (min 2 R.card)
      obtain ⟨ar,eq⟩ := takeSpec (min_le_right 2 R.card)
      change a.card = _ at eq
      have pos := card_pos.mpr (nonempty_iff_ne_empty.mpr nz)
      have sa := ar.trans rs
      dsimp only
      split
      next yes =>
        have len := card_sdiff ar
        change (R \ a).card = R.card - a.card at len
        refine more (paidStep sa (ih (R \ a) (a::u) (sdiff_subset.trans rs)
          (by omega) (saved h yes) ?_)) (by omega)
        intro i hi miss
        by_cases m : i ∈ a
        · exact ⟨a,by simp,m⟩
        obtain ⟨t,mt,it⟩ := cover i hi (fun g => miss (mem_sdiff.mpr ⟨g,m⟩))
        exact ⟨t,List.mem_cons_of_mem _ mt,it⟩
      next no =>
        refine more (paidStep sa (scanSpec R.card 1 (some a) h (by omega)
          (by omega) (Or.inl big) ?_ (fun safe => ⟨sa,no,fun t st l => safe t st (by omega)⟩)))
          (by omega)
        apply le_trans (b := (R.powersetCard 1).card) _ (by simp)
        apply card_le_card
        intro t ht
        obtain ⟨ts,sz,avoid⟩ := active.mp ht
        obtain ⟨i,rfl⟩ := card_eq_one.mp sz
        refine mem_powersetCard.mpr ⟨singleton_subset_iff.mpr ?_,card_singleton _⟩
        by_contra miss
        obtain ⟨t,mt,it⟩ := cover i (singleton_subset_iff.mp ts) miss
        exact avoid t mt (singleton_subset_iff.mpr it)

theorem largePairs (v : Valid s 1 (prop f)) (big : 20 ≤ s.card) :
    Good s f (s.card+1) (blocks s f (s.card/4) s.card s []) := by
  let k := s.card/4
  have bound : s.card ≤ 2^k := by
    have := Adaptive.square k (by omega)
    exact le_trans (show s.card ≤ k*k by
      have := Nat.mul_le_mul_right k (by omega : 5 ≤ k)
      omega) this
  exact more (blockSpec v (by omega) k bound s.card s [] (Subset.refl _) (by omega)
    ⟨v.1,by simp⟩ (by simp)) (by omega)
end VSA.Direct
#print axioms VSA.Direct.largePairs

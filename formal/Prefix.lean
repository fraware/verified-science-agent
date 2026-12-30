import Binary

namespace VSA.Prefix
open VSA.Adaptive VSA.Width VSA.Search VSA.Direct VSA.Pairs Finset
variable {s : Panel} {A : ℕ → Panel} {m n k : ℕ} {f : Test}

def partner (A : ℕ → Panel) (f : Test) (m j k : ℕ) :=
  let x := Direct.first (A (j+1) \ A j)
  pivotRun f (fun _ i => ([],some (insert i {x}))) k {x} (insert x (A (cap m j)))

theorem partnerSpec {j : ℕ} (o : Order s A n) (lt : j < n) (cost : cap m j ≤ 2^k)
    (v : Valid s 1 (prop f)) (sf : Safe s 1 (prop f)) (g : Groups A m n (prop f))
    (pass : prop f (A j)) (fail : ¬prop f (A (j+1))) : Good s f k (partner A f m j k) := by
  let a := A (cap m j)
  have ca : cap m j ≤ j := by unfold cap; omega
  have ab : A j ⊆ A (j+1) := o.mono (by omega)
  have diff : (A (j+1) \ A j).card = 1 := by
    rw [card_sdiff ab,o.size _ lt,o.size _ (by omega)]; omega
  let x := Direct.first (A (j+1) \ A j)
  have hx : A (j+1) \ A j = {x} := by
    exact (eq_of_subset_of_card_le (singleton_subset_iff.mpr (show x ∈ A (j+1) \ A j from
      firstMem (card_pos.mp (by omega)))) (by rw [card_singleton,diff])).symm
  have mx := mem_sdiff.mp (show x ∈ A (j+1) \ A j by rw [hx]; simp)
  have sub : insert x a ⊆ s := (insert_subset mx.1
    (show a ⊆ A (j+1) from o.mono (by omega))).trans (o.sub _)
  have bad : ¬prop f (insert x a) := by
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
  unfold partner
  refine more (pivotSpec (n := 0) _ k xs sub ?_ (sf _ (xs.trans sub) (by simp)) bad ?_) (by simp)
  · rw [card_sdiff xs,card_singleton,card_insert_of_not_mem
      (show x ∉ a from fun h => mx.2 (o.mono ca h))]
    unfold a
    rw [o.size _ (by omega)]
    omega
  intro c i xc ic ib yes noPair
  have pair : insert i ({x} : Panel) ⊆ insert i c := insert_subset_insert _ xc
  have ix : i ≠ x := fun e => ic (e.symm ▸ singleton_subset_iff.mp xc)
  refine ⟨by simp,le_rfl,pair.trans (ib.trans sub),?_,fun u hu lt' => sf u hu (by simp [ix] at lt'; omega)⟩
  obtain ⟨t,ts,nt,sz⟩ := v.2 _ (ib.trans sub) noPair
  have it : i ∈ t := by
    by_contra no
    exact nt (v.1 _ _ (fun y hy => (mem_insert.mp (ts hy)).resolve_left
      (fun e => no (e ▸ hy))) yes)
  have xt : x ∈ t := by
    by_contra no
    apply nt (v.1 _ _ _ pass)
    intro y hy
    exact o.mono ca ((mem_insert.mp (ib (ts hy))).resolve_left (fun e => no (e ▸ hy)))
  have eq := eq_of_subset_of_card_le (insert_subset it (singleton_subset_iff.mpr xt))
    (by simp [ix]; omega)
  rwa [eq]

/-- Interpret the indexed plan. A passing prefix goes to the upper interval. -/
def interpret (A : ℕ → Panel) (f : Test) {a b k : ℕ} (pl : Plan m n a b k) : Result :=
  match pl with
  | @Plan.edge _ _ j budget _ _ => partner A f m j budget
  | .ok => ([],none)
  | .fork c left right => push (A c) (if f (A c) then interpret A f right else interpret A f left)

theorem interpretSpec {a b : ℕ} (o : Order s A n) (pl : Plan m n a b k)
    (v : Valid s 1 (prop f)) (sf : Safe s 1 (prop f)) (g : Groups A m n (prop f))
    (pass : prop f (A a)) (stop : if b ≤ n then ¬prop f (A b) else prop f (A n) → prop f s) :
    Good s f k (interpret A f pl) := by
  induction pl with
  | edge lt cost =>
    rw [if_pos lt] at stop
    rw [interpret]
    exact partnerSpec o lt cost v sf g pass stop
  | ok =>
    rw [if_neg (by omega : ¬n+1 ≤ n)] at stop
    rw [interpret]
    exact ⟨by simp,Nat.zero_le _,stop pass⟩
  | fork c left right il ir =>
    have := bounds right
    rw [interpret]
    apply paidStep (o.sub _)
    split
    next yes => exact ir yes stop
    next no => exact il pass (by rw [if_pos (by omega : c ≤ n)]; exact no)

def eightRun (A : ℕ → Panel) (f : Test) :=
  push (A 6) (if f (A 6) then interpret (fun i => A 8 \ A (8-i)) f lastPlan
    else interpret A f startPlan)

theorem eightSpec (o : Order s A 8) (eq : s.card = 8)
    (v : Valid s 1 (prop f)) (g : Groups A 4 8 (prop f)) :
    Good s f 5 (eightRun A f) := by
  unfold eightRun
  apply paidStep (o.sub _)
  split
  next yes =>
    let B := fun i => A 8 \ A (8-i)
    have ord : Order s B 8 := by
      refine ⟨fun i j le => sdiff_subset_sdiff (Finset.Subset.refl _) (o.mono (by omega)),
        fun _ => sdiff_subset.trans (o.sub _),?_⟩
      intro i hi
      unfold B
      rw [card_sdiff (show A (8-i) ⊆ A 8 from o.mono (by omega)),o.size _ le_rfl,
        o.size _ (by omega)]
      omega
    have pb : prop f (B 2) := g.1 3 (by decide)
    refine interpretSpec ord lastPlan v (safe o eq v g (by decide)) ⟨?_,?_⟩ pb ?_
    · intro i hi
      rw [show i = 0 by omega]
      exact v.1 _ _ sdiff_subset pb
    · apply v.1 _ _ _ (show prop f (A 6) from yes)
      intro x hx
      obtain ⟨h,no⟩ := mem_sdiff.mp hx
      by_contra ng
      exact no (mem_sdiff.mpr ⟨(mem_sdiff.mp h).1,ng⟩)
    simp only [if_neg (by decide : ¬9 ≤ 8)]
    rw [eq_of_subset_of_card_le (ord.sub 8) (by rw [ord.size _ le_rfl,eq])]
    exact id
  next no => exact interpretSpec o startPlan v (safe o eq v g (by decide)) g
    (Pairs.first o (by decide : 0 < 4) g.1) (by rw [if_pos (by decide : 6 ≤ 8)]; exact no)

def finishRun (A : ℕ → Panel) (f : Test) (n : ℕ) :=
  if e : n = 8 then eightRun A f
  else if h : 4 ≤ n ∧ n < 20 then interpret A f (smallPlan h.1 h.2 e)
  else ([],none)

theorem finishSpec (o : Order s A n) (eq : s.card = n) (lo : 4 ≤ n) (hi : n < 20)
    (v : Valid s 1 (prop f)) (g : Groups A (count n) n (prop f)) :
    Good s f (n/2+1) (finishRun A f n) := by
  unfold finishRun
  split
  next e =>
    subst n
    exact eightSpec o eq v g
  next e =>
    rw [dif_pos (And.intro lo hi)]
    have pos : 0 < count n := by unfold count extra; split_ifs <;> omega
    apply interpretSpec o _ v (safe o eq v g pos) g (Pairs.first o pos g.1)
    rw [if_neg (by omega : ¬n+1 ≤ n),eq_of_subset_of_card_le (o.sub n)
      (by rw [o.size _ le_rfl,eq])]
    exact id

def tailRun (A : ℕ → Panel) (f : Test) (n : ℕ) :=
  let d := count n
  let z := A n \ A (2*(n/2))
  let B := fun i => A (2*d+i) \ A (2*d)
  push (A n \ A (2*d)) (if f (A n \ A (2*d)) then finishRun A f n else
    push z (if f z then
      if n = 5 then interpret B f threePlan else interpret B f fivePlan
    else ([],some z)))

theorem tailSpec (o : Order s A n) (eq : s.card = n) (lo : 4 ≤ n) (hi : n < 20)
    (odd : n % 2 = 1) (v : Valid s 1 (prop f)) (g : Paired A (n/2) (prop f)) :
    Good s f (n/2+2) (tailRun A f n) := by
  let d := count n
  let l := n-2*d
  let t := n/2-d
  have num : (l = 3 ∧ t = 1 ∧ n = 5) ∨ (l = 5 ∧ t = 2 ∧ 7 ≤ n) := by
    unfold l t d count extra
    split_ifs <;> omega
  unfold tailRun
  apply paidStep (sdiff_subset.trans (o.sub _))
  split
  next yes => exact finishSpec o eq lo hi v ⟨fun i h => g i (by change i < d at h; omega),yes⟩
  next bad =>
    let z := A n \ A (2*(n/2))
    have zs : z ⊆ s := sdiff_subset.trans (o.sub _)
    have size : z.card = 1 := by
      unfold z
      rw [card_sdiff (show A (2*(n/2)) ⊆ A n from o.mono (by omega)),
        o.size _ le_rfl,o.size _ (by omega)]
      omega
    apply paidStep zs
    split
    next yes =>
      let B := fun i => A (2*d+i) \ A (2*d)
      have ord : Order s B l := by
        refine ⟨fun i j h => sdiff_subset_sdiff (o.mono (by omega)) (Finset.Subset.refl _),
          fun _ => sdiff_subset.trans (o.sub _),?_⟩
        intro i h
        unfold B
        rw [card_sdiff (show A (2*d) ⊆ A (2*d+i) from o.mono (by omega)),
          o.size _ (by omega),o.size _ (by omega)]
        omega
      have aux (i) : B l \ B i ⊆ A n \ A (2*d+i) := by
        intro x hx
        obtain ⟨xb,no⟩ := mem_sdiff.mp hx
        obtain ⟨xb,xa⟩ := mem_sdiff.mp xb
        exact mem_sdiff.mpr ⟨o.mono (by omega : 2*d+l ≤ n) xb,
          fun xp => no (mem_sdiff.mpr ⟨xp,xa⟩)⟩
      have grp : Groups B t l (prop f) := by
        constructor
        · intro i it
          apply v.1 _ _ _ (g (d+i) (by omega))
          intro x hx
          obtain ⟨xb,no⟩ := mem_sdiff.mp hx
          obtain ⟨xb,xa⟩ := mem_sdiff.mp xb
          rw [show 2*(d+i)+2 = 2*d+(2*i+2) by omega,show 2*(d+i) = 2*d+2*i by omega]
          exact mem_sdiff.mpr ⟨xb,fun xp => no (mem_sdiff.mpr ⟨xp,xa⟩)⟩
        apply v.1 _ _ _ (show prop f z from yes)
        unfold z
        rw [show 2*(n/2) = 2*d+2*t by omega]
        exact aux _
      have sf := safe o eq v (m := n/2) ⟨g,yes⟩ (by omega)
      have start := Pairs.first ord (by omega : 0 < t) grp.1
      have stop : ¬prop f (B l) := by
        unfold B
        rw [show 2*d+l = n by omega]
        exact bad
      rcases num with ⟨e,u,small⟩|⟨e,u,large⟩
      · rw [if_pos small]
        rw [e] at ord stop
        rw [e,u] at grp
        exact more (interpretSpec ord threePlan v sf grp start (by rw [if_pos le_rfl]; exact stop))
          (by omega)
      rw [if_neg (by omega : n ≠ 5)]
      rw [e] at ord stop
      rw [e,u] at grp
      exact more (interpretSpec ord fivePlan v sf grp start (by rw [if_pos le_rfl]; exact stop))
        (by omega)
    next no =>
      refine ⟨by simp,Nat.zero_le _,zs,no,?_⟩
      intro u _ lt
      change u.card < z.card at lt
      rw [card_eq_zero.mp (show u.card = 0 by omega)]
      exact v.1 _ _ (empty_subset _) (Pairs.first o (by omega : 0 < n/2) g)


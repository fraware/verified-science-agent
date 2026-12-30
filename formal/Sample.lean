import Mix

namespace VSA.Sample
open VSA.Adaptive VSA.Width VSA.Mix Finset
noncomputable section
open Classical
variable {s : Panel} {h r m k j : ℕ}

def Layer (s : Panel) (h r : ℕ) (f : Panel → Panel) :=
  (∀ a ⊆ s, a.card ≤ r → f a ∈ s.powersetCard h) ∧
  ∀ a ⊆ s, ∀ b ⊆ s, a.card ≤ b.card → b.card ≤ r → f a = f b → a ⊆ b

theorem upperHalf (s : Panel) (h : ℕ) (lo : 0 < h) (le : h ≤ s.card) (mid : s.card ≤ 2*h+1) :
    ∃ f : Panel → Panel, (∀ a ⊆ s, h ≤ a.card → f a ∈ s.powersetCard h ∧ f a ⊆ a) ∧
      ∀ a ⊆ s, ∀ b ⊆ s, h ≤ a.card → a.card ≤ b.card → f a = f b → a ⊆ b := by
  obtain ⟨f,fix,c,g⟩ := anchored (s := s) ∅ h (Or.inr ⟨rfl,mid⟩) lo s.card le
  have ne (a : Panel) (sz : h ≤ a.card) : ¬a ⊆ ∅ := by
    intro z
    have := card_le_card z
    rw [card_empty] at this
    omega
  refine ⟨f,?_,fun a sa b sb l u =>
    g a sa (ne a l) l b sb (ne b (l.trans u)) u (card_le_card sb)⟩
  intro a sa l
  obtain ⟨sub,eq,no⟩ := outsideMem.mp (c a sa (ne a l) l (card_le_card sa))
  exact ⟨mem_powersetCard.mpr ⟨sub,eq⟩,g _ sub no eq.ge _ sa (ne a l)
    (eq.le.trans l) (card_le_card sa) (fix _ eq)⟩

theorem partition (s : Panel) (r : ℕ) (large : 2 ≤ s.card) (pos : 0 < r) :
    ∃ f, Layer s (min r (s.card/2)) r f := by
  let d := min r (s.card/2)
  have dp : 0 < d := by unfold d; omega
  have mid : 2*d ≤ s.card := by unfold d; omega
  obtain ⟨g,bottom,order⟩ := upperHalf s (s.card-d) (by omega) (by omega) (by omega)
  let v := fun a => s \ g (s \ a)
  have rev (a : Panel) (sa : a ⊆ s) (le : a.card ≤ d) :
      s.card-d ≤ (s \ a).card := by rw [card_sdiff sa]; omega
  have low (a : Panel) (sa : a ⊆ s) (le : a.card ≤ d) :
      v a ∈ s.powersetCard d ∧ a ⊆ v a := by
    obtain ⟨t,sub⟩ := bottom _ sdiff_subset (rev a sa le)
    obtain ⟨gs,eq⟩ := mem_powersetCard.mp t
    refine ⟨mem_powersetCard.mpr ⟨sdiff_subset,by unfold v; rw [card_sdiff gs]; omega⟩,?_⟩
    exact fun _ h => mem_sdiff.mpr ⟨sa h,fun u => (mem_sdiff.mp (sub u)).2 h⟩
  have chain (a : Panel) (sa : a ⊆ s) (b : Panel) (sb : b ⊆ s) (le : a.card ≤ b.card)
      (sm : b.card ≤ d) (eq : v a = v b) : a ⊆ b := by
    have e := congrArg (fun u => s \ u) eq
    have sub (t : Panel) (st : t ⊆ s) (sz : t.card ≤ d) : g (s \ t) ⊆ s :=
      (mem_powersetCard.mp (bottom _ sdiff_subset (rev t st sz)).1).1
    change s \ (s \ g (s \ a)) = s \ (s \ g (s \ b)) at e
    rw [sdiff_sdiff_eq_self (sub a sa (le.trans sm)),sdiff_sdiff_eq_self (sub b sb sm)] at e
    have h := order _ sdiff_subset _ sdiff_subset (rev b sb sm)
      (show (s \ b).card ≤ (s \ a).card by rw [card_sdiff sb,card_sdiff sa]; omega) e.symm
    intro x hx
    by_contra no
    exact (mem_sdiff.mp (h (mem_sdiff.mpr ⟨sa hx,no⟩))).2 hx
  by_cases small : r ≤ d
  · exact ⟨v,fun a sa le => (low a sa (le.trans small)).1,
      fun a sa b sb le u => chain a sa b sb le (u.trans small)⟩
  have up : s.card ≤ 2*d+1 := by unfold d at *; omega
  obtain ⟨f,top,ord⟩ := upperHalf s d dp (by omega) up
  refine ⟨fun a => if a.card ≤ d then v a else f a,?_,?_⟩
  · intro a sa _
    by_cases h : a.card ≤ d
    · simpa only [if_pos h] using (low a sa h).1
    simpa only [if_neg h] using (top a sa (by omega)).1
  intro a sa b sb le _ eq
  change (if a.card ≤ d then v a else f a) = (if b.card ≤ d then v b else f b) at eq
  by_cases h : b.card ≤ d
  · rw [if_pos h,if_pos (le.trans h)] at eq
    exact chain a sa b sb le h eq
  rw [if_neg h] at eq
  split at eq
  next l => exact (low a sa l).2.trans (eq.symm ▸ (top b sb (by omega)).2)
  next => exact ord a sa b sb (by omega) le eq

def Hit (s : Panel) (r : ℕ) (f : Panel → Panel) (D : Family) (p : Oracle) :=
  ∀ a ⊆ s, a.card ≤ r → ¬p a → ∃ t ⊆ s, t.card ≤ a.card ∧ f t ∈ D ∧ ¬p t

/-- Each positive reply retires a chain. A negative reply drops the cap. -/
theorem sweep {f : Panel → Panel} (L : Layer s h r f) (D : Family) (n k j : ℕ) (jr : j ≤ r)
    (w : World) (v : ∀ p, w p → Valid s r p ∧ Hit s r f D p) (C : Family)
    (active : ∀ a ⊆ s, a.card ≤ j → f a ∈ D → (∃ p, w p ∧ ¬p a) → f a ∈ C)
    (cost : C.card+j+1 ≤ n)
    (endgame : Win s (fun p => w p ∧ Safe s j p) k) : Win s w (k+n) := by
  induction n generalizing w C j with
  | zero => omega
  | succ n ih =>
    let U := s.powerset.filter fun a => a.card ≤ j ∧ f a ∈ D ∧ ∃ p, w p ∧ ¬p a
    rcases U.eq_empty_or_nonempty with z|ne
    · apply grow endgame (by omega)
      intro p hp
      refine ⟨hp,?_⟩
      intro a sa le
      by_contra bad
      obtain ⟨t,ts,sz,inD,nt⟩ := (v p hp).2 a sa (le.trans jr) bad
      have m : t ∈ U := mem_filter.mpr ⟨mem_powerset.mpr ts,sz.trans le,inD,p,hp,nt⟩
      exact not_mem_empty t (z ▸ m)
    obtain ⟨a,ma,top⟩ := exists_max_image U Finset.card ne
    obtain ⟨asub,le,inD,bad⟩ := mem_filter.mp ma
    have sa := mem_powerset.mp asub
    have paid := active a sa le inD bad
    apply query a sa
    · apply ih j jr _ (fun p h => v p h.1) (C.erase (f a)) _
        (by rw [card_erase_of_mem paid]; have := card_pos.mpr ⟨_,paid⟩; omega)
      · exact grow endgame le_rfl (fun _ hp => ⟨hp.1.1,hp.2⟩)
      rintro b sb sz inB ⟨p,hp,nb⟩
      have m : b ∈ U := mem_filter.mpr ⟨mem_powerset.mpr sb,sz,inB,p,hp.1,nb⟩
      refine mem_erase.mpr ⟨?_,active b sb sz inB ⟨p,hp.1,nb⟩⟩
      intro eq
      exact nb ((v p hp.1).1.1 b a (L.2 b sb a sa (top b m) (le.trans jr) eq) hp.2)
    cases j with
    | zero => exact done (some a) fun _ hp => ⟨sa,hp.2,fun _ _ lt => by omega⟩
    | succ j =>
      apply ih j (by omega) _ (fun p hp => v p hp.1) C _ (by omega)
      · exact done (some a) fun _ hp => ⟨sa,hp.1.2,fun u hu lt => hp.2 u hu (by omega)⟩
      rintro b sb sz inB ⟨p,hp,nb⟩
      exact active b sb (by omega) inB ⟨p,hp.1,nb⟩

theorem target {f : Panel → Panel} (L : Layer s h r f) (size : h ≤ s.card) (p : Oracle) :
    ∃ c ∈ s.powersetCard h, ∀ D : Family, c ∈ D → Hit s r f D p := by
  let U := s.powerset.filter fun a => a.card ≤ r ∧ ¬p a
  rcases U.eq_empty_or_nonempty with z|ne
  · obtain ⟨c,hc⟩ := powersetCard_nonempty.mpr size
    refine ⟨c,hc,fun _ _ a sa le bad => ?_⟩
    have m : a ∈ U := mem_filter.mpr ⟨mem_powerset.mpr sa,le,bad⟩
    exact (not_mem_empty a (z ▸ m)).elim
  obtain ⟨a,ma,least⟩ := exists_min_image U Finset.card ne
  obtain ⟨sub,le,bad⟩ := mem_filter.mp ma
  have sa := mem_powerset.mp sub
  exact ⟨f a,L.1 a sa le,fun _ g b sb sz nb =>
    ⟨a,sa,least b (mem_filter.mpr ⟨mem_powerset.mpr sb,sz,nb⟩),g,bad⟩⟩

theorem frequency {α : Type} [DecidableEq α] (C : Finset α) (m : ℕ) {c : α} (hc : c ∈ C) :
    (C.powersetCard m).card * m ≤
      C.card * ((C.powersetCard m).filter fun D => c ∈ D).card := by
  cases m with
  | zero => simp
  | succ m =>
    have inj : Set.InjOn (fun D : Finset α => insert c D) ((C.erase c).powersetCard m) := by
      intro A ha B hb eq
      have nA : c ∉ A := fun h => not_mem_erase _ _ ((mem_powersetCard.mp ha).1 h)
      have nB : c ∉ B := fun h => not_mem_erase _ _ ((mem_powersetCard.mp hb).1 h)
      simpa [nA,nB] using congrArg (fun D : Finset α => D.erase c) eq
    have sub : ((C.erase c).powersetCard m).image (fun D => insert c D) ⊆
        (C.powersetCard (m+1)).filter fun D => c ∈ D := by
      intro A ha
      obtain ⟨D,hD,rfl⟩ := mem_image.mp ha
      obtain ⟨ds,sz⟩ := mem_powersetCard.mp hD
      have nD : c ∉ D := fun h => not_mem_erase _ _ (ds h)
      exact mem_filter.mpr ⟨mem_powersetCard.mpr ⟨insert_subset hc (ds.trans (erase_subset _ _)),
        by rw [card_insert_of_not_mem nD,sz]⟩,mem_insert_self _ _⟩
    apply le_trans _ (Nat.mul_le_mul_left _ (card_le_card sub))
    rw [card_image_of_injOn inj,card_powersetCard,card_powersetCard]
    have e := Nat.succ_mul_choose_eq (C.erase c).card m
    rw [show (C.erase c).card.succ = C.card from card_erase_add_one hc] at e
    exact e.ge

def tailCost (n r L : ℕ) := if n ≤ r then 0 else (r+1)*L+1

theorem sampleBound (s : Panel) (r m L : ℕ) (large : 2 ≤ s.card) (pos : 0 < r)
    (pow : s.card ≤ 2^L) (room : m ≤ width s.card r) :
    let C := s.powersetCard (min r (s.card/2))
    let S := C.powersetCard m
    0 < S.card ∧ ∃ T : Family → Tree,
      (∀ D ∈ S, legal s (T D) ∧ depth (T D) ≤ tailCost s.card r L + (m+r+1)) ∧
      ∀ p, Valid s r p → (S.card : ℝ)*m ≤ (C.card : ℝ) * ∑ D ∈ S, score s p (T D) := by
  intro C S
  obtain ⟨f,h⟩ := partition s r large pos
  have mk (D : Family) : Win s (fun p => Valid s r p ∧ Hit s r f D p)
      (tailCost s.card r L + (D.card+r+1)) := by
    apply sweep h D _ _ r le_rfl _ (fun _ z => z) D (fun _ _ _ a _ => a) le_rfl
    unfold tailCost
    split
    next hi => exact done none fun _ g => g.2 s (Finset.Subset.refl _) hi
    exact VSA.Adaptive.finish L pow fun _ g => ⟨g.1.1,g.2⟩
  unfold Win at mk
  choose T legalT costT solves using mk
  have zs : m ≤ C.card := by unfold C; rw [card_powersetCard]; exact room
  refine ⟨card_pos.mpr (powersetCard_nonempty.mpr zs),T,fun D hD =>
    ⟨legalT D,(costT D).trans (by rw [(mem_powersetCard.mp hD).2])⟩,?_⟩
  intro p v
  obtain ⟨c,hc,g⟩ := target h (by omega) p
  have count : (S.card : ℝ)*m ≤ (C.card : ℝ)*((S.filter fun D => c ∈ D).card : ℝ) := by
    exact_mod_cast frequency C m hc
  apply count.trans
  apply mul_le_mul_of_nonneg_left _ (Nat.cast_nonneg _)
  have e : ((S.filter fun D => c ∈ D).card : ℝ) =
      ∑ D ∈ S, if c ∈ D then (1 : ℝ) else 0 := by rw [← sum_filter]; simp
  rw [e]
  apply sum_le_sum
  intro D _
  by_cases z : c ∈ D
  · simp [z,score,solves D p ⟨v,g D z⟩]
  simp [z,score]
  split <;> simp
end
end VSA.Sample
#print axioms VSA.Sample.sampleBound

namespace VSA.Sample
open VSA.Adaptive VSA.Width VSA.Mix Finset
noncomputable section

def overhead (n r L : ℕ) := if n/2 ≤ r then n+1 else (r+1)*L+1+r+1

theorem uniformBudget (s : Panel) (r m L : ℕ) (large : 2 ≤ s.card) (pos : 0 < r)
    (pow : s.card ≤ 2^L) (room : m ≤ width s.card r) :
    ∃ (S : Finset Family) (T : Family → Tree), 0 < S.card ∧
      (∀ D ∈ S, legal s (T D) ∧ depth (T D) ≤ m+overhead s.card r L) ∧
      ∀ p, Valid s r p → (S.card : ℝ)*m ≤ (width s.card r : ℝ) * ∑ D ∈ S, score s p (T D) := by
  by_cases high : s.card/2 ≤ r
  · have eq : width s.card s.card = width s.card r := by
      unfold width
      rw [min_eq_right high,min_eq_right (by omega : s.card/2 ≤ s.card)]
    obtain ⟨ne,T,b,g⟩ := sampleBound s s.card m L large (by omega) pow (eq.symm ▸ room)
    refine ⟨_,T,ne,?_,?_⟩
    · intro D hD
      have := b D hD
      simpa [overhead,high,tailCost,Nat.add_assoc] using this
    intro p v
    rw [← eq]
    unfold width
    rw [← card_powersetCard]
    exact g p ⟨v.1,fun t ht bad => ⟨t,Finset.Subset.refl _,bad,
      (card_le_card ht).trans (Nat.le_succ _)⟩⟩
  obtain ⟨ne,T,b,g⟩ := sampleBound s r m L large pos pow room
  refine ⟨_,T,ne,?_,?_⟩
  · intro D hD
    obtain ⟨ok,cost⟩ := b D hD
    unfold tailCost at cost
    unfold overhead
    rw [if_neg high]
    rw [if_neg (by omega : ¬s.card ≤ r)] at cost
    exact ⟨ok,by omega⟩
  unfold width
  rw [← card_powersetCard]
  exact g
end
end VSA.Sample
#print axioms VSA.Sample.uniformBudget

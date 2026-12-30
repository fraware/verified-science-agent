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

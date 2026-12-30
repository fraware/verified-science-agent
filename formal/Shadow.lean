import Middle

namespace VSA.Odd
open VSA.Adaptive VSA.Width VSA.Mix VSA.Thin VSA.Risk VSA.Middle Finset
noncomputable section
open Classical
variable {s : Panel} {w : World} {d r : ℕ}

/- A proper middle shadow has at least two spare panels. -/
set_option maxHeartbeats 1600000 in
theorem proper (odd : s.card = 2*d+1) (pos : 2 ≤ d) (v : Down w)
    (ne : (live s w d).Nonempty)
    (miss : ∃ t ∈ s.powersetCard (d+1), t ∉ live s w (d+1)) :
    (live s w d).card + 2 ≤ (live s w (d+1)).card := by
  let D := live s w d
  let F := live s w (d+1)
  let L := fun b : Panel => D.bipartiteBelow (· ⊆ ·) b
  let N := F.filter fun b => (L b).Nonempty
  have ds : D ⊆ s.powersetCard d := filter_subset _ _
  have fs : F ⊆ s.powersetCard (d+1) := filter_subset _ _
  have nz : N.Nonempty := by
    obtain ⟨c,hc⟩ := ne
    obtain ⟨b,hb⟩ := card_pos.mp ((show 0 < s.card-d by omega).trans_le (incidence v hc))
    obtain ⟨bf,cb⟩ := (mem_bipartiteAbove _).mp hb
    exact ⟨b,mem_filter.mpr ⟨bf,c,(mem_bipartiteBelow _).mpr ⟨hc,cb⟩⟩⟩
  have nf : N ⊆ F := filter_subset _ _
  obtain ⟨t0,ht0,no⟩ := miss
  obtain ⟨b,bn,a,ha,t,ht,at',nt⟩ := boundary (nf.trans fs) nz
    ⟨t0,ht0,fun h => no (nf h)⟩
  obtain ⟨bs,be⟩ := mem_powersetCard.mp (fs (nf bn))
  obtain ⟨ab,ae⟩ := mem_powersetCard.mp ha
  obtain ⟨ts,te⟩ := mem_powersetCard.mp ht
  have blocked (u : Panel) (us : u ⊆ s) (ue : u.card = d+1) (un : u ∉ N)
      (c : Panel) (cu : c ⊆ u) : c ∉ D := by
    intro m
    exact un (mem_filter.mpr ⟨up v m cu us ue,c,(mem_bipartiteBelow _).mpr ⟨m,cu⟩⟩)
  have na := blocked t ts te nt a at'
  obtain ⟨x,hx⟩ := card_pos.mp (show 0 < (b \ a).card by rw [card_sdiff ab]; omega)
  obtain ⟨xb,xa⟩ := mem_sdiff.mp hx
  have bx : insert x a = b :=
    eq_of_subset_of_card_le (insert_subset xb ab) (by rw [card_insert_of_not_mem xa]; omega)
  obtain ⟨y,hy⟩ := card_pos.mp (show 0 < (t \ a).card by rw [card_sdiff at']; omega)
  obtain ⟨yt,ya⟩ := mem_sdiff.mp hy
  have ty : insert y a = t :=
    eq_of_subset_of_card_le (insert_subset yt at') (by rw [card_insert_of_not_mem ya]; omega)
  have yb : y ∉ b := by
    intro h
    have e := eq_of_subset_of_card_le (insert_subset h ab)
      (show b.card ≤ (insert y a).card by rw [ty]; omega)
    exact nt (ty ▸ (e.symm ▸ bn : insert y a ∈ N))
  obtain ⟨z,hz⟩ := card_pos.mp (show 0 < ((s \ b).erase y).card by
    rw [card_erase_of_mem (mem_sdiff.mpr ⟨ts yt,yb⟩),card_sdiff bs]; omega)
  obtain ⟨zy,zm⟩ := mem_erase.mp hz
  obtain ⟨zs,zb⟩ := mem_sdiff.mp zm
  let Bad := fun u : Panel => u ∈ F ∧ (L u).card < d+1
  have small (u : Panel) (uf : u ∈ F) (c : Panel) (cu : c ⊆ u)
      (ce : c.card = d) (cd : c ∉ D) : Bad u := by
    have eq := (mem_powersetCard.mp (fs uf)).2
    have st : L u ⊂ u.powersetCard d := by
      refine ⟨below ds eq,fun rev => cd ?_⟩
      exact ((mem_bipartiteBelow _).mp (rev (mem_powersetCard.mpr ⟨cu,ce⟩))).1
    exact ⟨uf,by simpa [eq] using card_lt_card st⟩
  have liftBad (i : ℕ) (isub : i ∈ s) (ib : i ∉ b) (bad : insert i a ∉ N)
      (c : Panel) (hc : c ∈ L b) : Bad (insert i c) := by
    obtain ⟨cd,cb⟩ := (mem_bipartiteBelow _).mp hc
    have ce := (mem_powersetCard.mp (ds cd)).2
    have xc : x ∈ c := by
      by_contra n
      have sub : c ⊆ a := by
        intro j hj
        have h := cb hj
        rw [← bx] at h
        exact (mem_insert.mp h).resolve_left (fun e => n (e ▸ hj))
      exact na ((eq_of_subset_of_card_le sub (by omega)) ▸ cd)
    have ic : i ∉ c := fun h => ib (cb h)
    have ia : i ∉ a := fun h => ib (ab h)
    have uf := up v cd (subset_insert i c) (insert_subset isub (cb.trans bs))
      (show (insert i c).card = d+1 by rw [card_insert_of_not_mem ic,ce])
    have xi : x ∈ insert i c := mem_insert_of_mem xc
    apply small _ uf ((insert i c).erase x) (erase_subset _ _)
    · rw [card_erase_of_mem xi,card_insert_of_not_mem ic,ce]; omega
    apply blocked _ (insert_subset isub (ab.trans bs)) (by rw [card_insert_of_not_mem ia,ae]) bad
    intro j hj
    obtain ⟨jx,jm⟩ := mem_erase.mp hj
    rcases mem_insert.mp jm with e|h
    · exact mem_insert.mpr (Or.inl e)
    have m := cb h
    rw [← bx] at m
    exact mem_insert_of_mem ((mem_insert.mp m).resolve_left jx)
  have extra : ∃ u, Bad u ∧ z ∈ u ∧ y ∉ u := by
    by_cases h : insert z a ∈ N
    · exact ⟨_,small _ (nf h) a (subset_insert _ _) ae na,mem_insert_self _ _,
        fun m => (mem_insert.mp m).elim (fun e => zy e.symm) ya⟩
    obtain ⟨c,hc⟩ := (mem_filter.mp bn).2
    have cb := ((mem_bipartiteBelow _).mp hc).2
    exact ⟨_,liftBad z zs zb h c hc,mem_insert_self _ _,
      fun m => (mem_insert.mp m).elim (fun e => zy e.symm) (fun k => yb (cb k))⟩
  obtain ⟨u,bu,zu,yu⟩ := extra
  let I := (L b).image (fun c => insert y c)
  have inj : Set.InjOn (fun c : Panel => insert y c) (L b : Set Panel) := by
    intro c hc e he eq
    have h (g : Panel) (m : g ∈ L b) : y ∉ g :=
      fun k => yb (((mem_bipartiteBelow _).mp m).2 k)
    have ee := congrArg (fun p : Panel => p.erase y) eq
    simpa [h c hc,h e he] using ee
  have iy (g : Panel) (m : g ∈ I) : y ∈ g := by
    obtain ⟨c,_,rfl⟩ := mem_image.mp m
    exact mem_insert_self _ _
  let J := insert u I
  have jb : b ∉ J := by
    intro m
    exact (mem_insert.mp m).elim (fun e => zb (e.symm ▸ zu)) (fun k => yb (iy b k))
  have badJ (g : Panel) (m : g ∈ J) : Bad g := by
    rcases mem_insert.mp m with e|k
    · exact e.symm ▸ bu
    obtain ⟨c,hc,rfl⟩ := mem_image.mp k
    exact liftBad y (ts yt) yb (by rw [ty]; exact nt) c hc
  have js : J ⊆ F.erase b := fun g m =>
    mem_erase.mpr ⟨fun e => jb (e ▸ m),(badJ g m).1⟩
  have size : J.card = (L b).card+1 := by
    unfold J I
    rw [card_insert_of_not_mem (show u ∉ I from fun m => yu (iy u m)),card_image_of_injOn inj]
  have budget : (∑ g ∈ F.erase b, (L g).card) + J.card ≤ (F.erase b).card*(d+1) := by
    have h := sum_le_sum (s := F.erase b) (f := fun g => (L g).card + if g ∈ J then 1 else 0)
      (g := fun _ => d+1) (by
        intro g m
        change (L g).card + (if g ∈ J then 1 else 0) ≤ d+1
        split
        next k => exact (badJ g k).2
        have eq := (mem_powersetCard.mp (fs (mem_of_mem_erase m))).2
        have h : (L g).card ≤ d+1 := (card_le_card (below ds eq)).trans (by simp [eq])
        exact h)
    rw [sum_add_distrib,← sum_filter,filter_mem_eq_inter,inter_eq_right.mpr js] at h
    simpa using h
  have inc : D.card*(d+1) ≤ ∑ g ∈ F, (L g).card := by
    unfold L
    rw [← sum_card_bipartiteAbove_eq_sum_card_bipartiteBelow]
    simpa [show s.card-d = d+1 by omega] using (sum_le_sum (s := D) fun a h => incidence v h)
  rw [← add_sum_erase _ _ (nf bn)] at inc
  have lt : D.card*(d+1) < (F.erase b).card*(d+1) := by omega
  have := lt_of_mul_lt_mul_right lt (Nat.zero_le _)
  rw [card_erase_of_mem (nf bn)] at this
  change D.card + 2 ≤ F.card
  omega
end
end VSA.Odd
#print axioms VSA.Odd.proper

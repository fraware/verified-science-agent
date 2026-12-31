import Shadow

namespace VSA.Odd
open VSA.Adaptive VSA.Width Finset
noncomputable section
open Classical
variable {s : Panel} {d : ℕ} {A B : Family}

def Meets (A B : Family) := ∀ a ∈ A, ∀ b ∈ B, (a ∩ b).Nonempty

private theorem room (odd : s.card = 2*d+1) {a : Panel}
    (ha : a ∈ s.powersetCard d) (sub : B ⊆ s.powersetCard d)
    (m : ∀ b ∈ B, (a ∩ b).Nonempty) :
    B.card + (d+1) ≤ s.card.choose d := by
  obtain ⟨as',ac⟩ := mem_powersetCard.mp ha
  have dis : Disjoint B ((s \ a).powersetCard d) := by
    refine disjoint_left.mpr fun b hb h => ?_
    obtain ⟨x,hx⟩ := m b hb
    obtain ⟨xa,xb⟩ := mem_inter.mp hx
    exact (mem_sdiff.mp ((mem_powersetCard.mp h).1 xb)).2 xa
  have inc : B ∪ (s \ a).powersetCard d ⊆ s.powersetCard d := by
    refine union_subset sub fun b h => ?_
    obtain ⟨bs,bc⟩ := mem_powersetCard.mp h
    exact mem_powersetCard.mpr ⟨bs.trans sdiff_subset,bc⟩
  have le := card_le_card inc
  rw [card_union_of_disjoint dis,card_powersetCard,card_sdiff as',
    show s.card - a.card = d+1 by omega] at le
  simpa using le

private def flipPanel (x y : ℕ) (a : Panel) := a.image (Equiv.swap x y)

private theorem flipMem {x y z : ℕ} {a : Panel} :
    z ∈ flipPanel x y a ↔ Equiv.swap x y z ∈ a := by
  constructor
  · intro h
    obtain ⟨t,ht,rfl⟩ := mem_image.mp h
    simpa using ht
  · intro h
    exact mem_image.mpr ⟨_,h,by simp⟩

private theorem fixed {x y : ℕ} {a : Panel} (h : x ∈ a ↔ y ∈ a) :
    flipPanel x y a = a := by
  ext z
  rw [flipMem]
  by_cases zx : z = x
  · rw [zx,Equiv.swap_apply_left,h]
  by_cases zy : z = y
  · rw [zy,Equiv.swap_apply_right,h]
  rw [Equiv.swap_apply_of_ne_of_ne zx zy]

private theorem moved (sub : A ⊆ s.powersetCard d) {x y : ℕ} (xs : x ∈ s) (ys : y ∈ s) :
    A.image (flipPanel x y) ⊆ s.powersetCard d ∧
    (A.image (flipPanel x y)).card = A.card := by
  constructor
  · intro b hb
    obtain ⟨a,ha,rfl⟩ := mem_image.mp hb
    obtain ⟨as',ac⟩ := mem_powersetCard.mp (sub ha)
    refine mem_powersetCard.mpr ⟨fun z hz => ?_, ?_⟩
    · rw [← fixed (show x ∈ s ↔ y ∈ s from iff_of_true xs ys)]
      exact flipMem.mpr (as' (flipMem.mp hz))
    · exact (card_image_of_injective a (Equiv.swap x y).injective).trans ac
  · apply card_image_of_injective
    intro a b eq
    ext z
    have h := Finset.ext_iff.mp eq (Equiv.swap x y z)
    simp only [flipMem] at h
    simpa using h

private theorem beyond (odd : s.card = 2*d+1) {a b : Panel}
    (ha : a ∈ s.powersetCard d) (hb : b ∈ s.powersetCard d) :
    ∃ z ∈ s, z ∉ a ∧ z ∉ b := by
  by_contra! h
  have sub : s ⊆ a ∪ b := by
    intro z hz
    exact mem_union.mpr (or_iff_not_imp_left.mpr (h z hz))
  have := (card_le_card sub).trans (card_union_le a b)
  rw [(mem_powersetCard.mp ha).2,(mem_powersetCard.mp hb).2] at this
  omega

/- Two nonempty cross-intersecting families in the odd middle layer. -/
set_option maxHeartbeats 3200000 in
theorem crossSum (odd : s.card = 2*d+1)
    (sa : A ⊆ s.powersetCard d) (sb : B ⊆ s.powersetCard d)
    (na : A.Nonempty) (nb : B.Nonempty) (meet : Meets A B) :
    A.card + B.card + d ≤ s.card.choose d := by
  let L := s.powersetCard d
  let F := (L.powerset ×ˢ L.powerset).filter fun t =>
    t.1.Nonempty ∧ t.2.Nonempty ∧ Meets t.1 t.2
  let score := fun t : Family × Family => t.1.card + t.2.card
  have good (U V : Family) : (U,V) ∈ F ↔
      (U ⊆ L ∧ V ⊆ L) ∧ U.Nonempty ∧ V.Nonempty ∧ Meets U V := by
    simp only [F,mem_filter,mem_product,mem_powerset]
  have orig := (good A B).mpr ⟨⟨sa,sb⟩,na,nb,meet⟩
  obtain ⟨t,ht,best⟩ := exists_max_image F score ⟨_,orig⟩
  let G := F.filter fun u => score u = score t
  obtain ⟨⟨D,E⟩,hg,least⟩ := exists_min_image G (fun u => u.1.card)
    ⟨t,mem_filter.mpr ⟨ht,rfl⟩⟩
  obtain ⟨hf,eq⟩ := mem_filter.mp hg
  obtain ⟨⟨ds,es⟩,dn,en,m⟩ := (good D E).mp hf
  have opt (U V : Family) (h : (U,V) ∈ F) : U.card + V.card ≤ D.card + E.card :=
    (best _ h).trans_eq eq.symm
  have small (U V : Family) (h : (U,V) ∈ F) (e : U.card + V.card = D.card + E.card) :
      D.card ≤ U.card := least (U,V) (mem_filter.mpr ⟨h,e.trans eq⟩)
  have de : D.card ≤ E.card := by
    apply small E D _ (Nat.add_comm _ _)
    refine (good E D).mpr ⟨⟨es,ds⟩,en,dn,fun b hb a ha => ?_⟩
    rw [inter_comm]
    exact m a ha b hb
  have bound := opt A B orig
  by_contra! bad
  have stable (x y : ℕ) (xs : x ∈ s) (ys : y ∈ s)
      (common : ∃ c ∈ D, (x ∈ c ↔ y ∈ c)) (a : Panel) (ha : a ∈ D) :
      flipPanel x y a ∈ D := by
    let U := D.image (flipPanel x y)
    let V := E.image (flipPanel x y)
    obtain ⟨us,uc⟩ := moved ds xs ys
    obtain ⟨vs,vc⟩ := moved es xs ys
    have mv : Meets U V := by
      intro u hu v hv
      obtain ⟨p,hp,rfl⟩ := mem_image.mp hu
      obtain ⟨q,hq,rfl⟩ := mem_image.mp hv
      obtain ⟨z,hz⟩ := m p hp q hq
      obtain ⟨zp,zq⟩ := mem_inter.mp hz
      exact ⟨_,mem_inter.mpr ⟨mem_image_of_mem _ zp,mem_image_of_mem _ zq⟩⟩
    obtain ⟨c,hc,xy⟩ := common
    have cu : c ∈ U := mem_image.mpr ⟨c,hc,fixed xy⟩
    have left : Meets (D ∩ U) (E ∪ V) := by
      intro p hp q hq
      obtain ⟨pd,pu⟩ := mem_inter.mp hp
      exact (mem_union.mp hq).elim (m p pd q) (mv p pu q)
    have right : Meets (D ∪ U) (E ∩ V) := by
      intro p hp q hq
      obtain ⟨qe,qv⟩ := mem_inter.mp hq
      exact (mem_union.mp hp).elim (fun h => m p h q qe) (fun h => mv p h q qv)
    have ci : c ∈ D ∩ U := mem_inter.mpr ⟨hc,cu⟩
    have le := room odd (ds hc) (union_subset es vs) (left c ci)
    have i := card_union_add_card_inter D U
    have j := card_union_add_card_inter E V
    change U.card = D.card at uc
    change V.card = E.card at vc
    change (E ∪ V).card + (d+1) ≤ s.card.choose d at le
    have ev : (E ∩ V).Nonempty := card_pos.mp (by omega)
    have f := (good (D ∩ U) (E ∪ V)).mpr ⟨⟨(inter_subset_left : D ∩ U ⊆ D).trans ds,union_subset es vs⟩,
      ⟨c,ci⟩,en.mono subset_union_left,left⟩
    have g := (good (D ∪ U) (E ∩ V)).mpr ⟨⟨union_subset ds us,(inter_subset_left : E ∩ V ⊆ E).trans es⟩,
      dn.mono subset_union_left,ev,right⟩
    have l := opt (D ∩ U) (E ∪ V) f
    have r := opt (D ∪ U) (E ∩ V) g
    have k := small (D ∩ U) (E ∪ V) f (by omega)
    have sub : U ⊆ D := (eq_of_subset_of_card_le inter_subset_right
      (show U.card ≤ (D ∩ U).card by omega)) ▸ (show D ∩ U ⊆ D from inter_subset_left)
    exact sub (mem_image_of_mem _ ha)
  obtain ⟨b,hb⟩ := en
  obtain ⟨a,ha,minimal⟩ := exists_min_image D (fun u => (u ∩ b).card) dn
  obtain ⟨x,hx⟩ := m a ha b hb
  obtain ⟨xa,xb⟩ := mem_inter.mp hx
  obtain ⟨y,ys,ya,yb⟩ := beyond odd (ds ha) (es hb)
  have xs := (mem_powersetCard.mp (ds ha)).1 xa
  have sep (c : Panel) (hc : c ∈ D) : ¬ (x ∈ c ↔ y ∈ c) := by
    intro h
    have le := minimal _ (stable x y xs ys ⟨c,hc,h⟩ a ha)
    have sub : flipPanel x y a ∩ b ⊆ (a ∩ b).erase x := by
      intro z hz
      obtain ⟨zm,zb⟩ := mem_inter.mp hz
      rw [flipMem] at zm
      have zx : z ≠ x := by
        intro e
        rw [e,Equiv.swap_apply_left] at zm
        exact ya zm
      have zy : z ≠ y := fun e => yb (e ▸ zb)
      rw [Equiv.swap_apply_of_ne_of_ne zx zy] at zm
      exact mem_erase.mpr ⟨zx,mem_inter.mpr ⟨zm,zb⟩⟩
    exact (not_lt_of_ge le) (lt_of_le_of_lt (card_le_card sub) (card_erase_lt_of_mem hx))
  have one : D ⊆ {a} := by
    intro c hc
    rw [mem_singleton]
    refine Classical.byContradiction fun ca => ?_
    have witness : ∃ z ∈ s, z ∉ a ∧ (x ∈ c ↔ z ∈ c) := by
      by_cases xc : x ∈ c
      · have ns : ¬ c ⊆ a := fun h => ca (eq_of_subset_of_card_le h
          (by rw [(mem_powersetCard.mp (ds ha)).2,(mem_powersetCard.mp (ds hc)).2]))
        obtain ⟨z,zc,za⟩ := Set.not_subset.mp (show ¬(c : Set ℕ) ⊆ a from ns)
        exact ⟨z,(mem_powersetCard.mp (ds hc)).1 zc,za,iff_of_true xc zc⟩
      · obtain ⟨z,zs,za,zc⟩ := beyond odd (ds ha) (ds hc)
        exact ⟨z,zs,za,iff_of_false xc zc⟩
    obtain ⟨z,zs,za,xz⟩ := witness
    have zy : y ≠ z := fun e => sep c hc (e.symm ▸ xz)
    have yx : y ≠ x := fun e => ya (e.symm ▸ xa)
    apply sep _ (stable x z xs zs ⟨c,hc,xz⟩ a ha)
    rw [flipMem,flipMem,Equiv.swap_apply_left,Equiv.swap_apply_of_ne_of_ne yx zy]
    exact iff_of_false za ya
  have le := room odd (ds ha) es (m a ha)
  have size := card_le_card one
  rw [card_singleton] at size
  omega

end
end VSA.Odd
#print axioms VSA.Odd.crossSum

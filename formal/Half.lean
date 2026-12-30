import Exact

namespace VSA.Line
open VSA.Adaptive VSA.Width Finset
noncomputable section
open Classical

abbrev Cell := ℕ × Bool
abbrev Paint := ℕ → Bool
def shade (c : Paint) (x : Cell) := xor x.2 (c x.1)
def mono (f : Paint) (a : Panel) := ∀ i ∈ a, ∀ j ∈ a, f i = f j

/-- Two rays and a constant impossible row for a possible loop. -/
def line (f : Paint) (blocked : Panel) : Oracle :=
  fun a => mono f a ∧ ∀ i ∈ a, i ∉ blocked

def affine (u v : ℕ → ℝ) : Oracle := fun a => ∃ x : ℝ, ∀ i ∈ a, u i * x ≤ v i

theorem realizes (f : Paint) (b : Panel) : ∃ u v, line f b = affine u v := by
  refine ⟨fun i => if i ∈ b then 0 else if f i then -1 else 1,
    fun i => if i ∈ b then -1 else if f i then -1 else 0,?_⟩
  funext a
  apply propext
  constructor
  · rintro ⟨h,ok⟩
    refine ⟨if ∃ i ∈ a, f i = true then 1 else 0,fun j hj => ?_⟩
    dsimp only
    rw [if_neg (ok _ hj),if_neg (ok _ hj)]
    by_cases yes : f j = true
    · simp [yes,show ∃ i ∈ a, f i = true from ⟨j,hj,yes⟩]
    · have no := yes
      have ne : ¬∃ i ∈ a, f i = true := by
        rintro ⟨i,hi,e⟩
        exact no ((h j hj i hi).trans e)
      simp [ne,no]
  rintro ⟨x,h⟩
  have good (i) (hi : i ∈ a) : i ∉ b := by
    intro m
    have := h i hi
    simp [m] at this
    linarith
  refine ⟨fun i hi j hj => ?_,good⟩
  have l := h i hi
  have r := h j hj
  cases e : f i <;> cases g : f j <;> simp [good i hi,good j hj,e,g] at l r ⊢ <;> linarith

def state (x : ℕ → Cell) (U : Panel) : World := fun p =>
  ∃ (c : Paint) (b : Panel), (∀ i ∈ U, i ∉ b) ∧ p = line (shade c ∘ x) b

def keys (x : ℕ → Cell) (s : Panel) := s.image fun i => (x i).1

theorem leafBound {x : ℕ → Cell} {s U : Panel} (big : 2 ≤ (s.image x).card) (a : Option Panel)
    (ok : ∀ p, state x U p → Solves s p a) :
    (keys x s).card + 1 ≤ (U.image x).card := by
  have pure (c : Paint) := ok _ ⟨c,∅,by simp,rfl⟩
  have sub : s ⊆ U := by
    intro i hi
    by_contra miss
    let c : Paint := fun _ => false
    have z := ok _ (show state x U (line (shade c ∘ x) {i}) from
      ⟨c,{i},fun j hj m => miss ((mem_singleton.mp m) ▸ hj),rfl⟩)
    cases a with
    | none => exact z.2 i hi (mem_singleton_self _)
    | some t =>
      have le : t.card ≤ 1 := by
        by_contra! h
        exact (z.2.2 {i} (singleton_subset_iff.mpr hi) (by simpa using h)).2 i
          (mem_singleton_self _) (mem_singleton_self _)
      apply (pure c).2.1
      refine ⟨fun j hj k hk => ?_,by simp⟩
      exact congrArg _ (card_le_one.mp le _ hj _ hk)
  have eq : keys x s = (s.image x).image Prod.fst := by simp [keys,image_image,Function.comp_def]
  apply le_trans _ (card_le_card (image_mono (f := x) sub))
  rw [eq]
  by_cases lt : ((s.image x).image Prod.fst).card < (s.image x).card
  · exact lt
  have inj := card_image_iff.mp (le_antisymm card_image_le (le_of_not_gt lt))
  let c : Paint := fun k => decide (∃ i ∈ s, (x i).1 = k ∧ (x i).2 = true)
  have flat (i) (hi : i ∈ s) : (shade c ∘ x) i = false := by
    have e : c (x i).1 = (x i).2 := by
      apply Bool.eq_iff_iff.mpr
      simp only [c,decide_eq_true_eq]
      constructor
      · rintro ⟨j,hj,t,g⟩
        exact (congrArg Prod.snd (inj (mem_image_of_mem x hj) (mem_image_of_mem x hi) t)).symm.trans g
      exact fun g => ⟨i,hi,rfl,g⟩
    simp [shade,e]
  have yes : line (shade c ∘ x) ∅ s :=
    ⟨fun i hi j hj => (flat i hi).trans (flat j hj).symm,by simp⟩
  cases a with
  | some t =>
    have h := pure c
    exact False.elim (h.2.1 ⟨fun i hi j hj => yes.1 i (h.1 hi) j (h.1 hj),by simp⟩)
  | none =>
    by_cases same : ∀ i ∈ s, ∀ j ∈ s, (x i).1 = (x j).1
    · have small : (keys x s).card ≤ 1 := by
        apply card_le_one.mpr
        intro u hu v hv
        obtain ⟨i,hi,rfl⟩ := mem_image.mp hu
        obtain ⟨j,hj,rfl⟩ := mem_image.mp hv
        exact same i hi j hj
      rw [eq] at small
      omega
    push_neg at same
    obtain ⟨i,hi,j,hj,diff⟩ := same
    let c' : Paint := fun k => if k = (x i).1 then !(c k) else c k
    have a1 := flat i hi
    have a2 := flat j hj
    have a3 := (pure c').1 i hi j hj
    simp [shade,c',Ne.symm diff] at a1 a2 a3
    cases e : (x i).2 <;> cases g : (x j).2 <;>
      cases u : c (x i).1 <;> cases v : c (x j).1 <;> simp_all


def fuse (a b : Cell) (t : Cell) : Cell :=
  if t.1 = b.1 then (a.1, xor t.2 (!(xor a.2 b.2))) else t

theorem reroute (c : Paint) (a b : Cell) :
    ∃ d : Paint, ∀ t, shade c (fuse a b t) = shade d t := by
  refine ⟨fun k => if k = b.1 then xor (!(xor a.2 b.2)) (c a.1) else c k,fun t => ?_⟩
  by_cases e : t.1 = b.1
  · simp [fuse,e,shade,Bool.xor_assoc]
  simp [fuse,e,shade]

theorem opposite (a b : Cell) (ne : a ≠ b) (c : Paint) :
    shade c (fuse a b a) ≠ shade c (fuse a b b) := by
  rcases a with ⟨i,u⟩
  rcases b with ⟨j,v⟩
  by_cases e : i = j
  · subst j
    cases u <;> cases v <;> cases h : c i <;> simp_all [fuse,shade]
  cases u <;> cases v <;> cases h : c i <;> simp [fuse,shade,e,h]

set_option maxHeartbeats 850000 in
theorem adversary (s : Panel) (T : Tree) (l : legal s T) (x : ℕ → Cell) (U : Panel)
    (big : 2 ≤ (s.image x).card) (ok : ∀ p, state x U p → Solves s p (play p T)) :
    (keys x s).card + 1 ≤ depth T + (U.image x).card := by
  induction T generalizing x U with
  | leaf a => simpa [depth] using leafBound big a ok
  | ask a L R il ir =>
    rw [depth]
    by_cases small : (a.image x).card ≤ 1
    · have h := il l.2.1 x (U ∪ a) big (by
        rintro _ ⟨c,b,free,rfl⟩
        have good : line (shade c ∘ x) b a := by
          refine ⟨fun i hi j hj => ?_,fun i hi => free i (mem_union_right _ hi)⟩
          exact congrArg (shade c) (card_le_one.mp small _ (mem_image_of_mem x hi)
            _ (mem_image_of_mem x hj))
        have g := ok _ ⟨c,b,fun i hi => free i (mem_union_left _ hi),rfl⟩
        rwa [play,if_pos good] at g)
      rw [image_union] at h
      have := card_union_le (U.image x) (a.image x)
      omega
    obtain ⟨u,hu,v,hv,ne⟩ := one_lt_card.mp (lt_of_not_ge small)
    obtain ⟨i,hi,rfl⟩ := mem_image.mp hu
    obtain ⟨j,hj,rfl⟩ := mem_image.mp hv
    let F := fuse (x i) (x j)
    let y := F ∘ x
    have diff : y i ≠ y j := fun e => opposite _ _ ne (fun _ => false)
      (congrArg (shade (fun _ => false)) e)
    have wide : 2 ≤ (s.image y).card :=
      one_lt_card.mpr ⟨_,mem_image_of_mem y (l.1 hi),_,mem_image_of_mem y (l.1 hj),diff⟩
    have h := ir l.2.2 y U wide (by
      rintro _ ⟨c,b,free,rfl⟩
      obtain ⟨d,e⟩ := reroute c (x i) (x j)
      have eq : shade c ∘ y = shade d ∘ x := funext fun t => e (x t)
      have fail : ¬line (shade c ∘ y) b a := fun g => opposite _ _ ne c (g.1 i hi j hj)
      have g := ok (line (shade c ∘ y) b) ⟨d,b,free,by rw [eq]⟩
      rwa [play,if_neg fail] at g)
    have sub : keys x s ⊆ insert (x j).1 (keys y s) := by
      intro k hk
      obtain ⟨t,mt,rfl⟩ := mem_image.mp hk
      by_cases e : (x t).1 = (x j).1
      · exact mem_insert.mpr (Or.inl e)
      exact mem_insert_of_mem (mem_image.mpr ⟨t,mt,by simp [y,F,fuse,e]⟩)
    have bound := (card_le_card sub).trans (card_insert_le _ _)
    have size : (U.image y).card ≤ (U.image x).card := by
      rw [show U.image y = (U.image x).image F by rw [image_image]]
      exact card_image_le
    omega

theorem lower (s : Panel) (n : ℕ) (large : 2 ≤ s.card)
    (h : Win s (fun p => ∃ u v, p = affine u v) n) : s.card+1 ≤ n := by
  obtain ⟨T,l,cost,ok⟩ := h
  let x : ℕ → Cell := fun i => (i,false)
  have size : (s.image x).card = s.card :=
    card_image_of_injective _ (fun _ _ h => congrArg Prod.fst h)
  have b := adversary s T l x ∅ (by omega)
    (by rintro _ ⟨c,b,_,rfl⟩; exact ok _ (realizes _ _))
  simp [keys,x] at b
  omega
end
end VSA.Line
#print axioms VSA.Line.lower

namespace VSA.Line
open VSA.Adaptive VSA.Width Finset
noncomputable section
open Classical

theorem valid (s : Panel) (u v : ℕ → ℝ) : Valid s 1 (affine u v) := by
  constructor
  · rintro a b sub ⟨x,g⟩
    exact ⟨x,fun i hi => g i (sub hi)⟩
  intro a _ bad
  by_contra! h
  have pair (i) (hi : i ∈ a) (j) (hj : j ∈ a) : ∃ x, u i * x ≤ v i ∧ u j * x ≤ v j := by
    have hab := insert_subset hi (singleton_subset_iff.mpr hj)
    have ok : affine u v {i,j} := by
      by_contra no
      have := h _ hab no
      have := card_insert_le i ({j} : Panel)
      simp only [card_singleton] at *
      omega
    obtain ⟨x,g⟩ := ok
    exact ⟨x,g i (by simp),g j (by simp)⟩
  apply bad
  let L := a.filter fun i => u i < 0
  rcases L.eq_empty_or_nonempty with z|ne
  · rcases a.eq_empty_or_nonempty with e|ne
    · exact ⟨0,by simp [e]⟩
    have one (i) (hi : i ∈ a) : ∃ x, u i * x ≤ v i := by
      obtain ⟨x,g,_⟩ := pair i hi i hi
      exact ⟨x,g⟩
    choose! x hx using one
    obtain ⟨i,_,best⟩ := exists_min_image a x ne
    refine ⟨x i,fun j hj => le_trans (mul_le_mul_of_nonneg_left (best j hj) ?_) (hx j hj)⟩
    exact le_of_not_gt fun neg => not_mem_empty j (z ▸ (mem_filter.mpr ⟨hj,neg⟩ : j ∈ L))
  obtain ⟨i,hi,best⟩ := exists_max_image L (fun k => v k / u k) ne
  obtain ⟨ia,neg⟩ := mem_filter.mp hi
  refine ⟨v i / u i,fun j hj => ?_⟩
  rw [mul_comm]
  by_cases g : u j < 0
  · exact (div_le_iff_of_neg g).mp (best j (mem_filter.mpr ⟨hj,g⟩))
  obtain ⟨x,b,c⟩ := pair i ia j hj
  rw [mul_comm] at b c
  exact (mul_le_mul_of_nonneg_right ((div_le_iff_of_neg neg).mpr b) (le_of_not_gt g)).trans c

theorem exact (s : Panel) (k : ℕ) (large : 2 ≤ s.card) :
    Win s (fun p => ∃ u v, p = affine u v) k ↔ s.card+1 ≤ k := by
  refine ⟨lower s k large,fun le => grow (uniform s 1 (by decide) large) ?_ ?_⟩
  · simpa [width,min_eq_left (by omega : 1 ≤ s.card/2)] using le
  rintro _ ⟨u,v,rfl⟩
  exact valid s u v
end
end VSA.Line
#print axioms VSA.Line.exact

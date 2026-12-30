import Mathlib.Tactic.Ring
import Minimum
import Mathlib.Algebra.BigOperators.Group.Finset.Basic
import Mathlib.Data.Finset.Powerset
import Mathlib.Data.Finset.Max
import Mathlib.Tactic.Linarith

namespace VSA.Adaptive
abbrev Panel := Finset ℕ
abbrev Oracle := Panel → Prop
abbrev World := Oracle → Prop
def Valid (s : Panel) (r : ℕ) (p : Oracle) :=
  (∀ a b, a ⊆ b → p b → p a) ∧
  ∀ a ⊆ s, ¬p a → ∃ t ⊆ a, ¬p t ∧ t.card ≤ r+1

def Solves (s : Panel) (p : Oracle) : Option Panel → Prop
  | none => p s
  | some t => t ⊆ s ∧ ¬p t ∧ ∀ u ⊆ s, u.card < t.card → p u

inductive Tree where
  | leaf (t : Option Panel)
  | ask (a : Panel) (l r : Tree)

def depth : Tree → ℕ
  | .leaf _ => 0
  | .ask _ l r => max (depth l) (depth r) + 1

def legal (s : Panel) : Tree → Prop
  | .leaf _ => True
  | .ask a l r => a ⊆ s ∧ legal s l ∧ legal s r

noncomputable section
open Classical

def play (p : Oracle) : Tree → Option Panel
  | .leaf t => t
  | .ask a l r => if p a then play p l else play p r

def Win (s : Panel) (w : World) (k : ℕ) :=
  ∃ t, legal s t ∧ depth t ≤ k ∧ ∀ p, w p → Solves s p (play p t)

variable {s : Panel} {w : World} {n k r : ℕ}

theorem done (t : Option Panel) (ok : ∀ p, w p → Solves s p t) : Win s w k :=
  ⟨.leaf t, trivial, Nat.zero_le _, ok⟩

theorem grow {v : World} (a : Win s w k) (cost : k ≤ n) (sub : ∀ p, v p → w p) :
    Win s v n := by
  obtain ⟨t,l,d,h⟩ := a
  exact ⟨t,l,d.trans cost,fun p hp => h p (sub p hp)⟩

theorem query (a : Panel) (sub : a ⊆ s)
    (yes : Win s (fun p => w p ∧ p a) k)
    (no : Win s (fun p => w p ∧ ¬p a) k) : Win s w (k+1) := by
  obtain ⟨l,hl,dl,ol⟩ := yes
  obtain ⟨u,hu,du,ou⟩ := no
  refine ⟨.ask a l u,⟨sub,hl,hu⟩,Nat.succ_le_succ (max_le dl du),?_⟩
  intro p hp
  rw [play]
  split
  next h => exact ol p ⟨hp,h⟩
  next h => exact ou p ⟨hp,h⟩

/-- Locate a pivotal label between nested panels in L binary queries. -/
theorem pivot (a b : Panel) (L : ℕ) (sub : a ⊆ b) (bs : b ⊆ s)
    (size : (b \ a).card ≤ 2^L)
    (inv : ∀ p, w p → Valid s r p ∧ p a ∧ ¬p b)
    (next : ∀ c i, a ⊆ c → i ∉ c → insert i c ⊆ b →
      Win s (fun p => w p ∧ p c ∧ ¬p (insert i c)) k) :
    Win s w (k+L) := by
  induction L generalizing a b w with
  | zero =>
    by_cases e : b = a
    · exact done none fun p hp => ((inv p hp).2.2 (e.symm ▸ (inv p hp).2.1)).elim
    have lt := Finset.card_lt_card (show a ⊂ b from ⟨sub,fun h => e (Finset.Subset.antisymm h sub)⟩)
    rw [Finset.card_sdiff sub,pow_zero] at size
    obtain ⟨i,hi⟩ := Finset.card_pos.mp (show 0 < (b \ a).card by rw [Finset.card_sdiff sub]; omega)
    obtain ⟨ib,ia⟩ := Finset.mem_sdiff.mp hi
    have ss := Finset.insert_subset ib sub
    have eq : insert i a = b := Finset.eq_of_subset_of_card_le ss (by
      rw [Finset.card_insert_of_not_mem ia]; omega)
    apply grow (next a i (Finset.Subset.refl _) ia ss) (le_refl _)
    intro p hp
    rw [eq]
    exact ⟨hp,(inv p hp).2⟩
  | succ L ih =>
    rw [pow_succ,Finset.card_sdiff sub] at size
    obtain ⟨t,ht,eq⟩ := Finset.exists_subset_card_eq
      (show min (2^L) (b \ a).card ≤ (b \ a).card from min_le_right _ _)
    let c := a ∪ t
    have ac : a ⊆ c := Finset.subset_union_left
    have cb : c ⊆ b := Finset.union_subset sub (ht.trans Finset.sdiff_subset)
    have dis : Disjoint a t := Finset.disjoint_left.mpr
      fun _ h h' => (Finset.mem_sdiff.mp (ht h')).2 h
    have card : c.card = a.card + t.card := Finset.card_union_of_disjoint dis
    rw [Finset.card_sdiff sub] at eq
    apply query c (cb.trans bs)
    · apply ih c b cb bs (by rw [Finset.card_sdiff cb]; omega)
      · exact fun p h => ⟨(inv p h.1).1,h.2,(inv p h.1).2.2⟩
      intro d i cd id db
      exact grow (next d i (ac.trans cd) id db) (le_refl _) fun _ h => ⟨h.1.1,h.2⟩
    · apply ih a c ac (cb.trans bs) (by rw [Finset.card_sdiff ac]; omega)
      · exact fun p h => ⟨(inv p h.1).1,(inv p h.1).2.1,h.2⟩
      intro d i ad id dc
      exact grow (next d i ad id (dc.trans cb)) (le_refl _) fun _ h => ⟨h.1.1,h.2⟩

def Safe (s : Panel) (r : ℕ) (p : Oracle) := ∀ t ⊆ s, t.card ≤ r → p t

theorem shrink (a b : Panel) (L m : ℕ) (sub : a ⊆ b) (bs : b ⊆ s)
    (size : s.card ≤ 2^L) (count : a.card + m = r+1)
    (inv : ∀ p, w p → Valid s r p ∧ Safe s r p ∧ ¬p b ∧
      ∀ t ⊆ b, ¬p t → a ⊆ t) : Win s w (m*L) := by
  induction m generalizing a b w with
  | zero =>
    apply done (some a)
    intro p hp
    obtain ⟨v,safe,bad,need⟩ := inv p hp
    obtain ⟨t,ht,fail,small⟩ := v.2 b bs bad
    have eq := Finset.eq_of_subset_of_card_le (need t ht fail) (by omega)
    exact ⟨sub.trans bs,eq.symm ▸ fail,fun u hu lt => safe u hu (by omega)⟩
  | succ m ih =>
    rw [Nat.succ_mul]
    apply pivot (r := r) a b L sub bs
      ((Finset.card_le_card (Finset.sdiff_subset.trans bs)).trans size)
    · exact fun p h => ⟨(inv p h).1,(inv p h).2.1 a (sub.trans bs) (by omega),(inv p h).2.2.1⟩
    intro c i ac ic ib
    have ia : i ∉ a := fun h => ic (ac h)
    apply ih (insert i a) (insert i c) (Finset.insert_subset_insert i ac) (ib.trans bs)
      (by rw [Finset.card_insert_of_not_mem ia]; omega)
    intro p h
    obtain ⟨v,safe,_,need⟩ := inv p h.1
    refine ⟨v,safe,h.2.2,?_⟩
    intro t ht bad
    apply Finset.insert_subset _ (need t (ht.trans ib) bad)
    by_contra n
    exact bad (v.1 t c (fun j hj => (Finset.mem_insert.mp (ht hj)).resolve_left
      (fun e => n (e ▸ hj))) h.2.1)

abbrev Family := Finset Panel
def Pass (D : Family) (p : Oracle) := ∀ t ∈ D, p t

/-- Scan in order of increasing cardinality. A failed minimum-layer
query is accompanied by all smaller successful answers. -/
theorem scan (D : Family) (valid : ∀ t ∈ D, t ⊆ s)
    (yes : Win s (fun p => w p ∧ Pass D p) k)
    (no : ∀ t ∈ D, Win s (fun p => w p ∧ ¬p t ∧
      ∀ u ∈ D, u.card < t.card → p u) k) : Win s w (k+D.card) := by
  induction D using Finset.strongInductionOn generalizing w with
  | _ D ih =>
    rcases D.eq_empty_or_nonempty with e|ne
    · subst D
      exact grow yes (by simp) fun _ h => ⟨h,by simp [Pass]⟩
    obtain ⟨t,ht,least⟩ := Finset.exists_min_image D Finset.card ne
    rw [← Finset.card_erase_add_one ht]
    apply query t (valid t ht)
    · apply ih (D.erase t) (Finset.erase_ssubset ht)
        (fun u hu => valid u (Finset.mem_of_mem_erase hu))
      · apply grow yes (le_refl _)
        rintro p ⟨⟨h,pt⟩,rest⟩
        refine ⟨h,?_⟩
        intro u hu
        by_cases e : u = t
        · exact e.symm ▸ pt
        exact rest u (Finset.mem_erase.mpr ⟨e,hu⟩)
      intro u hu
      apply grow (no u (Finset.mem_of_mem_erase hu)) (le_refl _)
      rintro p ⟨⟨h,pt⟩,bad,pass⟩
      refine ⟨h,bad,?_⟩
      intro v hv lt
      by_cases e : v = t
      · exact e.symm ▸ pt
      exact pass v (Finset.mem_erase.mpr ⟨e,hv⟩) lt
    · apply grow (no t ht) (Nat.le_add_right _ _)
      exact fun _ h => ⟨h.1,h.2,fun u hu lt => (not_le.mpr lt (least u hu)).elim⟩

def small (s : Panel) (r : ℕ) := s.powerset.filter fun u => u.card < r
def star (s : Panel) (r i : ℕ) := (s.powersetCard r).filter fun u => i ∈ u

theorem cover {i : ℕ} (hi : i ∈ s) (rs : r ≤ s.card) (v : Valid s r p)
    (good : Pass (star s r i) p) : Pass (small s r) p := by
  intro u hu
  obtain ⟨us,lt⟩ := Finset.mem_filter.mp hu
  let a := insert i u
  have sub : a ⊆ s := Finset.insert_subset hi (Finset.mem_powerset.mp us)
  have le : a.card ≤ r := (Finset.card_insert_le i u).trans lt
  obtain ⟨t,ht,eq⟩ := Finset.exists_subset_card_eq
    (show r - a.card ≤ (s \ a).card by rw [Finset.card_sdiff sub]; omega)
  have d : Disjoint a t := Finset.disjoint_left.mpr
    fun _ h h' => (Finset.mem_sdiff.mp (ht h')).2 h
  apply v.1 u (a ∪ t) ((Finset.subset_insert _ _).trans Finset.subset_union_left)
  apply good
  refine Finset.mem_filter.mpr ⟨Finset.mem_powersetCard.mpr
    ⟨Finset.union_subset sub (ht.trans Finset.sdiff_subset),?_⟩,?_⟩
  · rw [Finset.card_union_of_disjoint d,eq]; omega
  exact Finset.mem_union.mpr (Or.inl (Finset.mem_insert_self _ _))

theorem fallback (t : Panel) (ts : t ⊆ s) (sz : t.card = r)
    (inv : ∀ p, w p → ¬p t) : Win s w (small s r).card := by
  rw [← Nat.zero_add (small s r).card]
  apply scan _ (fun u h => Finset.mem_powerset.mp (Finset.mem_filter.mp h).1)
  · apply done (some t)
    exact fun p h => ⟨ts,inv p h.1,fun u hu lt => h.2 u
      (Finset.mem_filter.mpr ⟨Finset.mem_powerset.mpr hu,lt.trans_eq sz⟩)⟩
  intro u hu
  obtain ⟨us,lt⟩ := Finset.mem_filter.mp hu
  apply done (some u)
  exact fun _ h => ⟨Finset.mem_powerset.mp us,h.2.1,fun a ha l => h.2.2 a
    (Finset.mem_filter.mpr ⟨Finset.mem_powerset.mpr ha,l.trans lt⟩) l⟩

/-- Sequential allocation with early exit. A failing query spends the
unused suffix on its continuation, never on a second whole scan. -/
theorem phase (D : Family) (valid : ∀ t ∈ D, t ⊆ s) (c : D.card ≤ n)
    (yes : Win s (fun p => w p ∧ Pass D p) (n-D.card))
    (no : ∀ t ∈ D, Win s (fun p => w p ∧ ¬p t) (n-D.card)) :
    Win s w n := by
  apply grow (scan D valid yes ?_) (by omega) (fun _ h => h)
  exact fun t ht => grow (no t ht) (le_refl _) fun _ h => ⟨h.1,h.2.1⟩

theorem layers (i : ℕ) (hi : i ∈ s) (rs : r ≤ s.card)
    (paid : Family) (sub : paid ⊆ s.powersetCard r)
    (early : (star s r i).card + (small s r).card ≤ n)
    (late : (s.powersetCard r).card - paid.card + k ≤ n)
    (valid : ∀ p, w p → Valid s r p ∧ Pass paid p)
    (next : Win s (fun p => w p ∧ Safe s r p) k) : Win s w n := by
  let A := star s r i \ paid
  let B := (s.powersetCard r \ paid) \ A
  have al : A ⊆ star s r i := Finset.sdiff_subset
  have asub : A ⊆ s.powersetCard r \ paid := Finset.sdiff_subset_sdiff
    (Finset.filter_subset _ _) (Finset.Subset.refl _)
  have ac := Finset.card_le_card al
  have acl := Finset.card_le_card asub
  rw [Finset.card_sdiff sub] at acl
  have bc : B.card = (s.powersetCard r).card - paid.card - A.card := by
    rw [← Finset.card_sdiff sub,← Finset.card_sdiff asub]
  apply phase A (fun _ h => (Finset.mem_powersetCard.mp
    (Finset.mem_filter.mp (al h)).1).1) (by omega)
  · have pass : ∀ p, w p ∧ Pass A p → Pass (small s r) p := by
      intro p h
      apply cover hi rs (valid p h.1).1
      intro t ht
      by_cases e : t ∈ paid
      · exact (valid p h.1).2 t e
      exact h.2 t (Finset.mem_sdiff.mpr ⟨ht,e⟩)
    have mem : B ⊆ s.powersetCard r := Finset.sdiff_subset.trans Finset.sdiff_subset
    apply phase B (fun _ h => (Finset.mem_powersetCard.mp (mem h)).1) (by omega)
    · apply grow next (by rw [bc]; omega)
      rintro p ⟨h,g⟩
      refine ⟨h.1,?_⟩
      intro t ht le
      rcases le.eq_or_lt with e|lt
      · by_cases a : t ∈ paid
        · exact (valid p h.1).2 t a
        by_cases b : t ∈ A
        · exact h.2 t b
        exact g t (Finset.mem_sdiff.mpr ⟨Finset.mem_sdiff.mpr
          ⟨Finset.mem_powersetCard.mpr ⟨ht,e⟩,a⟩,b⟩)
      exact pass p h t (Finset.mem_filter.mpr ⟨Finset.mem_powerset.mpr ht,lt⟩)
    intro t ht
    obtain ⟨ts,eq⟩ := Finset.mem_powersetCard.mp (mem ht)
    apply done (some t)
    exact fun p h => ⟨ts,h.2,fun u hu lt => pass p h.1 u
      (Finset.mem_filter.mpr ⟨Finset.mem_powerset.mpr hu,lt.trans_eq eq⟩)⟩
  intro t ht
  obtain ⟨ts,eq⟩ := Finset.mem_powersetCard.mp (Finset.mem_filter.mp (al ht)).1
  exact grow (fallback (w := fun p => w p ∧ ¬p t) t ts eq (fun _ h => h.2))
    (by omega) fun _ h => h

theorem finish (L : ℕ) (size : s.card ≤ 2^L)
    (inv : ∀ p, w p → Valid s r p ∧ Safe s r p) :
    Win s w ((r+1)*L+1) := by
  apply query s (Finset.Subset.refl _)
  · exact done none fun _ h => h.2
  apply shrink (r := r) ∅ s L (r+1) (Finset.empty_subset _) (Finset.Subset.refl _) size (by simp)
  exact fun p h => ⟨(inv p h.1).1,(inv p h.1).2,h.2,fun _ _ _ => Finset.empty_subset _⟩

set_option maxHeartbeats 800000 in
theorem blocks (i : ℕ) (hi : i ∈ s) (rs : r ≤ s.card) (hr : 0 < r)
    (L : ℕ) (size : s.card ≤ 2^L) (m : ℕ) (pool : Panel) (ps : pool ⊆ s)
    (room : m*(r+1) ≤ pool.card)
    (paid : Family) (sub : paid ⊆ s.powersetCard r)
    (fresh : ∀ t ∈ paid, Disjoint t pool)
    (early : (star s r i).card + (small s r).card + m ≤ n)
    (stop : (s.powersetCard r).card + 1 ≤ n + paid.card)
    (late : (s.powersetCard r).card + 1 + (r+1)*L ≤ n + paid.card + m*r)
    (valid : ∀ p, w p → Valid s r p ∧ Pass paid p) : Win s w n := by
  induction m generalizing n pool paid w with
  | zero =>
    rw [zero_mul] at late
    apply layers (k := (r+1)*L+1) i hi rs paid sub (by omega) (by
      have := Finset.card_le_card sub
      omega) valid
    exact finish L size fun p h => ⟨(valid p h.1).1,h.2⟩
  | succ m ih =>
    rw [Nat.succ_mul m] at room late
    obtain ⟨b,hb,eq⟩ := Finset.exists_subset_card_eq
      (show r+1 ≤ pool.card by omega)
    have bs := hb.trans ps
    obtain _|n := n
    · omega
    apply query b bs
    · let q := b.powersetCard r
      have card : q.card = r+1 := by
        rw [show q = b.powersetCard r from rfl,Finset.card_powersetCard,eq]
        simp
      have dis : Disjoint paid q := by
        apply Finset.disjoint_left.mpr
        intro t ht hq
        obtain ⟨tb,tr⟩ := Finset.mem_powersetCard.mp hq
        obtain ⟨j,hj⟩ := Finset.card_pos.mp (hr.trans_eq tr.symm)
        exact Finset.disjoint_left.mp (fresh t ht) hj (hb (tb hj))
      have total := Finset.card_union_of_disjoint dis
      have sub' : q ⊆ s.powersetCard r := by
        intro t ht
        obtain ⟨tb,tr⟩ := Finset.mem_powersetCard.mp ht
        exact Finset.mem_powersetCard.mpr ⟨tb.trans bs,tr⟩
      apply ih (pool \ b) (Finset.sdiff_subset.trans ps)
        (by rw [Finset.card_sdiff hb]; omega) (paid ∪ q)
        (Finset.union_subset sub sub') _ (by omega) (by omega) (by omega)
      · intro p h
        refine ⟨(valid p h.1).1,?_⟩
        intro t ht
        rcases Finset.mem_union.mp ht with a|a
        · exact (valid p h.1).2 t a
        exact (valid p h.1).1.1 t b (Finset.mem_powersetCard.mp a).1 h.2
      · intro t ht
        apply Finset.disjoint_left.mpr
        intro j hj hpool
        rcases Finset.mem_union.mp ht with h|h
        · exact Finset.disjoint_left.mp (fresh t h) hj (Finset.mem_sdiff.mp hpool).1
        exact (Finset.mem_sdiff.mp hpool).2 ((Finset.mem_powersetCard.mp h).1 hj)
    · apply layers (k := 0) i hi rs paid sub (by omega) (by omega)
        (fun p h => valid p h.1)
      apply done (some b)
      exact fun _ h => ⟨bs,h.1.2,fun t ht lt => h.2 t ht (by omega)⟩

theorem upper (s : Panel) (r i L m : ℕ) (hi : i ∈ s) (rs : r ≤ s.card) (hr : 0 < r)
    (size : s.card ≤ 2^L) (room : m*(r+1) ≤ s.card)
    (early : (star s r i).card + (small s r).card + m ≤ s.card.choose r + 1)
    (credit : (r+1)*L ≤ m*r) :
    Win s (Valid s r) (s.card.choose r + 1) := by
  apply blocks i hi rs hr L size m s (Finset.Subset.refl _) room ∅
    (Finset.empty_subset _) (by simp) early
  · simp
  · rw [Finset.card_powersetCard]; omega
  exact fun _ h => ⟨h,by simp [Pass]⟩

end
end VSA.Adaptive
#print axioms VSA.Adaptive.shrink
#print axioms VSA.Adaptive.layers
#print axioms VSA.Adaptive.upper

namespace VSA.Adaptive
open Finset
theorem starBound {s : Panel} {i r : ℕ} (hi : i ∈ s) :
    (star s r i).card ≤ (s.card-1).choose (r-1) := by
  let f := fun t : Panel => t.erase i
  have sub : (star s r i).image f ⊆ (s.erase i).powersetCard (r-1) := by
    intro u hu
    obtain ⟨t,ht,rfl⟩ := Finset.mem_image.mp hu
    obtain ⟨h,it⟩ := Finset.mem_filter.mp ht
    obtain ⟨ts,size⟩ := Finset.mem_powersetCard.mp h
    exact Finset.mem_powersetCard.mpr ⟨Finset.erase_subset_erase i ts,by
      simp [f,Finset.card_erase_of_mem it,size]⟩
  have inj : Set.InjOn f (star s r i) := by
    intro a ha b hb eq
    have e := congrArg (insert i) eq
    simpa [f,Finset.insert_erase (Finset.mem_filter.mp ha).2,
      Finset.insert_erase (Finset.mem_filter.mp hb).2] using e
  have h := Finset.card_le_card sub
  rwa [Finset.card_image_of_injOn inj,Finset.card_powersetCard,Finset.card_erase_of_mem hi] at h

theorem smallCount (s : Panel) (r : ℕ) :
    (small s r).card = ∑ j ∈ Finset.range r, s.card.choose j := by
  induction r with
  | zero => simp [small]
  | succ r ih =>
    have e : small s (r+1) = small s r ∪ s.powersetCard r := by
      ext t
      simp only [small,Finset.mem_filter,Finset.mem_powerset,Finset.mem_union,Finset.mem_powersetCard]
      by_cases h : t ⊆ s <;> simp only [h,true_and,false_and,false_or]
      omega
    have d : Disjoint (small s r) (s.powersetCard r) := by
      apply Finset.disjoint_left.mpr
      intro t ht hu
      exact (Finset.mem_filter.mp ht).2.ne (Finset.mem_powersetCard.mp hu).2
    rw [e,Finset.card_union_of_disjoint d,ih,Finset.card_powersetCard,Finset.sum_range_succ]

theorem binomial (s : Panel) (r L m : ℕ) (rs : r ≤ s.card) (hr : 0 < r)
    (size : s.card ≤ 2^L) (room : m*(r+1) ≤ s.card)
    (early : (s.card-1).choose (r-1) + (∑ j ∈ Finset.range r, s.card.choose j) + m ≤
      s.card.choose r + 1)
    (credit : (r+1)*L ≤ m*r) :
    Win s (Valid s r) (s.card.choose r + 1) := by
  obtain ⟨i,hi⟩ := Finset.card_pos.mp (hr.trans_le rs)
  apply upper s r i L m hi rs hr size room _ credit
  rw [smallCount]
  exact (Nat.add_le_add_right (Nat.add_le_add_right (starBound (r := r) hi) _) _).trans early
end VSA.Adaptive
#print axioms VSA.Adaptive.binomial

namespace VSA.Adaptive
noncomputable section
open Classical

def path (p : Oracle) : Tree → Family
  | .leaf _ => ∅
  | .ask a l r => insert a (if p a then path p l else path p r)

theorem pathCost (p : Oracle) (T : Tree) : (path p T).card ≤ depth T := by
  induction T with
  | leaf => simp [path,depth]
  | ask a l r il ir =>
    rw [path,depth]
    apply (Finset.card_insert_le _ _).trans
    split
    · exact Nat.succ_le_succ (il.trans (le_max_left _ _))
    exact Nat.succ_le_succ (ir.trans (le_max_right _ _))

theorem indistinguishable (p q : Oracle) (T : Tree)
    (same : ∀ a ∈ path p T, p a ↔ q a) : play p T = play q T := by
  induction T with
  | leaf => rfl
  | ask a l r il ir =>
    have e := same a (by simp [path])
    by_cases h : p a
    · simp [path,play,h,e.mp h] at same ⊢
      exact il same
    simp [path,play,h,mt e.mpr h] at same ⊢
    exact ir same

theorem admissible (s : Panel) (r : ℕ) (hr : 0 < r) (c : ℝ) :
    Valid s r (Smallest.fits r c) := by
  constructor
  · rintro a b sub ⟨p,h,e,zero⟩
    exact ⟨p,h,e,fun i hi => zero i (sub hi)⟩
  intro a _ bad
  by_cases le : a.card ≤ r+1
  · exact ⟨a,Finset.Subset.refl _,bad,le⟩
  obtain ⟨t,sub,e⟩ := Finset.exists_subset_card_eq (le_of_not_ge le)
  exact ⟨t,sub,fun h => by have := ((Smallest.profile r hr c t).mp h).1; omega,e.le⟩

theorem size {s : Panel} {p : Oracle} {k : ℕ} {u : Option Panel}
    (h : Smallest.Minimum p s k) (ok : Solves s p u)
    (down : ∀ a b, a ⊆ b → p b → p a) :
    ∃ t, u = some t ∧ t.card = k := by
  obtain ⟨⟨a,sub,bad,eq⟩,safe⟩ := h
  cases u with
  | none => exact (bad (down _ _ sub ok)).elim
  | some t =>
    change t ⊆ s ∧ ¬p t ∧ ∀ u ⊆ s, u.card < t.card → p u at ok
    exact ⟨t,rfl,le_antisymm (le_of_not_gt fun lt => bad (ok.2.2 a sub (eq.trans_lt lt)))
      (le_of_not_gt fun lt => ok.2.1 (safe t ok.1 lt))⟩

theorem necessary {s : Panel} {r n : ℕ} (big : r < s.card) (hr : 0 < r)
    (win : Win s (Valid s r) n) : s.card.choose r + 1 ≤ n := by
  obtain ⟨T,_,cost,ok⟩ := win
  have good (c : ℝ) := ok _ (admissible s r hr c)
  obtain ⟨a,ha⟩ := Finset.powersetCard_nonempty.mpr big.le
  obtain ⟨sub,eq⟩ := Finset.mem_powersetCard.mp ha
  obtain ⟨t,run,card⟩ := size (Smallest.sizes hr big sub eq).1 (good 0)
    (admissible s r hr 0).1
  apply le_trans _ ((pathCost (Smallest.fits r 0) T).trans cost)
  apply Smallest.exactLower r hr s
  · intro u hu
    obtain ⟨su,eu⟩ := Finset.mem_powersetCard.mp hu
    obtain ⟨v,other,cv⟩ := size (Smallest.sizes hr big su eu).2 (good _)
      (admissible s r hr _).1
    by_contra! h
    have e := indistinguishable _ _ T h
    rw [run,other] at e
    have := congrArg Finset.card (Option.some.inj e)
    omega
  by_contra! h
  have e := indistinguishable (Smallest.fits r 0) (fun _ => True) T
    (fun u hu => iff_true_intro (h u hu))
  have all := ok (fun _ => True) ⟨fun _ _ _ _ => trivial,fun _ _ n => (n trivial).elim⟩
  rw [← e,run] at all
  exact all.2.1 trivial

/-- Exact minimax equivalence on one and the same class and tree model. -/
theorem sharp (s : Panel) (r L m : ℕ) (big : r < s.card) (hr : 0 < r)
    (sz : s.card ≤ 2^L) (room : m*(r+1) ≤ s.card)
    (early : (s.card-1).choose (r-1) + (∑ j ∈ Finset.range r, s.card.choose j) + m ≤
      s.card.choose r + 1)
    (credit : (r+1)*L ≤ m*r) (n : ℕ) :
    Win s (Valid s r) n ↔ s.card.choose r + 1 ≤ n :=
  ⟨necessary big hr,fun le => grow (binomial s r L m big.le hr sz room early credit) le
    (fun _ h => h)⟩
end
end VSA.Adaptive
#print axioms VSA.Adaptive.sharp

namespace VSA.Adaptive

theorem square (L : ℕ) (h : 4 ≤ L) : L*L ≤ 2^L := by
  induction L, h using Nat.le_induction with
  | base => decide
  | succ n h ih =>
    rw [pow_succ]
    nlinarith

theorem layerRatio {n r : ℕ} (big : 16*(r+1)*(r+1) ≤ n) (j : ℕ) (lt : j < r) :
    2*(r+1)*n.choose j ≤ n.choose (j+1) := by
  have b : 2*(r+1)*(j+1) ≤ n-j := by
    have e := Nat.mul_le_mul_left (2*(r+1)) (show j+1 ≤ r+1 by omega)
    rw [Nat.le_sub_iff_add_le (by nlinarith : j ≤ n)]
    nlinarith
  apply le_of_mul_le_mul_right _ (show 0 < j+1 by omega)
  rw [Nat.choose_succ_right_eq]
  calc
    _ = n.choose j * (2*(r+1)*(j+1)) := by ring
    _ ≤ _ := Nat.mul_le_mul_left _ b

theorem earlyBudget {n r m : ℕ} (hr : 0 < r) (big : 16*(r+1)*(r+1) ≤ n)
    (room : m*(r+1) ≤ n) :
    (n-1).choose (r-1) + (∑ j ∈ Finset.range r, n.choose j) + m ≤ n.choose r + 1 := by
  have mono (i j : ℕ) (le : i ≤ j) (jr : j ≤ r) : n.choose i ≤ n.choose j := by
    induction j, le using Nat.le_induction with
    | base => exact le_refl _
    | succ k _ ih =>
      have e := layerRatio big k jr
      exact (ih (by omega)).trans ((Nat.le_mul_of_pos_left _ (by omega : 0 < 2*(r+1))).trans e)
  have size := mono 1 r hr (le_refl _)
  rw [Nat.choose_one_right] at size
  have b := layerRatio big (r-1) (by omega)
  rw [Nat.sub_add_cancel hr] at b
  have e := Nat.choose_le_choose (r-1) (Nat.sub_le n 1)
  have sm : (∑ j ∈ Finset.range r, n.choose j) ≤ r*n.choose (r-1) := by
    calc
      _ ≤ ∑ _j ∈ Finset.range r, n.choose (r-1) := Finset.sum_le_sum fun j hj =>
        mono j _ (Nat.le_sub_one_of_lt (Finset.mem_range.mp hj)) (Nat.sub_le _ _)
      _ = _ := by simp
  have t := Nat.mul_le_mul_left m (show 2 ≤ r+1 by omega)
  nlinarith

/-- An explicit uniform regime, without a logarithm or floor hypothesis.
The smaller finite regime remains available through sharp. -/
theorem eventual (s : Panel) (r : ℕ) (hr : 0 < r)
    (big : 16*(r+1)*(r+1) ≤ s.card) (n : ℕ) :
    Win s (Valid s r) n ↔ s.card.choose r + 1 ≤ n := by
  let L := s.card / (2*(r+1))
  have p : 0 < 2*(r+1) := by omega
  have lo : 8*(r+1) ≤ L := (Nat.le_div_iff_mul_le p).mpr (by nlinarith)
  have hi : s.card < (L+1)*(2*(r+1)) := by
    rw [← Nat.div_lt_iff_lt_mul p]
    exact Nat.lt_succ_self _
  have room : 2*L*(r+1) ≤ s.card := by
    rw [show 2*L*(r+1) = L*(2*(r+1)) by ring]
    exact Nat.div_mul_le_self _ _
  have sz : s.card ≤ 2^L := by
    apply le_trans _ (square L (by omega))
    nlinarith
  exact sharp s r L (2*L) (by nlinarith) hr sz room (earlyBudget hr big room)
    (by nlinarith) n

end VSA.Adaptive
#print axioms VSA.Adaptive.eventual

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
      rw [Finset.card_insert_of_notMem ia]; omega)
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
    apply ih (insert i a) (insert i c) (Finset.insert_subset_insert ac) (ib.trans bs)
      (by rw [Finset.card_insert_of_notMem ia]; omega)
    intro p h
    obtain ⟨v,safe,_,need⟩ := inv p h.1
    refine ⟨v,safe,h.2.2,?_⟩
    intro t ht bad
    apply Finset.insert_subset _ (need t (ht.trans ib) bad)
    by_contra n
    exact bad (v.1 t c (fun j hj => (Finset.mem_insert.mp (ht hj)).resolve_left
      (fun e => n (e ▸ hj))) h.2.1)

end
end VSA.Adaptive
#print axioms VSA.Adaptive.shrink

import Exact

namespace VSA.Mix
open VSA.Adaptive VSA.Width Finset
noncomputable section
open Classical

def base (d : ℕ) : Oracle := fun a => a.card ≤ d
def alt (s : Panel) (d : ℕ) (u : Panel) : Oracle :=
  if u = s then fun _ => True else fun a => base d a ∧ a ≠ u
def indices (s : Panel) (d : ℕ) := insert s (s.powersetCard d)
def score (s : Panel) (p : Oracle) (T : Tree) : ℝ :=
  if Solves s p (play p T) then 1 else 0
def tag (s : Panel) (d : ℕ) (a : Panel) := if a.card ≤ d then a else s

variable {s : Panel} {d r : ℕ}

theorem baseValid (s : Panel) (le : d ≤ r) : Valid s r (base d) := by
  refine ⟨fun _ _ h g => (card_le_card h).trans g,?_⟩
  intro a _ bad
  unfold base at bad
  obtain ⟨u,hu,eq⟩ := exists_subset_card_eq (by omega : d+1 ≤ a.card)
  exact ⟨u,hu,by unfold base; omega,by omega⟩

theorem altValid (le : d ≤ r) {u : Panel} (hu : u ∈ indices s d) :
    Valid s r (alt s d u) := by
  unfold alt
  split
  · exact ⟨fun _ _ _ _ => trivial,fun _ _ h => (h trivial).elim⟩
  next ne =>
    obtain ⟨_,eq⟩ := mem_powersetCard.mp ((mem_insert.mp hu).resolve_left ne)
    constructor
    · rintro a b h ⟨g,n⟩
      unfold base at g
      refine ⟨(card_le_card h).trans g,?_⟩
      rintro rfl
      exact n (eq_of_subset_of_card_le h (by omega)).symm
    intro a sub bad
    by_cases h : base d a
    · exact ⟨a,Finset.Subset.refl _,bad,by unfold base at h; omega⟩
    obtain ⟨t,ta,nt,sz⟩ := (baseValid s le).2 a sub h
    exact ⟨t,ta,fun g => nt g.1,sz⟩

theorem charge (big : d < s.card) (T : Tree) :
    score s (base d) T + ∑ u ∈ indices s d, score s (alt s d u) T ≤
      ((path (base d) T).card : ℝ) + 1 := by
  let a := play (base d) T
  let guess := a.getD s
  let Q := (path (base d) T).image (tag s d)
  let D := (indices s d).filter fun u => Solves s (alt s d u) (play (alt s d u) T)
  have miss (u) (h : u ∈ D) (n : u ∉ Q) : guess = u ∧ ¬Solves s (base d) a := by
    obtain ⟨hu,ok⟩ := mem_filter.mp h
    have e : a = play (alt s d u) T := by
      apply indistinguishable
      intro b hb
      have diff : tag s d b ≠ u := fun eq => n (mem_image.mpr ⟨b,hb,eq⟩)
      unfold tag at diff
      unfold alt
      split
      next eq =>
        subst u
        exact iff_true_intro (show b.card ≤ d by by_contra ng; simp [ng] at diff)
      exact ⟨fun h => ⟨h,by simpa [show b.card ≤ d from h] using diff⟩,And.left⟩
    rw [← e] at ok
    unfold guess
    by_cases eq : u = s
    · subst u
      rw [alt,if_pos rfl] at ok
      revert ok
      cases a with
      | none => exact fun _ => ⟨rfl,not_le.mpr big⟩
      | some b => exact fun ok => (ok.2.1 trivial).elim
    obtain ⟨us,sz⟩ := mem_powersetCard.mp ((mem_insert.mp hu).resolve_left eq)
    rw [alt,if_neg eq] at ok
    revert ok
    cases a with
    | none => exact fun ok => (not_le.mpr big ok.1).elim
    | some b =>
      intro ok
      have le : b.card ≤ d := by
        apply Classical.byContradiction
        intro missing
        exact (ok.2.2 u us (by omega)).2 rfl
      exact ⟨by exact of_not_not fun ne => ok.2.1 ⟨le,ne⟩,fun h => h.2.1 le⟩
  have count : (∑ u ∈ indices s d, score s (alt s d u) T) = (D.card : ℝ) := by
    unfold score D
    rw [← sum_filter]
    simp
  rw [count]
  have size : Q.card ≤ (path (base d) T).card := card_image_le
  unfold score
  split
  next ok =>
    have sub : D ⊆ Q := by
      intro u h
      apply Classical.byContradiction
      intro missing
      exact (miss u h missing).2 ok
    have : (D.card : ℝ) ≤ (path (base d) T).card := by exact_mod_cast (card_le_card sub).trans size
    linarith
  have sub : D ⊆ insert guess Q := by
    intro u h
    by_cases q : u ∈ Q
    · exact mem_insert_of_mem q
    exact mem_insert.mpr (Or.inl (miss u h q).1.symm)
  have : D.card ≤ (path (base d) T).card+1 :=
    (card_le_card sub).trans ((card_insert_le _ _).trans (Nat.add_le_add_right size 1))
  rw [zero_add]
  exact_mod_cast this

variable {ι : Type} [Fintype ι]

def Success (s : Panel) (r : ℕ) (T : ι → Tree) (w : ι → ℝ) (p : ℝ) :=
  ∀ f, Valid s r f → p ≤ ∑ i, w i * score s f (T i)

/-- The bound charges only distinct questions on one fixed input. -/
theorem expected (s : Panel) (r : ℕ) (big : 2 ≤ s.card) (T : ι → Tree) (w : ι → ℝ)
    (pos : ∀ i, 0 ≤ w i) (unit : ∑ i, w i = 1) (p : ℝ) (good : Success s r T w p) :
    ((width s.card r : ℝ)+2)*p ≤
      (∑ i, w i * ((path (base (min r (s.card/2))) (T i)).card : ℝ)) + 1 := by
  let d := min r (s.card/2)
  have lt : d < s.card := by unfold d; omega
  have le : d ≤ r := min_le_left _ _
  have cnt : (indices s d).card = width s.card r+1 := by
    unfold indices
    rw [card_insert_of_not_mem,card_powersetCard]
    · rfl
    simp [lt.ne']
  have aux := sum_le_sum (s := indices s d) (fun u hu => good _ (altValid le hu))
  rw [sum_comm (s := indices s d)] at aux
  have h := add_le_add (good _ (baseValid s le)) aux
  rw [sum_const,nsmul_eq_mul,cnt,Nat.cast_add,Nat.cast_one,← sum_add_distrib] at h
  have b := sum_le_sum (s := (univ : Finset ι)) (fun i _ =>
    mul_le_mul_of_nonneg_left (charge lt (T i)) (pos i))
  simp only [mul_add,mul_one,mul_sum,sum_add_distrib,unit] at b
  rw [sum_add_distrib] at h
  apply le_trans _ b
  convert h using 1
  ring

theorem bounded (s : Panel) (r k : ℕ) (big : 2 ≤ s.card) (T : ι → Tree) (w : ι → ℝ)
    (pos : ∀ i, 0 ≤ w i) (unit : ∑ i, w i = 1) (p : ℝ) (good : Success s r T w p)
    (cap : ∀ i, depth (T i) ≤ k) : ((width s.card r : ℝ)+2)*p ≤ (k : ℝ)+1 := by
  apply (expected s r big T w pos unit p good).trans
  apply add_le_add _ le_rfl
  conv_rhs => rw [← one_mul (k : ℝ),← unit,sum_mul]
  exact sum_le_sum fun i _ => mul_le_mul_of_nonneg_left
    (by exact_mod_cast (pathCost _ (T i)).trans (cap i)) (pos i)
end
end VSA.Mix
#print axioms VSA.Mix.expected
#print axioms VSA.Mix.bounded

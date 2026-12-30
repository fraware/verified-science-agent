import Search

namespace VSA.Game
open VSA.Search VSA.Adaptive Finset

def restrict (s : Panel) (r : ℕ) (keep : Test → Bool) := (worlds s r).filter keep

def unique (s : Panel) (f : Test) :=
  (panels s).all fun a => (panels s).all fun b =>
    !(check s f (some a) && check s f (some b)) || decide (a = b)

def Unique (s : Panel) (p : Oracle) :=
  ∀ a b, Solves s p (some a) → Solves s p (some b) → a = b

theorem uniqueIff (s : Panel) (f : Test) : unique s f = true ↔ Unique s (prop f) := by
  simp only [unique,List.all_eq_true,panel,Bool.or_eq_true,Bool.not_eq_true,
    Bool.and_eq_false_iff,decide_eq_true_eq]
  constructor
  · intro h a b x y
    rcases h a x.1 b y.1 with (n|n)|e
    · simp [(checked _ _ _).mpr x] at n
    · simp [(checked _ _ _).mpr y] at n
    exact e
  intro h a _ b _
  by_cases x : check s f (some a) = true
  · by_cases y : check s f (some b) = true
    · exact Or.inr (h a b ((checked _ _ _).mp x) ((checked _ _ _).mp y))
    exact Or.inl (Or.inr (by simpa using y))
  exact Or.inl (Or.inl (by simpa using x))

def possible (s : Panel) (qs : List Panel) (fs : List Test) (k : ℕ) :=
  (build s qs k fs).isSome

theorem possibleIff (s : Panel) (qs : List Panel) (fs : List Test) (k : ℕ) :
    possible s qs fs k = true ↔ ∃ T, Works s qs fs k T := by
  rw [possible,Option.isSome_iff_exists]
  exact ⟨fun ⟨t,e⟩ => ⟨t,sound e⟩,fun ⟨_,h⟩ => Option.ne_none_iff_exists'.mp (complete h)⟩

theorem menuLegal {s : Panel} {qs : List Panel} (sub : ∀ a ∈ qs, a ⊆ s)
    (t : Tree) (h : allowed qs t) : legal s t := by
  induction t with
  | leaf => trivial
  | ask a l r il ir => exact ⟨sub a h.1,il h.2.1,ir h.2.2⟩

theorem promise (s : Panel) (qs : List Panel) (r k : ℕ) (sub : ∀ a ∈ qs, a ⊆ s)
    (keep : Test → Bool) (P : Oracle → Prop)
    (spec : ∀ f p, (∀ a ⊆ s, prop f a ↔ p a) → (keep f = true ↔ P p)) :
    possible s qs (restrict s r keep) k = true ↔
      ∃ T, allowed qs T ∧ depth T ≤ k ∧
        ∀ p, Valid s r p → P p → Solves s p (play p T) := by
  rw [possibleIff]
  constructor
  · rintro ⟨T,al,d,g⟩
    refine ⟨T,al,d,?_⟩
    intro p v hp
    obtain ⟨f,h,e⟩ := completeWorld v
    exact (transfer e T (menuLegal sub T al)).mp
      (g f (List.mem_filter.mpr ⟨h,(spec f p e).mpr hp⟩))
  rintro ⟨T,al,d,g⟩
  refine ⟨T,al,d,?_⟩
  intro f hf
  obtain ⟨h,ok⟩ := List.mem_filter.mp hf
  have v : Valid s r (prop f) := soundWorld (ordered s r) (fun _ m =>
    of_decide_eq_true (List.mem_filter.mp (orderedMem.mp m)).2) f h
  exact (transfer (p := prop f) (fun _ _ => Iff.rfl) T (menuLegal sub T al)).mpr
    (g _ v ((spec f _ (fun _ _ => Iff.rfl)).mp ok))

def menu (s : Panel) (b : ℕ) := (panels s).filter fun a => decide (a.card ≤ b)
def select (s : Panel) (bad one : Bool) (f : Test) :=
  (!bad || !f s) && (!one || unique s f)

theorem selectSpec (s : Panel) (bad one : Bool) (f : Test) (p : Oracle)
    (e : ∀ a ⊆ s, prop f a ↔ p a) :
    select s bad one f = true ↔ (bad = true → ¬p s) ∧ (one = true → Unique s p) := by
  have a : f s = true ↔ p s := e s (Finset.Subset.refl _)
  have b : Unique s (prop f) ↔ Unique s p := by
    have eq (a : Panel) : Solves s (prop f) (some a) ↔ Solves s p (some a) :=
      transfer e (.leaf (some a)) trivial
    simp only [Unique,eq]
  cases bad <;> cases one <;> simp [select,uniqueIff,b,← a]

def decideGame (s : Panel) (r b k : ℕ) (bad one : Bool) :=
  possible s (menu s b) (restrict s r (select s bad one)) k

theorem decision (s : Panel) (r b k : ℕ) (bad one : Bool) :
    decideGame s r b k bad one = true ↔
    ∃ T, allowed (menu s b) T ∧ depth T ≤ k ∧ ∀ p, Valid s r p →
      ((bad = true → ¬p s) ∧ (one = true → Unique s p)) → Solves s p (play p T) :=
  promise s _ r k (fun _ h => panel.mp (List.mem_filter.mp h).1)
    _ _ (selectSpec s bad one)

/-- A finite collection of representatives for all success sets, up to inclusion. -/
def columns (s : Panel) (qs : List Panel) (fs : List Test) (k : ℕ) :=
  fs.sublists.filterMap (build s qs k)

theorem columnSound {s qs fs k T} (h : T ∈ columns s qs fs k) :
    allowed qs T ∧ depth T ≤ k := by
  obtain ⟨_,_,e⟩ := List.mem_filterMap.mp h
  exact ⟨(sound e).1,(sound e).2.1⟩

theorem dominates {s qs fs k T} (h : allowed qs T) (d : depth T ≤ k) :
    ∃ U ∈ columns s qs fs k, ∀ f ∈ fs, Solves s (prop f) (run f T) →
      Solves s (prop f) (run f U) := by
  let ys := fs.filter fun f => check s f (run f T)
  have ok : Works s qs ys k T := ⟨h,d,fun f m => (checked _ _ _).mp (List.mem_filter.mp m).2⟩
  obtain ⟨U,e⟩ := Option.ne_none_iff_exists'.mp (complete ok)
  exact ⟨U,List.mem_filterMap.mpr ⟨ys,List.mem_sublists.mpr List.filter_sublist,e⟩,
    fun f hf g => (sound e).2.2 f (List.mem_filter.mpr ⟨hf,(checked _ _ _).mpr g⟩)⟩
end VSA.Game
#print axioms VSA.Game.decision
#print axioms VSA.Game.dominates

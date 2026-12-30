import Exact
import Mathlib.Data.Finset.Sort
import Mathlib.Data.List.Sublists

namespace VSA.Search
open VSA.Adaptive VSA.Width Finset
abbrev Test := Panel → Bool
def prop (f : Test) : Oracle := fun a => f a = true

def panels (s : Panel) := (s.sort (· ≤ ·)).sublists.map List.toFinset

theorem panel {a s : Panel} : a ∈ panels s ↔ a ⊆ s := by
  constructor
  · intro h
    obtain ⟨l,m,rfl⟩ := List.mem_map.mp h
    intro x hx
    exact (mem_sort _).mp ((List.mem_sublists.mp m).subset (List.mem_toFinset.mp hx))
  intro h
  refine List.mem_map.mpr ⟨(s.sort (· ≤ ·)).filter (fun x => decide (x ∈ a)),
    List.mem_sublists.mpr List.filter_sublist,?_⟩
  ext x
  simp only [List.mem_toFinset,List.mem_filter,mem_sort,decide_eq_true_eq]
  exact ⟨And.right,fun hx => ⟨h hx,hx⟩⟩

def add (a : Panel) (f : Test) : Test := fun t => f t && decide (¬a ⊆ t)

/-- Include the new failure only if no prior failure is contained in it. -/
def extend (a : Panel) (fs : List Test) :=
  fs ++ (fs.filter (fun f => f a)).map (add a)

def enumerate : List Panel → List Test
  | [] => [fun _ => true]
  | a :: as => extend a (enumerate as)

def smalls (s : Panel) (r : ℕ) :=
  (panels s).filter fun a => decide (a.card ≤ r+1)

def worlds (s : Panel) (r : ℕ) := enumerate (smalls s r)

theorem soundWorld {s : Panel} {r : ℕ} (as : List Panel)
    (size : ∀ a ∈ as, a.card ≤ r+1) (f : Test) (h : f ∈ enumerate as) :
    Valid s r (prop f) := by
  induction as generalizing f with
  | nil =>
    simp [enumerate] at h
    subst f
    exact ⟨fun _ _ _ _ => rfl,fun _ _ h => (h rfl).elim⟩
  | cons a as ih =>
    have sub := ih (fun t ht => size t (List.mem_cons_of_mem _ ht))
    rcases List.mem_append.mp h with old|new
    · exact sub f old
    obtain ⟨g,hg,rfl⟩ := List.mem_map.mp new
    obtain ⟨down,cap⟩ := sub g (List.mem_filter.mp hg).1
    have e (b) : prop (add a g) b ↔ prop g b ∧ ¬a ⊆ b := by simp [prop,add]
    constructor
    · intro b c bc pc
      exact (e b).mpr ⟨down b c bc ((e c).mp pc).1,fun u => ((e c).mp pc).2 (u.trans bc)⟩
    intro b bs fail
    by_cases ab : a ⊆ b
    · exact ⟨a,ab,fun h => ((e a).mp h).2 (Finset.Subset.refl _),size a (by simp)⟩
    obtain ⟨t,ht,nt,sz⟩ := cap b bs (fun h => fail ((e b).mpr ⟨h,ab⟩))
    exact ⟨t,ht,fun h => nt ((e t).mp h).1,sz⟩

theorem completeWorld {s : Panel} {r : ℕ} {p : Oracle} (v : Valid s r p) :
    ∃ f ∈ worlds s r, ∀ t ⊆ s, prop f t ↔ p t := by
  have aux (as : List Panel) : ∃ f ∈ enumerate as, ∀ t, prop f t ↔ ∀ a ∈ as, a ⊆ t → p a := by
    induction as with
    | nil => exact ⟨fun _ => true,by simp [enumerate],by simp [prop]⟩
    | cons a as ih =>
      obtain ⟨f,hf,eq⟩ := ih
      have old : f ∈ enumerate (a::as) := List.mem_append.mpr (Or.inl hf)
      by_cases good : prop f a → p a
      · refine ⟨f,old,fun t => ?_⟩
        rw [eq]
        simp only [List.forall_mem_cons]
        exact ⟨fun h => ⟨fun at' => good ((eq a).mpr
          fun b hb ba => h b hb (ba.trans at')),h⟩,And.right⟩
      push_neg at good
      refine ⟨add a f,List.mem_append.mpr (Or.inr (List.mem_map.mpr
        ⟨f,List.mem_filter.mpr ⟨hf,good.1⟩,rfl⟩)),fun t => ?_⟩
      have e : prop (add a f) t ↔ prop f t ∧ ¬a ⊆ t := by simp [prop,add]
      rw [e,eq]
      simp only [List.forall_mem_cons,good.2,imp_false]
      exact and_comm
  obtain ⟨f,hf,e⟩ := aux (smalls s r)
  refine ⟨f,hf,fun t ts => ?_⟩
  rw [e]
  refine ⟨?_,fun h a _ at' => v.1 _ _ at' h⟩
  intro h
  by_contra fail
  obtain ⟨a,at',bad,le⟩ := v.2 t ts fail
  exact bad (h a (List.mem_filter.mpr ⟨panel.mpr (at'.trans ts),decide_eq_true le⟩) at')

def run (f : Test) : Tree → Option Panel
  | .leaf t => t
  | .ask a l r => if f a then run f l else run f r

def check (s : Panel) (f : Test) : Option Panel → Bool
  | none => f s
  | some t => decide (t ⊆ s) && !f t && (panels s).all fun u => !(decide (u.card < t.card)) || f u

theorem checked (s : Panel) (f : Test) (t : Option Panel) :
    check s f t = true ↔ Solves s (prop f) t := by
  cases t with
  | none => rfl
  | some t =>
    simp only [check,Bool.and_eq_true,decide_eq_true_eq,Bool.not_eq_true,List.all_eq_true,
      panel,Bool.or_eq_true,decide_eq_false_iff_not,Solves,prop,Bool.not_eq_true']
    simp [and_assoc,imp_iff_not_or]

def outputs (s : Panel) : List (Option Panel) := none :: (panels s).map some

def leaf (s : Panel) (fs : List Test) : Option Tree :=
  (outputs s).findSome? fun a => if fs.all (fun f => check s f a) then some (.leaf a) else none

def branch (a : Panel) (fs : List Test) (recall : List Test → Option Tree) : Option Tree := do
  let yes := fs.filter fun f => f a
  let no := fs.filter fun f => !f a
  let l ← recall yes
  let r ← recall no
  return .ask a l r

def build (s : Panel) (qs : List Panel) : ℕ → List Test → Option Tree
  | 0, fs => leaf s fs
  | k+1, fs => (leaf s fs).orElse (fun _ => qs.findSome? fun a => branch a fs (build s qs k))

def allowed (qs : List Panel) : Tree → Prop
  | .leaf _ => True
  | .ask a l r => a ∈ qs ∧ allowed qs l ∧ allowed qs r

def Works (s : Panel) (qs : List Panel) (fs : List Test) (k : ℕ) (T : Tree) :=
  allowed qs T ∧ depth T ≤ k ∧ ∀ f ∈ fs, Solves s (prop f) (run f T)

theorem found {α β : Type} {xs : List α} {g : α → Option β} {v : β}
    (h : xs.findSome? g = some v) : ∃ x ∈ xs, g x = some v := by
  obtain ⟨l,a,r,rfl,e,_⟩ := List.findSome?_eq_some_iff.mp h
  exact ⟨a,by simp,e⟩

theorem leafOk {s qs fs k T} (h : leaf s fs = some T) : Works s qs fs k T := by
  obtain ⟨a,_,e⟩ := found h
  split at e
  next ok =>
    cases e
    exact ⟨trivial,Nat.zero_le _,fun f hf => (checked s f a).mp (List.all_eq_true.mp ok f hf)⟩
  contradiction

theorem sound {s qs fs k T} (h : build s qs k fs = some T) : Works s qs fs k T := by
  induction k generalizing fs T with
  | zero => exact leafOk h
  | succ k ih =>
    rw [build] at h
    cases e : leaf s fs with
    | some t =>
      rw [e] at h
      cases h
      exact leafOk e
    | none =>
      rw [e] at h
      change qs.findSome? _ = some T at h
      obtain ⟨a,ha,br⟩ := found h
      unfold branch at br
      dsimp only at br
      cases l : build s qs k (fs.filter fun f => f a) <;> simp [l] at br
      cases r : build s qs k (fs.filter fun f => !f a) <;> simp [r] at br
      subst T
      obtain ⟨al,dl,sl⟩ := ih l
      obtain ⟨ar,dr,sr⟩ := ih r
      refine ⟨⟨ha,al,ar⟩,Nat.succ_le_succ (max_le dl dr),?_⟩
      intro f hf
      rw [run]
      split
      next h => exact sl f (List.mem_filter.mpr ⟨hf,h⟩)
      next h => exact sr f (List.mem_filter.mpr ⟨hf,by simp [h]⟩)

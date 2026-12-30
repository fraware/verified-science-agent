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

def ordered (s : Panel) (r : ℕ) :=
  (smalls s r).mergeSort fun a b => decide (a.card ≥ b.card)

theorem orderedMem {s a : Panel} {r : ℕ} : a ∈ ordered s r ↔ a ∈ smalls s r := by simp [ordered]

def worlds (s : Panel) (r : ℕ) := enumerate (ordered s r)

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
  obtain ⟨f,hf,e⟩ := aux (ordered s r)
  refine ⟨f,hf,fun t ts => ?_⟩
  rw [e]
  refine ⟨?_,fun h a _ at' => v.1 _ _ at' h⟩
  intro h
  by_contra fail
  obtain ⟨a,at',bad,le⟩ := v.2 t ts fail
  exact bad (h a (orderedMem.mpr (List.mem_filter.mpr ⟨panel.mpr (at'.trans ts),decide_eq_true le⟩)) at')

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
  if yes.isEmpty || no.isEmpty then none else do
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
      split at br
      · contradiction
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

theorem complete {s qs fs k T} (h : Works s qs fs k T) : build s qs k fs ≠ none := by
  induction T generalizing k fs with
  | leaf a =>
    have ok : ∃ t ∈ outputs s, ∀ f ∈ fs, check s f t = true := by
      rcases fs with _|⟨f,fs⟩
      · exact ⟨none,by simp [outputs],by simp⟩
      refine ⟨a,?_,fun g hg => (checked s g a).mpr (h.2.2 g hg)⟩
      have g := h.2.2 f (by simp)
      cases a with
      | none => simp [outputs]
      | some a =>
        change Solves s (prop f) (some a) at g
        simp [outputs,panel,g.1]
    obtain ⟨t,ht,ok⟩ := ok
    have ne : leaf s fs ≠ none := by
      intro e
      have := List.findSome?_eq_none_iff.mp e t ht
      simp [List.all_eq_true.mpr ok] at this
    cases k with
    | zero => exact ne
    | succ k =>
      rw [build]
      cases l : leaf s fs with
      | none => exact (ne l).elim
      | some u => simp
  | ask a l r il ir =>
    obtain ⟨⟨ha,al,ar⟩,d,g⟩ := h
    rw [depth] at d
    cases k with
    | zero => omega
    | succ k =>
      have left : Works s qs (fs.filter fun f => f a) k l := by
        refine ⟨al,by omega,?_⟩
        intro f hf
        obtain ⟨m,e⟩ := List.mem_filter.mp hf
        simpa [run,e] using g f m
      have right : Works s qs (fs.filter fun f => !f a) k r := by
        refine ⟨ar,by omega,?_⟩
        intro f hf
        obtain ⟨m,e⟩ := List.mem_filter.mp hf
        have n : f a ≠ true := by simpa using e
        simpa [run,n] using g f m
      by_cases ye : (fs.filter fun f => f a).isEmpty = true
      · apply ir (k := k+1) (fs := fs)
        refine ⟨ar,by omega,?_⟩
        intro f hf
        have n : f a ≠ true := by
          intro h
          have m : f ∈ fs.filter (fun g => g a) := List.mem_filter.mpr ⟨hf,h⟩
          rw [List.isEmpty_iff.mp ye] at m
          contradiction
        simpa [run,n] using g f hf
      by_cases no : (fs.filter fun f => !f a).isEmpty = true
      · apply il (k := k+1) (fs := fs)
        refine ⟨al,by omega,?_⟩
        intro f hf
        have y : f a = true := by
          apply Classical.byContradiction
          intro n
          have m : f ∈ fs.filter (fun g => !g a) := List.mem_filter.mpr ⟨hf,by simp [n]⟩
          rw [List.isEmpty_iff.mp no] at m
          contradiction
        simpa [run,y] using g f hf
      obtain ⟨u,eu⟩ := Option.ne_none_iff_exists'.mp (il left)
      obtain ⟨v,ev⟩ := Option.ne_none_iff_exists'.mp (ir right)
      rw [build]
      cases leaf s fs with
      | some t => simp
      | none =>
        intro bad
        have := List.findSome?_eq_none_iff.mp bad a ha
        simp [branch,eu,ev,ye,no] at this

theorem legalIff (s : Panel) (t : Tree) : allowed (panels s) t ↔ legal s t := by
  induction t with
  | leaf => exact Iff.rfl
  | ask _ _ _ l r => simp only [allowed,legal,panel,l,r]

theorem same {s : Panel} {p : Oracle} {f : Test} (e : ∀ a ⊆ s, prop f a ↔ p a)
    (t : Tree) (h : legal s t) : run f t = play p t := by
  induction t with
  | leaf => rfl
  | ask a l r il ir =>
    rw [run,play,il h.2.1,ir h.2.2]
    split <;> split <;> try rfl
    all_goals have hx : f a = true ↔ p a := e a h.1; tauto

theorem transfer {s : Panel} {p : Oracle} {f : Test} (e : ∀ a ⊆ s, prop f a ↔ p a)
    (t : Tree) (h : legal s t) :
    Solves s (prop f) (run f t) ↔ Solves s p (play p t) := by
  rw [same e t h]
  cases play p t with
  | none => exact e _ (Finset.Subset.refl _)
  | some a =>
    exact ⟨fun g => ⟨g.1,mt (e a g.1).mpr g.2.1,fun u hu lt =>
        (e u hu).mp (g.2.2 u hu lt)⟩,
      fun g => ⟨g.1,mt (e a g.1).mp g.2.1,fun u hu lt => (e u hu).mpr (g.2.2 u hu lt)⟩⟩

def compile (s : Panel) (r k : ℕ) := build s (panels s) k (worlds s r)

theorem correct {s : Panel} {r k : ℕ} {t : Tree} (h : compile s r k = some t) :
    legal s t ∧ depth t ≤ k ∧ ∀ p, Valid s r p → Solves s p (play p t) := by
  obtain ⟨al,d,g⟩ := sound h
  have l := (legalIff _ _).mp al
  refine ⟨l,d,?_⟩
  intro p v
  obtain ⟨f,m,e⟩ := completeWorld v
  exact (transfer e t l).mp (g f m)

theorem succeeds (s : Panel) (r k : ℕ) : compile s r k ≠ none ↔ Win s (Valid s r) k := by
  constructor
  · intro h
    obtain ⟨t,ht⟩ := Option.ne_none_iff_exists'.mp h
    exact ⟨t,correct ht⟩
  rintro ⟨t,l,d,g⟩
  apply complete (T := t)
  refine ⟨(legalIff _ _).mpr l,d,?_⟩
  intro f hf
  exact (transfer (p := prop f) (fun _ _ => Iff.rfl) t l).mpr
    (g _ (soundWorld (ordered s r) (fun a ha => of_decide_eq_true (List.mem_filter.mp (orderedMem.mp ha)).2) f hf))

def optimal (s : Panel) (r : ℕ) : Tree :=
  (compile s r (width s.card r+1)).getD (.leaf none)

theorem optimalSpec (s : Panel) (r : ℕ) (pos : 0 < r) (big : 2 ≤ s.card) :
    legal s (optimal s r) ∧ depth (optimal s r) = width s.card r+1 ∧
    ∀ f : Test, Valid s r (prop f) → Solves s (prop f) (run f (optimal s r)) := by
  obtain ⟨t,e⟩ := Option.ne_none_iff_exists'.mp ((succeeds s r _).mpr (uniform s r pos big))
  obtain ⟨l,d,g⟩ := correct e
  unfold optimal
  rw [e]
  exact ⟨l,le_antisymm d ((minimax s r _ pos big).mp ⟨t,l,le_rfl,g⟩),
    fun f v => (transfer (p := prop f) (fun _ _ => Iff.rfl) t l).mpr (g _ v)⟩

#eval depth (optimal (range 3) 1)
#eval (run (fun a => decide (a.card < 2)) (optimal (range 3) 1)).map Finset.card
end VSA.Search
#print axioms VSA.Search.optimalSpec
#print axioms VSA.Search.succeeds

namespace VSA.Search
open VSA.Adaptive

def leaves : Tree → ℕ
  | .leaf _ => 1
  | .ask _ l r => leaves l + leaves r

theorem leafSize {s fs T} (h : leaf s fs = some T) : leaves T = 1 := by
  obtain ⟨a,_,e⟩ := found h
  split at e
  · cases e; rfl
  contradiction

theorem outputSize {s qs k fs T} (h : build s qs k fs = some T) (ne : fs ≠ []) :
    leaves T ≤ fs.length := by
  induction k generalizing fs T with
  | zero => rw [leafSize h]; exact List.length_pos_of_ne_nil ne
  | succ k ih =>
    rw [build] at h
    cases e : leaf s fs with
    | some t =>
      rw [e] at h
      cases h
      rw [leafSize e]
      exact List.length_pos_of_ne_nil ne
    | none =>
      rw [e] at h
      change qs.findSome? _ = some T at h
      obtain ⟨a,_,br⟩ := found h
      unfold branch at br
      dsimp only at br
      split at br
      · contradiction
      rename_i good
      cases l : build s qs k (fs.filter fun f => f a) <;> simp [l] at br
      cases r : build s qs k (fs.filter fun f => !f a) <;> simp [r] at br
      subst T
      rw [leaves,List.length_eq_length_filter_add (l := fs) (fun f => f a)]
      exact Nat.add_le_add (ih l (fun z => good (by simp [z]))) (ih r (fun z => good (by simp [z])))
end VSA.Search
#print axioms VSA.Search.outputSize

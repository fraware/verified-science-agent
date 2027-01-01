import Pruned
import Break

namespace VSA.Pruned.Five
open VSA.Adaptive VSA.Risk Finset

def ground : Panel := range 5
def holes : Family := {{0,2},{1,2},{0,3},{3,4},{0,1,2},{0,2,3},{0,2,4},{0,3,4}}
def witness : Program :=
  (.ask {0,1,4} 
  (.ask {1,2,3,4} 
  (.ask {0,1,2,3,4} .stop 
  (.ask {0,1,2,3} 
  (.ask {0,1,2,4} 
  (.ask {0,1,3,4} 
  (.ask {0,2,3,4} .stop .stop) .stop) .stop) 
  (.ask {0,1,3} .stop .stop))) 
  (.ask {1,2,3} 
  (.ask {1,2,4} 
  (.ask {0,1,3} 
  (.ask {1,3,4} 
  (.ask {2,3,4} .stop .stop) .stop) .stop) 
  (.ask {2,4} .stop .stop)) 
  (.ask {2,3} 
  (.ask {1,3} 
  (.ask {2,4} .stop .stop) .stop) 
  (.ask {2} 
  (.ask {3} .stop .stop) .stop)))) 
  (.ask {0,1} 
  (.ask {2,3} 
  (.ask {0,4} 
  (.ask {1,3} 
  (.ask {1,4} 
  (.ask {2,4} .stop .stop) .stop) .stop) 
  (.ask {4} .stop .stop)) 
  (.ask {2} 
  (.ask {3} 
  (.ask {4} .stop .stop) .stop) .stop)) 
  (.ask {0} 
  (.ask {1} 
  (.ask {2} 
  (.ask {3} 
  (.ask {4} .stop .stop) .stop) .stop) .stop) 
  (.ask ∅ .stop .stop))))

set_option maxHeartbeats 8000000
set_option maxRecDepth 8192

theorem certificate : check ground (ground.powerset \ holes) (ground.card+1) 7 witness = true := by
  decide +kernel

theorem upperInterval {r : ℕ} (rank : 3 ≤ r) (p c : ℝ)
    (lo : 1 ≤ 9*p) (hi : p ≤ 1) :
    Expected ground r p c ↔ (10+3/2)*p-1/2 ≤ c := by
  have hc : holes.card = 8 := by decide +kernel
  have n : ground.card = 5 := card_range _
  have w : ground.card.choose 2 = 10 := by rw [n]; decide
  have h := insure (s := ground) (d := 2) (by omega) (by decide) rank holes 6
    (by omega) (by omega) (checked witness holes 7 certificate) p c
    (by rw [hc]; norm_num at lo ⊢; exact lo) hi
  rw [w] at h
  norm_num at h ⊢
  exact h


theorem breakpoint {r : ℕ} (rank : 3 ≤ r) (p : ℝ) (hi : p ≤ 1) :
    Expected ground r p ((10+3/2)*p-1/2) ↔ 1 ≤ 9*p := by
  constructor
  · intro h
    have n : ground.card = 5 := Finset.card_range _
    have w : ground.card.choose 2 = 10 := by rw [n]; decide
    have v : ground.card.choose (2-1) = 5 := by rw [n]; decide
    have a := VSA.Breakpoint.necessary (s := ground) (d := 2) (by omega) (by decide) rank p
    rw [w,v] at a
    norm_num at a h
    linarith [a h]
  · intro lo
    exact (upperInterval rank p _ lo hi).mpr le_rfl

end VSA.Pruned.Five
#print axioms VSA.Pruned.Five.breakpoint
#print axioms VSA.Pruned.Five.certificate

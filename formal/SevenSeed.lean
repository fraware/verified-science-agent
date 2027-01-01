import Pruned

namespace VSA.Pruned.Seven
open VSA.Adaptive VSA.Risk Finset

def ground : Panel := range 7
def holes : Family := {{1,2,4},{0,3,4},{0,3,5},{1,3,5},{0,1,3,5},{2,3,5},{1,2,3,5},{0,4,5},{1,4,5},{1,3,4,5},{2,3,4,5},{0,2,6},{0,3,6},{1,3,6},{0,1,3,6},{0,2,3,6},{0,1,4,6},{0,2,4,6},{2,3,4,6},{1,5,6},{2,5,6},{0,3,5,6},{1,3,5,6},{4,5,6},{1,4,5,6},{2,4,5,6}}
def witness : Program :=
  (.ask {0,1,2,3} 
  (.ask {0,1,2,3,4} 
  (.ask {0,1,2,3,4,5} 
  (.ask {0,1,2,3,4,5,6} .stop 
  (.ask {0,1,2,3,4,6} 
  (.ask {0,1,2,3,5,6} 
  (.ask {0,1,2,4,5,6} 
  (.ask {0,1,3,4,5,6} 
  (.ask {0,2,3,4,5,6} 
  (.ask {1,2,3,4,5,6} .stop .stop) 
  (.ask {2,3,4,5,6} .stop .stop)) 
  (.ask {0,3,4,5,6} 
  (.ask {1,3,4,5,6} 
  (.ask {2,3,4,5,6} .stop .stop) .stop) 
  (.ask {3,4,5,6} .stop .stop))) 
  (.ask {0,3,4,5,6} 
  (.ask {0,1,4,5,6} 
  (.ask {0,2,4,5,6} 
  (.ask {1,2,4,5,6} 
  (.ask {1,3,4,5,6} 
  (.ask {2,3,4,5,6} .stop .stop) .stop) .stop) .stop) .stop) 
  (.ask {0,4,5,6} 
  (.ask {3,4,5,6} .stop .stop) .stop))) 
  (.ask {0,1,2,5,6} 
  (.ask {0,3,4,5,6} 
  (.ask {0,2,3,5,6} 
  (.ask {0,1,3,5,6} 
  (.ask {1,2,3,5,6} 
  (.ask {0,1,4,5,6} 
  (.ask {0,2,4,5,6} 
  (.ask {1,2,4,5,6} 
  (.ask {1,3,4,5,6} 
  (.ask {2,3,4,5,6} .stop .stop) .stop) .stop) .stop) .stop) .stop) .stop) 
  (.ask {2,3,5,6} .stop .stop)) 
  (.ask {2,3,5,6} 
  (.ask {0,4,5,6} 
  (.ask {3,4,5,6} .stop .stop) .stop) 
  (.ask {3,5,6} .stop .stop))) 
  (.ask {0,1,5,6} 
  (.ask {2,3,5,6} 
  (.ask {0,2,5,6} 
  (.ask {1,2,5,6} 
  (.ask {0,4,5,6} 
  (.ask {3,4,5,6} .stop .stop) .stop) .stop) .stop) 
  (.ask {3,5,6} .stop .stop)) 
  (.ask {0,5,6} 
  (.ask {3,5,6} .stop .stop) 
  (.ask {5,6} .stop .stop))))) 
  (.ask {0,1,2,5,6} 
  (.ask {1,2,3,4,6} 
  (.ask {0,3,4,5,6} 
  (.ask {0,2,3,5,6} 
  (.ask {0,1,2,3,6} 
  (.ask {0,1,2,4,6} 
  (.ask {0,1,3,4,6} 
  (.ask {0,2,3,4,6} 
  (.ask {0,1,3,5,6} 
  (.ask {1,2,3,5,6} 
  (.ask {0,1,4,5,6} 
  (.ask {0,2,4,5,6} 
  (.ask {1,2,4,5,6} 
  (.ask {1,3,4,5,6} 
  (.ask {2,3,4,5,6} .stop .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) 
  (.ask {2,3,5,6} .stop .stop)) 
  (.ask {0,3,4,6} 
  (.ask {2,3,5,6} 
  (.ask {0,4,5,6} 
  (.ask {3,4,5,6} .stop .stop) .stop) 
  (.ask {3,5,6} .stop .stop)) 
  (.ask {0,4,6} 
  (.ask {3,5,6} .stop .stop) .stop))) 
  (.ask {1,2,4,6} 
  (.ask {0,3,4,6} 
  (.ask {2,3,5,6} 
  (.ask {1,2,3,6} 
  (.ask {1,3,4,6} 
  (.ask {0,4,5,6} 
  (.ask {3,4,5,6} .stop .stop) .stop) .stop) .stop) 
  (.ask {2,3,6} 
  (.ask {3,5,6} .stop .stop) .stop)) 
  (.ask {2,3,6} 
  (.ask {0,4,6} 
  (.ask {3,4,6} 
  (.ask {3,5,6} .stop .stop) .stop) .stop) 
  (.ask {3,6} .stop .stop))) 
  (.ask {3,4,6} 
  (.ask {2,3,6} 
  (.ask {0,4,6} 
  (.ask {1,4,6} 
  (.ask {2,4,6} 
  (.ask {3,5,6} .stop .stop) .stop) .stop) .stop) .stop) 
  (.ask {3,6} 
  (.ask {4,6} .stop .stop) .stop)))) 
  (.ask {1,2,4,6} 
  (.ask {0,3,4,6} 
  (.ask {0,1,5,6} 
  (.ask {2,3,5,6} 
  (.ask {0,1,2,6} 
  (.ask {1,2,3,6} 
  (.ask {1,3,4,6} 
  (.ask {0,2,5,6} 
  (.ask {1,2,5,6} 
  (.ask {0,4,5,6} 
  (.ask {3,4,5,6} .stop .stop) .stop) .stop) .stop) .stop) .stop) .stop) 
  (.ask {2,3,6} 
  (.ask {3,5,6} .stop .stop) .stop)) 
  (.ask {0,5,6} 
  (.ask {0,1,6} 
  (.ask {2,3,6} 
  (.ask {3,5,6} .stop .stop) .stop) .stop) 
  (.ask {5,6} .stop .stop))) 
  (.ask {0,5,6} 
  (.ask {2,3,6} 
  (.ask {0,1,6} 
  (.ask {0,4,6} 
  (.ask {3,4,6} 
  (.ask {3,5,6} .stop .stop) .stop) .stop) .stop) 
  (.ask {3,6} .stop .stop)) 
  (.ask {0,6} 
  (.ask {3,6} 
  (.ask {5,6} .stop .stop) .stop) .stop))) 
  (.ask {0,1,6} 
  (.ask {2,3,6} 
  (.ask {0,4,6} 
  (.ask {0,5,6} 
  (.ask {1,2,6} 
  (.ask {1,4,6} 
  (.ask {2,4,6} 
  (.ask {3,4,6} 
  (.ask {3,5,6} .stop .stop) .stop) .stop) .stop) .stop) 
  (.ask {5,6} .stop .stop)) 
  (.ask {4,6} 
  (.ask {5,6} .stop .stop) .stop)) 
  (.ask {2,6} 
  (.ask {3,6} 
  (.ask {4,6} 
  (.ask {5,6} .stop .stop) .stop) .stop) .stop)) 
  (.ask {0,6} 
  (.ask {1,6} 
  (.ask {2,6} 
  (.ask {3,6} 
  (.ask {4,6} 
  (.ask {5,6} .stop .stop) .stop) .stop) .stop) .stop) 
  (.ask {6} .stop .stop))))))) 
  (.ask {0,1,2,5,6} 
  (.ask {0,3,4,5,6} 
  (.ask {0,1,2,4,5} 
  (.ask {1,2,3,4,6} 
  (.ask {0,2,3,5,6} 
  (.ask {0,1,2,3,5} 
  (.ask {0,1,3,4,5} 
  (.ask {0,2,3,4,5} 
  (.ask {1,2,3,4,5} 
  (.ask {0,1,2,3,6} 
  (.ask {0,1,2,4,6} 
  (.ask {0,1,3,4,6} 
  (.ask {0,2,3,4,6} 
  (.ask {0,1,3,5,6} 
  (.ask {1,2,3,5,6} 
  (.ask {0,1,4,5,6} 
  (.ask {0,2,4,5,6} 
  (.ask {1,2,4,5,6} 
  (.ask {1,3,4,5,6} 
  (.ask {2,3,4,5,6} .stop .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) 
  (.ask {0,2,3,5} 
  (.ask {2,3,5,6} .stop .stop) .stop)) 
  (.ask {1,2,4,6} 
  (.ask {1,2,3,6} 
  (.ask {0,2,3,5} 
  (.ask {1,3,4,6} 
  (.ask {2,3,5,6} .stop .stop) .stop) .stop) 
  (.ask {2,3,6} .stop .stop)) 
  (.ask {2,3,6} 
  (.ask {1,4,6} 
  (.ask {2,4,6} .stop .stop) .stop) .stop))) 
  (.ask {1,2,4,6} 
  (.ask {0,2,4,5} 
  (.ask {1,2,3,6} 
  (.ask {0,2,3,5} 
  (.ask {0,1,4,5} 
  (.ask {1,2,4,5} 
  (.ask {1,3,4,6} 
  (.ask {2,3,5,6} .stop .stop) .stop) .stop) .stop) .stop) 
  (.ask {2,3,6} .stop .stop)) 
  (.ask {2,4,5} 
  (.ask {2,3,6} .stop .stop) .stop)) 
  (.ask {2,4,5} 
  (.ask {2,3,6} 
  (.ask {1,4,6} 
  (.ask {2,4,6} .stop .stop) .stop) .stop) .stop))) 
  (.ask {3,4,5,6} 
  (.ask {1,2,4,6} 
  (.ask {0,2,4,5} 
  (.ask {1,2,3,6} 
  (.ask {0,3,4,6} 
  (.ask {0,2,3,5} 
  (.ask {0,1,4,5} 
  (.ask {1,2,4,5} 
  (.ask {0,3,4,5} 
  (.ask {1,3,4,6} 
  (.ask {2,3,5,6} 
  (.ask {0,4,5,6} .stop .stop) .stop) .stop) .stop) .stop) .stop) .stop) 
  (.ask {0,4,6} .stop .stop)) 
  (.ask {2,3,6} 
  (.ask {0,4,6} .stop .stop) .stop)) 
  (.ask {2,4,5} 
  (.ask {2,3,6} 
  (.ask {0,4,6} .stop .stop) .stop) .stop)) 
  (.ask {2,4,5} 
  (.ask {2,3,6} 
  (.ask {0,4,6} 
  (.ask {1,4,6} 
  (.ask {2,4,6} .stop .stop) .stop) .stop) .stop) .stop)) 
  (.ask {3,4,5} 
  (.ask {3,4,6} 
  (.ask {2,4,5} 
  (.ask {2,3,6} 
  (.ask {0,4,6} 
  (.ask {1,4,6} 
  (.ask {2,4,6} 
  (.ask {3,5,6} .stop .stop) .stop) .stop) .stop) .stop) .stop) 
  (.ask {3,6} 
  (.ask {4,6} .stop .stop) .stop)) 
  (.ask {3,5} 
  (.ask {4,5} 
  (.ask {3,6} 
  (.ask {4,6} .stop .stop) .stop) .stop) .stop)))) 
  (.ask {0,1,2,5} 
  (.ask {1,2,4,6} 
  (.ask {3,4,5,6} 
  (.ask {0,1,5,6} 
  (.ask {0,2,4,5} 
  (.ask {1,2,3,6} 
  (.ask {0,3,4,6} 
  (.ask {0,2,3,5} 
  (.ask {0,1,4,5} 
  (.ask {1,2,4,5} 
  (.ask {0,3,4,5} 
  (.ask {0,1,2,6} 
  (.ask {1,3,4,6} 
  (.ask {0,2,5,6} 
  (.ask {1,2,5,6} 
  (.ask {2,3,5,6} 
  (.ask {0,4,5,6} .stop .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) 
  (.ask {0,4,6} .stop .stop)) 
  (.ask {2,3,6} 
  (.ask {0,4,6} .stop .stop) .stop)) 
  (.ask {2,4,5} 
  (.ask {2,3,6} 
  (.ask {0,4,6} .stop .stop) .stop) .stop)) 
  (.ask {0,1,6} 
  (.ask {2,4,5} 
  (.ask {2,3,6} 
  (.ask {0,4,6} 
  (.ask {0,5,6} .stop .stop) .stop) .stop) .stop) 
  (.ask {0,6} .stop .stop))) 
  (.ask {3,5,6} 
  (.ask {2,4,5} 
  (.ask {0,1,6} 
  (.ask {3,4,5} 
  (.ask {2,3,6} 
  (.ask {0,4,6} 
  (.ask {3,4,6} 
  (.ask {0,5,6} .stop .stop) .stop) .stop) .stop) .stop) 
  (.ask {0,6} .stop .stop)) 
  (.ask {4,5} 
  (.ask {0,6} .stop .stop) .stop)) 
  (.ask {3,5} 
  (.ask {4,5} 
  (.ask {0,6} 
  (.ask {3,6} 
  (.ask {5,6} .stop .stop) .stop) .stop) .stop) .stop))) 
  (.ask {3,5,6} 
  (.ask {0,1,6} 
  (.ask {2,4,6} 
  (.ask {2,4,5} 
  (.ask {3,4,5} 
  (.ask {1,2,6} 
  (.ask {2,3,6} 
  (.ask {0,4,6} 
  (.ask {1,4,6} 
  (.ask {3,4,6} 
  (.ask {0,5,6} .stop .stop) .stop) .stop) .stop) .stop) .stop) .stop) 
  (.ask {4,5} .stop .stop)) 
  (.ask {4,5} 
  (.ask {2,6} 
  (.ask {4,6} .stop .stop) .stop) .stop)) 
  (.ask {4,5} 
  (.ask {0,6} 
  (.ask {1,6} 
  (.ask {2,6} 
  (.ask {4,6} .stop .stop) .stop) .stop) .stop) .stop)) 
  (.ask {0,6} 
  (.ask {3,5} 
  (.ask {4,5} 
  (.ask {1,6} 
  (.ask {2,6} 
  (.ask {3,6} 
  (.ask {4,6} 
  (.ask {5,6} .stop .stop) .stop) .stop) .stop) .stop) .stop) .stop) 
  (.ask {6} .stop .stop)))) 
  (.ask {0,5,6} 
  (.ask {1,2,5} 
  (.ask {3,4,5} 
  (.ask {1,2,6} 
  (.ask {3,4,6} 
  (.ask {0,1,5} 
  (.ask {0,2,5} 
  (.ask {2,4,5} 
  (.ask {0,1,6} 
  (.ask {2,3,6} 
  (.ask {0,4,6} 
  (.ask {1,4,6} 
  (.ask {2,4,6} 
  (.ask {3,5,6} .stop .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) 
  (.ask {3,6} 
  (.ask {4,6} .stop .stop) .stop)) 
  (.ask {1,6} 
  (.ask {2,6} 
  (.ask {3,6} 
  (.ask {4,6} .stop .stop) .stop) .stop) .stop)) 
  (.ask {3,5} 
  (.ask {4,5} 
  (.ask {1,6} 
  (.ask {2,6} 
  (.ask {3,6} 
  (.ask {4,6} .stop .stop) .stop) .stop) .stop) .stop) .stop)) 
  (.ask {1,5} 
  (.ask {2,5} 
  (.ask {3,5} 
  (.ask {4,5} 
  (.ask {1,6} 
  (.ask {2,6} 
  (.ask {3,6} 
  (.ask {4,6} .stop .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop)) 
  (.ask {5,6} 
  (.ask {0,5} 
  (.ask {1,5} 
  (.ask {2,5} 
  (.ask {3,5} 
  (.ask {4,5} 
  (.ask {0,6} 
  (.ask {1,6} 
  (.ask {2,6} 
  (.ask {3,6} 
  (.ask {4,6} .stop .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) 
  (.ask {5} 
  (.ask {6} .stop .stop) .stop)))))) 
  (.ask {0,1,2,5} 
  (.ask {1,2,4,6} 
  (.ask {3,4,5,6} 
  (.ask {0,1,2,4} 
  (.ask {1,2,3,4} 
  (.ask {0,1,5,6} 
  (.ask {0,2,4,5} 
  (.ask {1,2,3,6} 
  (.ask {0,3,4,6} 
  (.ask {0,1,3,4} 
  (.ask {0,2,3,4} 
  (.ask {0,2,3,5} 
  (.ask {0,1,4,5} 
  (.ask {1,2,4,5} 
  (.ask {0,3,4,5} 
  (.ask {0,1,2,6} 
  (.ask {1,3,4,6} 
  (.ask {0,2,5,6} 
  (.ask {1,2,5,6} 
  (.ask {2,3,5,6} 
  (.ask {0,4,5,6} .stop .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) 
  (.ask {0,4,6} .stop .stop)) 
  (.ask {2,3,6} 
  (.ask {0,4,6} .stop .stop) .stop)) 
  (.ask {2,4,5} 
  (.ask {2,3,6} 
  (.ask {0,4,6} .stop .stop) .stop) .stop)) 
  (.ask {0,1,6} 
  (.ask {2,4,5} 
  (.ask {2,3,6} 
  (.ask {0,4,6} 
  (.ask {0,5,6} .stop .stop) .stop) .stop) .stop) 
  (.ask {0,6} .stop .stop))) 
  (.ask {0,1,6} 
  (.ask {1,3,4} 
  (.ask {2,3,4} 
  (.ask {2,4,5} 
  (.ask {2,3,6} 
  (.ask {0,4,6} 
  (.ask {0,5,6} .stop .stop) .stop) .stop) .stop) .stop) .stop) 
  (.ask {0,6} .stop .stop))) 
  (.ask {0,4,6} 
  (.ask {0,1,4} 
  (.ask {0,2,4} 
  (.ask {1,3,4} 
  (.ask {2,3,4} 
  (.ask {2,4,5} 
  (.ask {0,1,6} 
  (.ask {2,3,6} 
  (.ask {0,5,6} .stop .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) 
  (.ask {0,4} 
  (.ask {0,6} .stop .stop) .stop))) 
  (.ask {3,4,5} 
  (.ask {0,4,6} 
  (.ask {3,5,6} 
  (.ask {0,1,4} 
  (.ask {0,2,4} 
  (.ask {1,3,4} 
  (.ask {2,3,4} 
  (.ask {2,4,5} 
  (.ask {0,1,6} 
  (.ask {2,3,6} 
  (.ask {3,4,6} 
  (.ask {0,5,6} .stop .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) 
  (.ask {3,6} 
  (.ask {5,6} .stop .stop) .stop)) 
  (.ask {0,4} 
  (.ask {0,6} 
  (.ask {3,6} 
  (.ask {5,6} .stop .stop) .stop) .stop) .stop)) 
  (.ask {0,4} 
  (.ask {3,4} 
  (.ask {3,5} 
  (.ask {4,5} 
  (.ask {0,6} 
  (.ask {3,6} 
  (.ask {5,6} .stop .stop) .stop) .stop) .stop) .stop) .stop) .stop))) 
  (.ask {3,4,5} 
  (.ask {0,4,6} 
  (.ask {1,2,6} 
  (.ask {3,5,6} 
  (.ask {0,1,4} 
  (.ask {0,2,4} 
  (.ask {1,3,4} 
  (.ask {2,3,4} 
  (.ask {2,4,5} 
  (.ask {0,1,6} 
  (.ask {2,3,6} 
  (.ask {1,4,6} 
  (.ask {2,4,6} 
  (.ask {3,4,6} 
  (.ask {0,5,6} .stop .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) 
  (.ask {2,4} .stop .stop)) 
  (.ask {1,4} 
  (.ask {2,4} .stop .stop) .stop)) 
  (.ask {1,4} 
  (.ask {2,4} 
  (.ask {3,6} 
  (.ask {5,6} .stop .stop) .stop) .stop) .stop)) 
  (.ask {1,4} 
  (.ask {2,4} 
  (.ask {1,6} 
  (.ask {2,6} 
  (.ask {3,6} 
  (.ask {5,6} .stop .stop) .stop) .stop) .stop) .stop) .stop)) 
  (.ask {0,6} 
  (.ask {0,4} 
  (.ask {1,4} 
  (.ask {2,4} 
  (.ask {1,6} 
  (.ask {2,6} 
  (.ask {3,6} 
  (.ask {4,6} 
  (.ask {5,6} .stop .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) 
  (.ask {6} .stop .stop))) 
  (.ask {4,6} 
  (.ask {0,4} 
  (.ask {1,4} 
  (.ask {2,4} 
  (.ask {3,4} 
  (.ask {3,5} 
  (.ask {4,5} 
  (.ask {0,6} 
  (.ask {1,6} 
  (.ask {2,6} 
  (.ask {3,6} 
  (.ask {5,6} .stop .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) 
  (.ask {4} 
  (.ask {6} .stop .stop) .stop)))) 
  (.ask {2,4,5} 
  (.ask {0,4,6} 
  (.ask {3,5,6} 
  (.ask {1,3,4} 
  (.ask {0,1,5} 
  (.ask {1,2,6} 
  (.ask {0,1,4} 
  (.ask {0,2,4} 
  (.ask {2,3,4} 
  (.ask {0,2,5} 
  (.ask {1,2,5} 
  (.ask {3,4,5} 
  (.ask {0,1,6} 
  (.ask {2,3,6} 
  (.ask {1,4,6} 
  (.ask {2,4,6} 
  (.ask {3,4,6} 
  (.ask {0,5,6} .stop .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) 
  (.ask {1,6} 
  (.ask {2,6} .stop .stop) .stop)) 
  (.ask {0,5} 
  (.ask {1,5} 
  (.ask {1,6} 
  (.ask {2,6} .stop .stop) .stop) .stop) .stop)) 
  (.ask {1,4} 
  (.ask {3,4} 
  (.ask {0,5} 
  (.ask {1,5} 
  (.ask {1,6} 
  (.ask {2,6} .stop .stop) .stop) .stop) .stop) .stop) .stop)) 
  (.ask {1,4} 
  (.ask {3,4} 
  (.ask {0,5} 
  (.ask {1,5} 
  (.ask {3,5} 
  (.ask {1,6} 
  (.ask {2,6} 
  (.ask {3,6} 
  (.ask {5,6} .stop .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop)) 
  (.ask {0,6} 
  (.ask {0,4} 
  (.ask {1,4} 
  (.ask {3,4} 
  (.ask {0,5} 
  (.ask {1,5} 
  (.ask {3,5} 
  (.ask {1,6} 
  (.ask {2,6} 
  (.ask {3,6} 
  (.ask {4,6} 
  (.ask {5,6} .stop .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) 
  (.ask {6} .stop .stop))) 
  (.ask {4,5} 
  (.ask {0,6} 
  (.ask {0,4} 
  (.ask {1,4} 
  (.ask {2,4} 
  (.ask {3,4} 
  (.ask {0,5} 
  (.ask {1,5} 
  (.ask {2,5} 
  (.ask {3,5} 
  (.ask {1,6} 
  (.ask {2,6} 
  (.ask {3,6} 
  (.ask {4,6} 
  (.ask {5,6} .stop .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) 
  (.ask {6} .stop .stop)) 
  (.ask {4} 
  (.ask {5} 
  (.ask {6} .stop .stop) .stop) .stop))))) 
  (.ask {0,1,2} 
  (.ask {1,3,4} 
  (.ask {2,4,5} 
  (.ask {2,3,6} 
  (.ask {0,4,6} 
  (.ask {0,1,5} 
  (.ask {3,5,6} 
  (.ask {0,1,3} 
  (.ask {0,1,6} 
  (.ask {0,2,3} 
  (.ask {1,2,3} 
  (.ask {0,1,4} 
  (.ask {0,2,4} 
  (.ask {2,3,4} 
  (.ask {0,2,5} 
  (.ask {1,2,5} 
  (.ask {3,4,5} 
  (.ask {1,2,6} 
  (.ask {1,4,6} 
  (.ask {2,4,6} 
  (.ask {3,4,6} 
  (.ask {0,5,6} .stop .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) 
  (.ask {1,6} .stop .stop)) 
  (.ask {0,3} 
  (.ask {1,6} .stop .stop) .stop)) 
  (.ask {0,3} 
  (.ask {3,5} 
  (.ask {1,6} 
  (.ask {5,6} .stop .stop) .stop) .stop) .stop)) 
  (.ask {0,3} 
  (.ask {0,5} 
  (.ask {1,5} 
  (.ask {3,5} 
  (.ask {1,6} 
  (.ask {5,6} .stop .stop) .stop) .stop) .stop) .stop) .stop)) 
  (.ask {0,3} 
  (.ask {0,4} 
  (.ask {0,5} 
  (.ask {1,5} 
  (.ask {3,5} 
  (.ask {0,6} 
  (.ask {1,6} 
  (.ask {4,6} 
  (.ask {5,6} .stop .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop)) 
  (.ask {0,6} 
  (.ask {0,3} 
  (.ask {2,3} 
  (.ask {0,4} 
  (.ask {0,5} 
  (.ask {1,5} 
  (.ask {3,5} 
  (.ask {1,6} 
  (.ask {2,6} 
  (.ask {3,6} 
  (.ask {4,6} 
  (.ask {5,6} .stop .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) 
  (.ask {6} .stop .stop))) 
  (.ask {5,6} 
  (.ask {0,3} 
  (.ask {2,3} 
  (.ask {0,4} 
  (.ask {2,4} 
  (.ask {0,5} 
  (.ask {1,5} 
  (.ask {2,5} 
  (.ask {3,5} 
  (.ask {4,5} 
  (.ask {0,6} 
  (.ask {1,6} 
  (.ask {2,6} 
  (.ask {3,6} 
  (.ask {4,6} .stop .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) 
  (.ask {5} 
  (.ask {6} .stop .stop) .stop))) 
  (.ask {3,4} 
  (.ask {5,6} 
  (.ask {0,3} 
  (.ask {1,3} 
  (.ask {2,3} 
  (.ask {0,4} 
  (.ask {1,4} 
  (.ask {2,4} 
  (.ask {0,5} 
  (.ask {1,5} 
  (.ask {2,5} 
  (.ask {3,5} 
  (.ask {4,5} 
  (.ask {0,6} 
  (.ask {1,6} 
  (.ask {2,6} 
  (.ask {3,6} 
  (.ask {4,6} .stop .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) 
  (.ask {5} 
  (.ask {6} .stop .stop) .stop)) 
  (.ask {3} 
  (.ask {4} 
  (.ask {5} 
  (.ask {6} .stop .stop) .stop) .stop) .stop))) 
  (.ask {0,1} 
  (.ask {2,3} 
  (.ask {4,5} 
  (.ask {0,6} 
  (.ask {0,2} 
  (.ask {1,2} 
  (.ask {0,3} 
  (.ask {1,3} 
  (.ask {0,4} 
  (.ask {1,4} 
  (.ask {2,4} 
  (.ask {3,4} 
  (.ask {0,5} 
  (.ask {1,5} 
  (.ask {2,5} 
  (.ask {3,5} 
  (.ask {1,6} 
  (.ask {2,6} 
  (.ask {3,6} 
  (.ask {4,6} 
  (.ask {5,6} .stop .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) .stop) 
  (.ask {6} .stop .stop)) 
  (.ask {4} 
  (.ask {5} 
  (.ask {6} .stop .stop) .stop) .stop)) 
  (.ask {2} 
  (.ask {3} 
  (.ask {4} 
  (.ask {5} 
  (.ask {6} .stop .stop) .stop) .stop) .stop) .stop)) 
  (.ask {0} 
  (.ask {1} 
  (.ask {2} 
  (.ask {3} 
  (.ask {4} 
  (.ask {5} 
  (.ask {6} .stop .stop) .stop) .stop) .stop) .stop) .stop) 
  (.ask ∅ .stop .stop)))))

set_option maxHeartbeats 8000000
set_option maxRecDepth 8192

theorem certificate : check ground (ground.powerset \ holes) (ground.card+1) 23 witness = true := by
  decide +kernel

theorem upperInterval {r : ℕ} (rank : 4 ≤ r) (p c : ℝ)
    (lo : 1 ≤ 27*p) (hi : p ≤ 1) :
    Expected ground r p c ↔ (35+3/2)*p-1/2 ≤ c := by
  have hc : holes.card = 26 := by decide +kernel
  have n : ground.card = 7 := card_range _
  have w : ground.card.choose 3 = 35 := by rw [n]; decide
  have h := insure (s := ground) (d := 3) (by omega) (by decide) rank holes 22
    (by omega) (by omega) (checked witness holes 23 certificate) p c
    (by rw [hc]; norm_num at lo ⊢; exact lo) hi
  rw [w] at h
  norm_num at h ⊢
  exact h
end VSA.Pruned.Seven
#print axioms VSA.Pruned.Seven.certificate
#print axioms VSA.Pruned.Seven.upperInterval

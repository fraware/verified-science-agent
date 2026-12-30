import Mathlib.Data.Real.Basic
import Mathlib.Tactic.NormNum
import Mathlib.Tactic.Linarith

namespace VSA.Row
noncomputable section
structure Four where
  a : ℝ
  b : ℝ
  c : ℝ
  d : ℝ

def Prob (w : Four) :=
  0 ≤ w.a ∧ 0 ≤ w.b ∧ 0 ≤ w.c ∧ 0 ≤ w.d ∧ w.a + w.b + w.c + w.d = 1

def avg (w v : Four) := w.a*v.a + w.b*v.b + w.c*v.c + w.d*v.d

-- BEGIN GENERATED
def loss : Four := ⟨(7751514567895923 / 20000000000000000), (6413314583356423 / 10000000000000000), (382735698043233 / 500000000000000), (585447847919391 / 1000000000000000)⟩
def lossLo : ℝ := (19 / 32)
def lossHi : ℝ := (11877 / 20000)
def kl : Four := ⟨(404181040852561 / 1250000000000000), (233366231257127 / 200000000000000), (157227880531959 / 800000000000000), (10539839714111231 / 100000000000000000)⟩
def klLo : ℝ := (1389 / 4000)
def klHi : ℝ := (6947 / 20000)
def train : Four := ⟨(3829000675678253 / 50000000000000), (192784743309021 / 2500000000000), (4084759473800659 / 50000000000000), (8141889429092407 / 100000000000000)⟩
def trainLo : ℝ := (15839 / 200)
def trainHi : ℝ := (15841 / 200)
def infer : Four := ⟨(2047441005706787 / 10000000000000000), (9619259834289551 / 50000000000000000), (19542980194091797 / 100000000000000000), (19643688201904297 / 100000000000000000)⟩
def inferLo : ℝ := (3949 / 20000)
def inferHi : ℝ := (3951 / 20000)
def noKL : Four := ⟨(475894747578552513427336037626735350951050358 / 1748826541240725520444583585075829676851718013), (397334973504796803071012147918359789472315441 / 1748826541240725520444583585075829676851718013), (480871839414046799073758544058052620704802974 / 1748826541240725520444583585075829676851718013), (394724980743329404872476855472681915723549240 / 1748826541240725520444583585075829676851718013)⟩
def noTrain : Four := ⟨(9160044441188017971571716086430807981105076071 / 38832823458529912557222389406080698776724800056), (3056475752106041817937473727473767703256715671 / 19416411729264956278611194703040349388362400028), (39889031711373631687390516434065354757113227517 / 155331293834119650228889557624322795106899200224), (54350278341145612111712387024744066799311943055 / 155331293834119650228889557624322795106899200224)⟩
def noInfer : Four := ⟨(45441833153946984656892856227057986512058152918 / 118409123610573487796354244257793372572432051763), (4415914114703636690269379415106568152338254587 / 39469707870191162598784748085931124190810683921), (17109449053396023627379359517622893153599754408 / 39469707870191162598784748085931124190810683921), (8391200952327522186515171232547002142559871860 / 118409123610573487796354244257793372572432051763)⟩
def offset : ℝ := (9420163883648602439503484839603282656299556091 / 321907982247677822809777287550000000000000000)
def slopeT : ℝ := (-563988621185757693629733123161 / 3219079822476778228097772875500)
def slopeI : ℝ := (-488126491935183144098252554551 / 6438159644953556456195545751)
def atK : Four := ⟨(68809862800959179813201725483 / 276840864733002927616408467293), (65025292619696096188180178404 / 276840864733002927616408467293), (0 / 1), (143005709312347651615026563406 / 276840864733002927616408467293)⟩
def minK : ℝ := (131622585457037121278694030029079656299556091 / 321907982247677822809777287550000000000000000)
def atI : Four := ⟨(6541495045625826704955089375230 / 20989439153212875196224859845693), (1147107651256238020885581862121 / 6996479717737625065408286615231), (0 / 1), (11006621153818334428613024884100 / 20989439153212875196224859845693)⟩
def minI : ℝ := (4841277271913077735356207496776089656299556091 / 24406324596759157204912627727550000000000000000)
-- END GENERATED

def L (w : Four) := lossLo ≤ avg w loss ∧ avg w loss ≤ lossHi
def K (w : Four) := klLo ≤ avg w kl ∧ avg w kl ≤ klHi
def T (w : Four) := trainLo ≤ avg w train ∧ avg w train ≤ trainHi
def I (w : Four) := inferLo ≤ avg w infer ∧ avg w infer ≤ inferHi

/-- All six pairs are covered by these three feasible triples. -/
theorem witnesses :
    (Prob noKL ∧ L noKL ∧ T noKL ∧ I noKL) ∧
    (Prob noTrain ∧ L noTrain ∧ K noTrain ∧ I noTrain) ∧
    (Prob noInfer ∧ L noInfer ∧ K noInfer ∧ T noInfer) := by
  norm_num [Prob, noKL, noTrain, noInfer, L, K, T, I, avg, loss, kl, train, infer,
    lossLo, lossHi, klLo, klHi, trainLo, trainHi, inferLo, inferHi]

/-- The three vectors agree with the printed centre in at least two of
three witnesses in every coordinate. Their coordinatewise median is the centre. -/
theorem center_votes :
    (avg noKL loss = 0.5938 ∧ avg noKL train = 79.20 ∧ avg noKL infer = 0.1975) ∧
    (avg noTrain loss = 0.5938 ∧ avg noTrain kl = 0.3473 ∧ avg noTrain infer = 0.1975) ∧
    (avg noInfer loss = 0.5938 ∧ avg noInfer kl = 0.3473 ∧ avg noInfer train = 79.20) := by
  norm_num [avg, noKL, noTrain, noInfer, loss, kl, train, infer]

theorem plane (w : Four) (hw : Prob w) :
    offset + slopeT * avg w train + slopeI * avg w infer ≤ avg w kl := by
  obtain ⟨_,_,hc,_,h⟩ := hw
  norm_num [offset, slopeT, slopeI, avg, kl, train, infer]
  linarith only [h,hc]

theorem minima :
    ((∀ w, Prob w → T w → I w → minK ≤ avg w kl) ∧
      Prob atK ∧ T atK ∧ I atK ∧ avg atK kl = minK) ∧
    ((∀ w, Prob w → T w → K w → minI ≤ avg w infer) ∧
      Prob atI ∧ T atI ∧ K atI ∧ avg atI infer = minI) := by
  have ht : slopeT < 0 := by norm_num [slopeT]
  have hi : slopeI < 0 := by norm_num [slopeI]
  refine ⟨⟨?_,?_⟩,⟨?_,?_⟩⟩
  · intro w hw t i
    have e : minK = offset + slopeT * trainHi + slopeI * inferHi := by
      norm_num [minK, offset, slopeT, slopeI, trainHi, inferHi]
    linarith only [e,plane w hw,mul_le_mul_of_nonpos_left t.2 ht.le,
      mul_le_mul_of_nonpos_left i.2 hi.le]
  · norm_num [Prob, atK, T, I, avg, kl, train, infer, trainLo, trainHi, inferLo, inferHi, minK]
  · intro w hw t k
    have e : klHi = offset + slopeT * trainHi + slopeI * minI := by
      norm_num [klHi, offset, slopeT, slopeI, trainHi, minI]
    apply le_of_not_gt
    intro h
    linarith only [e,plane w hw,mul_le_mul_of_nonpos_left t.2 ht.le,
      mul_lt_mul_of_neg_left h hi,k.2]
  · norm_num [Prob, atI, T, K, avg, kl, train, infer, trainLo, trainHi, klLo, klHi, minI]

theorem gaps :
    0.06153263 < minK - klHi ∧ minK - klHi < 0.06153264 ∧
    0.00081158 < minI - inferHi ∧ minI - inferHi < 0.00081159 := by
  norm_num [minK, klHi, minI, inferHi]

def Together (p q : Four → Prop) := ∃ w, Prob w ∧ p w ∧ q w

theorem pairwise_only :
    (Together L K ∧ Together L T ∧ Together L I ∧
     Together K T ∧ Together K I ∧ Together T I) ∧
    ¬ ∃ w, Prob w ∧ K w ∧ T w ∧ I w := by
  obtain ⟨⟨a,b,c,d⟩,⟨e,f,g,h⟩,⟨j,_,k,t⟩⟩ := witnesses
  refine ⟨⟨⟨_,e,f,g⟩,⟨_,a,b,c⟩,⟨_,a,b,d⟩,⟨_,j,k,t⟩,⟨_,e,g,h⟩,⟨_,a,c,d⟩⟩,?_⟩
  rintro ⟨w,hw,hk,ht,hi⟩
  linarith only [minima.1.1 w hw ht hi, hk.2, gaps.1]
end
end VSA.Row
#print axioms VSA.Row.center_votes
#print axioms VSA.Row.witnesses
#print axioms VSA.Row.minima
#print axioms VSA.Row.gaps
#print axioms VSA.Row.pairwise_only

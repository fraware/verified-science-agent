import Mathlib.Tactic.Ring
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
def intercept : ℝ := (483283880124374223512962781202017310960906573079066076196162323 / 1184091236105734877963542442577933725724320517630000000000000000)
def coefL : ℝ := (1166226657412410019030856927100116106559021932 / 197348539350955812993923740429655620954053419605)
def coefK : ℝ := (-1748826541240725520444583585075829676851718013 / 118409123610573487796354244257793372572432051763)
def coefT : ℝ := (-38832823458529912557222389406080698776724800056 / 14801140451321685974544280532224171571554006470375)
def atFull : Four := ⟨(45241082775387788506027904165618471512058152918 / 118409123610573487796354244257793372572432051763), (4439395923846124336464162888016312152338254587 / 39469707870191162598784748085931124190810683921), (17017646056124892030725440774753361653599754408 / 39469707870191162598784748085931124190810683921), (8796914895272650188757529103865879642559871860 / 118409123610573487796354244257793372572432051763)⟩
def fullI : ℝ := (235303711037777336182911999689360840479139623118822176196162323 / 1184091236105734877963542442577933725724320517630000000000000000)
def trainTriple : Four := ⟨(10809058252203782234242981367531 / 48503021421975161652157048591846), (304714611651938557899342277955 / 1672517980068109022488174089374), (0 / 1), (14428619715932580619416570581810 / 24251510710987580826078524295923)⟩
def extraTriple : ℝ := (19807847823306229525717889198587156299556091 / 56398862118575769362973312316100000000000000)
def trainPanel : Four := ⟨(9392498547842503550674755606409477981105076071 / 38832823458529912557222389406080698776724800056), (3022103219592971833099583217762309703256715671 / 19416411729264956278611194703040349388362400028), (40953253998349160641722038400701468757113227517 / 155331293834119650228889557624322795106899200224), (52631219887656700719671831055884936799311943055 / 155331293834119650228889557624322795106899200224)⟩
def extraPanel : ℝ := (1386487345089411041214190158090032962300104861015676196162323 / 3106625876682393004577791152486455902137984004480000000000000)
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
/-- The extra constraint on loss selects a different supporting bound. -/
theorem fullMin :
    (∀ w, Prob w → L w → K w → T w → fullI ≤ avg w infer) ∧
    Prob atFull ∧ L atFull ∧ K atFull ∧ T atFull ∧ avg atFull infer = fullI := by
  constructor
  · intro w hw l k t
    have h : avg w infer = intercept + coefL * avg w loss +
        coefK * avg w kl + coefT * avg w train := by
      obtain ⟨_,_,_,_,e⟩ := hw
      norm_num [avg, infer, intercept, coefL, coefK, coefT, loss, kl, train]
      linarith only [e]
    have e : fullI = intercept + coefL * lossLo + coefK * klHi + coefT * trainHi := by
      norm_num [fullI, intercept, coefL, coefK, coefT, lossLo, klHi, trainHi]
    linarith only [h, e, mul_le_mul_of_nonneg_left l.1 (show 0 ≤ coefL by norm_num [coefL]),
      mul_le_mul_of_nonpos_left k.2 (show coefK ≤ 0 by norm_num [coefK]),
      mul_le_mul_of_nonpos_left t.2 (show coefT ≤ 0 by norm_num [coefT])]
  · norm_num [Prob, L, K, T, atFull, avg, loss, kl, train, infer, fullI,
      lossLo, lossHi, klLo, klHi, trainLo, trainHi]

def Timed (u : ℝ) (w : Four) := inferLo ≤ avg w infer ∧ avg w infer ≤ u

def Triples (u : ℝ) :=
  (∃ w, Prob w ∧ L w ∧ K w ∧ T w) ∧
  (∃ w, Prob w ∧ L w ∧ K w ∧ Timed u w) ∧
  (∃ w, Prob w ∧ L w ∧ T w ∧ Timed u w) ∧
  (∃ w, Prob w ∧ K w ∧ T w ∧ Timed u w)

def Joint (u : ℝ) := ∃ w, Prob w ∧ L w ∧ K w ∧ T w ∧ Timed u w

theorem thresholds (u : ℝ) :
    (Triples u ↔ minI ≤ u) ∧ (Joint u ↔ fullI ≤ u) := by
  obtain ⟨⟨a,b,c,d⟩,⟨e,f,g,h⟩,⟨j,l,k,t⟩⟩ := witnesses
  obtain ⟨bound,p,q,r,s⟩ := minima.2
  obtain ⟨lower,A,B,C,D,E⟩ := fullMin
  refine ⟨⟨?_,?_⟩,⟨?_,?_⟩⟩
  · rintro ⟨_,_,_,w,hw,hk,ht,hi⟩
    exact (bound w hw ht hk).trans hi.2
  · intro hu
    have le : inferHi ≤ u := by linarith only [hu, gaps.2.2.1]
    refine ⟨⟨_,j,l,k,t⟩,⟨_,e,f,g,h.1,h.2.trans le⟩,⟨_,a,b,c,d.1,d.2.trans le⟩,
      ⟨_,p,r,q,?_,?_⟩⟩
    · rw [s]; norm_num [inferLo, minI]
    · exact s.le.trans hu
  · rintro ⟨w,hw,hl,hk,ht,hi⟩
    exact (lower w hw hl hk ht).trans hi.2
  · intro hu
    refine ⟨_,A,B,C,D,?_,E.le.trans hu⟩
    rw [E]; norm_num [inferLo, fullI]

/-- Extra tolerance in seconds, with all other endpoints fixed. -/
theorem hiddenWindow (δ : ℝ) :
    Triples (inferHi + δ) ∧ ¬ Joint (inferHi + δ) ↔
      minI - inferHi ≤ δ ∧ δ < fullI - inferHi := by
  rw [(thresholds _).1, (thresholds _).2, not_le, sub_le_iff_le_add',
    lt_sub_iff_add_lt']

theorem oneMillisecond :
    Triples (inferHi + 0.001) ∧ ¬ Joint (inferHi + 0.001) := by
  rw [hiddenWindow]
  norm_num [minI, inferHi, fullI]
def mix (r : ℝ) (u v : Four) : Four :=
  ⟨r*u.a+(1-r)*v.a, r*u.b+(1-r)*v.b, r*u.c+(1-r)*v.c, r*u.d+(1-r)*v.d⟩

theorem mixAvg (r : ℝ) (u v z : Four) :
    avg (mix r u v) z = r * avg u z + (1-r) * avg v z := by
  unfold mix avg
  dsimp
  ring

def Base (all : Bool) (w : Four) :=
  Prob w ∧ K w ∧ (all = true → L w) ∧ trainLo ≤ avg w train ∧ inferLo ≤ avg w infer

theorem mixBase {r : ℝ} {u v : Four} {all : Bool} (hr : 0 ≤ r) (hs : r ≤ 1)
    (hu : Base all u) (hv : Base all v) : Base all (mix r u v) := by
  have lower {a b c : ℝ} (ha : c ≤ a) (hb : c ≤ b) : c ≤ r*a+(1-r)*b := by
    nlinarith only [mul_nonneg hr (sub_nonneg.mpr ha),
      mul_nonneg (sub_nonneg.mpr hs) (sub_nonneg.mpr hb)]
  have upper {a b c : ℝ} (ha : a ≤ c) (hb : b ≤ c) : r*a+(1-r)*b ≤ c := by
    nlinarith only [mul_nonneg hr (sub_nonneg.mpr ha),
      mul_nonneg (sub_nonneg.mpr hs) (sub_nonneg.mpr hb)]
  obtain ⟨⟨a,b,c,d,e⟩,k,l,t,i⟩ := hu
  obtain ⟨⟨f,g,h,j,m⟩,p,q,s,z⟩ := hv
  refine ⟨⟨lower a f, lower b g, lower c h, lower d j, ?_⟩, ?_, ?_, ?_, ?_⟩
  · dsimp [mix]
    nlinarith only [congrArg (fun x : ℝ => r*x) e, congrArg (fun x : ℝ => (1-r)*x) m]
  · unfold K
    rw [mixAvg]
    exact ⟨lower k.1 p.1,upper k.2 p.2⟩
  · intro a'
    unfold L
    rw [mixAvg]
    exact ⟨lower (l a').1 (q a').1,upper (l a').2 (q a').2⟩
  · rw [mixAvg]; exact lower t s
  · rw [mixAvg]; exact lower i z

def Repair (all : Bool) (x y : ℝ) :=
  ∃ w, Base all w ∧ avg w train ≤ trainHi+x ∧ avg w infer ≤ inferHi+y

/-- A supporting inequality and two attainable axis intercepts suffice for the
entire upward closed region. No discretization of either allowance. -/
theorem segment {all : Bool} {u v : Four} {a b x y : ℝ}
    (ha : 0 < a) (hb : 0 < b) (hx : 0 ≤ x) (hy : 0 ≤ y)
    (support : ∀ w, Base all w →
      b*(avg w train-trainHi) + a*(avg w infer-inferHi) ≥ a*b)
    (left : Base all u ∧ avg u train = trainHi+a ∧ avg u infer = inferHi)
    (right : Base all v ∧ avg v train = trainHi ∧ avg v infer = inferHi+b) :
    Repair all x y ↔ a*b ≤ b*x+a*y := by
  constructor
  · rintro ⟨w,base,t,i⟩
    linarith only [support w base, mul_le_mul_of_nonneg_left t hb.le,
      mul_le_mul_of_nonneg_left i ha.le]
  intro h
  by_cases le : a ≤ x
  · exact ⟨u,left.1,by rw [left.2.1]; linarith, by rw [left.2.2]; linarith⟩
  have r : x/a ≤ 1 := (div_le_one ha).mpr (le_of_not_ge le)
  have e := div_mul_cancel₀ x ha.ne'
  refine ⟨_,mixBase (div_nonneg hx ha.le) r left.1 right.1,?_,?_⟩
  · rw [mixAvg,left.2.1,right.2.1]
    linarith only [e]
  · rw [mixAvg,left.2.2,right.2.2]
    apply le_of_mul_le_mul_left _ ha
    linarith only [h,congrArg (fun z : ℝ => z*b) e]

theorem panelFrontier {x y : ℝ} (hx : 0 ≤ x) (hy : 0 ≤ y) :
    Repair true x y ↔ extraPanel*(fullI-inferHi) ≤
      (fullI-inferHi)*x + extraPanel*y := by
  apply segment (u := trainPanel) (v := atFull) (by norm_num [extraPanel])
    (by norm_num [fullI,inferHi]) hx hy
  · intro w hw
    have eq : avg w infer = intercept + coefL * avg w loss +
        coefK * avg w kl + coefT * avg w train := by
      obtain ⟨_,_,_,_,e⟩ := hw.1
      norm_num [avg, infer, intercept, coefL, coefK, coefT, loss, kl, train]
      linarith only [e]
    have l := (hw.2.2.1 rfl).1
    have k := hw.2.1.2
    norm_num [intercept,coefL,coefK,coefT,extraPanel,fullI,inferHi,trainHi,klHi,lossLo] at eq l k ⊢
    linarith only [eq,l,k]
  all_goals norm_num [Base, Prob, K, L, trainPanel, atFull, avg, loss, kl, train,
    infer, lossLo, lossHi, klLo, klHi, trainLo, trainHi, inferLo, inferHi, extraPanel, fullI]

theorem tripleFrontier {x y : ℝ} (hx : 0 ≤ x) (hy : 0 ≤ y) :
    Repair false x y ↔ extraTriple*(minI-inferHi) ≤
      (minI-inferHi)*x + extraTriple*y := by
  apply segment (u := trainTriple) (v := atI) (by norm_num [extraTriple])
    (by norm_num [minI,inferHi]) hx hy
  · intro w hw
    have eq := plane w hw.1
    have k := hw.2.1.2
    norm_num [offset,slopeT,slopeI,extraTriple,minI,inferHi,trainHi,klHi] at eq k ⊢
    linarith only [eq,k]
  all_goals norm_num [Base, Prob, K, trainTriple, atI, avg, kl, train,
    infer, klLo, klHi, trainLo, trainHi, inferLo, inferHi, extraTriple, minI]
end
end VSA.Row
#print axioms VSA.Row.center_votes
#print axioms VSA.Row.witnesses
#print axioms VSA.Row.minima
#print axioms VSA.Row.gaps
#print axioms VSA.Row.pairwise_only
#print axioms VSA.Row.fullMin
#print axioms VSA.Row.thresholds
#print axioms VSA.Row.hiddenWindow
#print axioms VSA.Row.oneMillisecond
#print axioms VSA.Row.segment
#print axioms VSA.Row.panelFrontier
#print axioms VSA.Row.tripleFrontier

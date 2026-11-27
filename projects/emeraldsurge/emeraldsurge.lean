-- EmeraldSurge.lean
-- Lean 4 proofs, adaptive trend/drift predictor, accuracy metrics, and runnable checks for:
--   1. 10 Hz stream with polynomially growing random-like fluctuations & sync accuracy test
--   2. Space travel where fluctuations cause energy loss & sensor peeks restore sync

theorem emerald_surge_bound
    (delta eps : Nat)
    (err : Nat -> Nat)
    (h_base : err 0 <= delta)
    (h_step : forall r, err (r + 1) <= err r + eps) :
    forall r, err r <= delta + r * eps := by
  intro r
  induction r with
  | zero =>
    simpa using h_base
  | succ r ih =>
    have h1 : err (r + 1) <= err r + eps := h_step r
    have h2 : err r + eps <= (delta + r * eps) + eps := Nat.add_le_add_right ih eps
    have h3 : (delta + r * eps) + eps = delta + (r + 1) * eps := by
      simp [Nat.succ_mul, Nat.add_assoc]
    exact Nat.le_trans h1 (h3 ▸ h2)

theorem space_travel_bound
    (delta eps : Nat)
    (err : Nat -> Nat)
    (h_base : err 0 <= delta)
    (h_step : forall r, err (r + 1) <= err r + eps)
    (r : Nat) :
    err r <= delta + r * eps :=
  emerald_surge_bound delta eps err h_base h_step r

def absDiffNat (a b : Nat) : Nat :=
  if a >= b then a - b else b - a

theorem absDiffNat_self (x : Nat) : absDiffNat x x = 0 := by
  simp [absDiffNat]

-- Pseudo-random-like step jitter (deterministic LCG mix over step index `t`)
def stepJitter (seed t : Nat) : Nat :=
  let x := (seed * 1103515245 + t * 12345 + 1013904223) % 9973
  x % 17

-- Polynomial fluctuation at 10 Hz step `t`: grows quadratically (O(t^2)) plus step jitter
def polyFluctuation10Hz (seed polyCoeff t : Nat) : Nat :=
  polyCoeff * t * t + stepJitter seed t

-- Accuracy percentage in basis points (0..10000 => 0.00%..100.00%)
def accuracyBp (hits misses : Nat) : Nat :=
  let total := hits + misses
  if total = 0 then 10000 else (hits * 10000) / total

-- 10 Hz Stream State with adaptive drift estimate & per-step accuracy counters
structure Stream10HzState where
  stepT      : Nat
  actual     : Nat
  pred       : Nat
  estDrift   : Nat
  tol        : Nat
  inSync     : Bool
  syncHits   : Nat
  syncMisses : Nat
  accBp      : Nat
  deriving Repr

-- Adaptive drift update: blends current `estDrift` with observed step delta `obsStep`
def adaptDrift (estDrift obsStep : Nat) : Nat :=
  (estDrift + obsStep) / 2

-- Advance 10 Hz stream by 1 step (0.1s) with adaptive drift prediction & optional peek-sync
def step10HzStream
    (seed polyCoeff peekEvery : Nat)
    (adaptive : Bool)
    (st : Stream10HzState) : Stream10HzState :=
  let nextT := st.stepT + 1
  let fluc := polyFluctuation10Hz seed polyCoeff nextT
  let nextActual := st.actual + st.estDrift + fluc
  let obsDelta := nextActual - st.actual
  let nextDrift := if adaptive then adaptDrift st.estDrift obsDelta else st.estDrift
  let nextPred := st.pred + nextDrift
  let doPeek := decide (peekEvery > 0 && nextT % peekEvery = 0)
  let finalPred := if doPeek then nextActual else nextPred
  let finalErr := absDiffNat finalPred nextActual
  let finalSync := decide (finalErr <= st.tol)
  let nextHits := st.syncHits + (if finalSync then 1 else 0)
  let nextMisses := st.syncMisses + (if finalSync then 0 else 1)
  { stepT := nextT
    actual := nextActual
    pred := finalPred
    estDrift := nextDrift
    tol := st.tol
    inSync := finalSync
    syncHits := nextHits
    syncMisses := nextMisses
    accBp := accuracyBp nextHits nextMisses }

def run10HzStream
    (steps seed polyCoeff peekEvery : Nat)
    (adaptive : Bool)
    (init : Stream10HzState) : Stream10HzState :=
  match steps with
  | 0 => init
  | n + 1 =>
    step10HzStream seed polyCoeff peekEvery adaptive
      (run10HzStream n seed polyCoeff peekEvery adaptive init)

-- Theorem: Peeking every step (peekEvery = 1) sets `finalPred = nextActual`, giving error 0.
theorem peek_every_step_zero_error
    (seed polyCoeff : Nat)
    (adaptive : Bool)
    (st : Stream10HzState) :
    absDiffNat (step10HzStream seed polyCoeff 1 adaptive st).pred
               (step10HzStream seed polyCoeff 1 adaptive st).actual = 0 := by
  have hEq :
      (step10HzStream seed polyCoeff 1 adaptive st).pred =
      (step10HzStream seed polyCoeff 1 adaptive st).actual := by
    simp [step10HzStream, Nat.mod_one]
  rw [hEq, absDiffNat_self]

-- Space travel model with fluctuation-induced energy loss, adaptive velocity/drift predictor,
-- sensor peeking, and per-step accuracy tracking:
structure SpaceShipState where
  stepT      : Nat
  pos        : Nat
  predPos    : Nat
  estVel     : Nat
  targetPos  : Nat
  energy     : Nat
  maxEnergy  : Nat
  tol        : Nat
  inSync     : Bool
  reached    : Bool
  syncHits   : Nat
  syncMisses : Nat
  accBp      : Nat
  peekCount  : Nat
  deriving Repr

def stepSpaceWithLoss
    (seed polyCoeff peekEvery : Nat)
    (adaptive : Bool)
    (st : SpaceShipState) : SpaceShipState :=
  let nextT := st.stepT + 1
  let flucLoss := polyFluctuation10Hz seed polyCoeff nextT
  let nextEnergy := if st.energy >= flucLoss then st.energy - flucLoss else 0
  let nominalGain := if st.maxEnergy = 0 then 0 else (10 * nextEnergy) / st.maxEnergy
  let nextPos := st.pos + nominalGain
  let obsGain := nextPos - st.pos
  let nextVel := if adaptive then adaptDrift st.estVel obsGain else st.estVel
  let nextPredPos := st.predPos + nextVel
  let doPeek := decide (peekEvery > 0 && nextT % peekEvery = 0)
  let syncedPos := if doPeek then nextPos else nextPredPos
  let syncedVel := if doPeek then obsGain else nextVel
  let syncedEnergy :=
    if doPeek then
      let boosted := nextEnergy + st.maxEnergy / 2
      if boosted <= st.maxEnergy then boosted else st.maxEnergy
    else
      nextEnergy
  let posErr := absDiffNat syncedPos nextPos
  let stepSync := decide (posErr <= st.tol)
  let nextHits := st.syncHits + (if stepSync then 1 else 0)
  let nextMisses := st.syncMisses + (if stepSync then 0 else 1)
  { stepT := nextT
    pos := nextPos
    predPos := syncedPos
    estVel := syncedVel
    targetPos := st.targetPos
    energy := syncedEnergy
    maxEnergy := st.maxEnergy
    tol := st.tol
    inSync := stepSync
    reached := decide (nextPos >= st.targetPos)
    syncHits := nextHits
    syncMisses := nextMisses
    accBp := accuracyBp nextHits nextMisses
    peekCount := st.peekCount + (if doPeek then 1 else 0) }

def runSpaceWithLoss
    (steps seed polyCoeff peekEvery : Nat)
    (adaptive : Bool)
    (init : SpaceShipState) : SpaceShipState :=
  match steps with
  | 0 => init
  | n + 1 =>
    stepSpaceWithLoss seed polyCoeff peekEvery adaptive
      (runSpaceWithLoss n seed polyCoeff peekEvery adaptive init)

-- Theorem: Whenever `doPeek` triggers, `syncedPos` equals `nextPos`, so position error is 0.
theorem peek_syncs_position_exact
    (seed polyCoeff peekEvery : Nat)
    (adaptive : Bool)
    (st : SpaceShipState)
    (hPeek : (peekEvery > 0 && (st.stepT + 1) % peekEvery = 0) = true) :
    absDiffNat (stepSpaceWithLoss seed polyCoeff peekEvery adaptive st).predPos
               (stepSpaceWithLoss seed polyCoeff peekEvery adaptive st).pos = 0 := by
  have hEq :
      (stepSpaceWithLoss seed polyCoeff peekEvery adaptive st).predPos =
      (stepSpaceWithLoss seed polyCoeff peekEvery adaptive st).pos := by
    simp [stepSpaceWithLoss, hPeek]
  rw [hEq, absDiffNat_self]

def formatAccuracyStr (accBp : Nat) : String :=
  let whole := accBp / 100
  let frac := accBp % 100
  let fracPad := if frac < 10 then s!"0{frac}" else s!"{frac}"
  s!"{whole}.{fracPad}%"

-- demo
#eval (
  let staticNoPeek := run10HzStream 20 42 1 0 false
    { stepT := 0, actual := 0, pred := 0, estDrift := 5, tol := 25, inSync := true, syncHits := 0, syncMisses := 0, accBp := 10000 }
  let adaptivePeek := run10HzStream 20 42 1 3 true
    { stepT := 0, actual := 0, pred := 0, estDrift := 5, tol := 25, inSync := true, syncHits := 0, syncMisses := 0, accBp := 10000 }
  (staticNoPeek, formatAccuracyStr staticNoPeek.accBp, adaptivePeek, formatAccuracyStr adaptivePeek.accBp)
)

-- space travel
#eval (
  let staticPoorPeek := runSpaceWithLoss 15 42 1 10 false
    { stepT := 0, pos := 0, predPos := 0, estVel := 10, targetPos := 150, energy := 100, maxEnergy := 100, tol := 10, inSync := true, reached := false, syncHits := 0, syncMisses := 0, accBp := 10000, peekCount := 0 }
  let adaptiveFrequentPeek := runSpaceWithLoss 15 42 1 2 true
    { stepT := 0, pos := 0, predPos := 0, estVel := 10, targetPos := 150, energy := 100, maxEnergy := 100, tol := 10, inSync := true, reached := false, syncHits := 0, syncMisses := 0, accBp := 10000, peekCount := 0 }
  (staticPoorPeek, formatAccuracyStr staticPoorPeek.accBp, adaptiveFrequentPeek, formatAccuracyStr adaptiveFrequentPeek.accBp)
)

def main : IO Unit := do
  let staticNoPeek := run10HzStream 20 42 1 0 false
    { stepT := 0, actual := 0, pred := 0, estDrift := 5, tol := 25, inSync := true, syncHits := 0, syncMisses := 0, accBp := 10000 }
  let adaptivePeek := run10HzStream 20 42 1 3 true
    { stepT := 0, actual := 0, pred := 0, estDrift := 5, tol := 25, inSync := true, syncHits := 0, syncMisses := 0, accBp := 10000 }
  IO.println s!"demo (staticNoPeek, acc={formatAccuracyStr staticNoPeek.accBp}): {repr staticNoPeek}"
  IO.println s!"demo (adaptivePeek, acc={formatAccuracyStr adaptivePeek.accBp}): {repr adaptivePeek}"

  let staticPoorPeek := runSpaceWithLoss 15 42 1 10 false
    { stepT := 0, pos := 0, predPos := 0, estVel := 10, targetPos := 150, energy := 100, maxEnergy := 100, tol := 10, inSync := true, reached := false, syncHits := 0, syncMisses := 0, accBp := 10000, peekCount := 0 }
  let adaptiveFrequentPeek := runSpaceWithLoss 15 42 1 2 true
    { stepT := 0, pos := 0, predPos := 0, estVel := 10, targetPos := 150, energy := 100, maxEnergy := 100, tol := 10, inSync := true, reached := false, syncHits := 0, syncMisses := 0, accBp := 10000, peekCount := 0 }
  IO.println s!"space travel (staticPoorPeek, acc={formatAccuracyStr staticPoorPeek.accBp}): {repr staticPoorPeek}"
  IO.println s!"space travel (adaptiveFrequentPeek, acc={formatAccuracyStr adaptiveFrequentPeek.accBp}): {repr adaptiveFrequentPeek}"
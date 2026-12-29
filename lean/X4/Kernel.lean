/- SPDX-License-Identifier: MIT
   The four-way Keccak-f[1600] kernels on their bytes. `KernelRun` is the statement for both: the code
   at `base` permutes the four interleaved states held in 25 words at A, uses 25 words at B, and changes
   nothing else. `kernU`: straight-line kernel (EIP-8024). `kernL`: loop of 12 times two rounds. Both take
   a Boolean check of the bytes, closed by `decide +kernel` for each instance (X4/Inst*.lean). -/
import X4.Rounds
import X4.Code

set_option autoImplicit false

namespace X4
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host MLDSA.KS.Helper

/-- Code of `len` bytes at `base` that applies Keccak-f to the four states at A. -/
def KernelRun (E : Env3) (A B base len : Nat) : Prop :=
  ∀ (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat), (∀ x, mem x < 256) →
    ∃ mem', Run E ⟨base, S, mem, rds⟩ buf ⟨base + len, S, mem', rds⟩ buf ∧ (∀ x, mem' x < 256) ∧
      (∀ i, i < 25 → ∀ k, k < 4 →
        lane4 (wordAt mem' (A + 32 * i)) k = keccakF (fun j => lane4 (wordAt mem (A + 32 * j)) k) i) ∧
      (∀ x, ¬ (A ≤ x ∧ x < A + 800) → ¬ (B ≤ x ∧ x < B + 800) → mem' x = mem x)

theorem word_lt (mem : Nat → Nat) (h : ∀ x, mem x < 256) (a : Nat) : wordAt mem a < 2 ^ 256 :=
  wordN_lt 32 mem a (fun i _ => h _)

theorem rcW_lt (r : Nat) : rcW r < 2 ^ 256 := by
  by_cases h : r < 24
  · revert r; decide +kernel
  · unfold rcW; rw [getD_past _ _ (by simp; omega)]; decide

theorem rcW_lane : ∀ r, r < 24 → ∀ k, k < 4 → lane4 (rcW r) k = (kRC.toList.getD r 0).toNat := by decide +kernel

/-- Keccak-f on each state from the words after 24 rounds. -/
theorem WS_keccak (I0 : Nat → Nat) (h0 : ∀ i, I0 i < 2 ^ 256) (k : Nat) (hk : k < 4) (i : Nat) (hi : i < 25) :
    lane4 (WS rcW I0 24 i) k = keccakF (fun j => lane4 (I0 j) k) i := by
  have key : ∀ r, r ≤ 24 → ∀ l, l < 25 →
      ((aR (a0Of fun j => lane4 (I0 j) k) r)[l]!).toNat = lane4 (WS rcW I0 r l) k := by
    intro r
    induction r with
    | zero => intro _ l hl; exact lanes_a0 _ (fun i _ => lane4_lt _ _) l hl
    | succ r ih =>
      intro hr l hl
      rw [aR_succ _ r (by omega)]
      exact round_lane _ (WS_lt rcW I0 h0 rcW_lt r) (rcW r) k hk _ _ (rcW_lane r (by omega) k hk) (ih (by omega)) l hl
  rw [← key 24 (Nat.le_refl _) i hi, aR_24, lanes_fin]

/-! Straight-line kernel. -/

def ids (n : Nat) : List AV := (List.range n).map AV.n

def rcU (r : Nat) : AV := .c (rcW r)

def startU : AS := ⟨[], ids 50, 50, rounds txU rcU 24 0 50 (ids 25)⟩

def endOK (st : List AV) (out : List AV) : Option AS → Bool
  | some s => decide (s.stack = st) && decide (s.mem.take 25 = out)
  | none => false

def checkU (A B : Nat) (L : List Nat) : Bool :=
  decOK L && endOK [] (outs txU (50 + 213 * 23)) (arun A B (decX L.length L) startU)

theorem endOK_some (st out : List AV) (o : Option AS) (h : endOK st out o = true) :
    ∃ s, o = some s ∧ s.stack = st ∧ s.mem.take 25 = out := by
  cases o with
  | none => cases h
  | some s => simp only [endOK, Bool.and_eq_true, decide_eq_true_eq] at h; exact ⟨s, rfl, h⟩

theorem ids_getD (val : Nat → Nat) (n i : Nat) (h : i < n) : dn val ((ids n).getD i (.c 0)) = val i := by
  unfold ids
  rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range h]; rfl

theorem ids_c (n : Nat) : ∀ a ∈ ids n, cOK a := by
  intro a ha
  unfold ids at ha
  obtain ⟨i, _, rfl⟩ := List.mem_map.mp ha
  trivial

theorem take_getD (l : List AV) (n i : Nat) (h : i < n) : (l.take n).getD i (.c 0) = l.getD i (.c 0) := by
  rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_take_of_lt h]

theorem adr_lo (A B i : Nat) (h : i < 25) : adr A B i = A + 32 * i := if_pos h

theorem kernU (A B : Nat) (hAB : Apart A B) (L : List Nat) (hL : checkU A B L = true) (E : Env3) (base : Nat)
    (hc : CodeAt E.toEnv.code base L) : KernelRun E A B base L.length := by
  intro S mem rds buf hmem
  simp only [checkU, Bool.and_eq_true] at hL
  obtain ⟨hd, he⟩ := hL
  obtain ⟨hok, hasm⟩ := decOK_sound L hd
  obtain ⟨s', hs', hst, hout⟩ := endOK_some _ _ _ he
  let I0 : Nat → Nat := fun i => wordAt mem (A + 32 * i)
  let val := valR txU rcW I0 50 0 (fun i => wordAt mem (adr A B i))
  have h0 : ∀ i, I0 i < 2 ^ 256 := fun i => word_lt mem hmem _
  have hv : ∀ i, val i < 2 ^ 256 := valR_lt txU okU rcW I0 50 0 _ (fun i => word_lt mem hmem _) h0 rcW_lt
  have hini : ∀ i, i < 50 → val i = wordAt mem (adr A B i) := fun i hi => if_pos hi
  have H : Sim A B val S mem startU S mem := by
    refine ⟨rfl, by decide +kernel, ?_, fun _ _ _ => rfl, hmem, fun a ha => (by cases ha), ids_c 50, ?_⟩
    · intro j hj
      show _ = dn val ((ids 50).getD j (.c 0))
      rw [ids_getD val 50 j hj, hini j hj]
    · refine sat_rounds txU okU relU_args val rcU rcW I0 (fun _ => rfl) 24 0 50 (ids 25) ?_ ?_
      · intro i hi
        rw [ids_getD val 25 i hi, hini i (by omega), adr_lo A B i hi]; rfl
      · intro s k _ hk
        exact valR_node txU rcW I0 50 0 _ s k hk
  rw [← hasm] at hc
  obtain ⟨st', mem', hrun, H'⟩ := arun_run E A B hAB val hv S mem _ hok startU s' S mem base rds buf H hs' hc
  rw [hasm] at hrun
  have e : st' = S := by have := H'.stk; rwa [hst] at this
  subst e
  refine ⟨mem', hrun, H'.bytes, ?_, H'.out⟩
  intro i hi k hk
  have hw : wordAt mem' (A + 32 * i) = WS rcW I0 24 i := by
    rw [← adr_lo A B i hi, H'.slots i (by omega), ← take_getD _ 25 i hi, hout]
    exact valR_out txU okU rcW I0 50 0 _ 23 i hi
  rw [hw]
  exact WS_keccak I0 h0 k hk i hi

/-! Loop kernel. -/

/-- The bytes: 25 constants, the loop head, two rounds, the jump back, POP. -/
def loopBytes (P body : List Nat) (base : Nat) : List Nat :=
  P ++ 0x5b :: (body ++ [0x61, (base + P.length) / 256, (base + P.length) % 256, 0x57, 0x50])

def loopLen (P body : List Nat) : Nat := P.length + 1 + body.length + 5

/-- The constants from round r on, then the end mark. -/
def rcsFrom (r : Nat) : List Nat := (List.range (24 - r)).map (fun i => rcW (r + i)) ++ [0]

def pushOps : List Nat → List XOp
  | [] => []
  | v :: vs => .d (.op (.push 32 v)) :: pushOps vs

/-- The loop body starts with three constants on the stack: rounds r and r + 1 and the next one. -/
def rcL (r : Nat) : AV := .n (50 + r)

def startL : AS := ⟨[.n 50, .n 51, .n 52], ids 50, 53, rounds txL rcL 2 0 53 (ids 25)⟩

def checkBody (A B : Nat) (body : List Nat) : Bool :=
  decOK body && endOK [.n 52, .n 52] (outs txL (53 + 213)) (arun A B (decX body.length body) startL)

def prefOps : List XOp := .d (.op (.push 0 0)) :: pushOps ((List.range 24).map fun i => rcW (23 - i))

def checkP (P : List Nat) : Bool := prefOps.all okX && eqL (asmX prefOps) P

theorem runX_pushes (cd : Nat → UInt8) (vs : List Nat) : ∀ (st : List Nat) (mem : Nat → Nat),
    runX cd (pushOps vs) (.running ⟨st, mem⟩) = .running ⟨vs.reverse ++ st, mem⟩ := by
  induction vs with
  | nil => intro st mem; rfl
  | cons v vs ih =>
    intro st mem
    show runX cd (pushOps vs) (.running ⟨v :: st, mem⟩) = _
    rw [ih]; simp

theorem pref_vals : ((List.range 24).map fun i => rcW (23 - i)).reverse ++ [0] = rcsFrom 0 := by decide +kernel

/-- Two rounds: from the loop head to the JUMPI. -/
theorem body_run (A B : Nat) (hAB : Apart A B) (body : List Nat) (hb : checkBody A B body = true) (E : Env3)
    (pc : Nat) (hc : CodeAt E.toEnv.code pc body) (r0 r1 r2 : Nat) (h0 : r0 < 2 ^ 256) (h1 : r1 < 2 ^ 256)
    (h2 : r2 < 2 ^ 256) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (hmem : ∀ x, mem x < 256) :
    ∃ mem', Run E ⟨pc, r0 :: r1 :: r2 :: S, mem, rds⟩ buf ⟨pc + body.length, r2 :: r2 :: S, mem', rds⟩ buf ∧
      (∀ x, mem' x < 256) ∧
      (∀ i, i < 25 → wordAt mem' (A + 32 * i) = oW (oW (fun j => wordAt mem (A + 32 * j)) r0) r1 i) ∧
      (∀ x, ¬ (A ≤ x ∧ x < A + 800) → ¬ (B ≤ x ∧ x < B + 800) → mem' x = mem x) := by
  simp only [checkBody, Bool.and_eq_true] at hb
  obtain ⟨hd, he⟩ := hb
  obtain ⟨hok, hasm⟩ := decOK_sound body hd
  obtain ⟨s', hs', hst, hout⟩ := endOK_some _ _ _ he
  let I0 : Nat → Nat := fun i => wordAt mem (A + 32 * i)
  let rcs : Nat → Nat := fun r => if r = 0 then r0 else if r = 1 then r1 else r2
  let ini : Nat → Nat := fun i => if i < 50 then wordAt mem (adr A B i) else rcs (i - 50)
  let val := valR txL rcs I0 53 0 ini
  have hrcs : ∀ r, rcs r < 2 ^ 256 := by
    intro r; show (if r = 0 then r0 else if r = 1 then r1 else r2) < _
    split
    · exact h0
    · split
      · exact h1
      · exact h2
  have hI : ∀ i, I0 i < 2 ^ 256 := fun i => word_lt mem hmem _
  have hini' : ∀ i, ini i < 2 ^ 256 := by
    intro i; show (if i < 50 then wordAt mem (adr A B i) else rcs (i - 50)) < _
    split
    · exact word_lt mem hmem _
    · exact hrcs _
  have hv : ∀ i, val i < 2 ^ 256 := valR_lt txL okL rcs I0 53 0 _ hini' hI hrcs
  have hlo : ∀ i, i < 50 → val i = wordAt mem (adr A B i) := by
    intro i hi
    show (if i < 53 then ini i else _) = _
    rw [if_pos (by omega)]; exact if_pos hi
  have hr : ∀ r, r < 3 → val (50 + r) = rcs r := by
    intro r hr
    show (if 50 + r < 53 then ini (50 + r) else _) = _
    rw [if_pos (by omega)]
    show (if 50 + r < 50 then _ else rcs (50 + r - 50)) = _
    rw [if_neg (by omega), Nat.add_sub_cancel_left]
  have v0 : val 50 = r0 := hr 0 (by decide)
  have v1 : val 51 = r1 := hr 1 (by decide)
  have v2 : val 52 = r2 := hr 2 (by decide)
  have H : Sim A B val S mem startL (r0 :: r1 :: r2 :: S) mem := by
    refine ⟨?_, by decide +kernel, ?_, fun _ _ _ => rfl, hmem, ?_, ids_c 50, ?_⟩
    · show _ = val 50 :: val 51 :: val 52 :: S
      rw [v0, v1, v2]
    · intro j hj
      show _ = dn val ((ids 50).getD j (.c 0))
      rw [ids_getD val 50 j hj, hlo j hj]
    · intro a ha
      simp only [startL, List.mem_cons, List.not_mem_nil, or_false] at ha
      rcases ha with rfl | rfl | rfl <;> trivial
    · -- the two rounds use the constants 50 and 51
      let rcA' : Nat → AV := fun r => .c (rcs r)
      have hin : ∀ i, i < 25 → dn val ((ids 25).getD i (.c 0)) = WS rcs I0 0 i := by
        intro i hi
        rw [ids_getD val 25 i hi, hlo i (by omega), adr_lo A B i hi]; rfl
      have hnode : ∀ s k, k < 213 → val (53 + 213 * s + k) = (txL.vals (WS rcs I0 s) (rcs s)).getD k 0 := by
        intro s k hk
        have := valR_node txL rcs I0 53 0 ini s k hk
        rwa [Nat.zero_add] at this
      refine sat_append val 53 _ _ ?_ (sat_append val _ _ _ ?_ ?_)
      · exact sat_round txL okL relL_args val (ids 25) (rcL 0) 53 I0 r0 hin v0 (fun k hk => by
          have := hnode 0 k hk
          rwa [Nat.mul_zero, Nat.add_zero] at this)
      · rw [List.length_map, okL.len]
        refine sat_round txL okL relL_args val (outs txL 53) (rcL 1) (53 + 213) (oW I0 r0) r1 ?_ v1 (fun k hk => by
          have := hnode 1 k hk
          rwa [Nat.mul_one] at this)
        intro i hi
        rw [outs_getD txL okL val 53 i hi]
        have := hnode 0 _ (okL.olt i hi)
        rw [Nat.mul_zero, Nat.add_zero] at this
        rw [this, okL.outv _ _ i hi]
        rfl
      · intro k nd hk; cases hk
  rw [← hasm] at hc
  obtain ⟨st', mem', hrun, H'⟩ := arun_run E A B hAB val hv S mem _ hok startL s' _ mem pc rds buf H hs' hc
  rw [hasm] at hrun
  have e : st' = r2 :: r2 :: S := by
    have := H'.stk
    rw [hst] at this
    rw [this]
    show val 52 :: val 52 :: S = _
    rw [v2]
  subst e
  refine ⟨mem', hrun, H'.bytes, ?_, H'.out⟩
  intro i hi
  rw [← adr_lo A B i hi, H'.slots i (by omega), ← take_getD _ 25 i hi, hout]
  exact valR_out txL okL rcs I0 53 0 ini 1 i hi

theorem rcsFrom_two (r : Nat) (h : r + 2 ≤ 24) : rcsFrom r = rcW r :: rcW (r + 1) :: rcsFrom (r + 2) := by
  unfold rcsFrom
  rw [show 24 - r = (24 - (r + 2)) + 1 + 1 by omega, List.range_succ_eq_map, List.range_succ_eq_map]
  simp only [List.map_cons, List.map_map, List.cons_append, Nat.add_zero]
  refine congrArg _ (congrArg _ (congrArg (· ++ [0]) (List.map_congr_left fun i _ => ?_)))
  show rcW (r + (i + 1 + 1)) = rcW (r + 2 + i)
  rw [show r + (i + 1 + 1) = r + 2 + i by omega]

theorem rcsFrom_head (r : Nat) : ∃ c cs, rcsFrom r = c :: cs ∧ c < 2 ^ 256 ∧ (r < 24 → c ≠ 0) ∧ (r = 24 → c = 0 ∧ cs = []) := by
  by_cases h : r < 24
  · refine ⟨rcW r, ((List.range (24 - (r + 1))).map Nat.succ).map (fun i => rcW (r + i)) ++ [0], ?_, rcW_lt r, fun _ => ?_, fun e => absurd h (by omega)⟩
    · unfold rcsFrom
      rw [show 24 - r = (24 - (r + 1)) + 1 by omega, List.range_succ_eq_map]
      rfl
    · revert r; decide +kernel
  · refine ⟨0, [], ?_, by decide, fun h' => absurd h' h, fun _ => ⟨rfl, rfl⟩⟩
    unfold rcsFrom
    rw [show 24 - r = 0 by omega]; rfl

theorem WS_congr (rcs : Nat → Nat) (I J : Nat → Nat) (h : ∀ i, I i = J i) : ∀ r i, WS rcs I r i = WS rcs J r i := by
  have : I = J := funext h
  subst this; intros; rfl

theorem oW_congr (I J : Nat → Nat) (h : ∀ i, i < 25 → I i = J i) (rc j : Nat) (hj : j < 25) : oW I rc j = oW J rc j := by
  have hp : ∀ x m, x < 5 → m ≤ 4 → pcol I x m = pcol J x m := by
    intro x m hx
    induction m with
    | zero => intro _; exact h x (by omega)
    | succ m ih => intro hm; simp only [pcol]; rw [ih (by omega), h _ (by omega)]
  have hd : ∀ x, dW I x = dW J x := by
    intro x; unfold dW
    rw [hp _ 4 (Nat.mod_lt _ (by decide)) (Nat.le_refl _), hp _ 4 (Nat.mod_lt _ (by decide)) (Nat.le_refl _)]
  have hpi : ∀ j, piT.getD j 0 < 25 := by
    intro j
    by_cases hj : j < 25
    · revert j; decide
    · rw [getD_past _ _ (by simpa [piT] using hj)]; decide
  have hb : ∀ j, bW I j = bW J j := by intro j; unfold bW; rw [hd, h _ (hpi j)]
  have hc : ∀ j, chW I j = chW J j := by intro j; unfold chW; rw [hb, hb, hb]
  unfold oW; rw [hc, hc]

theorem codeAt_append (code : Nat → Nat) (pc : Nat) (a b : List Nat) (h : CodeAt code pc (a ++ b)) :
    CodeAt code pc a ∧ CodeAt code (pc + a.length) b := by
  constructor
  · intro i hi
    rw [h i (by simp; omega), List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_append_left hi]
  · intro i hi
    rw [Nat.add_assoc, h _ (by simp; omega), List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD,
      List.getElem?_append_right (by omega), Nat.add_sub_cancel_left]

theorem run_push2 (E : Env3) (pc a b : Nat) (ha : a < 256) (hb : b < 256) (hc : CodeAt E.toEnv.code pc [0x61, a, b])
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨pc, S, mem, rds⟩ buf ⟨pc + 3, (a * 256 + b) :: S, mem, rds⟩ buf := by
  have hv : a * 256 + b < 2 ^ 256 := by omega
  have e : asmX [.d (.op (.push 2 (a * 256 + b)))] = [0x61, a, b] := by
    simp only [asmX, List.flatMap_cons, List.flatMap_nil, encX, Deep.encD, enc, be, List.append_nil, List.map_cons,
      List.map_append, List.map_nil, u8, List.nil_append, List.cons_append]
    rw [show (a * 256 + b) / 256 = a by omega, show (a * 256 + b) % 256 = b by omega]
    simp [Nat.mod_eq_of_lt ha, Nat.mod_eq_of_lt hb]
  have := run_segX E [.d (.op (.push 2 (a * 256 + b)))] (by
      simp only [List.all_cons, List.all_nil, Bool.and_true, okX, Deep.okD, Inv.plainB, evm1B, Bool.and_eq_true,
        decide_eq_true_eq]
      omega) pc S mem rds buf
    ((a * 256 + b) :: S) mem (by rw [e]; exact hc) rfl
  rwa [e] at this

/-- The loop kernel. -/
theorem kernL (A B : Nat) (hAB : Apart A B) (P body : List Nat) (hP : checkP P = true) (hb : checkBody A B body = true)
    (E : Env3) (base : Nat) (hsz : base + P.length < 65536) (hc : CodeAt E.toEnv.code base (loopBytes P body base))
    (hjd : E.toEnv.jd (base + P.length) = true) : KernelRun E A B base (loopLen P body) := by
  intro S mem rds buf hmem
  unfold loopBytes at hc
  obtain ⟨c0, c1⟩ := codeAt_append _ _ _ _ hc
  obtain ⟨c2, c3⟩ := codeAt_append _ _ [0x5b] _ c1
  obtain ⟨c4, c5⟩ := codeAt_append _ _ _ _ c3
  obtain ⟨c6, c7⟩ := codeAt_append _ _ [0x61, _, _] _ c5
  generalize hh : base + P.length = head at *
  have b0 : E.toEnv.code head = 0x5b := c2 0 (by decide)
  have bj : E.toEnv.code (head + 1 + body.length + 3) = 0x57 := c7 0 (by decide)
  have bp : E.toEnv.code (head + 1 + body.length + 3 + 1) = 0x50 := c7 1 (by decide)
  let I0 : Nat → Nat := fun i => wordAt mem (A + 32 * i)
  -- one turn
  have turn : ∀ t, t < 12 → ∀ M, (∀ x, M x < 256) → (∀ i, i < 25 → wordAt M (A + 32 * i) = WS rcW I0 (2 * t) i) →
      ∃ M', Run E ⟨head, rcsFrom (2 * t) ++ S, M, rds⟩ buf
          (if t + 1 < 12 then ⟨head, rcsFrom (2 * (t + 1)) ++ S, M', rds⟩
            else ⟨head + 1 + body.length + 5, S, M', rds⟩) buf ∧
        (∀ x, M' x < 256) ∧ (∀ i, i < 25 → wordAt M' (A + 32 * i) = WS rcW I0 (2 * (t + 1)) i) ∧
        (∀ x, ¬ (A ≤ x ∧ x < A + 800) → ¬ (B ≤ x ∧ x < B + 800) → M' x = M x) := by
    intro t ht M hM hw
    obtain ⟨c, cs, hcs, hclt, hc1, hc2⟩ := rcsFrom_head (2 * t + 2)
    obtain ⟨M', r1, m1, m2, m3⟩ := body_run A B hAB body hb E (head + 1) c4 (rcW (2 * t)) (rcW (2 * t + 1)) c
      (rcW_lt _) (rcW_lt _) hclt (cs ++ S) M rds buf hM
    refine ⟨M', ?_, m1, ?_, m3⟩
    · rw [rcsFrom_two (2 * t) (by omega), hcs]
      have s0 := run_jumpdest E head (head + 1) rfl (rcW (2 * t) :: rcW (2 * t + 1) :: c :: (cs ++ S)) M rds buf b0
      have s2 := run_push2 E (head + 1 + body.length) (head / 256) (head % 256) (by omega) (Nat.mod_lt _ (by decide)) c6
        (c :: c :: (cs ++ S)) M' rds buf
      rw [show head / 256 * 256 + head % 256 = head by omega] at s2
      have s3 := run_trans s0 (run_trans r1 s2)
      by_cases hlast : t + 1 < 12
      · rw [if_pos hlast, show 2 * (t + 1) = 2 * t + 2 by omega, hcs]
        exact run_trans s3 (run_jumpi_yes E _ head c (c :: (cs ++ S)) M' rds buf bj (hc1 (by omega)) hjd)
      · rw [if_neg hlast]
        obtain ⟨z1, z2⟩ := hc2 (by omega)
        subst z1 z2
        refine run_trans s3 (run_trans (run_jumpi_no E _ _ rfl head 0 (0 :: ([] ++ S)) M' rds buf bj rfl) ?_)
        have hpop := run_segX E [.d (.op .pop)] (by decide) (head + 1 + body.length + 3 + 1) (0 :: ([] ++ S)) M' rds buf
          S M' (by intro i hi; have : i = 0 := by simpa [asmX, encX, Deep.encD, enc] using hi
                   subst this; exact bp) rfl
        exact hpop
    · intro i hi
      rw [m2 i hi, show 2 * (t + 1) = 2 * t + 1 + 1 by omega]
      show _ = oW (oW (WS rcW I0 (2 * t)) (rcW (2 * t))) (rcW (2 * t + 1)) i
      exact oW_congr _ _ (fun j hj => oW_congr _ _ hw _ j hj) _ i hi
  -- all the turns
  have loop : ∀ n t M, t + n = 12 → 0 < n → (∀ x, M x < 256) →
      (∀ i, i < 25 → wordAt M (A + 32 * i) = WS rcW I0 (2 * t) i) →
      ∃ M', Run E ⟨head, rcsFrom (2 * t) ++ S, M, rds⟩ buf ⟨head + 1 + body.length + 5, S, M', rds⟩ buf ∧
        (∀ x, M' x < 256) ∧ (∀ i, i < 25 → wordAt M' (A + 32 * i) = WS rcW I0 24 i) ∧
        (∀ x, ¬ (A ≤ x ∧ x < A + 800) → ¬ (B ≤ x ∧ x < B + 800) → M' x = M x) := by
    intro n
    induction n with
    | zero => intro t M _ h; omega
    | succ n ih =>
      intro t M htn _ hM hw
      obtain ⟨M1, r1, a1, a2, a3⟩ := turn t (by omega) M hM hw
      by_cases hlast : t + 1 < 12
      · rw [if_pos hlast] at r1
        obtain ⟨M2, r2, b1, b2, b3⟩ := ih (t + 1) M1 (by omega) (by omega) a1 a2
        exact ⟨M2, run_trans r1 r2, b1, b2, fun x h1 h2 => (b3 x h1 h2).trans (a3 x h1 h2)⟩
      · rw [if_neg hlast] at r1
        exact ⟨M1, r1, a1, by rw [show 24 = 2 * (t + 1) by omega]; exact a2, a3⟩
  simp only [checkP, Bool.and_eq_true] at hP
  have hPe := eqL_eq _ _ hP.2
  have p0 := run_segX E prefOps hP.1 base S mem rds buf (rcsFrom 0 ++ S) mem (by rw [hPe]; exact c0) (by
    show runX _ (pushOps _) (.running ⟨0 :: S, mem⟩) = _
    rw [runX_pushes, ← pref_vals, List.append_assoc]; rfl)
  rw [hPe, hh] at p0
  obtain ⟨M', r, a1, a2, a3⟩ := loop 12 0 mem rfl (by decide) hmem (fun i _ => rfl)
  refine ⟨M', ?_, a1, ?_, a3⟩
  · have := run_trans p0 r
    rw [show base + loopLen P body = head + 1 + body.length + 5 by unfold loopLen; omega]
    exact this
  · intro i hi k hk
    rw [a2 i hi]
    exact WS_keccak I0 (fun i => word_lt mem hmem _) k hk i hi

end X4

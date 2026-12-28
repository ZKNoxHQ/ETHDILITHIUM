/- SPDX-License-Identifier: MIT
   The instructions of the hint decoder of DFQ87X2, runtime [12514, 15507),
   and the tools to run them in the pc-based model.

   The section is levels/hint4487.py::hint_code(12514, 87) (checked by
   tools/l5i_gen.py). Calldata of 115 bytes: 75 index bytes at 32 and eight
   running counts at 107. Layout:
     12514  JUMPDEST, the header (counts and unused index bytes, header(87)),
            JUMPI to the rejection 15498;
     12595  the test of the counts against 0x60..60: JUMPI to the wide path 14977;
     12610  8 D, PUSH32 KH;
     12646 + 291 i  (i < 8) the short row i: the order test of the word at the
            count (shortRows87), JUMPI to the rejection, a computed jump
            (PUSH2 t_i, SUB, JUMP) into the inline table of 31 steps
            (shortMask87, 8 bytes per step, DUP6), the JUMPDEST t_i = 12933 + 291 i,
            MSIZE MSTORE POP;
     14974  MSIZE PUSH0 RETURN;
     14977  the wide path: for each row a call of the row subroutine through
            `long` 15416 (the chunk loop of hint_rows.wide_rows), returns at
            15000 + 18 i, then MSIZE PUSH0 RETURN at 15130;
     15133  the row subroutine (order test, computed jump into the shared table
            15165 .. 15413, SWAP2 JUMP);
     15416 .. 15497  long / again / chunk / head / short;
     15498  the rejection (the word 1).
   The wide part is the one of DFQ44X2 (L5e/Hint44Frame) at other addresses.
   `pieces87` lists the instructions in address order, cut at every jump, jump
   destination and return; `hint87_code` checks in the kernel that they
   assemble to kern87B.drop 1512 (L5g/Fwd87Data, checked against the artifact
   by tools/l5g_gen.py). -/
import L5i.Hint87Data
import L5e.Hint44Spec
import L5g.Raw87

set_option autoImplicit false

namespace MLDSA.KS.L5i
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q
open MLDSA.KS.Dec (bt rejectOps)
open MLDSA.KS.Inv (eqNL eqNL_eq)
open MLDSA.KS.Hint (alen pieceFrom piece_code asmN_len chainB chainB_len chain_run chainAcc chainAll blkOps
  gE rej_run grow32 KH)

/-! Instructions. -/

/-- The order test of the short rows (stack 8n, 0, w, K, ...), with the rejection at 15498. -/
def ordI : List Op :=
  [.dup 3, .dup 1, .push 1 8, .shr, .dup 2, .dup 2, .sub, .dup 7, .add, .xor, .xor, .dup 5, .and, .dup 2,
   .push 2 256, .sub, .shl, .push 2 15498]

/-- The order test of the row subroutine (stack 8n, acc, w, ret, K, ...), with the rejection at 15498. -/
def ordW : List Op :=
  [.dup 3, .dup 1, .push 1 8, .shr, .dup 2, .dup 2, .sub, .dup 8, .add, .xor, .xor, .dup 6, .and, .dup 2,
   .push 2 256, .sub, .shl, .push 2 15498]

/-- header(87): verity/generated/hintHeader87.hex, then PUSH2 15498. -/
def hdOps : List Op :=
  [.push 1 1, .push 1 0x6b, .cdl, .push 1 0xc0, .shr, .dup 1, .push 1 8, .shr, .dup 2, .sub, .dup 2, .push 1 0x1f,
   .other 0x1a, .dup 2, .dup 4, .or, .push 8 0x8080808080808080, .and, .push 1 0x4b, .dup 3, .other 0x11, .or,
   .swap 1, .push 1 3, .shl, .push 1 0x20, .cdl, .dup 2, .shl, .push 1 0x40, .cdl, .push 2 0x100, .dup 4, .sub,
   .push 1 0xff, .dup 5, .other 0x11, .mul, .shl, .or, .swap 1, .push 2 0x258, .sub, .push 0 0, .other 0x19,
   .swap 1, .shl, .other 0x19, .push 1 0x4b, .cdl, .and, .or, .or, .push 2 15498]

def splitOps : List Op := [.dup 1, .push 8 0x6060606060606060, .and, .push 2 14977]

def inPre : List Op := [.push 1 3, .shl, .push 32 KH]

/-- Row i of shortRows87.hex, then PUSH2 15498. -/
def inA (i : Nat) : List Op :=
  [.dup 3, .push 1 (24 + i), .other 0x1a, .cdl, .push 0 0, .dup 4, .push 1 (24 + i), .other 0x1a] ++ ordI

/-- The target of the computed jump of short row i. -/
def tgt (i : Nat) : Nat := 12933 + 291 * i

def inB (i : Nat) : List Op := [.push 2 (tgt i), .sub]

/-- One step of the inline tables: acc |= 1 << byte k of w (DUP6 reaches the 1). -/
def blk6 (k : Nat) : List Op := [.dup 6, .dup 3, .push 1 k, .other 0x1a, .shl, .or]

/-- The inline table shortMask87.hex. -/
def chain6 : List Op := (List.range 31).flatMap (fun k => .other 0x5b :: blk6 (k + 1))

def inStore : List Op := [.other 0x59, .mstore, .pop]

def storeOps : List Op := [.pop, .other 0x59, .mstore]

def endOps : List Op := [.other 0x59, .push 0 0]

def widePre : List Op := [.push 2 15416, .push 1 255, .other 0x36, .other 0x19, .other 0x04]

def wideA (i : Nat) : List Op :=
  [.push 2 (15000 + 18 * i), .dup 4, .push 1 (24 + i), .other 0x1a, .push 0 0, .dup 7, .push 1 (24 + i),
   .other 0x1a, .dup 6]

def chunkA : List Op := [.cdl, .swap 2] ++ ordW

def chunkB : List Op := [.push 2 15413, .sub]

def subT : List Op := [.push 1 32, .dup 4, .other 0x10, .push 2 15488]

def bigA1 : List Op := [.dup 9, .swap 3]

def bigA2 : List Op := [.swap 1, .swap 2, .dup 6, .push 2 15442, .push 1 248, .push 0 0, .dup 7, .push 2 15133]

def bigB1 : List Op :=
  [.pop, .swap 1, .pop, .or, .swap 2, .push 1 30, .swap 1, .sub, .swap 1, .push 1 30, .swap 1, .sub,
   .push 1 0x1f, .dup 2, .other 0x11, .push 2 15427]

def bigB2 : List Op := [.dup 6, .push 2 15479, .dup 3, .push 1 3, .shl, .push 0 0, .dup 6, .push 2 15133]

def bigC : List Op := [.pop, .swap 3, .pop, .pop, .pop, .or, .swap 2]

def smallA : List Op := [.swap 2, .push 1 3, .shl, .swap 2, .push 2 15133]

def JD : List Op := [.other 0x5b]
def JI : List Op := [.other 0x57]
def JP : List Op := [.other 0x56]

/-- The decoder in address order, from 12514. -/
def pieces87 : List (List Op) :=
  [JD, hdOps, JI, splitOps, JI, inPre] ++
  (List.range 8).flatMap (fun i => [inA i, JI, inB i, JP, chain6, JD, inStore]) ++
  [endOps, [.ret], JD, widePre] ++
  (List.range 8).flatMap (fun i => [wideA i, JP, JD, storeOps]) ++
  [endOps, [.ret], JD, chunkA, JI, chunkB, JP, chainAll, JD, [.swap 2], JP,
   JD, subT, JI, bigA1, JD, bigA2, JP, JD, bigB1, JI, bigB2, JP, JD, bigC, JP, JD, smallA, JP,
   JD, rejectOps, [.ret]]

set_option maxRecDepth 200000 in
/-- The instructions assemble to the bytes of the runtime [12514, 15507). -/
theorem hint87_code : eqNL (Hint.asmN pieces87.flatten) (L5g.kern87B.drop 1512) = true := by decide +kernel

set_option maxRecDepth 200000 in
/-- Every destination is a JUMPDEST byte of the decoder. -/
theorem dests_jd : ∀ p, p ∈ hint87Dests → (Hint.asmN pieces87.flatten).getD (p - 12514) 0 = 0x5b := by
  decide +kernel

/-- The bytes of the decoder at 12514 and its jump destinations. -/
structure HintCode87 (E : Env3) : Prop where
  code : CodeAt E.toEnv.code 12514 (Hint.asmN pieces87.flatten)
  dest : ∀ p, p ∈ hint87Dests → E.toEnv.jd p = true

theorem hintCode87_of (E : Env3) (K : L5g.Kern87 E.toEnv) (hd : ∀ p, p ∈ hint87Dests → E.toEnv.jd p = true) :
    HintCode87 E := by
  refine ⟨?_, hd⟩
  have := L5e.codeAt_dropTake E.toEnv.code 11002 _ K.kernB 1512 2993
  rw [List.take_of_length_le (by rw [List.length_drop, L5g.kern87B_ok.1]; decide), show 11002 + 1512 = 12514 from rfl] at this
  rw [eqNL_eq _ _ hint87_code]
  exact this

abbrev At87 (x : Nat) (P : List Op) : Prop := pieceFrom 12514 pieces87 x = some P

theorem seg87 (E : Env3) (H : HintCode87 E) (x : Nat) (P : List Op) (hp : At87 x P)
    (hP : seg3OK P = true) (n : Nat) (hn : alen P = n)
    (st : List Nat) (mem : Nat → Nat) (rds m : Nat) (st' : List Nat) (mem' : Nat → Nat) (m' : Nat)
    (h : run1 E P (.running ⟨st, mem⟩, m) = (.running ⟨st', mem'⟩, m')) :
    Reach3 E (.run ⟨x, st, mem, rds⟩, m) (.run ⟨x + n, st', mem', rds⟩, m') := by
  have hc := piece_code E.toEnv.code 0 pieces87 12514 x P hp (by rw [Nat.zero_add]; exact H.code)
  rw [Nat.zero_add] at hc
  have r := reach3_seg E P (seg3OK_sound P hP) x st mem rds m st' mem' m' hc h
  have l : (assemble P).length = n := by
    rw [← hn, ← asmN_len]; simp [Hint.asmN]
  rw [l] at r
  exact r

theorem codeOf87 (E : Env3) (H : HintCode87 E) (x : Nat) (P : List Op) (hp : At87 x P) :
    CodeAt E.toEnv.code x (Hint.asmN P) := by
  have hc := piece_code E.toEnv.code 0 pieces87 12514 x P hp (by rw [Nat.zero_add]; exact H.code)
  rw [Nat.zero_add] at hc
  exact hc

theorem byte87 (E : Env3) (H : HintCode87 E) (x : Nat) (op : Op) (b : Nat) (hp : At87 x [op])
    (hb : Hint.asmN [op] = [b]) : E.toEnv.code x = b := by
  have hc := codeOf87 E H x [op] hp
  rw [hb] at hc
  exact Q.codeAt_head _ _ _ _ hc

theorem jd87 (E : Env3) (H : HintCode87 E) (x : Nat) (hp : At87 x JD) : E.toEnv.code x = 0x5b :=
  byte87 E H x _ 0x5b hp rfl

theorem ji87 (E : Env3) (H : HintCode87 E) (x : Nat) (hp : At87 x JI) : E.toEnv.code x = 0x57 :=
  byte87 E H x _ 0x57 hp rfl

theorem jp87 (E : Env3) (H : HintCode87 E) (x : Nat) (hp : At87 x JP) : E.toEnv.code x = 0x56 :=
  byte87 E H x _ 0x56 hp rfl

/-! Runs of the pieces. -/

/-- The constant computed by PUSH1 0xff, CALLDATASIZE, NOT, DIV. -/
def kOf (E : Env3) : Nat := if 255 = 0 then 0 else (2^256 - 1 - E.cdsize) / 255

theorem kOf_eq (E : Env3) (h : E.cdsize = 115) : kOf E = KH := by
  unfold kOf; rw [h]; rfl

/-- The eight counts as one number. -/
def Cw87 (cd : Nat → UInt8) : Nat := wshr 192 (cdword cd 107)

/-- The word tested by the first JUMPI of the decoder. -/
def F87 (cd : Nat → UInt8) : Nat :=
  wor (wor (wand (cdword cd 75) (2^256 - 1 - wshl (wsub 600 (wshl 3 (bt 31 (Cw87 cd)))) (2^256 - 1 - 0)))
      (wor (wshl (wmul (if 255 < wshl 3 (bt 31 (Cw87 cd)) then 1 else 0) (wsub (wshl 3 (bt 31 (Cw87 cd))) 256))
          (cdword cd 64))
        (wshl (wshl 3 (bt 31 (Cw87 cd))) (cdword cd 32))))
    (wor (if 75 < bt 31 (Cw87 cd) then 1 else 0)
      (wand 0x8080808080808080 (wor (Cw87 cd) (Hint.Dw (Cw87 cd)))))

theorem hd_run (E : Env3) (S : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E hdOps (.running ⟨S, mem⟩, m) =
      (.running ⟨15498 :: F87 E.toEnv.cd :: Hint.Dw (Cw87 E.toEnv.cd) :: Cw87 E.toEnv.cd :: 1 :: S, mem⟩, m) := rfl

theorem split_run (E : Env3) (D : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E splitOps (.running ⟨D :: T, mem⟩, m) =
      (.running ⟨14977 :: wand 0x6060606060606060 D :: D :: T, mem⟩, m) := rfl

theorem inPre_run (E : Env3) (D : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E inPre (.running ⟨D :: T, mem⟩, m) = (.running ⟨KH :: wshl 3 D :: T, mem⟩, m) := rfl

theorem inA_run (E : Env3) (i K D8 C one : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E (inA i) (.running ⟨K :: D8 :: C :: one :: T, mem⟩, m) =
      (.running ⟨15498 :: gE K (cdword E.toEnv.cd (bt (24 + i) C)) (bt (24 + i) D8) :: bt (24 + i) D8 :: 0 ::
        cdword E.toEnv.cd (bt (24 + i) C) :: K :: D8 :: C :: one :: T, mem⟩, m) := rfl

theorem inB_run (E : Env3) (i s : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E (inB i) (.running ⟨s :: T, mem⟩, m) = (.running ⟨wsub (tgt i) s :: T, mem⟩, m) := rfl

theorem inStore_run (E : Env3) (acc w : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E inStore (.running ⟨acc :: w :: T, mem⟩, m) = (.running ⟨T, mstore mem m acc⟩, grow m m 32) := rfl

theorem store_run (E : Env3) (x acc : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E storeOps (.running ⟨x :: acc :: T, mem⟩, m) = (.running ⟨T, mstore mem m acc⟩, grow m m 32) := rfl

theorem end_run (E : Env3) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E endOps (.running ⟨T, mem⟩, m) = (.running ⟨0 :: m :: T, mem⟩, m) := rfl

theorem widePre_run (E : Env3) (D : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E widePre (.running ⟨D :: T, mem⟩, m) = (.running ⟨kOf E :: 15416 :: D :: T, mem⟩, m) := rfl

theorem wideA_run (E : Env3) (i K sb D C one : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E (wideA i) (.running ⟨K :: sb :: D :: C :: one :: T, mem⟩, m) =
      (.running ⟨sb :: bt (24 + i) C :: 0 :: bt (24 + i) D :: (15000 + 18 * i) :: K :: sb :: D :: C :: one :: T,
        mem⟩, m) := rfl

theorem subT_run (E : Env3) (c z d : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E subT (.running ⟨c :: z :: d :: T, mem⟩, m) =
      (.running ⟨15488 :: (if d < 32 then 1 else 0) :: c :: z :: d :: T, mem⟩, m) := rfl

theorem smallA_run (E : Env3) (c z d : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E smallA (.running ⟨c :: z :: d :: T, mem⟩, m) = (.running ⟨15133 :: c :: z :: wshl 3 d :: T, mem⟩, m) := rfl

theorem chunkA_run (E : Env3) (off acc s r K a5 a6 a7 : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E chunkA (.running ⟨off :: acc :: s :: r :: K :: a5 :: a6 :: a7 :: T, mem⟩, m) =
      (.running ⟨15498 :: gE K (cdword E.toEnv.cd off) s :: s :: acc :: cdword E.toEnv.cd off :: r :: K :: a5 ::
        a6 :: a7 :: T, mem⟩, m) := rfl

theorem chunkB_run (E : Env3) (s : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E chunkB (.running ⟨s :: T, mem⟩, m) = (.running ⟨wsub 15413 s :: T, mem⟩, m) := rfl

theorem bigA1_run (E : Env3) (c z d R K sb D C one : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E bigA1 (.running ⟨c :: z :: d :: R :: K :: sb :: D :: C :: one :: T, mem⟩, m) =
      (.running ⟨d :: c :: z :: one :: R :: K :: sb :: D :: C :: one :: T, mem⟩, m) := rfl

theorem bigA2_run (E : Env3) (d c acc one R K : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E bigA2 (.running ⟨d :: c :: acc :: one :: R :: K :: T, mem⟩, m) =
      (.running ⟨15133 :: c :: 0 :: 248 :: 15442 :: K :: acc :: d :: c :: one :: R :: K :: T, mem⟩, m) := rfl

theorem bigB1_run (E : Env3) (w1 a1 K acc d c one R : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E bigB1 (.running ⟨w1 :: a1 :: K :: acc :: d :: c :: one :: R :: T, mem⟩, m) =
      (.running ⟨15427 :: (if 31 < wsub d 30 then 1 else 0) :: wsub d 30 :: wsub c 30 :: wor a1 acc :: one :: R :: T,
        mem⟩, m) := rfl

theorem bigB2_run (E : Env3) (d c acc one R K : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E bigB2 (.running ⟨d :: c :: acc :: one :: R :: K :: T, mem⟩, m) =
      (.running ⟨15133 :: c :: 0 :: wshl 3 d :: 15479 :: K :: d :: c :: acc :: one :: R :: K :: T, mem⟩, m) := rfl

theorem bigC_run (E : Env3) (w2 a2 K d c a1 one R : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E bigC (.running ⟨w2 :: a2 :: K :: d :: c :: a1 :: one :: R :: T, mem⟩, m) =
      (.running ⟨R :: one :: wor a2 a1 :: T, mem⟩, m) := rfl

theorem swap2_run (E : Env3) (a b c : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E [.swap 2] (.running ⟨a :: b :: c :: T, mem⟩, m) = (.running ⟨c :: b :: a :: T, mem⟩, m) := rfl

/-! The shared chain of one-hot ORs (DUP8) and the rejection. -/

theorem p_chain : At87 15165 chainAll ∧ At87 15413 JD ∧ At87 15414 [.swap 2] ∧ At87 15415 JP := by
  refine ⟨?_, ?_, ?_, ?_⟩ <;> decide +kernel

theorem chain_dests : ∀ n, n ≤ 31 → (15413 - 8 * n) ∈ hint87Dests := by decide

theorem wsub_ce (n : Nat) (hn : n ≤ 31) : wsub 15413 (8 * n) = 15413 - 8 * n := by
  show (15413 + (2^256 - (8 * n) % 2^256)) % 2^256 = _
  omega

/-- From the jump into the shared chain to the return address r. -/
theorem into_chain (E : Env3) (H : HintCode87 E) (pj : Nat)
    (hj : E.toEnv.code pj = 0x56) (n acc w r K a5 a6 a7 : Nat) (T : List Nat) (mem : Nat → Nat) (rds m : Nat)
    (hn : n ≤ 31) (hr : E.toEnv.jd r = true) :
    Reach3 E (.run ⟨pj, wsub 15413 (8 * n) :: acc :: w :: r :: K :: a5 :: a6 :: a7 :: 1 :: T, mem, rds⟩, m)
      (.run ⟨r, w :: chainAcc w acc n :: K :: a5 :: a6 :: a7 :: 1 :: T, mem, rds⟩, m) := by
  rw [wsub_ce n hn]
  obtain ⟨c0, c1, c2, c3⟩ := p_chain
  have s1 := reach3_step (st3_jump E pj (15413 - 8 * n) (acc :: w :: r :: K :: a5 :: a6 :: a7 :: 1 :: T)
    mem rds m hj (H.dest _ (chain_dests n hn)))
  have hB : CodeAt E.toEnv.code 15165 chainB := codeOf87 E H 15165 chainAll c0
  have s2 := chain_run E 15165 hB w r K a5 a6 a7 T mem rds m n acc hn
  rw [show 15165 + (248 - 8 * n) = 15413 - 8 * n by omega] at s2
  have s3 := reach3_step (st3_jumpdest E (15165 + 248) (chainAcc w acc n :: w :: r :: K :: a5 :: a6 :: a7 :: 1 :: T)
    mem rds m (jd87 E H 15413 c1))
  have s4 := seg87 E H 15414 [.swap 2] c2 (by decide) 1 rfl _ mem rds m _ _ m
    (swap2_run E (chainAcc w acc n) w r (K :: a5 :: a6 :: a7 :: 1 :: T) mem m)
  have s5 := reach3_step (st3_jump E 15415 r (w :: chainAcc w acc n :: K :: a5 :: a6 :: a7 :: 1 :: T)
    mem rds m (jp87 E H 15415 c3) hr)
  exact reach3_trans s1 (reach3_trans s2 (reach3_trans s3 (reach3_trans s4 s5)))

theorem p_rej : At87 15498 JD ∧ At87 15499 rejectOps ∧ At87 15506 [.ret] := by
  refine ⟨?_, ?_, ?_⟩ <;> decide +kernel

/-- The rejection: the 32-byte word 1. -/
theorem reject_ret (E : Env3) (H : HintCode87 E) (st : List Nat) (mem : Nat → Nat) (rds m : Nat) :
    ∃ m', Reach3 E (.run ⟨15498, st, mem, rds⟩, m) (.ret (wordBytes 1), m') := by
  obtain ⟨c1, c2, c3⟩ := p_rej
  have s1 := reach3_step (st3_jumpdest E 15498 st mem rds m (jd87 E H 15498 c1))
  have s2 := seg87 E H 15499 rejectOps c2 (by decide) 7 rfl st mem rds m _ _ _ (rej_run E st mem m)
  have s3 := reach3_step (st3_return E 15506 0 32 st (mstore mem 0 1) rds (grow m 0 32)
    (byte87 E H 15506 _ 0xf3 c3 rfl))
  rw [Dec.reject_bytes] at s3
  exact ⟨_, reach3_trans s1 (reach3_trans s2 s3)⟩

end MLDSA.KS.L5i

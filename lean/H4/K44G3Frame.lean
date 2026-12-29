/- SPDX-License-Identifier: MIT
   Derived from L16k/HFrame.lean, with the addresses moved by 91.
   The instructions of the hint decoder of DFS44G3H and their runs. -/
import L5e.Hint44Kernel
set_option autoImplicit false

namespace MLDSA.KS.H4.K44G3
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q
open MLDSA.KS.Dec (bt rejectOps)
open MLDSA.KS.Inv (eqNL eqNL_eq)
open MLDSA.KS.Hint (alen pieceFrom piece_code asmN_len chainB chainB_len chain_run chainAcc chainAll blkOps
  chkOps gE rej_run grow32)
open MLDSA.KS.L5e (cnt44 cnt44_lt CountsOK44 PadOK44 dlt44 cw44_eq bt28 bytes4 bt4_of cases4 cw44_bytes dlt44_all dw44_expand dlt44_le dw44_bytes dw44_8_bytes mask_zero4 m80_bits4 m80_only4 m20_bits4 m20_only4 m40_bits4 m40_only4 or_bit7' expand4 digits4 f1_zero44 and_or_split split44_ok shl3_eq pad_shl pad_lo44 pad_mid44 pad_hi44 head44_ok Cw44 F44 kOf44 kOf44_eq rowA44 RowOK44 rowMask44 HintAcc44 HintOut44 maskMem44 maskMem44_word rowA44_eq)

/-! Instructions. -/

/-- The order test of one word, with the rejection at 19131. -/
def ordChk44 : List Op :=
  [.dup 3, .dup 1, .push 1 8, .shr, .dup 2, .dup 2, .sub, .dup 8, .add, .xor, .xor, .dup 6, .and, .dup 2,
   .push 2 256, .sub, .shl, .push 2 19131]

def head44 : List Op :=
  [.push 1 1, .push 1 0x70, .cdl, .push 1 0xe0, .shr, .dup 1, .push 1 8, .shr, .dup 2, .sub, .dup 2, .push 1 0x1f,
   .other 0x1a, .dup 2, .dup 4, .or, .push 4 0x80808080, .and, .push 1 0x50, .dup 3, .other 0x11, .or, .swap 1,
   .push 1 3, .shl, .push 1 0x20, .cdl, .dup 2, .shl, .push 1 0x40, .cdl, .push 2 0x100, .dup 4, .sub, .push 1 0xff,
   .dup 5, .other 0x11, .mul, .shl, .or, .swap 1, .push 2 0x280, .sub, .push 0 0, .other 0x19, .swap 1, .shl,
   .other 0x19, .push 1 0x50, .cdl, .and, .or, .or, .push 2 19131]

def split44 : List Op := [.dup 1, .push 4 0x60606060, .and, .push 2 18682]

def fastPre44 : List Op := [.push 1 3, .shl, .push 2 19046, .push 1 255, .other 0x36, .other 0x19, .other 0x04]

def fastA44 (i : Nat) : List Op :=
  [.push 2 (18543 + 44 * i), .dup 5, .push 1 (28 + i), .other 0x1a, .cdl, .push 0 0, .dup 6, .push 1 (28 + i),
   .other 0x1a] ++ ordChk44

def fastB44 : List Op := [.dup 6, .sub]

def storeOps44 : List Op := [.pop, .other 0x59, .mstore]

def endOps44 : List Op := [.other 0x59, .push 0 0]

def slowPre44 : List Op := [.push 2 19049, .push 1 255, .other 0x36, .other 0x19, .other 0x04]

def slowA44 (i : Nat) : List Op :=
  [.push 2 (18705 + 18 * i), .dup 4, .push 1 (28 + i), .other 0x1a, .push 0 0, .dup 7, .push 1 (28 + i),
   .other 0x1a, .dup 6]

def chunkA44 : List Op := [.cdl, .swap 2] ++ ordChk44

def chunkB44 : List Op := [.push 2 19046, .sub]

def subT44 : List Op := [.push 1 32, .dup 4, .other 0x10, .push 2 19121]

def bigA1 : List Op := [.dup 9, .swap 3]

def bigA2 : List Op := [.swap 1, .swap 2, .dup 6, .push 2 19075, .push 1 248, .push 0 0, .dup 7, .push 2 18766]

def bigB1 : List Op :=
  [.pop, .swap 1, .pop, .or, .swap 2, .push 1 30, .swap 1, .sub, .swap 1, .push 1 30, .swap 1, .sub,
   .push 1 0x1f, .dup 2, .other 0x11, .push 2 19060]

def bigB2 : List Op := [.dup 6, .push 2 19112, .dup 3, .push 1 3, .shl, .push 0 0, .dup 6, .push 2 18766]

def bigC44 : List Op := [.pop, .swap 3, .pop, .pop, .pop, .or, .swap 2]

def smallA44 : List Op := [.swap 2, .push 1 3, .shl, .swap 2, .push 2 18766]

def JD : List Op := [.other 0x5b]
def JI : List Op := [.other 0x57]
def JP : List Op := [.other 0x56]

/-- The decoder in address order, from 18404. -/
def pieces44 : List (List Op) :=
  [JD, head44, JI, split44, JI, fastPre44] ++
  (List.range 4).flatMap (fun i => [fastA44 i, JI, fastB44, JP, JD, storeOps44]) ++
  [endOps44, [.ret], JD, slowPre44] ++
  (List.range 4).flatMap (fun i => [slowA44 i, JP, JD, storeOps44]) ++
  [endOps44, [.ret], JD, chunkA44, JI, chunkB44, JP, chainAll, JD, [.swap 2], JP,
   JD, subT44, JI, bigA1, JD, bigA2, JP, JD, bigB1, JI, bigB2, JP, JD, bigC44, JP, JD, smallA44, JP,
   JD, rejectOps, [.ret]]

/-- The jump destinations of the decoder. -/
def hint44Dests : List Nat :=
  [18404, 18682, 18766, 19046, 19049, 19060, 19075, 19112, 19121, 19131] ++ (List.range 4).map (fun i => 18543 + 44 * i) ++
  (List.range 4).map (fun i => 18705 + 18 * i) ++ (List.range 32).map (fun n => 19046 - 8 * n)

/-- The bytes of the decoder at 18404 and its jump destinations (from the deployed runtime: H4/Rt44G3.lean). -/
structure HintCode44 (E : Env3) : Prop where
  code : CodeAt E.toEnv.code 18404 (Hint.asmN pieces44.flatten)
  dest : ∀ p, p ∈ hint44Dests → E.toEnv.jd p = true

abbrev At44 (x : Nat) (P : List Op) : Prop := pieceFrom 18404 pieces44 x = some P

theorem seg44 (E : Env3) (H : HintCode44 E) (x : Nat) (P : List Op) (hp : At44 x P)
    (hP : seg3OK P = true) (n : Nat) (hn : alen P = n)
    (st : List Nat) (mem : Nat → Nat) (rds m : Nat) (st' : List Nat) (mem' : Nat → Nat) (m' : Nat)
    (h : run1 E P (.running ⟨st, mem⟩, m) = (.running ⟨st', mem'⟩, m')) :
    Reach3 E (.run ⟨x, st, mem, rds⟩, m) (.run ⟨x + n, st', mem', rds⟩, m') := by
  have hc := piece_code E.toEnv.code 0 pieces44 18404 x P hp (by rw [Nat.zero_add]; exact H.code)
  rw [Nat.zero_add] at hc
  have r := reach3_seg E P (seg3OK_sound P hP) x st mem rds m st' mem' m' hc h
  have l : (assemble P).length = n := by
    rw [← hn, ← asmN_len]; simp [Hint.asmN]
  rw [l] at r
  exact r

theorem byte44 (E : Env3) (H : HintCode44 E) (x : Nat) (op : Op) (b : Nat) (hp : At44 x [op])
    (hb : Hint.asmN [op] = [b]) : E.toEnv.code x = b := by
  have hc := piece_code E.toEnv.code 0 pieces44 18404 x [op] hp (by rw [Nat.zero_add]; exact H.code)
  rw [Nat.zero_add, hb] at hc
  exact Q.codeAt_head _ _ _ _ hc

theorem jd44 (E : Env3) (H : HintCode44 E) (x : Nat) (hp : At44 x JD) : E.toEnv.code x = 0x5b :=
  byte44 E H x _ 0x5b hp rfl

theorem ji44 (E : Env3) (H : HintCode44 E) (x : Nat) (hp : At44 x JI) : E.toEnv.code x = 0x57 :=
  byte44 E H x _ 0x57 hp rfl

theorem jp44 (E : Env3) (H : HintCode44 E) (x : Nat) (hp : At44 x JP) : E.toEnv.code x = 0x56 :=
  byte44 E H x _ 0x56 hp rfl

/-! Runs of the pieces. -/





theorem head44_run (E : Env3) (S : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E head44 (.running ⟨S, mem⟩, m) =
      (.running ⟨19131 :: F44 E.toEnv.cd :: Hint.Dw (Cw44 E.toEnv.cd) :: Cw44 E.toEnv.cd :: 1 :: S, mem⟩, m) := rfl

theorem split44_run (E : Env3) (D : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E split44 (.running ⟨D :: T, mem⟩, m) = (.running ⟨18682 :: wand 0x60606060 D :: D :: T, mem⟩, m) := rfl

theorem fastPre44_run (E : Env3) (D : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E fastPre44 (.running ⟨D :: T, mem⟩, m) = (.running ⟨kOf44 E :: 19046 :: wshl 3 D :: T, mem⟩, m) := rfl

theorem fastA44_run (E : Env3) (i K ce D8 C one : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E (fastA44 i) (.running ⟨K :: ce :: D8 :: C :: one :: T, mem⟩, m) =
      (.running ⟨19131 :: gE K (cdword E.toEnv.cd (bt (28 + i) C)) (bt (28 + i) D8) :: bt (28 + i) D8 :: 0 ::
        cdword E.toEnv.cd (bt (28 + i) C) :: (18543 + 44 * i) :: K :: ce :: D8 :: C :: one :: T, mem⟩, m) := rfl

theorem fastB44_run (E : Env3) (s acc w r K ce : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E fastB44 (.running ⟨s :: acc :: w :: r :: K :: ce :: T, mem⟩, m) =
      (.running ⟨wsub ce s :: acc :: w :: r :: K :: ce :: T, mem⟩, m) := rfl

theorem store44_run (E : Env3) (x acc : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E storeOps44 (.running ⟨x :: acc :: T, mem⟩, m) = (.running ⟨T, mstore mem m acc⟩, grow m m 32) := rfl

theorem end44_run (E : Env3) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E endOps44 (.running ⟨T, mem⟩, m) = (.running ⟨0 :: m :: T, mem⟩, m) := rfl

theorem slowPre44_run (E : Env3) (D : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E slowPre44 (.running ⟨D :: T, mem⟩, m) = (.running ⟨kOf44 E :: 19049 :: D :: T, mem⟩, m) := rfl

theorem slowA44_run (E : Env3) (i K sb D C one : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E (slowA44 i) (.running ⟨K :: sb :: D :: C :: one :: T, mem⟩, m) =
      (.running ⟨sb :: bt (28 + i) C :: 0 :: bt (28 + i) D :: (18705 + 18 * i) :: K :: sb :: D :: C :: one :: T,
        mem⟩, m) := rfl

theorem subT44_run (E : Env3) (c z d : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E subT44 (.running ⟨c :: z :: d :: T, mem⟩, m) =
      (.running ⟨19121 :: (if d < 32 then 1 else 0) :: c :: z :: d :: T, mem⟩, m) := rfl

theorem smallA44_run (E : Env3) (c z d : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E smallA44 (.running ⟨c :: z :: d :: T, mem⟩, m) = (.running ⟨18766 :: c :: z :: wshl 3 d :: T, mem⟩, m) := rfl

theorem chunkA44_run (E : Env3) (off acc s r K a5 a6 a7 : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E chunkA44 (.running ⟨off :: acc :: s :: r :: K :: a5 :: a6 :: a7 :: T, mem⟩, m) =
      (.running ⟨19131 :: gE K (cdword E.toEnv.cd off) s :: s :: acc :: cdword E.toEnv.cd off :: r :: K :: a5 ::
        a6 :: a7 :: T, mem⟩, m) := rfl

theorem chunkB44_run (E : Env3) (s : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E chunkB44 (.running ⟨s :: T, mem⟩, m) = (.running ⟨wsub 19046 s :: T, mem⟩, m) := rfl

theorem bigA1_run (E : Env3) (c z d R K sb D C one : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E bigA1 (.running ⟨c :: z :: d :: R :: K :: sb :: D :: C :: one :: T, mem⟩, m) =
      (.running ⟨d :: c :: z :: one :: R :: K :: sb :: D :: C :: one :: T, mem⟩, m) := rfl

theorem bigA2_run (E : Env3) (d c acc one R K : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E bigA2 (.running ⟨d :: c :: acc :: one :: R :: K :: T, mem⟩, m) =
      (.running ⟨18766 :: c :: 0 :: 248 :: 19075 :: K :: acc :: d :: c :: one :: R :: K :: T, mem⟩, m) := rfl

theorem bigB1_run (E : Env3) (w1 a1 K acc d c one R : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E bigB1 (.running ⟨w1 :: a1 :: K :: acc :: d :: c :: one :: R :: T, mem⟩, m) =
      (.running ⟨19060 :: (if 31 < wsub d 30 then 1 else 0) :: wsub d 30 :: wsub c 30 :: wor a1 acc :: one :: R :: T,
        mem⟩, m) := rfl

theorem bigB2_run (E : Env3) (d c acc one R K : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E bigB2 (.running ⟨d :: c :: acc :: one :: R :: K :: T, mem⟩, m) =
      (.running ⟨18766 :: c :: 0 :: wshl 3 d :: 19112 :: K :: d :: c :: acc :: one :: R :: K :: T, mem⟩, m) := rfl

theorem bigC44_run (E : Env3) (w2 a2 K d c a1 one R : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E bigC44 (.running ⟨w2 :: a2 :: K :: d :: c :: a1 :: one :: R :: T, mem⟩, m) =
      (.running ⟨R :: one :: wor a2 a1 :: T, mem⟩, m) := rfl

theorem swap2_run44 (E : Env3) (a b c : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E [.swap 2] (.running ⟨a :: b :: c :: T, mem⟩, m) = (.running ⟨c :: b :: a :: T, mem⟩, m) := rfl

/-! The chain of one-hot ORs and the rejection. -/

theorem p_chain44 : At44 18798 chainAll ∧ At44 19046 JD ∧ At44 19047 [.swap 2] ∧ At44 19048 JP := by
  refine ⟨?_, ?_, ?_, ?_⟩ <;> decide +kernel

theorem chain_dests44 : ∀ n, n ≤ 31 → (19046 - 8 * n) ∈ hint44Dests := by decide

theorem wsub_ce44 (n : Nat) (hn : n ≤ 31) : wsub 19046 (8 * n) = 19046 - 8 * n := by
  show (19046 + (2^256 - (8 * n) % 2^256)) % 2^256 = _
  omega

/-- From the jump into the chain to the return address r. -/
theorem into_chain44 (E : Env3) (H : HintCode44 E) (pj : Nat)
    (hj : E.toEnv.code pj = 0x56) (n acc w r K a5 a6 a7 : Nat) (T : List Nat) (mem : Nat → Nat) (rds m : Nat)
    (hn : n ≤ 31) (hr : E.toEnv.jd r = true) :
    Reach3 E (.run ⟨pj, wsub 19046 (8 * n) :: acc :: w :: r :: K :: a5 :: a6 :: a7 :: 1 :: T, mem, rds⟩, m)
      (.run ⟨r, w :: chainAcc w acc n :: K :: a5 :: a6 :: a7 :: 1 :: T, mem, rds⟩, m) := by
  rw [wsub_ce44 n hn]
  obtain ⟨c0, c1, c2, c3⟩ := p_chain44
  have s1 := reach3_step (st3_jump E pj (19046 - 8 * n) (acc :: w :: r :: K :: a5 :: a6 :: a7 :: 1 :: T)
    mem rds m hj (H.dest _ (chain_dests44 n hn)))
  have hB : CodeAt E.toEnv.code 18798 chainB := by
    have := piece_code E.toEnv.code 0 pieces44 18404 18798 chainAll c0 (by rw [Nat.zero_add]; exact H.code)
    rw [Nat.zero_add] at this
    exact this
  have s2 := chain_run E 18798 hB w r K a5 a6 a7 T mem rds m n acc hn
  rw [show 18798 + (248 - 8 * n) = 19046 - 8 * n by omega] at s2
  have s3 := reach3_step (st3_jumpdest E (18798 + 248) (chainAcc w acc n :: w :: r :: K :: a5 :: a6 :: a7 :: 1 :: T)
    mem rds m (jd44 E H 19046 c1))
  have s4 := seg44 E H 19047 [.swap 2] c2 (by decide) 1 rfl _ mem rds m _ _ m
    (swap2_run44 E (chainAcc w acc n) w r (K :: a5 :: a6 :: a7 :: 1 :: T) mem m)
  have s5 := reach3_step (st3_jump E 19048 r (w :: chainAcc w acc n :: K :: a5 :: a6 :: a7 :: 1 :: T)
    mem rds m (jp44 E H 19048 c3) hr)
  exact reach3_trans s1 (reach3_trans s2 (reach3_trans s3 (reach3_trans s4 s5)))

theorem p_rej44 : At44 19131 JD ∧ At44 19132 rejectOps ∧ At44 19139 [.ret] := by
  refine ⟨?_, ?_, ?_⟩ <;> decide +kernel

/-- The rejection: the 32-byte word 1. -/
theorem reject44_ret (E : Env3) (H : HintCode44 E) (st : List Nat) (mem : Nat → Nat) (rds m : Nat) :
    ∃ m', Reach3 E (.run ⟨19131, st, mem, rds⟩, m) (.ret (wordBytes 1), m') := by
  obtain ⟨c1, c2, c3⟩ := p_rej44
  have s1 := reach3_step (st3_jumpdest E 19131 st mem rds m (jd44 E H 19131 c1))
  have s2 := seg44 E H 19132 rejectOps c2 (by decide) 7 rfl st mem rds m _ _ _ (rej_run E st mem m)
  have s3 := reach3_step (st3_return E 19139 0 32 st (mstore mem 0 1) rds (grow m 0 32)
    (byte44 E H 19139 _ 0xf3 c3 rfl))
  rw [Dec.reject_bytes] at s3
  exact ⟨_, reach3_trans s1 (reach3_trans s2 s3)⟩

end MLDSA.KS.H4.K44G3

/- SPDX-License-Identifier: MIT
   The instructions of the hint decoder of DFQ44X2, runtime [12531, 13267),
   and the tools to run them in the pc-based model.

   The decoder is the one of DFQ65X2 (MLDSA/KS/Hint) for four rows, 80
   index bytes at 32 and four running counts at 112 (calldata of 116
   bytes). Its jumps push absolute addresses. `pieces44` lists its
   instructions in address order, cut at every jump, jump destination and
   return; `hint44_code` checks in the kernel that they assemble to the
   bytes kern44B.drop 1133 of the runtime (L5c/Fwd44Data, checked against the
   artifact by tools/l5c_gen.py). Differences with DFQ65X2: the test of the
   counts and of the unused index bytes (three words), and the path for
   rows of 32 indices or more, which loops over windows of 31 bytes that
   overlap by one byte (rows of up to 80 indices). -/
import L5e.Kernel44
import MLDSA.KS.Hint.Frame

set_option autoImplicit false

namespace MLDSA.KS.L5e
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q
open MLDSA.KS.Dec (bt rejectOps)
open MLDSA.KS.Inv (eqNL eqNL_eq)
open MLDSA.KS.Hint (alen pieceFrom piece_code asmN_len chainB chainB_len chain_run chainAcc chainAll blkOps
  chkOps gE rej_run grow32)

/-! Instructions. -/

/-- The order test of one word, with the rejection at 13258. -/
def ordChk44 : List Op :=
  [.dup 3, .dup 1, .push 1 8, .shr, .dup 2, .dup 2, .sub, .dup 8, .add, .xor, .xor, .dup 6, .and, .dup 2,
   .push 2 256, .sub, .shl, .push 2 13258]

def head44 : List Op :=
  [.push 1 1, .push 1 0x70, .cdl, .push 1 0xe0, .shr, .dup 1, .push 1 8, .shr, .dup 2, .sub, .dup 2, .push 1 0x1f,
   .other 0x1a, .dup 2, .dup 4, .or, .push 4 0x80808080, .and, .push 1 0x50, .dup 3, .other 0x11, .or, .swap 1,
   .push 1 3, .shl, .push 1 0x20, .cdl, .dup 2, .shl, .push 1 0x40, .cdl, .push 2 0x100, .dup 4, .sub, .push 1 0xff,
   .dup 5, .other 0x11, .mul, .shl, .or, .swap 1, .push 2 0x280, .sub, .push 0 0, .other 0x19, .swap 1, .shl,
   .other 0x19, .push 1 0x50, .cdl, .and, .or, .or, .push 2 13258]

def split44 : List Op := [.dup 1, .push 4 0x60606060, .and, .push 2 12809]

def fastPre44 : List Op := [.push 1 3, .shl, .push 2 13173, .push 1 255, .other 0x36, .other 0x19, .other 0x04]

def fastA44 (i : Nat) : List Op :=
  [.push 2 (12670 + 44 * i), .dup 5, .push 1 (28 + i), .other 0x1a, .cdl, .push 0 0, .dup 6, .push 1 (28 + i),
   .other 0x1a] ++ ordChk44

def fastB44 : List Op := [.dup 6, .sub]

def storeOps44 : List Op := [.pop, .other 0x59, .mstore]

def endOps44 : List Op := [.other 0x59, .push 0 0]

def slowPre44 : List Op := [.push 2 13176, .push 1 255, .other 0x36, .other 0x19, .other 0x04]

def slowA44 (i : Nat) : List Op :=
  [.push 2 (12832 + 18 * i), .dup 4, .push 1 (28 + i), .other 0x1a, .push 0 0, .dup 7, .push 1 (28 + i),
   .other 0x1a, .dup 6]

def chunkA44 : List Op := [.cdl, .swap 2] ++ ordChk44

def chunkB44 : List Op := [.push 2 13173, .sub]

def subT44 : List Op := [.push 1 32, .dup 4, .other 0x10, .push 2 13248]

def bigA1 : List Op := [.dup 9, .swap 3]

def bigA2 : List Op := [.swap 1, .swap 2, .dup 6, .push 2 13202, .push 1 248, .push 0 0, .dup 7, .push 2 12893]

def bigB1 : List Op :=
  [.pop, .swap 1, .pop, .or, .swap 2, .push 1 30, .swap 1, .sub, .swap 1, .push 1 30, .swap 1, .sub,
   .push 1 0x1f, .dup 2, .other 0x11, .push 2 13187]

def bigB2 : List Op := [.dup 6, .push 2 13239, .dup 3, .push 1 3, .shl, .push 0 0, .dup 6, .push 2 12893]

def bigC44 : List Op := [.pop, .swap 3, .pop, .pop, .pop, .or, .swap 2]

def smallA44 : List Op := [.swap 2, .push 1 3, .shl, .swap 2, .push 2 12893]

def JD : List Op := [.other 0x5b]
def JI : List Op := [.other 0x57]
def JP : List Op := [.other 0x56]

/-- The decoder in address order, from 12531. -/
def pieces44 : List (List Op) :=
  [JD, head44, JI, split44, JI, fastPre44] ++
  (List.range 4).flatMap (fun i => [fastA44 i, JI, fastB44, JP, JD, storeOps44]) ++
  [endOps44, [.ret], JD, slowPre44] ++
  (List.range 4).flatMap (fun i => [slowA44 i, JP, JD, storeOps44]) ++
  [endOps44, [.ret], JD, chunkA44, JI, chunkB44, JP, chainAll, JD, [.swap 2], JP,
   JD, subT44, JI, bigA1, JD, bigA2, JP, JD, bigB1, JI, bigB2, JP, JD, bigC44, JP, JD, smallA44, JP,
   JD, rejectOps, [.ret]]

set_option maxRecDepth 100000 in
/-- The instructions assemble to the bytes of the runtime [12531, 13267). -/
theorem hint44_code : eqNL (Hint.asmN pieces44.flatten) (L5c.kern44B.drop 1133) = true := by decide +kernel

/-- The jump destinations of the decoder. -/
def hint44Dests : List Nat :=
  [12531, 12809, 12893, 13173, 13176, 13187, 13202, 13239, 13248, 13258] ++ (List.range 4).map (fun i => 12670 + 44 * i) ++
  (List.range 4).map (fun i => 12832 + 18 * i) ++ (List.range 32).map (fun n => 13173 - 8 * n)

/-- Every destination is a JUMPDEST byte of the decoder. -/
theorem dests_jd : ∀ p, p ∈ hint44Dests → (Hint.asmN pieces44.flatten).getD (p - 12531) 0 = 0x5b := by
  decide +kernel

/-- The bytes of the decoder at 12531 and its jump destinations. -/
structure HintCode44 (E : Env3) : Prop where
  code : CodeAt E.toEnv.code 12531 (Hint.asmN pieces44.flatten)
  dest : ∀ p, p ∈ hint44Dests → E.toEnv.jd p = true

theorem hintCode44_of (E : Env3) (K : L5c.Kern44 E.toEnv) (hd : ∀ p, p ∈ hint44Dests → E.toEnv.jd p = true) :
    HintCode44 E := by
  refine ⟨?_, hd⟩
  have := codeAt_dropTake E.toEnv.code 11398 _ K.kernB 1133 736
  rw [List.take_of_length_le (by rw [List.length_drop, L5c.kern44B_ok.1]; decide),
    show 11398 + 1133 = 12531 from rfl] at this
  rw [eqNL_eq _ _ hint44_code]
  exact this

abbrev At44 (x : Nat) (P : List Op) : Prop := pieceFrom 12531 pieces44 x = some P

theorem seg44 (E : Env3) (H : HintCode44 E) (x : Nat) (P : List Op) (hp : At44 x P)
    (hP : seg3OK P = true) (n : Nat) (hn : alen P = n)
    (st : List Nat) (mem : Nat → Nat) (rds m : Nat) (st' : List Nat) (mem' : Nat → Nat) (m' : Nat)
    (h : run1 E P (.running ⟨st, mem⟩, m) = (.running ⟨st', mem'⟩, m')) :
    Reach3 E (.run ⟨x, st, mem, rds⟩, m) (.run ⟨x + n, st', mem', rds⟩, m') := by
  have hc := piece_code E.toEnv.code 0 pieces44 12531 x P hp (by rw [Nat.zero_add]; exact H.code)
  rw [Nat.zero_add] at hc
  have r := reach3_seg E P (seg3OK_sound P hP) x st mem rds m st' mem' m' hc h
  have l : (assemble P).length = n := by
    rw [← hn, ← asmN_len]; simp [Hint.asmN]
  rw [l] at r
  exact r

theorem byte44 (E : Env3) (H : HintCode44 E) (x : Nat) (op : Op) (b : Nat) (hp : At44 x [op])
    (hb : Hint.asmN [op] = [b]) : E.toEnv.code x = b := by
  have hc := piece_code E.toEnv.code 0 pieces44 12531 x [op] hp (by rw [Nat.zero_add]; exact H.code)
  rw [Nat.zero_add, hb] at hc
  exact Q.codeAt_head _ _ _ _ hc

theorem jd44 (E : Env3) (H : HintCode44 E) (x : Nat) (hp : At44 x JD) : E.toEnv.code x = 0x5b :=
  byte44 E H x _ 0x5b hp rfl

theorem ji44 (E : Env3) (H : HintCode44 E) (x : Nat) (hp : At44 x JI) : E.toEnv.code x = 0x57 :=
  byte44 E H x _ 0x57 hp rfl

theorem jp44 (E : Env3) (H : HintCode44 E) (x : Nat) (hp : At44 x JP) : E.toEnv.code x = 0x56 :=
  byte44 E H x _ 0x56 hp rfl

/-! Runs of the pieces. -/

/-- The constant computed by PUSH1 0xff, CALLDATASIZE, NOT, DIV. -/
def kOf44 (E : Env3) : Nat := if 255 = 0 then 0 else (2^256 - 1 - E.cdsize) / 255

theorem kOf44_eq (E : Env3) (h : E.cdsize = 116) : kOf44 E = Hint.KH := by
  unfold kOf44; rw [h]; rfl

/-- The four counts as one number. -/
def Cw44 (cd : Nat → UInt8) : Nat := wshr 224 (cdword cd 112)

/-- The word tested by the first JUMPI of the decoder. -/
def F44 (cd : Nat → UInt8) : Nat :=
  wor (wor (wand (cdword cd 80) (2^256 - 1 - wshl (wsub 640 (wshl 3 (bt 31 (Cw44 cd)))) (2^256 - 1 - 0)))
      (wor (wshl (wmul (if 255 < wshl 3 (bt 31 (Cw44 cd)) then 1 else 0) (wsub (wshl 3 (bt 31 (Cw44 cd))) 256))
          (cdword cd 64))
        (wshl (wshl 3 (bt 31 (Cw44 cd))) (cdword cd 32))))
    (wor (if 80 < bt 31 (Cw44 cd) then 1 else 0) (wand 0x80808080 (wor (Cw44 cd) (Hint.Dw (Cw44 cd)))))

theorem head44_run (E : Env3) (S : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E head44 (.running ⟨S, mem⟩, m) =
      (.running ⟨13258 :: F44 E.toEnv.cd :: Hint.Dw (Cw44 E.toEnv.cd) :: Cw44 E.toEnv.cd :: 1 :: S, mem⟩, m) := rfl

theorem split44_run (E : Env3) (D : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E split44 (.running ⟨D :: T, mem⟩, m) = (.running ⟨12809 :: wand 0x60606060 D :: D :: T, mem⟩, m) := rfl

theorem fastPre44_run (E : Env3) (D : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E fastPre44 (.running ⟨D :: T, mem⟩, m) = (.running ⟨kOf44 E :: 13173 :: wshl 3 D :: T, mem⟩, m) := rfl

theorem fastA44_run (E : Env3) (i K ce D8 C one : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E (fastA44 i) (.running ⟨K :: ce :: D8 :: C :: one :: T, mem⟩, m) =
      (.running ⟨13258 :: gE K (cdword E.toEnv.cd (bt (28 + i) C)) (bt (28 + i) D8) :: bt (28 + i) D8 :: 0 ::
        cdword E.toEnv.cd (bt (28 + i) C) :: (12670 + 44 * i) :: K :: ce :: D8 :: C :: one :: T, mem⟩, m) := rfl

theorem fastB44_run (E : Env3) (s acc w r K ce : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E fastB44 (.running ⟨s :: acc :: w :: r :: K :: ce :: T, mem⟩, m) =
      (.running ⟨wsub ce s :: acc :: w :: r :: K :: ce :: T, mem⟩, m) := rfl

theorem store44_run (E : Env3) (x acc : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E storeOps44 (.running ⟨x :: acc :: T, mem⟩, m) = (.running ⟨T, mstore mem m acc⟩, grow m m 32) := rfl

theorem end44_run (E : Env3) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E endOps44 (.running ⟨T, mem⟩, m) = (.running ⟨0 :: m :: T, mem⟩, m) := rfl

theorem slowPre44_run (E : Env3) (D : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E slowPre44 (.running ⟨D :: T, mem⟩, m) = (.running ⟨kOf44 E :: 13176 :: D :: T, mem⟩, m) := rfl

theorem slowA44_run (E : Env3) (i K sb D C one : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E (slowA44 i) (.running ⟨K :: sb :: D :: C :: one :: T, mem⟩, m) =
      (.running ⟨sb :: bt (28 + i) C :: 0 :: bt (28 + i) D :: (12832 + 18 * i) :: K :: sb :: D :: C :: one :: T,
        mem⟩, m) := rfl

theorem subT44_run (E : Env3) (c z d : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E subT44 (.running ⟨c :: z :: d :: T, mem⟩, m) =
      (.running ⟨13248 :: (if d < 32 then 1 else 0) :: c :: z :: d :: T, mem⟩, m) := rfl

theorem smallA44_run (E : Env3) (c z d : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E smallA44 (.running ⟨c :: z :: d :: T, mem⟩, m) = (.running ⟨12893 :: c :: z :: wshl 3 d :: T, mem⟩, m) := rfl

theorem chunkA44_run (E : Env3) (off acc s r K a5 a6 a7 : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E chunkA44 (.running ⟨off :: acc :: s :: r :: K :: a5 :: a6 :: a7 :: T, mem⟩, m) =
      (.running ⟨13258 :: gE K (cdword E.toEnv.cd off) s :: s :: acc :: cdword E.toEnv.cd off :: r :: K :: a5 ::
        a6 :: a7 :: T, mem⟩, m) := rfl

theorem chunkB44_run (E : Env3) (s : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E chunkB44 (.running ⟨s :: T, mem⟩, m) = (.running ⟨wsub 13173 s :: T, mem⟩, m) := rfl

theorem bigA1_run (E : Env3) (c z d R K sb D C one : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E bigA1 (.running ⟨c :: z :: d :: R :: K :: sb :: D :: C :: one :: T, mem⟩, m) =
      (.running ⟨d :: c :: z :: one :: R :: K :: sb :: D :: C :: one :: T, mem⟩, m) := rfl

theorem bigA2_run (E : Env3) (d c acc one R K : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E bigA2 (.running ⟨d :: c :: acc :: one :: R :: K :: T, mem⟩, m) =
      (.running ⟨12893 :: c :: 0 :: 248 :: 13202 :: K :: acc :: d :: c :: one :: R :: K :: T, mem⟩, m) := rfl

theorem bigB1_run (E : Env3) (w1 a1 K acc d c one R : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E bigB1 (.running ⟨w1 :: a1 :: K :: acc :: d :: c :: one :: R :: T, mem⟩, m) =
      (.running ⟨13187 :: (if 31 < wsub d 30 then 1 else 0) :: wsub d 30 :: wsub c 30 :: wor a1 acc :: one :: R :: T,
        mem⟩, m) := rfl

theorem bigB2_run (E : Env3) (d c acc one R K : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E bigB2 (.running ⟨d :: c :: acc :: one :: R :: K :: T, mem⟩, m) =
      (.running ⟨12893 :: c :: 0 :: wshl 3 d :: 13239 :: K :: d :: c :: acc :: one :: R :: K :: T, mem⟩, m) := rfl

theorem bigC44_run (E : Env3) (w2 a2 K d c a1 one R : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E bigC44 (.running ⟨w2 :: a2 :: K :: d :: c :: a1 :: one :: R :: T, mem⟩, m) =
      (.running ⟨R :: one :: wor a2 a1 :: T, mem⟩, m) := rfl

theorem swap2_run44 (E : Env3) (a b c : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E [.swap 2] (.running ⟨a :: b :: c :: T, mem⟩, m) = (.running ⟨c :: b :: a :: T, mem⟩, m) := rfl

/-! The chain of one-hot ORs and the rejection. -/

theorem p_chain44 : At44 12925 chainAll ∧ At44 13173 JD ∧ At44 13174 [.swap 2] ∧ At44 13175 JP := by
  refine ⟨?_, ?_, ?_, ?_⟩ <;> decide +kernel

theorem chain_dests44 : ∀ n, n ≤ 31 → (13173 - 8 * n) ∈ hint44Dests := by decide

theorem wsub_ce44 (n : Nat) (hn : n ≤ 31) : wsub 13173 (8 * n) = 13173 - 8 * n := by
  show (13173 + (2^256 - (8 * n) % 2^256)) % 2^256 = _
  omega

/-- From the jump into the chain to the return address r. -/
theorem into_chain44 (E : Env3) (H : HintCode44 E) (pj : Nat)
    (hj : E.toEnv.code pj = 0x56) (n acc w r K a5 a6 a7 : Nat) (T : List Nat) (mem : Nat → Nat) (rds m : Nat)
    (hn : n ≤ 31) (hr : E.toEnv.jd r = true) :
    Reach3 E (.run ⟨pj, wsub 13173 (8 * n) :: acc :: w :: r :: K :: a5 :: a6 :: a7 :: 1 :: T, mem, rds⟩, m)
      (.run ⟨r, w :: chainAcc w acc n :: K :: a5 :: a6 :: a7 :: 1 :: T, mem, rds⟩, m) := by
  rw [wsub_ce44 n hn]
  obtain ⟨c0, c1, c2, c3⟩ := p_chain44
  have s1 := reach3_step (st3_jump E pj (13173 - 8 * n) (acc :: w :: r :: K :: a5 :: a6 :: a7 :: 1 :: T)
    mem rds m hj (H.dest _ (chain_dests44 n hn)))
  have hB : CodeAt E.toEnv.code 12925 chainB := by
    have := piece_code E.toEnv.code 0 pieces44 12531 12925 chainAll c0 (by rw [Nat.zero_add]; exact H.code)
    rw [Nat.zero_add] at this
    exact this
  have s2 := chain_run E 12925 hB w r K a5 a6 a7 T mem rds m n acc hn
  rw [show 12925 + (248 - 8 * n) = 13173 - 8 * n by omega] at s2
  have s3 := reach3_step (st3_jumpdest E (12925 + 248) (chainAcc w acc n :: w :: r :: K :: a5 :: a6 :: a7 :: 1 :: T)
    mem rds m (jd44 E H 13173 c1))
  have s4 := seg44 E H 13174 [.swap 2] c2 (by decide) 1 rfl _ mem rds m _ _ m
    (swap2_run44 E (chainAcc w acc n) w r (K :: a5 :: a6 :: a7 :: 1 :: T) mem m)
  have s5 := reach3_step (st3_jump E 13175 r (w :: chainAcc w acc n :: K :: a5 :: a6 :: a7 :: 1 :: T)
    mem rds m (jp44 E H 13175 c3) hr)
  exact reach3_trans s1 (reach3_trans s2 (reach3_trans s3 (reach3_trans s4 s5)))

theorem p_rej44 : At44 13258 JD ∧ At44 13259 rejectOps ∧ At44 13266 [.ret] := by
  refine ⟨?_, ?_, ?_⟩ <;> decide +kernel

/-- The rejection: the 32-byte word 1. -/
theorem reject44_ret (E : Env3) (H : HintCode44 E) (st : List Nat) (mem : Nat → Nat) (rds m : Nat) :
    ∃ m', Reach3 E (.run ⟨13258, st, mem, rds⟩, m) (.ret (wordBytes 1), m') := by
  obtain ⟨c1, c2, c3⟩ := p_rej44
  have s1 := reach3_step (st3_jumpdest E 13258 st mem rds m (jd44 E H 13258 c1))
  have s2 := seg44 E H 13259 rejectOps c2 (by decide) 7 rfl st mem rds m _ _ _ (rej_run E st mem m)
  have s3 := reach3_step (st3_return E 13266 0 32 st (mstore mem 0 1) rds (grow m 0 32)
    (byte44 E H 13266 _ 0xf3 c3 rfl))
  rw [Dec.reject_bytes] at s3
  exact ⟨_, reach3_trans s1 (reach3_trans s2 s3)⟩

end MLDSA.KS.L5e

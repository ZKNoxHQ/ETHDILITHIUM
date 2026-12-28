/- SPDX-License-Identifier: MIT
   Vocabulary of the draw-record path of the forward kernel (calldata of
   160 bytes): the challenge is rebuilt in memory from the 49 accepted draws
   of SampleInBall. Lane p of the challenge is the eight bytes at 32 + 8p;
   it holds coefficient p xor 3. Draw i copies the lane of coefficient j to
   the lane of coefficient 207 + i, then copies a sign lane (1 at address 0,
   q - 1 at address 8) to the lane of coefficient j. -/
import MLDSA.KS.Evm3
import MLDSA.Sample

namespace MLDSA.KS.Dec
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3

/-- BYTE k of the word G. -/
def bt (k G : Nat) : Nat := if k < 32 then G / 256 ^ (31 - k) % 256 else 0

/-- The address of the lane of a draw: bits 3 to 10 of the word read at 2049 + k, plus `ex`. -/
def xw (mem : Nat → Nat) (k ex : Nat) : Nat :=
  if ex = 0 then wand 2040 (wordAt mem (2049 + k)) else wadd ex (wand 2040 (wordAt mem (2049 + k)))

/-- MCOPY of eight bytes. -/
def mv (mem : Nat → Nat) (d s : Nat) : Nat → Nat := writeMem mem d (readMem mem s 8)

/-- The two copies of a draw. -/
def mv2 (mem : Nat → Nat) (dst x b : Nat) : Nat → Nat := mv (mv mem dst x) x b

/-- The instructions `ops` of one draw, on a stack that starts with the word of signs G: the memory
    after them, for the byte index k, the destination dst and the offset ex. -/
def Sem (E : Env3) (ops : List Op) (R : List Nat) (k dst ex : Nat) : Prop :=
  ∀ (G : Nat) (mem : Nat → Nat) (m : Nat), ∃ m',
    run1 E ops (.running ⟨G :: R, mem⟩, m) = (.running ⟨G :: R, mv2 mem dst (xw mem k ex) (bt k G)⟩, m')

/-- Byte index of draw i in its calldata word. -/
def kOf (i : Nat) : Nat := if i < 24 then i else i - 24

/-- Address of the lane of coefficient 207 + i. -/
def dstOf (i : Nat) : Nat := 32 + 8 * Ball.lane (207 + i)

/-- The last four draws store the lane index without the offset of four lanes. -/
def exOf (i : Nat) : Nat := if i < 45 then 0 else 32

/-- The scratch constant: lanes 1 and q - 1 at addresses 0 and 8. -/
def SENT : Nat := wshl 136 0x0100000000007fe0

end MLDSA.KS.Dec

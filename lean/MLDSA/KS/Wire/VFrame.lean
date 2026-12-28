/- SPDX-License-Identifier: MIT
   L6b: the memory that `verify` of the wire front end writes around the expanded key before it hashes it
   and calls the verifier (`frameMem`), and what the KECCAK256 and the STATICCALL read from it: the
   expanded key itself (`frame_key`) and the canonical calldata of `verify(bytes,bytes32,bytes)` of the
   verifier (`frame_input`). -/
import MLDSA.KS.Wire.VBase

namespace MLDSA.KS.Wire
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4

/-- The writes of `verify` after `_expand`: the head of the call frame in the 160 bytes in front of the
    expanded key at `pk` (n bytes), the signature behind it. -/
def frameMem (M : Nat → Nat) (pk n s dig : Nat) (sigB : List Nat) : Nat → Nat :=
  writeMem (mstore (mstore (mstore (mstore (mstore (mstore (mstore M (pk - 160) 0x24ad318) (pk - 128) 96)
    (pk - 96) dig) (pk - 64) (128 + n)) (pk - 32) n) (pk + n) s) (pk + n + ceil32 s) 0) (pk + n + 32) sigB

theorem frame_key (M : Nat → Nat) (pk n s dig : Nat) (sigB : List Nat) (hpk : 160 ≤ pk) :
    readMem (frameMem M pk n s dig sigB) pk n = readMem M pk n := by
  unfold frameMem
  simp only [mstore_wm]
  simp (disch := ((try simp only [wbytes_length]); omega)) only [readMem_disj]

theorem frame_input (M : Nat → Nat) (pk n s dig : Nat) (sigB : List Nat) (hpk : 160 ≤ pk) (hl : sigB.length = s) :
    readMem (frameMem M pk n s dig sigB) (pk - 132) (n + ceil32 s + 164) =
      [0x02, 0x4a, 0xd3, 0x18] ++ (wbytes 96 ++ (wbytes dig ++ (wbytes (128 + n) ++ (wbytes n ++
        (readMem M pk n ++ (wbytes s ++ (sigB ++ List.replicate (ceil32 s - s) 0))))))) := by
  have hc1 : s ≤ ceil32 s := by unfold ceil32; omega
  rw [show n + ceil32 s + 164 = 4 + (32 + (32 + (32 + (32 + (n + (32 + ceil32 s)))))) by omega]
  rw [readMem_add, readMem_add, readMem_add, readMem_add, readMem_add, readMem_add]
  have e1 : pk - 132 + 4 = pk - 128 := by omega
  have e2 : pk - 128 + 32 = pk - 96 := by omega
  have e3 : pk - 96 + 32 = pk - 64 := by omega
  have e4 : pk - 64 + 32 = pk - 32 := by omega
  have e5 : pk - 32 + 32 = pk := by omega
  rw [e1, e2, e3, e4, e5]
  -- the signature region, then the rest
  have hsig : readMem (frameMem M pk n s dig sigB) (pk + n) (32 + ceil32 s) =
      wbytes s ++ (sigB ++ List.replicate (ceil32 s - s) 0) := by
    unfold frameMem
    exact readMem_sig _ (pk + n) s sigB hl
  rw [hsig, frame_key M pk n s dig sigB hpk]
  unfold frameMem
  simp only [mstore_wm]
  have hw : ∀ v, (wbytes v).length = 32 := wbytes_length
  -- each word of the head: skip the writes that miss it, read the one that covers it
  have r1 : readMem (writeMem (writeMem (writeMem (writeMem (writeMem (writeMem (writeMem (writeMem M (pk - 160)
      (wbytes 0x24ad318)) (pk - 128) (wbytes 96)) (pk - 96) (wbytes dig)) (pk - 64) (wbytes (128 + n))) (pk - 32)
      (wbytes n)) (pk + n) (wbytes s)) (pk + n + ceil32 s) (wbytes 0)) (pk + n + 32) sigB) (pk - 132) 4 =
      [0x02, 0x4a, 0xd3, 0x18] := by
    simp (disch := ((try simp only [wbytes_length]); omega)) only [readMem_disj]
    rw [readMem_sub _ _ _ _ _ (by omega) (by rw [wbytes_length]; omega), show pk - 132 - (pk - 160) = 28 by omega]
    decide
  rw [r1]
  simp (disch := ((try simp only [wbytes_length]); omega)) only [readMem_disj]
  rw [readMem_exact2 _ _ _ _ (hw _), readMem_exact2 _ _ _ _ (hw _), readMem_exact2 _ _ _ _ (hw _),
    readMem_exact2 _ _ _ _ (hw _)]

end MLDSA.KS.Wire

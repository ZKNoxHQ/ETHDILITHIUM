/- SPDX-License-Identifier: MIT
   L16d: from the end of the hint stage of DFS44G3 / DFS44G3C to the challenge stage: the root key contract read
   from slot 0, the test of its code size against the PUSH2 parameter `ksz` (EXTCODESIZE, Evm5), the copy of the
   64 bytes of tr from its code at the PUSH2 parameter `kof` in front of the transcript, and the call of the
   embedded SHAKE helper (the contract itself, marker 0xface6504) for µ, whose first 64 bytes land at 2432.

   The answers of the helper are a hypothesis, `HelperCall` (any function `Hm` of the whole calldata, 136
   bytes). The embedded helper [1135, 18312) is L4e's helper of DFQ65G3 [1130, 18307) with its 58 PUSH2 label
   operands moved by +5 (checked by tools/l16d_gen.py --artifacts); L4e proves, for that image, the shape
   `call helper (wordBytes markG ++ J) = some (shakeM J)`, from which `HelperCall` with
   `Hm (wordBytes markG ++ J) = shakeM J` would follow once the relocated proof exists (see REPORT.md). -/
import L16d.Decode
import L5f.Evm5
import MLDSA.KS.Host.Mu

set_option autoImplicit false

namespace L16d.H
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q

/-- The answers of the helper: 136 bytes on every input. -/
structure HelperCall (E : Env3) (helper : Nat) (Hm : List Nat → List Nat) : Prop where
  call : ∀ I, E.toEnv.call helper I = some (Hm I)
  len : ∀ I, (Hm I).length = 136
  bytes : ∀ I, ∀ v ∈ Hm I, v < 256

/-- The memory after the copy of tr in front of the transcript. -/
abbrev mv0 (E : Env3) (kof : Nat) (mem : Nat → Nat) : Nat → Nat :=
  writeMem (writeMem (mstore mem 0x920 (E.sload 0)) 0x940 ((List.range 64).map fun i => E.extcode (E.sload 0) (kof + i)))
    0x3560 (readMem (writeMem (mstore mem 0x920 (E.sload 0)) 0x940
      ((List.range 64).map fun i => E.extcode (E.sload 0) (kof + i))) 0x940 64)

/-- The input of the helper call for µ: the marker word, tr, the rest of the transcript. -/
abbrev muIn (E : Env3) (kof : Nat) (mem : Nat → Nat) : List Nat :=
  readMem (mstore (mv0 E kof mem) 0x3540 0xface650400000000000000000000000000000000000000000000000000000000) 0x3540
    (wadd (wordAt (mv0 E kof mem) 0x3540) 32)

/-- The memory at the challenge stage: µ at 2432. -/
abbrev mmu (E : Env3) (kof : Nat) (mem : Nat → Nat) (o : List Nat) : Nat → Nat :=
  mstore (writeMem (mstore (mv0 E kof mem) 0x3540 0xface650400000000000000000000000000000000000000000000000000000000)
    0x980 (List.take 64 o)) 0x3540 (wordAt (mv0 E kof mem) 0x3540)

theorem wsub_self (k : Nat) (hk : k < 2^256) : wsub k k = 0 := by
  unfold wsub
  have hW : W = 2^256 := rfl
  rw [hW, Nat.mod_eq_of_lt hk, show k + (2^256 - k) = 2^256 by omega]

theorem wsub_ne' (a b : Nat) (ha : a < 2^256) (hb : b < 2^256) (h : a ≠ b) : wsub a b ≠ 0 :=
  MLDSA.KS.Host.wsub_ne a b ha hb h

theorem mv0_len (E : Env3) (kof : Nat) (mem : Nat → Nat) : wordAt (mv0 E kof mem) 0x3540 = wordAt mem 0x3540 :=
  Rec.wordAt_congr _ _ _ (fun j hj => by simp only [mv0]; memr)

/-- From the end of the hint stage to the challenge stage. -/
theorem mu_run (E : Env3) (xs : Nat → Nat) (impl helper fw ksz kof : Nat) (C : HCode E impl helper fw ksz kof)
    (Hm : List Nat → List Nat) (HC : HelperCall E helper Hm) (sg y2 y3 : Nat) (S : List Nat) (mem : Nat → Nat)
    (rds : Nat) (buf : List Nat) (hsz : xs (E.sload 0) = ksz) (h98 : wordAt mem 0x3540 = 98) :
    Run5 E xs ⟨48701, 0x2cc0 :: sg :: helper :: 766 :: 0xfdb52ce7 :: y2 :: y3 :: S, mem, rds⟩ buf
      ⟨48910, 0x2cc0 :: helper :: sg :: 0xfdb52ce7 :: y2 :: y3 :: S, mmu E kof mem (Hm (muIn E kof mem)), 136⟩
        (Hm (muIn E kof mem)) := by
  have r1 := run5_of_run E xs (pMu0 E impl helper fw ksz kof C sg helper y2 y3 S mem rds buf)
  have r2 := run5_extsize E xs 48716 48717 rfl (E.sload 0)
    (ksz :: E.sload 0 :: sg :: helper :: 0x2cc0 :: 0xfdb52ce7 :: y2 :: y3 :: S) mem rds buf
    (byteAt E 48715 hH C.h 1 0x3b 48716 ⟨by decide, by decide⟩ rfl)
  have r3 := pMu1 E impl helper fw ksz kof C (xs (E.sload 0)) ksz (E.sload 0) sg helper y2 y3 S mem rds buf
    (Hm (muIn E kof mem)) (by rw [hsz]; exact wsub_self ksz (by have := C.kszLt; omega))
    (by show wsub (wordAt (mv0 E kof mem) 0x3540) 800 ≠ 0; rw [mv0_len, h98]; decide)
    (HC.call _) (by rw [HC.len]; decide)
  rw [HC.len] at r3
  exact run5_trans r1 (run5_trans r2 (run5_of_run E xs r3))

/-- A root key contract whose code size is not `ksz`: the call reverts. -/
theorem mu_badsize (E : Env3) (xs : Nat → Nat) (impl helper fw ksz kof : Nat) (C : HCode E impl helper fw ksz kof)
    (sg y2 y3 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hsz : xs (E.sload 0) ≠ ksz) (hx : xs (E.sload 0) < 2^256) :
    ∃ b, RunEnd5 E xs ⟨48701, 0x2cc0 :: sg :: helper :: 766 :: 0xfdb52ce7 :: y2 :: y3 :: S, mem, rds⟩ buf (.rev b) := by
  have r1 := run5_of_run E xs (pMu0 E impl helper fw ksz kof C sg helper y2 y3 S mem rds buf)
  have r2 := run5_extsize E xs 48716 48717 rfl (E.sload 0)
    (ksz :: E.sload 0 :: sg :: helper :: 0x2cc0 :: 0xfdb52ce7 :: y2 :: y3 :: S) mem rds buf
    (byteAt E 48715 hH C.h 1 0x3b 48716 ⟨by decide, by decide⟩ rfl)
  have r3 := pMuBad E impl helper fw ksz kof C (xs (E.sload 0)) ksz (E.sload 0) sg helper y2 y3 S mem rds buf
    (wsub_ne' _ _ hx (by have := C.kszLt; omega) hsz)
  exact ⟨_, run5_end r1 (run5_end r2 (end5_of_end E xs (by intro h; cases h) r3))⟩

end L16d.H

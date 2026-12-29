/- SPDX-License-Identifier: MIT
   L22f: `setKey(bytes pubkey)` of the legacy ZKNOX_dilithium_sstore2 on its pinned runtime, in the frame model Evm6
   of L20f (EXTCODESIZE, KECCAK256, EXTCODECOPY, CREATE).

   The Solidity function is the one of ZKNOX_ethdilithium (`SSTORE2.write(pubkey)`, then
   `return abi.encodePacked(pointer)`), compiled at other places: the generated pieces `kSet0` (pc 0 → CREATE at
   1192) and `kSet1` (1193 → RETURN) of L22f/Paths.lean have memory definitions `kSet0_mem`, `kSet1_mem` that are
   literally L20f's (checked by `rfl`), so L20f's memory lemmas `init_mem`, `out_mem` apply unchanged
   (`init_mem'`, `out_mem'`). `setKey_run`: for a canonical call with a 22400-byte argument (L20f's `KAbi`), the
   frame performs one CREATE with value 0 and init code `sstore2Init (keyData E)`; if it answers a nonzero
   address a, the frame returns `keyOut a` = abi.encode(abi.encodePacked(a)). -/
import L22f.Paths
import L20f.SetKey
set_option autoImplicit false
set_option linter.deprecated false

namespace L22f
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire L19f
open L20f (Env6 RunEnd6 KAbi keyData keyOut run6_create run6_end run6_trans run6_of_run end6_of_end created wand_low)

theorem kSet0_mem_eq (E : Env3) (mem : Nat → Nat) : kSet0_mem E mem = L20f.kSet0_mem E mem := rfl

theorem kSet1_mem_eq (E : Env3) (mem : Nat → Nat) (a : Nat) : kSet1_mem E mem a = L20f.kSet1_mem E mem a := rfl

theorem init_mem' (E : Env3) (mem : Nat → Nat) :
    readMem (kSet0_mem E mem) 0xb000 0x578f = sstore2Init (keyData E) := by
  rw [kSet0_mem_eq]; exact L20f.init_mem E mem

theorem out_mem' (E : Env3) (mem : Nat → Nat) (a : Nat) (ha : a < 2^160) :
    readMem (kSet1_mem E mem a) 0x107e0 96 = keyOut a := by
  rw [kSet1_mem_eq]; exact L20f.out_mem E mem a ha

/-- **setKey**: one CREATE of `sstore2Init data`; a nonzero address a is returned as `abi.encodePacked(a)`. -/
theorem setKey_run (X : Env6) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (C : LCode X.E)
    (A : KAbi X.E) (a : Nat) (c : List Nat) (hcr : X.create 0 (sstore2Init (keyData X.E)) = some (a, c))
    (ha0 : a ≠ 0) (ha : a < 2^160) :
    RunEnd6 X ⟨0, S, mem, rds⟩ buf (.ret (keyOut a)) := by
  have hz := A.size
  have hb := A.body
  have r0 := kSet0 X.E C S mem rds buf A.hoff A.hlen (hb_short _ (by omega)) (hb_nsel _ _ _ A.sel (by decide))
    (hb_nsel _ _ _ A.sel (by decide)) (hb_sel _ _ A.sel) A.value (hb_head _ 32 (by decide) (by omega) hz)
    (L20f.wslt67 _ (by omega) hz) (by rw [if_neg (by omega)])
  have hcr' : created (X.create 0 (readMem (kSet0_mem X.E mem) 0xb000 0x578f)) = a := by
    rw [init_mem', hcr]; rfl
  have r1 := kSet1 X.E C a S (kSet0_mem X.E mem) rds []
    (by unfold kSet0_mem; rw [rd_same])
    (by rw [wand_low a ha, if_neg ha0])
  rw [out_mem' X.E (kSet0_mem X.E mem) a ha] at r1
  have rc := run6_create X 1192 1193 rfl 0 0xb000 0x578f S (kSet0_mem X.E mem) rds buf
    (C.byte 1192 0xf0 (by decide +kernel))
  rw [hcr'] at rc
  exact run6_end (run6_trans (run6_of_run X r0) rc) (end6_of_end X (by simp) r1)

end L22f

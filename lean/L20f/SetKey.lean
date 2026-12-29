/- SPDX-License-Identifier: MIT
   L20f: `setKey(bytes pubkey)` of ZKNOX_ethdilithium on its pinned runtime, in the frame model Evm6.

   `setKey` is `SSTORE2.write(pubkey)` (CREATE of `Bytecode.creationCodeFor(0x00 ‖ pubkey)`, revert WriteError()
   if the address is 0) followed by `return abi.encodePacked(pointer)`. `setKey_run`: for a canonical call with a
   22400-byte argument (the length of a key blob, `keyBlob_length`), the frame performs one CREATE with value 0
   and init code `sstore2Init data` (L19f) of the argument bytes (`init_mem`); if the creation answers a nonzero
   address a, the frame returns `abi.encode(bytes(20 bytes of a))` = 32 ‖ 20 ‖ a (left-aligned) ‖ 0^12
   (`out_mem`). `setKey_world_code`: in L15's world (CREATE = `createW`), the created account holds
   `0x00 ‖ data` (L19f `sstore2_code`, through L15 `createOK_mk`): with data = `keyBlob key` this is the code
   that `verify` reads (`KeyCode`, L20f/KeyRead.lean; `keyCode_of_code`). -/
import L20f.SetKeyMem
import L20f.KeyRead
import L15.World
set_option autoImplicit false
set_option linter.deprecated false

namespace L20f
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire L19f L19f.EthMLDSA

/-- The calldata of `setKey(bytes)` with the canonical head and a 22400-byte argument. -/
structure KAbi (E : Env3) : Prop where
  sel : MLDSA.KS.Dec.selector E.toEnv.cd = 0x218ebfa3
  value : E.callvalue = 0
  size : E.cdsize < 2^64
  body : 22468 ≤ E.cdsize
  hoff : cdword E.toEnv.cd 4 = 32
  hlen : cdword E.toEnv.cd 36 = 22400

/-- The output of setKey: `abi.encode(abi.encodePacked(a))`. -/
def keyOut (a : Nat) : List Nat := wbytes 32 ++ wbytes 20 ++ (wbytes (a * 2^96)).take 20 ++ List.replicate 12 0

theorem wslt67 (n : Nat) (h1 : 67 < n) (h2 : n < 2^64) : (if (wslt 67 n) = 0 then 1 else 0) = 0 := by
  rw [MLDSA.KS.Host.wslt_small _ _ (by omega) (by omega), if_pos h1]
  rfl

theorem low_mask : (0xffffffffffffffffffffffffffffffffffffffff : Nat) = 2 ^ 160 - 1 := by decide

theorem wand_low_gen (M a : Nat) (hM : M = 2 ^ 160 - 1) (ha : a < 2^160) : wand a M = a := by
  rw [wand_def, hM, Nat.and_two_pow_sub_one_eq_mod, Nat.mod_eq_of_lt ha]

theorem wand_low (a : Nat) (ha : a < 2^160) : wand a 0xffffffffffffffffffffffffffffffffffffffff = a :=
  wand_low_gen _ a low_mask ha

/-- **setKey**: one CREATE of `sstore2Init data`; a nonzero address a is returned as `abi.encodePacked(a)`. -/
theorem setKey_run (X : Env6) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (C : ECode X.E)
    (A : KAbi X.E) (a : Nat) (c : List Nat) (hcr : X.create 0 (sstore2Init (keyData X.E)) = some (a, c))
    (ha0 : a ≠ 0) (ha : a < 2^160) :
    RunEnd6 X ⟨0, S, mem, rds⟩ buf (.ret (keyOut a)) := by
  have hz := A.size
  have hb := A.body
  have r0 := kSet0 X.E C S mem rds buf A.hoff A.hlen (hb_short _ (by omega)) (hb_nsel _ _ _ A.sel (by decide))
    (hb_nsel _ _ _ A.sel (by decide)) (hb_sel _ _ A.sel) A.value (hb_head _ 32 (by decide) (by omega) hz)
    (wslt67 _ (by omega) hz) (by rw [if_neg (by omega)])
  have hcr' : created (X.create 0 (readMem (kSet0_mem X.E mem) 0xb000 0x578f)) = a := by
    rw [init_mem, hcr]; rfl
  have r1 := kSet1 X.E C a S (kSet0_mem X.E mem) rds []
    (by unfold kSet0_mem; rw [rd_same])
    (by rw [wand_low a ha, if_neg ha0])
  rw [out_mem X.E (kSet0_mem X.E mem) a ha] at r1
  have rc := run6_create X 1141 1142 rfl 0 0xb000 0x578f S (kSet0_mem X.E mem) rds buf
    (C.byte 1141 0xf0 (by decide +kernel))
  rw [hcr'] at rc
  exact run6_end (run6_trans (run6_of_run X r0) rc) (end6_of_end X (by simp) r1)

end L20f

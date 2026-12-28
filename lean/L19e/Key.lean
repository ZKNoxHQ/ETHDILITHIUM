/- SPDX-License-Identifier: MIT
   L19e: the key registration of DFQ44G3 / DFQ44G2 (the same key contract: "a key installed for the G2 layout is
   used as it is", deep/README.md).

   The key of the G layouts of ML-DSA-44 sits in **one slab contract** (slab/slab44.json, contracts 'G':
   64 quartets with rows 2,080 bytes apart, 51,834 bytes; L5's `S44.slabImage` template `template_64` is checked
   against this shape). The contract ends with a 64-byte directory: tr. The host reads slot 0, checks
   EXTCODESIZE(root) = 51,898 = 51,834 + 64 and copies tr with EXTCODECOPY(root, 0x940, 51834, 64) (checked on the
   bytes by tools/l19e_deploy_gen.py).

   The signatures keep the shape of L18c's `KeyReg87G` (an address function `addr` and directory function `dir`),
   so that L18c/L18f's composition carries over; only `addr 0` and `dir 0` are used.

   * `KeyReg44G E W key addr dir`: slot 0 holds `addr 0`; the key contract at `addr 0` has the code
     `S44.slabCode key 0 64 2080 ++ dir 0`; the directory `dir 0` is tr (64 bytes).
   * `slabCodeG_length` = 51834 for every key (shape argument).
   * From the account model (`CallModelG.straight`, `ExtCodeOf`, `ExtSizeOf`): the call of the key contract runs
     its code (`slabG_call`, L5's `slabCode_exec`), EXTCODESIZE of the root is 51,898, tr is read by
     EXTCODECOPY (`keyG_dirTr`), every code byte is below 256. -/
import L5j.World
import L3c.World

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L19e
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q
open MLDSA.KS.Deploy (Codes ExtCodeOf shp assemble_len_shp getD_map_toNat map_ofNat_toNat)
open L5j (ExtSizeOf)
open L3c (CallModelG)

/-- The code of the key contract of `key` (before its directory): 64 quartets, rows 2,080 bytes apart. -/
def slabG (key : Key) : List UInt8 := S44.slabCode key 0 64 2080

/-- **The registration of an ML-DSA-44 key for DFQ44G3 / DFQ44G2**: slot 0, the code of the key contract and its
    64-byte directory (tr). -/
structure KeyReg44G (E : Env3) (W : Codes) (key : Key) (addr : Nat → Nat) (dir : Nat → List UInt8) : Prop where
  root : E.sload 0 = addr 0
  addrLt : ∀ k, addr k < 2 ^ 256
  code : W (addr 0) = (slabG key ++ dir 0).map UInt8.toNat
  dirLen : (dir 0).length = 64
  dirTr : ∀ i, i < 64 → ((dir 0).getD i 0).toNat = (key.tr.getD i 0).toNat
  trLen : key.tr.length = 64

/-! The length of the key contract does not depend on the key. -/

theorem slabImage44G_len (KK : Nat → Nat × Nat × Nat) (AA : Nat → Nat → Nat → Nat) :
    (S44.slabImage 64 2080 KK AA).length = (S44.slabImage 64 2080 (fun _ => (0, 0, 0)) (fun _ _ _ => 0)).length := by
  have e : (S44.slabProg 64 2080 KK AA).map shp =
      (S44.slabProg 64 2080 (fun _ => (0, 0, 0)) (fun _ _ _ => 0)).map shp := by
    simp only [S44.slabProg, List.map_append]
    rw [L5j.quartetsOps_shp44]
  unfold S44.slabImage
  rw [← assemble_len_shp, e, assemble_len_shp]

theorem slabZero64_length : (S44.slabImage 64 2080 (fun _ => (0, 0, 0)) (fun _ _ _ => 0)).length = 51834 := by
  decide +kernel

/-- The key contract has 51,834 bytes before its directory, whatever the key. -/
theorem slabCodeG_length (key : Key) : (slabG key).length = 51834 := by
  unfold slabG S44.slabCode
  rw [slabImage44G_len]
  exact slabZero64_length

/-- A deployed key contract of the G layout returns L5's `slabOut`, whatever follows its code. -/
theorem slabG_exec (key : Key) (cd : Nat → UInt8) (rest : List UInt8) :
    exec (slabG key ++ rest) cd = .returned (S44.slabOut cd 64 2080 (S44.keyK 0) (S44.keyAA key 0)) :=
  S44.slabCode_exec key 0 64 2080 (by decide) (by decide) cd rest

/-! The key contract as the frame sees it. -/

/-- **The call of the key contract runs its code** (`CallModelG.straight`). -/
theorem slabG_call (E : Env3) (W : Codes) (s : Nat) (CM : CallModelG E W s) (key : Key) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (K : KeyReg44G E W key addr dir) :
    ∀ I, E.toEnv.call (addr 0) I = runCode (slabG key ++ dir 0) I := by
  intro I
  rw [runCode_of _ _ _ (slabG_exec key (cdOfL I) (dir 0))]
  apply CM.straight
  rw [K.code, map_ofNat_toNat]
  exact slabG_exec key _ _

/-- EXTCODESIZE of the root key contract is 51,898. -/
theorem keyG_size (E : Env3) (W : Codes) (xs : Nat → Nat) (hXS : ExtSizeOf xs W) (key : Key) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (K : KeyReg44G E W key addr dir) : xs (E.sload 0) = 51898 := by
  rw [hXS, K.root, K.code, List.length_map, List.length_append, slabCodeG_length, K.dirLen]

theorem keyG_codeBytes (E : Env3) (W : Codes) (hX : ExtCodeOf E W) (key : Key) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (K : KeyReg44G E W key addr dir) (i : Nat) :
    E.extcode (addr 0) i < 256 := by
  rw [hX, K.code, getD_map_toNat]
  exact UInt8.toNat_lt _

theorem keyG_dir (E : Env3) (W : Codes) (hX : ExtCodeOf E W) (key : Key) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (K : KeyReg44G E W key addr dir) (j : Nat) :
    E.extcode (addr 0) (51834 + j) = ((dir 0).getD j 0).toNat := by
  rw [hX, K.code, getD_map_toNat, List.getD_eq_getElem?_getD, List.getElem?_append_right
    (by rw [slabCodeG_length]; omega), slabCodeG_length, show 51834 + j - 51834 = j by omega,
    ← List.getD_eq_getElem?_getD]

/-- The directory of the root, read by EXTCODECOPY: tr. -/
theorem keyG_dirTr (E : Env3) (W : Codes) (hX : ExtCodeOf E W) (key : Key) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (K : KeyReg44G E W key addr dir) (i : Nat) (hi : i < 64) :
    E.extcode (addr 0) (51834 + i) = (key.tr.getD i 0).toNat := by
  rw [keyG_dir E W hX key addr dir K]
  exact K.dirTr i hi

end L19e

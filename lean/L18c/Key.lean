/- SPDX-License-Identifier: MIT
   L18c: the key registration of DFQ87G3 / DFQ87G2 (the same key contracts: "a key installed for the G2 layout is
   used as it is", deep/README.md).

   The key of the G layouts of ML-DSA-87 sits in **three slab contracts** (slab/slab87.json, contracts 'G':
   22 quartets with rows 736 bytes apart, then 21 and 21 quartets with rows 704 bytes apart; 47,114, 44,978 and
   44,978 bytes; L5's `S87.slabImage` templates `template_22`/`template_21` are checked against these shapes). The
   root contract (contract 0) ends with a 128-byte directory: the addresses of contracts 1 and 2 (32-byte
   big-endian words), then tr. The host reads slot 0, checks EXTCODESIZE(root) = 47,242 = 47,114 + 128 and copies
   the directory with EXTCODECOPY(root, 0x940, 47114, 128) (checked on the bytes by tools/l18c_gen.py).

   * `KeyReg87G E W key addr dir`: slot 0 holds `addr 0`; key contract k < 3 at `addr k` has the code
     `S87.slabCode key (firstG k) (nqG k) (stG k) ++ dir k`; the directory `dir 0` is 128 bytes: addresses of
     contracts 1 and 2, then tr.
   * `slabCodeG0_length` = 47114, `slabCodeG1_length` = 44978 for every key (shape argument).
   * From the account model (`CallModelG.straight`, `ExtCodeOf`, `ExtSizeOf`): the calls of the three contracts
     run their code (`slabG_call`, L5's `slabCode_exec`), EXTCODESIZE of the root is 47,242, the directory bytes
     are read by EXTCODECOPY (`keyG_dirAddr`, `keyG_dirTr`), every code byte is below 256. -/
import L14b.World87
import L3c.World

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L18c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q
open MLDSA.KS.Deploy (Codes ExtCodeOf shp assemble_len_shp getD_map_toNat map_ofNat_toNat)
open L5j (ExtSizeOf)
open L3c (CallModelG)

/-- Quartets of key contract k of the G layout (22, 21, 21). -/
def nqG (k : Nat) : Nat := if k = 0 then 22 else 21
/-- First quartet of key contract k (0, 22, 43). -/
def firstG (k : Nat) : Nat := if k = 0 then 0 else if k = 1 then 22 else 43
/-- Distance of the rows of key contract k (736, 704, 704). -/
def stG (k : Nat) : Nat := if k = 0 then 736 else 704

/-- The code of key contract k of `key` (before its directory). -/
def slabG (key : Key) (k : Nat) : List UInt8 := S87.slabCode key (firstG k) (nqG k) (stG k)

theorem firstG_nqG : firstG 0 + nqG 0 = firstG 1 ∧ firstG 1 + nqG 1 = firstG 2 ∧ firstG 2 + nqG 2 = 64 := by decide

/-- **The registration of an ML-DSA-87 key for DFQ87G3 / DFQ87G2**: slot 0, the code of the three key contracts and
    the 128-byte directory of contract 0 (addresses of contracts 1 and 2, then tr). -/
structure KeyReg87G (E : Env3) (W : Codes) (key : Key) (addr : Nat → Nat) (dir : Nat → List UInt8) : Prop where
  root : E.sload 0 = addr 0
  addrLt : ∀ k, addr k < 2 ^ 256
  code : ∀ k, k < 3 → W (addr k) = (slabG key k ++ dir k).map UInt8.toNat
  dirLen : (dir 0).length = 128
  dirAddr : ∀ k, k < 2 → ∀ i, i < 32 → ((dir 0).getD (32 * k + i) 0).toNat = Dec.bt i (addr (k + 1))
  dirTr : ∀ i, i < 64 → ((dir 0).getD (64 + i) 0).toNat = (key.tr.getD i 0).toNat
  trLen : key.tr.length = 64

/-! The lengths of the key contracts do not depend on the key. -/

theorem slabImage87_len (nq st : Nat) (KK : Nat → Nat × Nat × Nat) (AA : Nat → Nat → Nat → Nat → Nat) :
    (S87.slabImage nq st KK AA).length = (S87.slabImage nq st (fun _ => (0, 0, 0)) (fun _ _ _ _ => 0)).length := by
  have e : (S87.slabProg nq st KK AA).map shp =
      (S87.slabProg nq st (fun _ => (0, 0, 0)) (fun _ _ _ _ => 0)).map shp := by
    simp only [S87.slabProg, List.map_append]
    rw [L14b.quartetsOps_shp87]
  unfold S87.slabImage
  rw [← assemble_len_shp, e, assemble_len_shp]

theorem slabZero22_length : (S87.slabImage 22 736 (fun _ => (0, 0, 0)) (fun _ _ _ _ => 0)).length = 47114 := by
  decide +kernel

theorem slabZero21_length : (S87.slabImage 21 704 (fun _ => (0, 0, 0)) (fun _ _ _ _ => 0)).length = 44978 := by
  decide +kernel

/-- The root key contract has 47,114 bytes before its directory, whatever the key. -/
theorem slabCodeG0_length (key : Key) : (slabG key 0).length = 47114 := by
  unfold slabG S87.slabCode
  rw [slabImage87_len]
  exact slabZero22_length

/-- Key contracts 1 and 2 have 44,978 bytes, whatever the key. -/
theorem slabCodeG1_length (key : Key) (k : Nat) (hk : k ≠ 0) : (slabG key k).length = 44978 := by
  unfold slabG S87.slabCode
  rw [slabImage87_len, show nqG k = 21 by unfold nqG; rw [if_neg hk], show stG k = 704 by unfold stG; rw [if_neg hk]]
  exact slabZero21_length

theorem stG_ok (k : Nat) : nqG k ≤ 64 ∧ stG k * 7 + 32 * nqG k + 56 < 65536 ∧ 32 * nqG k + 24 ≤ stG k := by
  unfold nqG stG; split <;> decide

/-- A deployed key contract of the G layout returns L5's `slabOut`, whatever follows its code. -/
theorem slabG_exec (key : Key) (k : Nat) (cd : Nat → UInt8) (rest : List UInt8) :
    exec (slabG key k ++ rest) cd =
      .returned (S87.slabOut cd (nqG k) (stG k) (S87.keyK (firstG k)) (S87.keyAA key (firstG k))) :=
  S87.slabCode_exec key (firstG k) (nqG k) (stG k) (stG_ok k).1 (stG_ok k).2.1 cd rest

/-! The key contracts as the frame sees them. -/

/-- **The calls of the three key contracts run their code** (`CallModelG.straight`). -/
theorem slabG_call (E : Env3) (W : Codes) (s : Nat) (CM : CallModelG E W s) (key : Key) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (K : KeyReg87G E W key addr dir) :
    ∀ k, k < 3 → ∀ I, E.toEnv.call (addr k) I = runCode (slabG key k ++ dir k) I := by
  intro k hk I
  rw [runCode_of _ _ _ (slabG_exec key k (cdOfL I) (dir k))]
  apply CM.straight
  rw [K.code k hk, map_ofNat_toNat]
  exact slabG_exec key k _ _

/-- EXTCODESIZE of the root key contract is 47,242. -/
theorem keyG_size (E : Env3) (W : Codes) (xs : Nat → Nat) (hXS : ExtSizeOf xs W) (key : Key) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (K : KeyReg87G E W key addr dir) : xs (E.sload 0) = 47242 := by
  rw [hXS, K.root, K.code 0 (by decide), List.length_map, List.length_append, slabCodeG0_length, K.dirLen]

theorem keyG_codeBytes (E : Env3) (W : Codes) (hX : ExtCodeOf E W) (key : Key) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (K : KeyReg87G E W key addr dir) (k : Nat) (hk : k < 3) (i : Nat) :
    E.extcode (addr k) i < 256 := by
  rw [hX, K.code k hk, getD_map_toNat]
  exact UInt8.toNat_lt _

theorem keyG_dir (E : Env3) (W : Codes) (hX : ExtCodeOf E W) (key : Key) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (K : KeyReg87G E W key addr dir) (j : Nat) :
    E.extcode (addr 0) (47114 + j) = ((dir 0).getD j 0).toNat := by
  rw [hX, K.code 0 (by decide), getD_map_toNat, List.getD_eq_getElem?_getD, List.getElem?_append_right
    (by rw [slabCodeG0_length]; omega), slabCodeG0_length, show 47114 + j - 47114 = j by omega,
    ← List.getD_eq_getElem?_getD]

/-- The directory of the root, read by EXTCODECOPY: the addresses of key contracts 1 and 2. -/
theorem keyG_dirAddr (E : Env3) (W : Codes) (hX : ExtCodeOf E W) (key : Key) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (K : KeyReg87G E W key addr dir) (k : Nat) (hk : k < 2) (i : Nat) (hi : i < 32) :
    E.extcode (addr 0) (47114 + 32 * k + i) = Dec.bt i (addr (k + 1)) := by
  rw [Nat.add_assoc, keyG_dir E W hX key addr dir K]
  exact K.dirAddr k hk i hi

/-- The directory of the root, read by EXTCODECOPY: tr. -/
theorem keyG_dirTr (E : Env3) (W : Codes) (hX : ExtCodeOf E W) (key : Key) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (K : KeyReg87G E W key addr dir) (i : Nat) (hi : i < 64) :
    E.extcode (addr 0) (47114 + 64 + i) = (key.tr.getD i 0).toNat := by
  rw [Nat.add_assoc, keyG_dir E W hX key addr dir K]
  exact K.dirTr i hi

end L18c

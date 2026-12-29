/- SPDX-License-Identifier: MIT
   L19f: the reject paths of ZKNOX_ethdilithium on its pinned runtime, from pc 0 to RETURN / REVERT, for every
   calldata that the ABI decoder of Solidity accepts (`EAbi3`, `EAbi4`), and their agreement with the
   specification `EthMLDSA` (L19f/Spec.lean):

   * `verify(bytes,bytes32,bytes)` with a signature of length ≠ 2420: returns the word 0xffffffff‖0^28
     (`verify3_badsig`); the ETH verdict (and FIPS 204's) on such a signature is `false` (`verify3_badsig_spec`);
   * `verify(bytes,bytes,bytes,bytes)` with a signature of length ≠ 2420: reverts (`verify4_badsig`), as
     `require(signature.length == 2420)` says (the specification answers `false`: the contract never returns the
     success word on these inputs);
   * both entries, a 2420-byte signature and a key handle whose length is not 20 (`_pointer`): revert
     BadPubKeyBlob() (`verify3_badpk`, `verify4_badpk`);
   * calldata shorter than 4 bytes, or an unknown selector: revert with empty data (`short_reverts`,
     `badsel_reverts`).

   The runs are in Evm4 (`Env3`); since none of these paths executes KECCAK256, they are also runs of the model
   with KECCAK256 (`Env5`, any hash function: `verify3_badsig5` etc.), the model in which the whole contract is
   stated. -/
import L19f.Paths
import L19f.Spec
import MLDSA.KS.Host.Ctx
import MLDSA.KS.Wire.Evm5
import MLDSA.KS.Wire.Mem
set_option autoImplicit false

namespace L19f
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire

/-- The calldata of `verify(bytes pk, bytes32 m, bytes signature)` as the ABI decoder accepts it: the offsets `po`,
    `so` of the two byte strings after the selector, their lengths `pl`, `sl` and their bounds. -/
structure EAbi3 (E : Env3) (po so pl sl : Nat) : Prop where
  sel : MLDSA.KS.Dec.selector E.toEnv.cd = 0x24ad318
  value : E.callvalue = 0
  size : E.cdsize < 2^64
  head : 100 ≤ E.cdsize
  hpo : cdword E.toEnv.cd 4 = po
  hso : cdword E.toEnv.cd 68 = so
  hpl : cdword E.toEnv.cd (4 + po) = pl
  hsl : cdword E.toEnv.cd (4 + so) = sl
  pob : 4 + po + 32 + pl ≤ E.cdsize
  sob : 4 + so + 32 + sl ≤ E.cdsize

/-- The calldata of `verify(bytes pk, bytes m, bytes signature, bytes ctx)` as the ABI decoder accepts it. -/
structure EAbi4 (E : Env3) (po mo so co pl ml sl cl : Nat) : Prop where
  sel : MLDSA.KS.Dec.selector E.toEnv.cd = 0x67874cf
  value : E.callvalue = 0
  size : E.cdsize < 2^64
  head : 132 ≤ E.cdsize
  hpo : cdword E.toEnv.cd 4 = po
  hmo : cdword E.toEnv.cd 36 = mo
  hso : cdword E.toEnv.cd 68 = so
  hco : cdword E.toEnv.cd 100 = co
  hpl : cdword E.toEnv.cd (4 + po) = pl
  hml : cdword E.toEnv.cd (4 + mo) = ml
  hsl : cdword E.toEnv.cd (4 + so) = sl
  hcl : cdword E.toEnv.cd (4 + co) = cl
  pob : 4 + po + 32 + pl ≤ E.cdsize
  mob : 4 + mo + 32 + ml ≤ E.cdsize
  sob : 4 + so + 32 + sl ≤ E.cdsize
  cob : 4 + co + 32 + cl ≤ E.cdsize

/-! ### Arithmetic of the checks -/

theorem wadd_m4 (n : Nat) (h4 : 4 ≤ n) (h : n < 2^64) :
    wadd n 0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffc = n - 4 := by
  unfold wadd W
  omega

theorem hb_head (n k : Nat) (hk : k < 2^64) (h4 : 4 + k ≤ n) (h : n < 2^64) :
    wslt (wadd n 0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffc) k = 0 := by
  rw [wadd_m4 n (by omega) h, MLDSA.KS.Host.wslt_small _ _ (by omega) (by omega), if_neg (by omega)]

theorem hb_short (n : Nat) (h : 4 ≤ n) : (if (if n < 4 then 1 else 0) = 0 then 1 else 0) ≠ 0 := by
  have : ¬ n < 4 := by omega
  simp [this]

theorem hb_sel (cd : Nat → UInt8) (s : Nat) (h : MLDSA.KS.Dec.selector cd = s) :
    (if s = (wshr 224 (cdword cd 0)) then 1 else 0) ≠ 0 := by
  unfold MLDSA.KS.Dec.selector at h
  rw [if_pos h.symm]; decide

theorem hb_nsel (cd : Nat → UInt8) (s t : Nat) (h : MLDSA.KS.Dec.selector cd = s) (hst : t ≠ s) :
    (if t = (wshr 224 (cdword cd 0)) then 1 else 0) = 0 := by
  unfold MLDSA.KS.Dec.selector at h
  rw [if_neg (fun h' => hst (h'.trans h))]

theorem wsub_ne (a b : Nat) (ha : a < 2^64) (hb : b < 2^64) (h : a ≠ b) : wsub a b ≠ 0 := by
  unfold wsub W
  rw [Nat.mod_eq_of_lt (show b < 2^256 by omega)]
  omega

theorem wsub_eq (a : Nat) : wsub a a = 0 := MLDSA.KS.Host.wsub_self a

theorem read_word (m : Nat → Nat) (a v : Nat) (hv : v < 2^256) : readMem (mstore m a v) a 32 = wbytes v := by
  unfold readMem wbytes
  apply List.map_congr_left
  intro j hj
  rw [List.mem_range] at hj
  unfold mstore
  rw [if_pos (by omega), show a + 31 - (a + j) = 31 - j by omega]

/-! ### The reject paths -/

variable (E : Env3) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)

/-- **verify(bytes,bytes32,bytes), signature length ≠ 2420**: the frame returns 0xffffffff‖0^28. -/
theorem verify3_badsig (po so pl sl : Nat) (C : ECode E) (A : EAbi3 E po so pl sl) (hs : sl ≠ 2420) :
    RunEnd E ⟨0, S, mem, rds⟩ buf (.ret (wbytes (0xffffffff * 2^224))) := by
  have hz := A.size
  have := A.sob
  have := A.pob
  obtain ⟨a1, a2, a3, a4⟩ := MLDSA.KS.Host.abi_arg E 4 po pl A.hpo A.hpl A.size (by have := A.pob; omega)
  obtain ⟨b1, b2, b3, b4⟩ := MLDSA.KS.Host.abi_arg E 68 so sl A.hso A.hsl A.size (by have := A.sob; omega)
  have r := e3Len E C S mem rds buf (hb_short _ (by have := A.head; omega)) (hb_sel _ _ A.sel) A.value
    (hb_head _ 96 (by decide) (by have := A.head; omega) hz) a1 a2 a3 a4 b1 b2 b3 b4
    (by rw [A.hso, Rec.wadd_small 4 so (by omega), A.hsl]
        exact wsub_ne _ _ (by have := A.sob; omega) (by decide) hs)
  rwa [read_word _ _ _ (by decide)] at r

/-- **verify(bytes,bytes32,bytes), a 2420-byte signature, key handle length ≠ 20**: revert (BadPubKeyBlob). -/
theorem verify3_badpk (po so pl sl : Nat) (C : ECode E) (A : EAbi3 E po so pl sl) (hs : sl = 2420) (hp : pl ≠ 20) :
    ∃ d, RunEnd E ⟨0, S, mem, rds⟩ buf (.rev d) := by
  have hz := A.size
  have := A.sob
  have := A.pob
  obtain ⟨a1, a2, a3, a4⟩ := MLDSA.KS.Host.abi_arg E 4 po pl A.hpo A.hpl A.size (by have := A.pob; omega)
  obtain ⟨b1, b2, b3, b4⟩ := MLDSA.KS.Host.abi_arg E 68 so sl A.hso A.hsl A.size (by have := A.sob; omega)
  exact ⟨_, e3Pk E C S mem rds buf (hb_short _ (by have := A.head; omega)) (hb_sel _ _ A.sel) A.value
    (hb_head _ 96 (by decide) (by have := A.head; omega) hz) a1 a2 a3 a4 b1 b2 b3 b4
    (by rw [A.hso, Rec.wadd_small 4 so (by omega), A.hsl, hs]; rfl)
    (by rw [A.hpo, Rec.wadd_small 4 po (by omega), A.hpl]
        exact wsub_ne _ _ (by decide) (by have := A.pob; omega) (Ne.symm hp))⟩

/-- **verify(bytes,bytes,bytes,bytes), signature length ≠ 2420**: revert. -/
theorem verify4_badsig (po mo so co pl ml sl cl : Nat) (C : ECode E) (A : EAbi4 E po mo so co pl ml sl cl) (hs : sl ≠ 2420) :
    ∃ d, RunEnd E ⟨0, S, mem, rds⟩ buf (.rev d) := by
  have hz := A.size
  have := A.sob
  have := A.pob
  obtain ⟨a1, a2, a3, a4⟩ := MLDSA.KS.Host.abi_arg E 4 po pl A.hpo A.hpl A.size (by have := A.pob; omega)
  obtain ⟨m1, m2, m3, m4⟩ := MLDSA.KS.Host.abi_arg E 36 mo ml A.hmo A.hml A.size (by have := A.mob; omega)
  obtain ⟨b1, b2, b3, b4⟩ := MLDSA.KS.Host.abi_arg E 68 so sl A.hso A.hsl A.size (by have := A.sob; omega)
  obtain ⟨c1, c2, c3, c4⟩ := MLDSA.KS.Host.abi_arg E 100 co cl A.hco A.hcl A.size (by have := A.cob; omega)
  exact ⟨_, e4Len E C S mem rds buf (hb_short _ (by have := A.head; omega)) (hb_nsel _ _ _ A.sel (by decide))
    (hb_sel _ _ A.sel) A.value (hb_head _ 128 (by decide) (by have := A.head; omega) hz)
    a1 a2 a3 a4 m1 m2 m3 m4 b1 b2 b3 b4 c1 c2 c3 c4
    (by rw [A.hso, Rec.wadd_small 4 so (by omega), A.hsl]
        exact wsub_ne _ _ (by have := A.sob; omega) (by decide) hs)⟩

/-- **verify(bytes,bytes,bytes,bytes), a 2420-byte signature, key handle length ≠ 20**: revert (BadPubKeyBlob). -/
theorem verify4_badpk (po mo so co pl ml sl cl : Nat) (C : ECode E) (A : EAbi4 E po mo so co pl ml sl cl) (hs : sl = 2420)
    (hp : pl ≠ 20) : ∃ d, RunEnd E ⟨0, S, mem, rds⟩ buf (.rev d) := by
  have hz := A.size
  have := A.sob
  have := A.pob
  obtain ⟨a1, a2, a3, a4⟩ := MLDSA.KS.Host.abi_arg E 4 po pl A.hpo A.hpl A.size (by have := A.pob; omega)
  obtain ⟨m1, m2, m3, m4⟩ := MLDSA.KS.Host.abi_arg E 36 mo ml A.hmo A.hml A.size (by have := A.mob; omega)
  obtain ⟨b1, b2, b3, b4⟩ := MLDSA.KS.Host.abi_arg E 68 so sl A.hso A.hsl A.size (by have := A.sob; omega)
  obtain ⟨c1, c2, c3, c4⟩ := MLDSA.KS.Host.abi_arg E 100 co cl A.hco A.hcl A.size (by have := A.cob; omega)
  exact ⟨_, e4Pk E C S mem rds buf (hb_short _ (by have := A.head; omega)) (hb_nsel _ _ _ A.sel (by decide))
    (hb_sel _ _ A.sel) A.value (hb_head _ 128 (by decide) (by have := A.head; omega) hz)
    a1 a2 a3 a4 m1 m2 m3 m4 b1 b2 b3 b4 c1 c2 c3 c4
    (by rw [A.hso, Rec.wadd_small 4 so (by omega), A.hsl, hs]; rfl)
    (by rw [A.hpo, Rec.wadd_small 4 po (by omega), A.hpl]
        exact wsub_ne _ _ (by decide) (by have := A.pob; omega) (Ne.symm hp))⟩

/-- Calldata shorter than 4 bytes: revert with empty data. -/
theorem short_reverts (C : ECode E) (h : E.cdsize < 4) : RunEnd E ⟨0, S, mem, rds⟩ buf (.rev []) := by
  have r := eShort E C S mem rds buf (by rw [if_pos h]; rfl)
  simpa [readMem] using r

/-- A selector of no function (not verify ×2, not setKey): revert with empty data. -/
theorem badsel_reverts (C : ECode E) (h4 : 4 ≤ E.cdsize) (h3 : MLDSA.KS.Dec.selector E.toEnv.cd ≠ 0x24ad318)
    (h4' : MLDSA.KS.Dec.selector E.toEnv.cd ≠ 0x67874cf) (hk : MLDSA.KS.Dec.selector E.toEnv.cd ≠ 0x218ebfa3) :
    RunEnd E ⟨0, S, mem, rds⟩ buf (.rev []) := by
  unfold MLDSA.KS.Dec.selector at h3 h4' hk
  have r := eSel E C S mem rds buf (hb_short _ h4) (by rw [if_neg (Ne.symm h3)]) (by rw [if_neg (Ne.symm h4')])
    (by rw [if_neg (Ne.symm hk)])
  simpa [readMem] using r

/-! ### Agreement with the specification -/

/-- The ETH specification (and FIPS 204) gives `false` on a signature of the wrong length, whatever the key,
    message and Keccak function; the contract returns the failure word (`verify3_badsig`). -/
theorem verify3_badsig_spec (po so pl sl : Nat) (C : ECode E) (A : EAbi3 E po so pl sl) (hs : sl ≠ 2420)
    (kec : List Nat → Nat) (pk M sig : Bytes) (hsig : sig.length = sl) :
    RunEnd E ⟨0, S, mem, rds⟩ buf (.ret (wbytes (0xffffffff * 2^224))) ∧
      EthMLDSA.Verdict .l44 kec pk M sig [] false ∧ FIPS204.Verdict .l44 pk M sig [] false :=
  ⟨verify3_badsig E S mem rds buf po so pl sl C A hs,
    EthMLDSA.same_reject_len .l44 kec pk M sig [] (by decide) (Or.inr (by rw [hsig]; exact hs))⟩

/-- The same for the context entry: the contract reverts, the verdict is `false`. -/
theorem verify4_badsig_spec (po mo so co pl ml sl cl : Nat) (C : ECode E) (A : EAbi4 E po mo so co pl ml sl cl) (hs : sl ≠ 2420)
    (kec : List Nat → Nat) (pk M sig ctx : Bytes) (hsig : sig.length = sl) (hctx : ctx.length ≤ 255) :
    (∃ d, RunEnd E ⟨0, S, mem, rds⟩ buf (.rev d)) ∧
      EthMLDSA.Verdict .l44 kec pk M sig ctx false ∧ FIPS204.Verdict .l44 pk M sig ctx false :=
  ⟨verify4_badsig E S mem rds buf po mo so co pl ml sl cl C A hs,
    EthMLDSA.same_reject_len .l44 kec pk M sig ctx hctx (Or.inr (by rw [hsig]; exact hs))⟩

/-! ### In the model with KECCAK256 -/

section Evm5
variable (X : Env5)

theorem verify3_badsig5 (po so pl sl : Nat) (CX : ECode X.E) (A : EAbi3 X.E po so pl sl) (hs : sl ≠ 2420) :
    RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (wbytes (0xffffffff * 2^224))) :=
  end5_of_end (by simp) (verify3_badsig X.E S mem rds buf po so pl sl CX A hs)

theorem verify3_badpk5 (po so pl sl : Nat) (CX : ECode X.E) (A : EAbi3 X.E po so pl sl) (hs : sl = 2420) (hp : pl ≠ 20) :
    ∃ d, RunEnd5 X ⟨0, S, mem, rds⟩ buf (.rev d) := by
  obtain ⟨d, h⟩ := verify3_badpk X.E S mem rds buf po so pl sl CX A hs hp
  exact ⟨d, end5_of_end (by simp) h⟩

theorem verify4_badsig5 (po mo so co pl ml sl cl : Nat) (CX : ECode X.E) (A : EAbi4 X.E po mo so co pl ml sl cl) (hs : sl ≠ 2420) :
    ∃ d, RunEnd5 X ⟨0, S, mem, rds⟩ buf (.rev d) := by
  obtain ⟨d, h⟩ := verify4_badsig X.E S mem rds buf po mo so co pl ml sl cl CX A hs
  exact ⟨d, end5_of_end (by simp) h⟩

theorem verify4_badpk5 (po mo so co pl ml sl cl : Nat) (CX : ECode X.E) (A : EAbi4 X.E po mo so co pl ml sl cl) (hs : sl = 2420)
    (hp : pl ≠ 20) : ∃ d, RunEnd5 X ⟨0, S, mem, rds⟩ buf (.rev d) := by
  obtain ⟨d, h⟩ := verify4_badpk X.E S mem rds buf po mo so co pl ml sl cl CX A hs hp
  exact ⟨d, end5_of_end (by simp) h⟩

end Evm5

end L19f

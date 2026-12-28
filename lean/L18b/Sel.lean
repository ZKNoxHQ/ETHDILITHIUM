/- SPDX-License-Identifier: MIT
   L18b: `verify(bytes,bytes32,bytes)` of DFQ87G3 against FIPS 204 from the selector alone (no `Abi3` hypothesis;
   port of the verify3 part of L14c/Sound87.lean).

   * `dfq87g3_verify_iff_full_cd`: the frame theorem on the bytes of the calldata.
   * **`dfq87g3_verify_iff_full_sel`**: for a frame with the selector of verify3 and 4 ≤ CALLDATASIZE < 2^64, the
     frame returns the success word iff the calldata is well formed (`Abi3 E po so 4627`) and FIPS 204 accepts
     the message and signature read in it. -/
import L18b.Full
import L18b.Reject

set_option autoImplicit false

namespace L18b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q
open MLDSA.KS.Host (Abi3 SigAt verdict keccakF cdBytes cdBytes_length cdBytes_at)
open MLDSA.KS.Dec (selector)
open L16i (hS)

/-- The frame theorem of `verify(bytes,bytes32,bytes)` of DFQ87G3 on the bytes of the calldata. -/
theorem dfq87g3_verify_iff_full_cd (KC : Env3 → Prop) (FS : FwdSpec87G KC) (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key) (hpk : pk.length = 2592)
    (E : Env3) (xs : Nat → Nat) (impl helper fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv87G3 E xs key hS impl helper fw T KC callee addr dir)
    (RS : RefillSpec87G E key hS keccakF fw helper dir) (po so : Nat) (A : Abi3 E po so 4627) :
    Ends5 E xs (.ret (verdict true)) ↔
      FIPS204.Verdict .l87 pk (cdBytes E 36 32) (cdBytes E (4 + so + 32) 4627) [] true :=
  dfq87g3_verify_iff_full KC FS pk key hkey hpk E xs impl helper fw T callee addr dir X RS po so _ _
    (by rw [cdBytes_length]; exact A) (cdBytes_length E 36 32)
    (fun i hi => cdBytes_at E 36 32 i (by rw [cdBytes_length]; exact hi)) (cdBytes_at E _ _)

/-- **`verify(bytes,bytes32,bytes)` of DFQ87G3 from the selector**: the frame returns the success word iff the
    calldata is that of verify3 with an empty key argument and a signature of 4627 bytes and FIPS 204 accepts the
    message and signature read in it. -/
theorem dfq87g3_verify_iff_full_sel (KC : Env3 → Prop) (FS : FwdSpec87G KC) (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key) (hpk : pk.length = 2592)
    (E : Env3) (xs : Nat → Nat) (impl helper fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv87G3 E xs key hS impl helper fw T KC callee addr dir)
    (RS : RefillSpec87G E key hS keccakF fw helper dir)
    (hsel : selector E.toEnv.cd = 0x24ad318) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64) :
    Ends5 E xs (.ret (verdict true)) ↔ ∃ po so, Abi3 E po so 4627 ∧
      FIPS204.Verdict .l87 pk (cdBytes E 36 32) (cdBytes E (4 + so + 32) 4627) [] true := by
  constructor
  · intro hok
    obtain ⟨po, so, A⟩ := abi3_of_ok87G E xs impl helper fw T X.host hsel h4 hsz hok
    exact ⟨po, so, A, (dfq87g3_verify_iff_full_cd KC FS pk key hkey hpk E xs impl helper fw T callee addr dir X RS
      po so A).mp hok⟩
  · intro ⟨po, so, A, hv⟩
    exact (dfq87g3_verify_iff_full_cd KC FS pk key hkey hpk E xs impl helper fw T callee addr dir X RS po so A).mpr hv

end L18b

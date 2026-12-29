/- SPDX-License-Identifier: MIT
   L20b: `verify(bytes,bytes32,bytes)` of DFQ44G3 against FIPS 204 from the selector alone (port of L18f/B/Sel.lean).
   * `dfq44g3_verify_iff_full_cd`: the frame theorem on the bytes of the calldata.
   * `dfq44g3_verify_iff_full_sel`: with the selector of verify3 and 4 ≤ CALLDATASIZE < 2^64, the success word iff
     the calldata is `Abi3 E po so 2420` and FIPS 204 accepts the message and signature read in it.
   * `dfq44g3_verify_iff_fullR_sel`: the same with the refill branch proved (`PermEnv`, `FwdRaw44G`). -/
import L20b.Spec
import L20b.Reject

set_option autoImplicit false
set_option relaxedAutoImplicit false

namespace L20b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q
open MLDSA.KS.Host (Abi3 SigAt verdict keccakF cdBytes cdBytes_length cdBytes_at)
open MLDSA.KS.Dec (selector)

/-- The frame theorem of `verify(bytes,bytes32,bytes)` of DFQ44G3 on the bytes of the calldata. -/
theorem dfq44g3_verify_iff_full_cd (KC : Env3 → Prop) (FS : L19e.FwdSpec44G KC) (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (E : Env3) (xs : Nat → Nat) (impl helper fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv44G3S E xs key L16i.hS impl helper fw T KC callee addr dir)
    (RS : RefillSpec44G E key L16i.hS keccakF fw helper dir) (po so : Nat) (A : Abi3 E po so 2420) :
    Ends5 E xs (.ret (verdict true)) ↔
      FIPS204.Verdict .l44 pk (cdBytes E 36 32) (cdBytes E (4 + so + 32) 2420) [] true :=
  dfq44g3_verify_iff_full KC FS pk key hkey hpk E xs impl helper fw T callee addr dir X RS po so _ _
    (by rw [cdBytes_length]; exact A) (cdBytes_length E 36 32)
    (fun i hi => cdBytes_at E 36 32 i (by rw [cdBytes_length]; exact hi)) (cdBytes_at E _ _)

/-- **`verify(bytes,bytes32,bytes)` of DFQ44G3 from the selector**: the frame returns the success word iff the
    calldata is that of verify3 with an empty key argument and a signature of 2420 bytes and FIPS 204 accepts the
    message and signature read in it. -/
theorem dfq44g3_verify_iff_full_sel (KC : Env3 → Prop) (FS : L19e.FwdSpec44G KC) (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (E : Env3) (xs : Nat → Nat) (impl helper fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv44G3S E xs key L16i.hS impl helper fw T KC callee addr dir)
    (RS : RefillSpec44G E key L16i.hS keccakF fw helper dir)
    (hsel : selector E.toEnv.cd = 0x24ad318) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64) :
    Ends5 E xs (.ret (verdict true)) ↔ ∃ po so, Abi3 E po so 2420 ∧
      FIPS204.Verdict .l44 pk (cdBytes E 36 32) (cdBytes E (4 + so + 32) 2420) [] true := by
  constructor
  · intro hok
    obtain ⟨po, so, A⟩ := abi3_of_ok44G E xs impl helper fw T X.host hsel h4 hsz hok
    exact ⟨po, so, A, (dfq44g3_verify_iff_full_cd KC FS pk key hkey hpk E xs impl helper fw T callee addr dir X RS
      po so A).mp hok⟩
  · intro ⟨po, so, A, hv⟩
    exact (dfq44g3_verify_iff_full_cd KC FS pk key hkey hpk E xs impl helper fw T callee addr dir X RS po so A).mpr hv

/-- **From the selector 0x24ad318 alone** (4 ≤ cdsize < 2^64), refill proved. -/
theorem dfq44g3_verify_iff_fullR_sel (KC : Env3 → Prop) (FS : L19e.FwdSpec44G KC) (FR : FwdRaw44G KC) (pk : Bytes)
    (key : Key) (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (E : Env3) (xs : Nat → Nat) (impl helper fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv44G3S E xs key L16i.hS impl helper fw T KC callee addr dir)
    (PE : MLDSA.KS.Host.PermEnv E helper keccakF)
    (hsel : selector E.toEnv.cd = 0x24ad318) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64) :
    Ends5 E xs (.ret (verdict true)) ↔ ∃ po so, Abi3 E po so 2420 ∧
      FIPS204.Verdict .l44 pk (cdBytes E 36 32) (cdBytes E (4 + so + 32) 2420) [] true :=
  dfq44g3_verify_iff_full_sel KC FS pk key hkey hpk E xs impl helper fw T callee addr dir X
    (refillSpec44G_of KC FR key L16i.hS E xs impl helper fw T callee addr dir X keccakF PE) hsel h4 hsz

end L20b

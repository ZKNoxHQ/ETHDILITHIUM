/- SPDX-License-Identifier: MIT
   L16k: kernel checks on concrete bytes for the witness (L16k/Witness.lean): the first bytes of the two runtimes,
   the bytes of the ACVP key contracts, tr of the ACVP key. Kept apart for the memory of the kernel checks. -/
import L16d.CodeS
import L16d.CodeC
import L16f.SlabCAcvp
import L5j.Key

set_option autoImplicit false

namespace L16k.W
open MLDSA MLDSA.KS L3c

theorem rtS_bytes : segOK L16d.TOP L16d.S.N L16d.ps 0 [0x7f] = true ∧
    segOK L16d.TOP L16d.S.N L16d.ps 33 [0x80, 0x30] = true := by decide +kernel

theorem rtC_bytes : segOK L16d.TOP L16d.C.N L16d.ps 0 [0x7f] = true ∧
    segOK L16d.TOP L16d.C.N L16d.ps 33 [0x80, 0x30] = true := by decide +kernel

theorem acvp_bytes : (L16c.acvpCode ++ L16c.acvpTr).all (· < 256) = true := by decide +kernel
theorem acvpC_bytes : (L16f.acvpCodeC ++ L16f.acvpTrC).all (· < 256) = true := by decide +kernel
theorem acvp_tr : L16c.acvpTr = L5j.K.keyLit.tr.map UInt8.toNat := by decide
end L16k.W

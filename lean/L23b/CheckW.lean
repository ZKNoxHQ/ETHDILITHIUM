/- SPDX-License-Identifier: MIT
   L23b: the two walks of the wire image (14,781 bytes below its metadata), each in the kernel: the seal
   (`checkW`) and the JUMPDESTs of the devnet runtime as instruction starts (`scanW`). -/
import L23b.Meta
import L23b.Dev
import MLDSA.KS.Wire.Image
set_option autoImplicit false
set_option relaxedAutoImplicit false

namespace L23b
open MLDSA.KS.Wire (wireByte wireFree wireJD)

/-- The start of the metadata of ZKNOX_mldsa_wire (the byte before it is INVALID). -/
def wsW : Nat := 14781

/-- **ZKNOX_mldsa_wire as deployed on HegotaDevnet** (immutables 0). -/
def devCodeW (p : Nat) : Nat := if p < wsW then wireByte p else devWireMeta.getD (p - wsW) 0

theorem checkW : L15.wcheck wireByte wsW
    (fun p => wireFree p && (decide (p + rdLen (wireByte p) < wsW) || wireByte p == 0xfe)) wsW 0 = true := by
  decide +kernel

theorem scanW : scanR devCodeW wsW 0 wireJD = true := by decide +kernel

end L23b

/- SPDX-License-Identifier: MIT
   The slab phase of ML-DSA-44: the terminal records feed the key contracts.

   `slab_terminal`: a key contract whose input words are those of the
   records first .. first + nq - 1 of the terminal (as the host hands them
   over: DFQ44X2 gives each of its three contracts the records of its own
   quartets) returns, for every row r and quartet, Noble's two lazy inverse
   layers of A·ẑ - t1·ĉ, where ẑ_j and ĉ are the NTT of the four responses
   and of the challenge given to the forward kernel (`ForwardOutN 5`). -/
import L5.TSpec44
import L5.Slab44Spec

set_option autoImplicit false

namespace MLDSA.KS.S44
open MLDSA MLDSA.KS MLDSA.KS.Evm
open MLDSA.KS.QTerm (phi gainZ zOff)
open MLDSA.KS.L5 (ForwardOutN)

/-- Column j of NTT coefficient k: the four responses, then the challenge. -/
def nttCols (u : Nat → Poly) (k j : Nat) : Nat := (transformE false (u j)).getD k 0

theorem slab_terminal (key : Key) (u : Nat → Poly) (cdT cd : Nat → UInt8) (hf : ForwardOutN 5 cdT u)
    (first nq st : Nat) (hnq : nq ≤ 64) (hfirst : first + nq ≤ 64)
    (hst : 32*nq + 24 ≤ st) (hst' : st * 3 + 32 * nq + 56 < 65536) (rest : List UInt8)
    (hw : ∀ m, m < nq → ∀ off, off ≤ 96 →
      cdword cd (136*m + off) = wordN 32 (QT44.termMem cdT) (QT44.recA (first + m) + off)) :
    exec (slabCode key first nq st ++ rest) cd = .returned (slabOut cd nq st (keyK first) (keyAA key first)) ∧
    ∀ r m, r < 4 → m < nq →
      wordN 32 (slabMem cd nq st (keyK first) (keyAA key first)) (outAt st r m) =
        quartetWord key r (first + m) (nttCols u) := by
  apply slab_rows key first nq st hnq hfirst hst hst' cd rest
  intro m hm i hi
  have hz : zOff i ≤ 96 := by
    rcases (show i = 0 ∨ i = 1 ∨ i = 2 ∨ i = 3 by omega) with rfl|rfl|rfl|rfl <;> decide
  rw [hw m hm (zOff i) hz, show QT44.recA (first + m) + zOff i = QT44.zA (first + m) i from rfl,
    QT44.record_z cdT u hf (first + m) i (by omega) hi]
  rfl

end MLDSA.KS.S44

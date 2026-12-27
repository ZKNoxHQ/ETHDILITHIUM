/- SPDX-License-Identifier: MIT
   The words of a block of the 44 response decoder as lanes of fields (from Route44). -/
import L5e.Route44

set_option autoImplicit false

namespace MLDSA.KS.L5e
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Bits
open MLDSA.KS.Inv (pk)
open MLDSA.KS.Dec (cdword_shift)

/-- A lane of the routed word: three fields at bits 0, 26 and 44. -/
def lane3 (fB fA fC : Nat) : Nat := fB + 2^26 * fA + 2^44 * fC

theorem block44_words (cd : Nat → UInt8) (b : Nat) :
    Yw44 cd b = pk (lane3 (zfld44 cd (12 * b + 4)) (zfld44 cd (12 * b + 0)) (zfld44 cd (12 * b + 8))) (lane3 (zfld44 cd (12 * b + 5)) (zfld44 cd (12 * b + 1)) (zfld44 cd (12 * b + 9)))
      (lane3 (zfld44 cd (12 * b + 6)) (zfld44 cd (12 * b + 2)) (zfld44 cd (12 * b + 10))) (lane3 (zfld44 cd (12 * b + 7)) (zfld44 cd (12 * b + 3)) (zfld44 cd (12 * b + 11))) ∧
    wand E13 (wshr 26 (Yw44 cd b)) = pk (zfld44 cd (12 * b + 0)) (zfld44 cd (12 * b + 1)) (zfld44 cd (12 * b + 2)) (zfld44 cd (12 * b + 3)) ∧
    wand E13 (Yw44 cd b) = pk (zfld44 cd (12 * b + 4)) (zfld44 cd (12 * b + 5)) (zfld44 cd (12 * b + 6)) (zfld44 cd (12 * b + 7)) ∧
    wand E13 (wshr 44 (Yw44 cd b)) = pk (zfld44 cd (12 * b + 8)) (zfld44 cd (12 * b + 9)) (zfld44 cd (12 * b + 10)) (zfld44 cd (12 * b + 11)) := by
  obtain ⟨h1, h2, h3, h4⟩ := std_words (fun i => cd (27 * b + i))
  rw [Ystd_shift, cdword_shift] at h1 h2 h3 h4
  refine ⟨?_, ?_, ?_, ?_⟩
  · rw [h1]
    simp only [yE, catE]
    rw [ent_field cd b 26 4 (by decide), ent_field cd b 18 0 (by decide), ent_field cd b 20 8 (by decide),
      ent_field cd b 26 5 (by decide), ent_field cd b 18 1 (by decide), ent_field cd b 20 9 (by decide),
      ent_field cd b 26 6 (by decide), ent_field cd b 18 2 (by decide), ent_field cd b 20 10 (by decide),
      ent_field cd b 26 7 (by decide), ent_field cd b 18 3 (by decide), ent_field cd b 20 11 (by decide)]
    generalize zfld44 cd (12 * b + 0) = a0, zfld44 cd (12 * b + 1) = a1, zfld44 cd (12 * b + 2) = a2, zfld44 cd (12 * b + 3) = a3, zfld44 cd (12 * b + 4) = a4, zfld44 cd (12 * b + 5) = a5, zfld44 cd (12 * b + 6) = a6, zfld44 cd (12 * b + 7) = a7, zfld44 cd (12 * b + 8) = a8, zfld44 cd (12 * b + 9) = a9, zfld44 cd (12 * b + 10) = a10, zfld44 cd (12 * b + 11) = a11
    clear h1 h2 h3 h4
    simp only [pk, lane3, Nat.reducePow]; omega
  · rw [h2]
    simp only [aE, catE]
    rw [ent_field cd b 64 0 (by decide), ent_field cd b 64 1 (by decide), ent_field cd b 64 2 (by decide),
      ent_field cd b 64 3 (by decide)]
    clear h1 h2 h3 h4
    unfold pk; omega
  · rw [h3]
    simp only [bE, catE]
    rw [ent_field cd b 64 4 (by decide), ent_field cd b 64 5 (by decide), ent_field cd b 64 6 (by decide),
      ent_field cd b 64 7 (by decide)]
    clear h1 h2 h3 h4
    unfold pk; omega
  · rw [h4]
    simp only [cE, catE]
    rw [ent_field cd b 64 8 (by decide), ent_field cd b 64 9 (by decide), ent_field cd b 64 10 (by decide),
      ent_field cd b 64 11 (by decide)]
    clear h1 h2 h3 h4
    unfold pk; omega

end MLDSA.KS.L5e

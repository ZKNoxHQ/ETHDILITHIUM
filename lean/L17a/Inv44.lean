/- SPDX-License-Identifier: MIT
   L17a: the inverse part of the generic ML-DSA-44 matrix kernel is the one of the ML-DSA-65 kernel, hence KS's
   inverse kernel (L12c), and the kernel reaches its (ML-DSA-44) phase tail with the memory of the last inverse
   layers.

   * `mtail44_ks`: the ML-DSA-44 kernel's tail (`L17a.mtail`, run after the 64 dot groups) is L12c's
     `mOps preM ++ (colsA ++ (col2End ++ _))`, op for op, followed by the ML-DSA-44 phase tail `mphase44` (byte
     20132 on, w1 with γ2 = (q−1)/88, 6-bit packing, 192 bytes; it uses BYTE).
   * `mtail44_run`: from 64 canonical windows the tail reaches `mphase44` with KS's memory `memCols` and the two
     stored words (the statement of L12c's `mtail_run`, same proof).
   * `matrix44_mphase`: the matrix kernel's program on a `MatrixIn44` input reaches `mphase44` with the windows
     `yA (rawX44 K Z)` (nist-lean's array after two inverse layers).
   * `matrix44_digit`: every 64-bit digit of the words left for the phase tail decodes, with any hint bit, to
     UseHint of `invScaled (transformE true (rawX44 K Z))` at that coefficient (L12c's `matrix65_digit`, whose
     proof does not depend on the level of the lanes). -/
import L17a.Group44
import L12c.KsLink
set_option autoImplicit false

namespace L17a
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Inv
open L12c (preM colsA col2End mOps sim wf_preM winL mcols_run colOpsAll_split run_nocdl colsA_nocdl endSwap
  cdword_cdOf cdOf yA yA_lt groups_word lanesMem_lt vOf_A2)

/-- The length of L12c's prefix of the tail (header, octets, blocks, columns, the end of the last column). -/
def tailPre : Nat := (mOps preM ++ (colsA ++ col2End)).length

/-- **The phase tail of the ML-DSA-44 matrix kernel** (from byte 20132 on). -/
def mphase44 : List Op := mtail.drop tailPre

/-- **The tail of the ML-DSA-44 matrix kernel is L12c's prefix (the KS inverse kernel) and its phase tail.** -/
theorem mtail44_ks : mtail = mOps preM ++ (colsA ++ (col2End ++ mphase44)) := by decide +kernel

/-- The run of the tail to the phase tail (L12c's `mtail_run` for the ML-DSA-44 kernel). -/
theorem mtail44_run (cd : Nat → UInt8) (y : Nat → Nat → Nat) (m0 : Nat → Nat) (hb : ∀ a, m0 a < 256)
    (hy : ∀ n l, y n l < 8380417) (hw : ∀ n, n < 64 → wordAt m0 (24 + 32 * n) = pk (y n 0) (y n 1) (y n 2) (y n 3))
    (z0 z1 z2 z3 z4 z5 z6 : Nat) :
    run cd mtail (.running ⟨[z0, z1, z2, z3, z4, z5, z6], m0⟩) =
      run cd mphase44 (.running ⟨[z4, W4 (uu y 1 0), W4 (uu y 1 4)],
        mstore (mstore (memCols y m0) 856 (colWord (uu y) 2 3)) 1368 (colWord (uu y) 2 5)⟩) := by
  have hcd := cdword_cdOf m0 hb
  have hC : CdIn (cdOf m0) y := ⟨hy, fun n hn => (hcd _).trans (hw n hn)⟩
  rw [mtail44_ks, run_append, run_append, run_append]
  rw [sim cd (cdOf m0) preM none winL _ m0 wf_preM (fun _ h => by cases h) (fun a _ => (hcd a).symm)]
  have K := mcols_run (cdOf m0) y hC m0 z0 z1 z2 z3 z4 z5 z6
  rw [colOpsAll_split, run_append] at K
  have hn := run_nocdl cd (cdOf m0) colsA (run (cdOf m0) preM (.running ⟨[z0, z1, z2, z3, z4, z5, z6], m0⟩))
    (fun op hop => colsA_nocdl op (List.mem_append_left _ hop))
  rw [hn, endSwap (cdOf m0) cd _ _ _ _ _ K]

/-- **The generic ML-DSA-44 matrix kernel's program reaches its phase tail** with KS's memory of the last three
    inverse layers on the windows `yA (rawX44 K Z)`. -/
theorem matrix44_mphase (cd : Nat → UInt8) (K Z : Nat → Nat → Nat) (h : MatrixIn44 cd K Z) :
    run cd matrixProg (.running ⟨[], fun _ => 0⟩) = run cd mphase44 (.running ⟨[0x44e62f00000000000000000000000000011f13,
        W4 (uu (yA (rawX44 K Z)) 1 0), W4 (uu (yA (rawX44 K Z)) 1 4)],
      mstore (mstore (memCols (yA (rawX44 K Z)) (groupsMem cd)) 856 (colWord (uu (yA (rawX44 K Z))) 2 3))
        1368 (colWord (uu (yA (rawX44 K Z))) 2 5)⟩) := by
  unfold matrixProg
  rw [run_append, matrix44_groups, show regs = [0xffffffff00000000ffffffff, 0x3ff000800000000100000000000000003ff000800000,
    L12.dln02, 8380417, 0x44e62f00000000000000000000000000011f13, 0x1ff800400000000000000000000000001ff8004000000,
    128] from rfl]
  have hg := groups44_noble cd K Z h
  have hb : ∀ a, groupsMem cd a < 256 := fun a => by rw [hg]; exact lanesMem_lt _ a
  have hw : ∀ n, n < 64 → wordAt (groupsMem cd) (24 + 32 * n) =
      pk (yA (rawX44 K Z) n 0) (yA (rawX44 K Z) n 1) (yA (rawX44 K Z) n 2) (yA (rawX44 K Z) n 3) :=
    fun n hn => by rw [hg]; exact groups_word _ n hn
  exact mtail44_run cd _ _ hb (yA_lt _) hw _ _ _ _ _ _ _

/-- **Every digit of the words left for the ML-DSA-44 phase tail** (64-bit digit l of the word of column c,
    block j), decoded with any hint bit, is UseHint (at any level p, here .l44) of nist-lean's scaled inverse NTT of
    the row at coefficient 32j + 4c + ρ(l) (L12c's `matrix65_digit` for the ML-DSA-44 raw lanes). -/
theorem matrix44_digit (p : Level) (K Z : Nat → Nat → Nat) (c j l : Nat) (hc : c < 8) (hj : j < 8) (hl : l < 4)
    (hb : Bool) :
    Phase.fromDigit p (Phase.digit (colWord (uu (yA (rawX44 K Z))) c j : Int) l) hb =
      hintNoble p (invScaled (transformE true (rawX44 K Z)) (32 * j + 4 * c + rho l)) hb := by
  rw [colWord_hint p _ (yA_lt _) c j hc hj l hl hb, resid_eq _ c j l hc hj hl, vOf_A2]

end L17a

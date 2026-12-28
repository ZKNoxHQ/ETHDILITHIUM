/- SPDX-License-Identifier: MIT
   L12d: the whole generic ML-DSA-65 matrix kernel against nist-lean.

   * `matrix65_returns`: on an input `MatrixIn65 cd K Z` (L12b), the deployed matrix kernel returns 128 bytes,
     KS's w1 bytes of the windows `yA (rawX K Z)` with the hint mask of the calldata word at 0x4830.
   * `matrix65_noble`: these bytes are Noble's w1 encoding (packN 4) of UseHint of nist-lean's scaled inverse NTT of
     the raw lanes, coefficient k with hint bit k of the mask.
   * `matrix65_row`: on the input of row i (key fields `Krow key i`, NTT values `Zrow z c`), with hint bits of row i
     equal to the mask bits, the returned bytes are nist-lean's `evmRow .l65 key z c h err i` (for every phase
     error `err`) and its `nobleRow`. -/
import L12d.TailSpec65
import L12c.KsLink
import L12b.Noble2
import MLDSA.KS.Inv.Row
set_option autoImplicit false

namespace L12d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Inv L12c

theorem groupsMem_lt (cd : Nat → UInt8) (K Z : Nat → Nat → Nat) (h : L12b.MatrixIn65 cd K Z) (a : Nat) :
    L12.groupsMem cd a < 256 := by
  rw [L12b.groups65_noble cd K Z h]; exact lanesMem_lt _ a

/-- **The generic ML-DSA-65 matrix kernel returns KS's w1 bytes** of its windows, with the mask at 0x4830. -/
theorem matrix65_returns (cd : Nat → UInt8) (K Z : Nat → Nat → Nat) (h : L12b.MatrixIn65 cd K Z) :
    exec L12.matrix65Code cd =
      .returned ((List.range 128).map fun b => w1Byte (yA (L12b.rawX K Z)) (cdword cd 0x4830) b) := by
  rw [matrix65_mphase cd K Z h]
  exact mphase_spec _ _ (groupsMem_lt cd K Z h) cd

/-- UseHint of nist-lean's scaled inverse NTT of v, coefficient k with the hint bit k of the mask. -/
def w1Of (v : Array Nat) (mask : Nat) : List Nat :=
  (List.range 256).map fun k => hintNoble .l65 (invScaled v k) (mask.testBit k)

/-- **The returned bytes are Noble's w1 encoding of UseHint of the scaled inverse NTT of the raw lanes.** -/
theorem matrix65_noble (K Z : Nat → Nat → Nat) (mask : Nat) :
    (List.range 128).map (fun b => UInt8.ofNat (w1Byte (yA (L12b.rawX K Z)) mask b)) =
      emitLE 128 (packN 4 (w1Of (transformE true (L12b.rawX K Z)) mask)) := by
  rw [w1_noble _ (yA_lt _) mask]
  unfold w1Coeffs w1Of
  rw [vOf_A2]

/-- The bound of `transformE_rawX` from the bounds of `MatrixIn65`. -/
theorem rawX_bound (cd : Nat → UInt8) (key : Key) (z : Vec) (c : Array Nat) (i : Nat)
    (h : L12b.MatrixIn65 cd (L12b.Krow key i) (L12b.Zrow z c)) :
    ∀ m, m < 256 → L12b.Zrow z c 5 m * L12b.Krow key i 5 m ≤ L12b.OFFW := by
  intro m hm
  have hz := h.zb 5 m (by decide) hm
  have hk := h.kb 5 m (by decide) hm
  unfold L12b.OFFW
  exact Nat.mul_le_mul (by omega) (by omega)

/-- **Row i of nist-lean's w1 from the matrix kernel**: on the input of row i whose hint bits are the bits of the
    calldata word at 0x4830, the kernel returns `evmRow .l65 key z c h err i` (= `nobleRow`), for every `err`. -/
theorem matrix65_row (cd : Nat → UInt8) (key : Key) (z : Vec) (c : Array Nat) (hR : Rows) (err : PhaseError)
    (i : Nat) (h : L12b.MatrixIn65 cd (L12b.Krow key i) (L12b.Zrow z c))
    (hbits : ∀ k, k < 256 → (hR[i]?.getD (fun _ => false)) k = (cdword cd 0x4830).testBit k) :
    ∃ B : List Nat, exec L12.matrix65Code cd = .returned B ∧
      B.map UInt8.ofNat = evmRow .l65 key z c hR err i ∧ B.map UInt8.ofNat = nobleRow .l65 key z c hR i := by
  refine ⟨_, matrix65_returns cd _ _ h, ?_⟩
  have hn : List.map UInt8.ofNat ((List.range 128).map (fun b => w1Byte (yA (L12b.rawX (L12b.Krow key i)
      (L12b.Zrow z c))) (cdword cd 0x4830) b)) = nobleRow .l65 key z c hR i := by
    rw [List.map_map]
    refine (matrix65_noble _ _ _).trans ?_
    rw [L12b.transformE_rawX key z c i (rawX_bound cd key z c i h)]
    unfold nobleRow w1Of
    simp only [dot_eq, transform_eq]
    show emitLE 128 _ = emitLE (32 * 4) _
    congr 2
    apply List.map_congr_left
    intro k hk
    rw [hbits k (List.mem_range.mp hk)]
  exact ⟨by rw [row_eq]; exact hn, hn⟩

end L12d

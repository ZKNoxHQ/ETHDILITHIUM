/- SPDX-License-Identifier: MIT
   L17c: the whole generic ML-DSA-44 matrix kernel against nist-lean (with BYTE).

   * `matrix44_pre`: the kernel's program up to its phase tail (registers, 64 groups, KS's inverse kernel; no BYTE)
     leaves the stack and memory of L17a's `matrix44_mphase`, as a `run`.
   * `matrix44_returns`: on an input `MatrixIn44 cd K Z` (L17a), the deployed matrix kernel, run in the
     straight-line model extended with BYTE (`execB`), returns the 192 bytes `w1Bytes44` of the windows
     `yA (rawX44 K Z)` with the hint mask of the calldata word 0x3c28.
   * `matrix44_noble`: these bytes are Noble's w1 encoding (packN 6) of UseHint (.l44) of nist-lean's scaled inverse
     NTT of the raw lanes, coefficient k with hint bit k of the mask.
   * `matrix44_row`: on the input of row i (`Krow44 key i`, `Zrow44 z c`), with the hint bits of row i equal to the
     mask bits, the returned bytes are nist-lean's `evmRow .l44 key z c h err i` (for every phase error) and its
     `nobleRow`. `matrix44_row_reach3`: the same in the pc-based semantics (Reach3) of any environment whose code
     is the kernel. -/
import L17c.PhaseRun44
import L17a.Inv44
import L17a.Image44
set_option autoImplicit false

namespace L17c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Inv MLDSA.KS.Evm2 MLDSA.KS.Evm3
open L12c (preM colsA col2End mOps sim wf_preM winL mcols_run colOpsAll_split run_nocdl colsA_nocdl endSwap
  cdword_cdOf cdOf yA yA_lt groups_word lanesMem_lt)

/-- The kernel's program before its phase tail. -/
def preProg : List Op := L17a.mhdr ++ L17a.groups ++ (mOps preM ++ (colsA ++ col2End))

theorem matrixProg_split : L17a.matrixProg = preProg ++ L17a.mphase44 := by
  rw [show L17a.matrixProg = L17a.mhdr ++ L17a.groups ++ L17a.mtail from rfl, L17a.mtail44_ks]
  unfold preProg
  simp only [List.append_assoc]

def noByte : Op → Bool
  | .other b => b != 26
  | _ => true

theorem preProg_noByte : preProg.all noByte = true := by decide +kernel

theorem preProg_ne : ∀ op ∈ preProg, op ≠ .other 26 := by
  intro op hop he
  have := List.all_eq_true.mp preProg_noByte op hop
  rw [he] at this
  exact absurd this (by decide)

/-- **The kernel up to its phase tail** (the state of L17a's `matrix44_mphase`). -/
theorem matrix44_pre (cd : Nat → UInt8) (K Z : Nat → Nat → Nat) (h : L17a.MatrixIn44 cd K Z) :
    run cd preProg (.running ⟨[], fun _ => 0⟩) = .running ⟨[0x44e62f00000000000000000000000000011f13,
        W4 (uu (yA (L17a.rawX44 K Z)) 1 0), W4 (uu (yA (L17a.rawX44 K Z)) 1 4)],
      L12d.memP (yA (L17a.rawX44 K Z)) (L17a.groupsMem cd)⟩ := by
  unfold preProg
  rw [run_append, L17a.matrix44_groups, show L17a.regs = [0xffffffff00000000ffffffff,
    0x3ff000800000000100000000000000003ff000800000, L12.dln02, 8380417, 0x44e62f00000000000000000000000000011f13,
    0x1ff800400000000000000000000000001ff8004000000, 128] from rfl]
  have hg := L17a.groups44_noble cd K Z h
  have hb : ∀ a, L17a.groupsMem cd a < 256 := fun a => by rw [hg]; exact lanesMem_lt _ a
  have hw : ∀ n, n < 64 → wordAt (L17a.groupsMem cd) (24 + 32 * n) =
      pk (yA (L17a.rawX44 K Z) n 0) (yA (L17a.rawX44 K Z) n 1) (yA (L17a.rawX44 K Z) n 2)
        (yA (L17a.rawX44 K Z) n 3) :=
    fun n hn => by rw [hg]; exact groups_word _ n hn
  have hy := yA_lt (L17a.rawX44 K Z)
  generalize L17a.groupsMem cd = m0 at hb hw ⊢
  generalize yA (L17a.rawX44 K Z) = y at hy hw ⊢
  have hcd := cdword_cdOf m0 hb
  have hC : CdIn (cdOf m0) y := ⟨hy, fun n hn => (hcd _).trans (hw n hn)⟩
  rw [run_append, run_append]
  rw [sim cd (cdOf m0) preM none winL _ m0 wf_preM (fun _ h => by cases h) (fun a _ => (hcd a).symm)]
  have K := mcols_run (cdOf m0) y hC m0 0xffffffff00000000ffffffff 0x3ff000800000000100000000000000003ff000800000
    L12.dln02 8380417 0x44e62f00000000000000000000000000011f13 0x1ff800400000000000000000000000001ff8004000000 128
  rw [colOpsAll_split, run_append] at K
  have hn := run_nocdl cd (cdOf m0) colsA (run (cdOf m0) preM (.running ⟨[0xffffffff00000000ffffffff,
    0x3ff000800000000100000000000000003ff000800000, L12.dln02, 8380417, 0x44e62f00000000000000000000000000011f13,
    0x1ff800400000000000000000000000001ff8004000000, 128], m0⟩))
    (fun op hop => colsA_nocdl op (List.mem_append_left _ hop))
  rw [hn, endSwap (cdOf m0) cd _ _ _ _ _ K]
  rfl

/-- **The generic ML-DSA-44 matrix kernel returns the 192 bytes `w1Bytes44`** of its windows, with the mask at
    calldata 0x3c28 (straight-line semantics with BYTE). -/
theorem matrix44_returns (cd : Nat → UInt8) (K Z : Nat → Nat → Nat) (h : L17a.MatrixIn44 cd K Z) :
    execB L17a.matrix44Code cd = .returned (w1Bytes44 (yA (L17a.rawX44 K Z)) (cdword cd 0x3c28)) := by
  have hb : ∀ a, L17a.groupsMem cd a < 256 := fun a => by
    rw [L17a.groups44_noble cd K Z h]; exact lanesMem_lt _ a
  unfold execB
  rw [L17a.matrix44_decode, matrixProg_split, runB_append, runB_eq_run cd preProg preProg_ne,
    matrix44_pre cd K Z h, mphase44_spec _ _ hb]

/-- UseHint (.l44) of nist-lean's scaled inverse NTT of v, coefficient k with hint bit k of the mask. -/
def w1Of44 (v : Array Nat) (mask : Nat) : List Nat :=
  (List.range 256).map fun k => hintNoble .l44 (invScaled v k) (mask.testBit k)

theorem rho_rho : ∀ r, r < 4 → rho (rho r) = r := by decide

theorem w1c44_noble (K Z : Nat → Nat → Nat) (mask m : Nat) (hm : m < 256) :
    w1c44 (yA (L17a.rawX44 K Z)) mask m = hintNoble .l44 (invScaled (transformE true (L17a.rawX44 K Z)) m)
      (mask.testBit m) := by
  unfold w1c44
  rw [L17a.matrix44_digit .l44 K Z (m / 4 % 8) (m / 32) (rho (m % 4)) (by omega) (by omega)
    (by have := Nat.mod_lt m (show 0 < 4 by decide); unfold rho; rcases (show m % 4 = 0 ∨ m % 4 = 1 ∨ m % 4 = 2 ∨
      m % 4 = 3 by omega) with e | e | e | e <;> rw [e] <;> decide),
    rho_rho _ (Nat.mod_lt _ (by decide)), show 32 * (m / 32) + 4 * (m / 4 % 8) + m % 4 = m by omega]

/-- **The returned bytes are Noble's w1 encoding (6 bits) of UseHint of the scaled inverse NTT of the raw lanes.** -/
theorem matrix44_noble (K Z : Nat → Nat → Nat) (mask : Nat) :
    (w1Bytes44 (yA (L17a.rawX44 K Z)) mask).map UInt8.ofNat =
      emitLE 192 (packN 6 (w1Of44 (transformE true (L17a.rawX44 K Z)) mask)) := by
  have e : (List.range 256).map (w1c44 (yA (L17a.rawX44 K Z)) mask) =
      w1Of44 (transformE true (L17a.rawX44 K Z)) mask := by
    unfold w1Of44
    exact List.map_congr_left fun m hm => w1c44_noble K Z mask m (List.mem_range.mp hm)
  unfold w1Bytes44 emitLE
  rw [e, List.map_map]
  refine List.map_congr_left fun x _ => ?_
  apply UInt8.toNat.inj
  show (UInt8.ofNat _).toNat = (UInt8.ofNat _).toNat
  rw [u8, u8, Nat.mod_mod, Nat.shiftRight_eq_div_pow]

/-- **Row i of nist-lean's w1 from the ML-DSA-44 matrix kernel**: on the input of row i whose hint bits are the bits
    of the calldata word at 0x3c28, the kernel returns `evmRow .l44 key z c h err i` (= `nobleRow`), for every
    `err`. -/
theorem matrix44_row (cd : Nat → UInt8) (key : Key) (z : Vec) (c : Array Nat) (hR : Rows) (err : PhaseError)
    (i : Nat) (h : L17a.MatrixIn44 cd (L17a.Krow44 key i) (L17a.Zrow44 z c))
    (hbits : ∀ k, k < 256 → (hR[i]?.getD (fun _ => false)) k = (cdword cd 0x3c28).testBit k) :
    ∃ B : List Nat, execB L17a.matrix44Code cd = .returned B ∧
      B.map UInt8.ofNat = evmRow .l44 key z c hR err i ∧ B.map UInt8.ofNat = nobleRow .l44 key z c hR i := by
  refine ⟨_, matrix44_returns cd _ _ h, ?_⟩
  have hn : (w1Bytes44 (yA (L17a.rawX44 (L17a.Krow44 key i) (L17a.Zrow44 z c))) (cdword cd 0x3c28)).map
      UInt8.ofNat = nobleRow .l44 key z c hR i := by
    refine (matrix44_noble _ _ _).trans ?_
    rw [L17a.transformE_rawX44 key z c i (fun m hm => L17a.prod44_le _ _ (h.zb 4 m (by decide) hm)
      (h.kb 4 m (by decide) hm))]
    unfold nobleRow w1Of44
    simp only [dot_eq, transform_eq]
    show emitLE 192 _ = emitLE (32 * 6) _
    congr 2
    apply List.map_congr_left
    intro k hk
    rw [hbits k (List.mem_range.mp hk)]
  exact ⟨by rw [row_eq]; exact hn, hn⟩

/-- **The same in the pc-based semantics**: any environment whose code is the kernel reaches RETURN with the bytes
    of `evmRow .l44` (= `nobleRow`) of row i. -/
theorem matrix44_row_reach3 (F : Env3) (hc : ∀ p, F.toEnv.code p = (L17a.matrix44Code.getD p 0).toNat)
    (key : Key) (z : Vec) (c : Array Nat) (hR : Rows) (err : PhaseError) (i : Nat)
    (h : L17a.MatrixIn44 F.toEnv.cd (L17a.Krow44 key i) (L17a.Zrow44 z c))
    (hbits : ∀ k, k < 256 → (hR[i]?.getD (fun _ => false)) k = (cdword F.toEnv.cd 0x3c28).testBit k) :
    ∃ B m', Reach3 F (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret B, m') ∧
      B.map UInt8.ofNat = evmRow .l44 key z c hR err i ∧ B.map UInt8.ofNat = nobleRow .l44 key z c hR i := by
  obtain ⟨B, hB, e1, e2⟩ := matrix44_row F.toEnv.cd key z c hR err i h hbits
  obtain ⟨m', hm⟩ := execB_reach3 F _ hc B hB
  exact ⟨B, m', hm, e1, e2⟩

end L17c

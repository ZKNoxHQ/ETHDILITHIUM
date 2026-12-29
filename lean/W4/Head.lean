/- SPDX-License-Identifier: MIT
   W4: from the entry of the common part (7385) to the entry of A (7784): the frame of the expanded key, the template
   of rho when some polynomial is derived, tr, and t1 in its two forms. -/
import W4.Tpl
import W4.Entry
import W4.N.Ntt

set_option autoImplicit false
set_option linter.deprecated false

namespace W4
open X4 (X4Perm)
open L6c MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host

/-- The bytes of the expanded key of a level. -/
def lenK (p : Level) : Nat := 1056 * (p.k * p.l + p.k) + 96

/-- The memory after the header: the slots, and everything else as before outside the template. -/
structure HdrMem (p : Level) (B : Nat) (mem m : Nat → Nat) : Prop where
  bytes : ∀ x, m x < 256
  sN : wordAt m 192 = lenK p
  spk : wordAt m 224 = B + 4480
  sB : wordAt m 320 = B
  frame : ∀ x, ¬ (64 ≤ x ∧ x < 96) → ¬ (192 ≤ x ∧ x < 256) → ¬ (320 ≤ x ∧ x < 352) →
    ¬ (B + 3520 ≤ x ∧ x < B + 4320) → m x = mem x

theorem hdrMem_base (p : Level) (B e : Nat) (mem : Nat → Nat) (hB : B < 2^64) (hB0 : 352 ≤ B) (hm : ∀ x, mem x < 256) :
    HdrMem p B mem (mstore (mstore (mstore (mstore mem 320 B) 224 (B + 4480)) 192 (lenK p)) 64 e) := by
  have hN : lenK p < 2^256 := by unfold lenK; cases p <;> decide
  refine ⟨Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ hm))), ?_, ?_, ?_, ?_⟩
  · rw [wordAt_mstore_ne _ _ _ _ (by omega)]; exact Rec.wordAt_mstore _ _ _ hN
  · rw [wordAt_mstore_ne _ _ _ _ (by omega), wordAt_mstore_ne _ _ _ _ (by omega)]
    exact Rec.wordAt_mstore _ _ _ (by omega)
  · rw [wordAt_mstore_ne _ _ _ _ (by omega), wordAt_mstore_ne _ _ _ _ (by omega), wordAt_mstore_ne _ _ _ _ (by omega)]
    exact Rec.wordAt_mstore _ _ _ (by omega)
  · intro x h1 h2 h3 _
    rw [Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega),
      Rec.mstore_out _ _ _ _ (by omega)]

theorem hdrMem_tpl (p : Level) (B : Nat) (mem m : Nat → Nat) (hB0 : 352 ≤ B) (h : HdrMem p B mem m) (cd : Nat → UInt8)
    (cs a : Nat) : HdrMem p B mem (tplAt m cd cs a (B + 3520)) := by
  have o := tplAt_out m cd cs a (B + 3520)
  refine ⟨tplAt_lt _ _ _ _ _ h.bytes, ?_, ?_, ?_, ?_⟩
  · rw [Rec.wordAt_congr _ m _ (fun j hj => o _ (by omega))]; exact h.sN
  · rw [Rec.wordAt_congr _ m _ (fun j hj => o _ (by omega))]; exact h.spk
  · rw [Rec.wordAt_congr _ m _ (fun j hj => o _ (by omega))]; exact h.sB
  · intro x h1 h2 h3 h4
    rw [o x (by omega)]; exact h.frame x h1 h2 h3 h4

/-- The header (7385 → 7613). -/
theorem hdrRun (E : Env3) (K : Imms) (C : W4Code E K) (p : Level) (w mask B s0 sel y2 md : Nat) (S : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (hcz : ∀ i, E.toEnv.cd (E.cdsize + i) = 0)
    (hB0 : 352 ≤ B) (hB1 : B < 2^64) (hw : w < 2^63) (h64 : wordAt mem 64 = B) (hb : ∀ x, mem x < 256)
    (hmk : mask = MLDSA.big (Wire.cdBytes E.toEnv.cd (w + 1) ((p.k * p.l + 7) / 8))) :
    ∃ m, Run E ⟨7385, s0 :: sel :: y2 :: md :: p.l :: p.k :: w :: S, mem, rds⟩ buf
        ⟨7613, y2 :: md :: trAt p w mask :: (p.k * p.l + 7) :: p.l :: p.k :: w :: S, m, rds⟩ buf ∧
      HdrMem p B mem m ∧
      (mask ≠ 2 ^ (p.k * p.l) - 1 → StAt m (B + 3520) (tplLanes (Wire.cdBytes E.toEnv.cd (rhoAt p w) 32))) := by
  have hmw := maskW_big E.toEnv.cd p w
  rw [← hmk] at hmw
  unfold maskW at hmw
  have hkl : wmul p.k p.l = p.k * p.l ∧ wadd (wmul p.k p.l) 7 = p.k * p.l + 7 ∧
      wadd (wshl (wmul p.k p.l) 1) 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff = 2 ^ (p.k * p.l) - 1 ∧
      (if (wor (if p.k = 0 then 1 else 0) (if p.l = (if p.k = 0 then 0 else (wmul p.k p.l) / p.k) then 1 else 0)) = 0 then 1
        else 0) = 0 ∧ wadd (wmul (wadd (wmul p.k p.l) p.k) 0x420) 96 = lenK p ∧
      wshr 3 (p.k * p.l + 7) = (p.k * p.l + 7) / 8 ∧ (p.k * p.l + 7) / 8 ≤ 7 := by
    unfold lenK
    cases p <;> decide +kernel
  obtain ⟨k1, k2, k3, k4, k5, k6, k7⟩ := hkl
  have a : ∀ c, c < 2^64 → wadd B c = B + c := fun c hc => wadd_small _ _ (by omega)
  by_cases hf : mask = 2 ^ (p.k * p.l) - 1
  · have s := wHdF E K C s0 sel y2 md p.l p.k w B S mem rds buf h64 (by omega) k4
      (by rw [k2, hmw, k3, hf]; exact Nat.xor_self _)
    unfold wHdF_mem at s
    rw [k2, k5, k6, a _ (by decide), wadd_small w _ (by omega), wadd_small _ 1 (by omega)] at s
    rw [show w + (p.k * p.l + 7) / 8 + 1 = trAt p w mask by unfold trAt rhoAt; rw [if_pos hf]; omega] at s
    exact ⟨_, s, hdrMem_base p B _ mem hB1 hB0 hb, fun hne => absurd hf hne⟩
  · have s := wHdD E K C s0 sel y2 md p.l p.k w B S mem rds buf h64 (by omega) (by rw [a _ (by decide)]; omega)
      (by rw [a _ (by decide)]; omega) (by rw [a _ (by decide)]; omega) (by rw [a _ (by decide)]; omega) k4
      (by
        rw [k2, hmw, k3]
        intro h
        exact hf (Nat.eq_of_testBit_eq (fun i => by
          have := congrArg (fun z => Nat.testBit z i) h
          unfold wxor at this
          simpa [Nat.testBit_xor] using this)))
    unfold wHdD_mem at s
    rw [k2, k5, k6, a 0x1180 (by decide), a 0xdc0 (by decide), a 0xde0 (by decide), a 0xe00 (by decide),
      a 0xe20 (by decide), a 0x1040 (by decide), wadd_small w _ (by omega), wadd_small _ 1 (by omega),
      wadd_small _ 33 (by omega)] at s
    rw [show w + (p.k * p.l + 7) / 8 + 33 = trAt p w mask by unfold trAt rhoAt; rw [if_neg hf]; omega,
      show w + (p.k * p.l + 7) / 8 + 1 = rhoAt p w by unfold rhoAt; omega] at s
    obtain ⟨e0, e1, e2, e3⟩ := lane_rev E.toEnv.cd (rhoAt p w)
    unfold M64 at e1 e2
    unfold sw32lo M32c M32d at e3
    rw [e0, e1, e2, e3] at s
    exact ⟨_, s, hdrMem_tpl p B mem _ hB0 (hdrMem_base p B _ mem hB1 hB0 hb) _ _ _, fun _ => tplAt_st _ _ _ _ _ hcz⟩

end W4

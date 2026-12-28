/- SPDX-License-Identifier: MIT
   L22d: the arithmetic obligation `L21d.ArithOK` of ZKNOX_ethdilithium split into one conjunct per routine.

   L21d proved the four kernel routines from the bytecode, with the memory they leave given by functions read off
   the bytecode (`tdRun_mem`, `fwOut`, `mvMem`, `ivOut`), and the representations `TabR` / `SplitR` / `AccR`
   ("the region holds what the routine wrote there"). Here the representations get their mathematical meaning:

   * `TabM mem F`   : the length word 0x1200 at F and the 144 words of `_TW_DOT` (`twDot`) from F + 32;
   * `SplitM mem d v` : the lane split of the dot kernels: for the packed word n, the even word
                       v[4n] + 2^64 v[4n+2] at d + 64 n and the odd word v[4n+1] + 2^64 v[4n+3] at d + 64 n + 32,
                       all entries canonical (< q);
   * `AccRM E mem p v` : `AccR` with the tables and the lane splits of its inputs in these mathematical forms.

   The conjuncts:
   * `TabOK E`  : `TabR → TabM`      (lot L22d, `L22d.arith_tables`);
   * `FwOK E`   : `SplitR → SplitM`  (lot L22d, `L22d.arith_fwd`);
   * `MvIvOK E` : the conclusion of `ArithOK` from `TabM` and `AccRM` (lot L22e: matvec and the inverse NTT;
                  `mvIvOK_of` splits it further through any accumulator meaning `AccM` of L22e's choice).

   `arithOK_of_split : TabOK E → FwOK E → MvIvOK E → ArithOK E`, hence `kernelSpecs_of_split`. -/
import L21d.KSpec
import L22d.Tw
set_option autoImplicit false

namespace L22d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 L19f L19f.EthMLDSA L21d L21d.K

/-- **The tables in mathematical form**: the length word 0x1200 at F, the 144 words of `_TW_DOT` from F + 32. -/
def TabM (mem : Nat → Nat) (F : Nat) : Prop :=
  wordAt mem F = 0x1200 ∧ ∀ i, i < 144 → wordAt mem (F + 32 + 32 * i) = twDot.getD i 0

/-- **The lane split in mathematical form**: canonical entries, and for the packed word n the even word
    v[4n] | v[4n+2] << 64 at d + 64 n and the odd word v[4n+1] | v[4n+3] << 64 at d + 64 n + 32. -/
def SplitM (mem : Nat → Nat) (d : Nat) (v : Array Nat) : Prop :=
  (∀ k, k < 256 → v.getD k 0 < q) ∧
  ∀ n, n < 64 → wordAt mem (d + 64 * n) = v.getD (4 * n) 0 + 2 ^ 64 * v.getD (4 * n + 2) 0 ∧
    wordAt mem (d + 64 * n + 32) = v.getD (4 * n + 1) 0 + 2 ^ 64 * v.getD (4 * n + 3) 0

/-- Conjunct 1 (`_tablesDot`): what the routine wrote is `_TW_DOT`. -/
def TabOK (E : Env3) : Prop := ∀ (mem : Nat → Nat) (F : Nat), TabR E mem F → TabM mem F

/-- Conjunct 2 (`nttFwMontPackedDotTb`): what the routine wrote is the lane split of NTT(f mod q). -/
def FwOK (E : Env3) : Prop := ∀ (mem : Nat → Nat) (d : Nat) (v : Array Nat), SplitR E mem d v → SplitM mem d v

/-- `AccR` with its tables and its lane splits in mathematical form (everything else is `AccR`'s text). -/
def AccRM (E : Env3) (mem : Nat → Nat) (p : Nat) (v : Poly) : Prop :=
  ∃ (mem0 : Nat → Nat) (F aRow zs t1 : Nat) (key : Key) (i : Nat) (z : Vec) (cHat : Array Nat),
    TabM mem0 F ∧ (∀ j, j < 4 → SplitM mem0 (zs + 4096 * j) (z.getD j #[])) ∧
    SplitM mem0 (zs + 0x4000) cHat ∧
    KeyRow mem0 aRow key i ∧ KeyPoly mem0 t1 (key.t.getD i #[]) ∧
    (∀ j k, j < 4 → k < 256 → ((key.a.getD i #[]).getD j #[]).getD k 0 < q) ∧
    (∀ k, k < 256 → (key.t.getD i #[]).getD k 0 < q) ∧
    wordAt mem0 p = 64 ∧ 96 ≤ p ∧ p + 2080 < 2 ^ 32 ∧ zs + 0x5000 < 2 ^ 32 ∧ F + tabSize < 2 ^ 32 ∧
    Disj p 2080 zs 0x5000 ∧ Disj p 2080 F tabSize ∧
    (∀ j, j < 4 → Disj p 2080 (wordAt mem0 (aRow + 32 + 32 * j)) 1056) ∧ Disj p 2080 aRow 160 ∧
    Disj p 2080 t1 1056 ∧ MvExtra mem0 aRow zs t1 ∧
    v = (fun k => dotNoble (matrixInput .l44 key z i k) (cHat.getD k 0) ((key.t.getD i #[]).getD k 0)) ∧
    Agree p (p + 2080)
      (mvMem E (wordAt mem0 (aRow + 32) + 32) t1 zs (p + 32) (F + 0xb20 + 256) 4215 mem0 16) mem

/-- Conjunct 3 (`_matvecRowDotMem` then `nttInvPhaseTailTb`, lot L22e): the conclusion of `ArithOK` from the
    tables and the accumulator in mathematical form. -/
def MvIvOK (E : Env3) : Prop :=
  ∀ (mem : Nat → Nat) (F row : Nat) (v : Poly), TabM mem F → AccRM E mem row v → wordAt mem row = 64 →
    96 ≤ row → row + 2080 < 2 ^ 32 → F + tabSize < 2 ^ 32 → Disj row 2080 F tabSize →
    ∀ k, k < 256 → PhaseLane (lane (wordAt (ivOut E row (F + 0xb20) mem) (row + 32 + 32 * (k / 4))) (k % 4))
      (invScaled (transformN true v) k)

/-- `AccR` gives `AccRM` once the tables and the forward NTT are known. -/
theorem accRM_of (E : Env3) (hT : TabOK E) (hF : FwOK E) (mem : Nat → Nat) (p : Nat) (v : Poly)
    (h : AccR E mem p v) : AccRM E mem p v := by
  obtain ⟨mem0, F, aRow, zs, t1, key, i, z, cHat, h1, h2, h3, h4, h5, h6, h7, h8, h9, h10, h11, h12, h13, h14,
    h15, h16, h17, h18, h19, h20⟩ := h
  exact ⟨mem0, F, aRow, zs, t1, key, i, z, cHat, hT _ _ h1, fun j hj => hF _ _ _ (h2 j hj), hF _ _ _ h3, h4, h5,
    h6, h7, h8, h9, h10, h11, h12, h13, h14, h15, h16, h17, h18, h19, h20⟩

/-- **The split**: the three conjuncts give L21d's arithmetic obligation. -/
theorem arithOK_of_split (E : Env3) (hT : TabOK E) (hF : FwOK E) (hR : MvIvOK E) : ArithOK E := by
  intro mem F row v hTab hAcc hrow h96 h1 hF' hD
  exact hR mem F row v (hT mem F hTab) (accRM_of E hT hF mem row v hAcc) hrow h96 h1 hF' hD

/-- `MvIvOK` through an intermediate meaning `AccM` of the accumulator (matvec: `AccRM → AccM`; inverse:
    tables and `AccM` give the phases). -/
theorem mvIvOK_of (E : Env3) (AccM : (Nat → Nat) → Nat → Poly → Prop)
    (hmv : ∀ mem p v, AccRM E mem p v → AccM mem p v)
    (hiv : ∀ (mem : Nat → Nat) (F row : Nat) (v : Poly), TabM mem F → AccM mem row v → wordAt mem row = 64 →
      96 ≤ row → row + 2080 < 2 ^ 32 → F + tabSize < 2 ^ 32 → Disj row 2080 F tabSize →
      ∀ k, k < 256 → PhaseLane (lane (wordAt (ivOut E row (F + 0xb20) mem) (row + 32 + 32 * (k / 4))) (k % 4))
        (invScaled (transformN true v) k)) : MvIvOK E := by
  intro mem F row v hT hA
  exact hiv mem F row v hT (hmv mem row v hA)

/-- The kernel obligations of L21c's interface (L21d's version) from the three conjuncts. -/
theorem kernelSpecs_of_split (E : Env3) (C : ECode E) (hT : TabOK E) (hF : FwOK E) (hR : MvIvOK E) :
    KernelSpecs E :=
  kernelSpecs E C (arithOK_of_split E hT hF hR)

end L22d

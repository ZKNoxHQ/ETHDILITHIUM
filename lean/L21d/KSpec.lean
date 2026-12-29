/- SPDX-License-Identifier: MIT
   L21d: the kernel specifications of L21c's interface (`L21d.K.KernelSpecs`, L21c's text plus the two
   hypotheses of `L21d/Kernels.lean`) from the bytecode proofs of the four routines (`td_run`, `fw_run`,
   `mv_run`, `iv_run` and their frames), with the internal representations

   * `TabR E mem F`: [F, F + tabSize) holds what `_tablesDot` wrote there from some memory with free pointer F;
   * `SplitR E mem d v`: [d, d + 4096) holds what `nttFwMontPackedDotTb(a, F + 32, d)` wrote there from some
     memory meeting the hypotheses of `ntt` for an input f, and v = transformN false (f mod q);
   * `AccR E mem p v`: [p, p + 2080) holds what `_matvecRowDotMem(aRow, zs, t1, p, F + 0xb20 + 256)` left there
     from some memory meeting the hypotheses of `matvec`, and v is the row of Â·ẑ − ĉ·t̂ of `matvec`.

   The control flow, the stack effects, the frames and the locality of the representations are proved here;
   the arithmetic (that the lanes the inverse routine writes from such an accumulator are the phases of
   NTT⁻¹(v)·256⁻¹) is the single hypothesis `ArithOK E`, a statement on the functions the generator read off
   the bytecode (`ivOut`, `mvMem`, `fwOut`, `tdRun_mem`). -/
import L21d.Kernels
import L21d.Td
import L21d.Fw
import L21d.Mv
import L21d.Iv
set_option autoImplicit false

namespace L21d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 L19f L19f.EthMLDSA L21d.K

/-- The tables at F: what `_tablesDot` (returning to 3996) wrote at [F, F + tabSize). -/
def TabR (E : Env3) (mem : Nat → Nat) (F : Nat) : Prop :=
  ∃ mem0 : Nat → Nat, wordAt mem0 64 = F ∧ 96 ≤ F ∧ F + tabSize < 2 ^ 32 ∧
    Agree F (F + tabSize) (tdRun_mem E 3996 mem0) mem

/-- The lane split of v at d: what the forward routine wrote at [d, d + 4096) from an input f with
    v = NTT(f mod q), under the hypotheses of `ntt`. -/
def SplitR (E : Env3) (mem : Nat → Nat) (d : Nat) (v : Array Nat) : Prop :=
  ∃ (mem0 : Nat → Nat) (F a : Nat) (f : Nat → Nat) (ret : Nat),
    (ret = 4407 ∨ ret = 4058) ∧ TabR E mem0 F ∧ Packed mem0 a f ∧ (∀ k, k < 256 → f k < 2 * q) ∧
    96 ≤ a ∧ 96 ≤ d ∧ a + 2080 < 2 ^ 32 ∧ d + 4096 < 2 ^ 32 ∧ F + tabSize < 2 ^ 32 ∧
    Disj a 2080 d 4096 ∧ Disj a 2080 F tabSize ∧ Disj d 4096 F tabSize ∧
    v = transformN false (fun k => f k % q) ∧
    Agree d (d + 4096) (fwOut E a (F + 32) d ret mem0) mem

/-- The accumulator of row i at p: what the matvec routine left at [p, p + 2080) under the hypotheses of
    `matvec`, with v the row of Â·ẑ − ĉ·t̂. -/
def AccR (E : Env3) (mem : Nat → Nat) (p : Nat) (v : Poly) : Prop :=
  ∃ (mem0 : Nat → Nat) (F aRow zs t1 : Nat) (key : Key) (i : Nat) (z : Vec) (cHat : Array Nat),
    TabR E mem0 F ∧ (∀ j, j < 4 → SplitR E mem0 (zs + 4096 * j) (z.getD j #[])) ∧
    SplitR E mem0 (zs + 0x4000) cHat ∧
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

/-- **The arithmetic obligation**: from an accumulator and the tables, the inverse routine writes the phases
    of NTT⁻¹(v)·256⁻¹ (the conclusion of `invTail`, for the memory function `ivOut` of the bytecode). -/
def ArithOK (E : Env3) : Prop :=
  ∀ (mem : Nat → Nat) (F row : Nat) (v : Poly), TabR E mem F → AccR E mem row v → wordAt mem row = 64 →
    96 ≤ row → row + 2080 < 2 ^ 32 → F + tabSize < 2 ^ 32 → Disj row 2080 F tabSize →
    ∀ k, k < 256 → PhaseLane (lane (wordAt (ivOut E row (F + 0xb20) mem) (row + 32 + 32 * (k / 4))) (k % 4))
      (invScaled (transformN true v) k)

theorem kernelSpecsWith (E : Env3) (C : ECode E) (hA : ArithOK E) :
    KernelSpecsWith E (TabR E) (SplitR E) (AccR E) where
  tab_local := by
    rintro mem mem' F ⟨mem0, h1, h2, h3, h4⟩ hag
    exact ⟨mem0, h1, h2, h3, fun x a b => (hag x a b).trans (h4 x a b)⟩
  split_local := by
    rintro mem mem' d v ⟨mem0, F, a, f, ret, h1, h2, h3, h4, h5, h6, h7, h8, h9, h10, h11, h12, h13, h14⟩ hag
    exact ⟨mem0, F, a, f, ret, h1, h2, h3, h4, h5, h6, h7, h8, h9, h10, h11, h12, h13,
      fun x a b => (hag x a b).trans (h14 x a b)⟩
  acc_local := by
    rintro mem mem' p v ⟨mem0, F, aRow, zs, t1, key, i, z, cHat, h1, h2, h3, h4, h5, h6, h7, h8, h9, h10, h11, h12,
      h13, h14, h15, h16, h17, h18, h19, h20⟩ hag
    exact ⟨mem0, F, aRow, zs, t1, key, i, z, cHat, h1, h2, h3, h4, h5, h6, h7, h8, h9, h10, h11, h12, h13, h14,
      h15, h16, h17, h18, h19, fun x a b => (hag x a b).trans (h20 x a b)⟩
  tables := by
    intro S mem rds buf F hF h96 hlt
    refine ⟨tdRun_mem E 3996 mem, td_run E C 3996 S mem rds buf F hF h96 hlt (C.jd 3996 (by decide)),
      ⟨mem, hF, h96, hlt, fun _ _ _ => rfl⟩, td_fp E 3996 mem F hF h96 hlt, ?_⟩
    intro x hx hr
    exact td_fr E 3996 mem F hF h96 hlt x (hr _ (List.mem_singleton_self _)) hx
  ntt := by
    intro ret hret S mem rds buf F a dst f hT hP hf ha hd ha1 hd1 hF hDad hDaF hDdF
    have hT' := hT
    obtain ⟨mem0, _, h02, _, _⟩ := hT'
    have L : FwLay a (F + 32) dst := by
      unfold K.Disj K.tabSize at *
      exact ⟨by omega, by omega, by omega, by omega, by omega, by omega, by omega, by omega⟩
    have hjd : E.toEnv.jd ret = true := by rcases hret with rfl | rfl <;> exact C.jd _ (by decide)
    refine ⟨fwOut E a (F + 32) dst ret mem, fw_run E C a (F + 32) dst ret S mem rds buf L hjd,
      ⟨mem, F, a, f, ret, hret, hT, hP, hf, ha, hd, ha1, hd1, hF, hDad, hDaF, hDdF, rfl, fun _ _ _ => rfl⟩, ?_⟩
    intro x hx hr
    have h1 : x < a + 32 ∨ a + 2080 ≤ x := hr _ (List.Mem.head _)
    have h2 : x < dst ∨ dst + 4096 ≤ x := hr _ (List.Mem.tail _ (List.Mem.head _))
    exact fwOut_fr E a (F + 32) dst ret L mem x h1 h2 hx
  matvec := by
    intro S mem rds buf F aRow zs t1 acc key i z cHat hT hZ hC hR hK hkq htq hacc ha96 ha1 hzs hF hD1 hD2 hD3 hD4
      hD5 hX
    have hT' := hT
    obtain ⟨mem0, _, h02, _, _⟩ := hT'
    have hX' := hX
    obtain ⟨row_lt, p_lo, p_lt, contig, zs_lo, t1_lo, t1_lt⟩ := hX'
    have c1 := contig 1 (by decide)
    have c2 := contig 2 (by decide)
    have c3 := contig 3 (by decide)
    have e0 := hD3 0 (by decide)
    have e1 := hD3 1 (by decide)
    have e2 := hD3 2 (by decide)
    have e3 := hD3 3 (by decide)
    rw [c1] at e1
    rw [c2] at e2
    rw [c3] at e3
    simp only [Nat.mul_zero, Nat.add_zero, Nat.mul_one] at c1 c2 c3 e0 e1 e2 e3
    have hP : wordAt mem (wadd aRow 32) = wordAt mem (aRow + 32) := by rw [wadd_c aRow 32 (by omega)]
    have hc1 : wordAt mem (wadd aRow 64) = wordAt mem (aRow + 32) + 1056 := by
      rw [wadd_c aRow 64 (by omega), show aRow + 64 = aRow + 32 + 32 by omega, c1]
    have hc2 : wordAt mem (wadd aRow 96) = wordAt mem (aRow + 32) + 2112 := by
      rw [wadd_c aRow 96 (by omega), show aRow + 96 = aRow + 32 + 64 by omega, c2]
    have hc3 : wordAt mem (wadd aRow 128) = wordAt mem (aRow + 32) + 3168 := by
      rw [wadd_c aRow 128 (by omega), show aRow + 128 = aRow + 32 + 96 by omega, c3]
    have L : MvLay (wordAt mem (aRow + 32) + 32) t1 zs (acc + 32) (F + 0xb20 + 256) := by
      unfold K.Disj K.tabSize at *
      exact ⟨by omega, by omega, by omega, by omega, by omega, by omega, by omega, by omega, by omega, by omega,
        by omega, by omega, by omega, by omega⟩
    refine ⟨_, mv_run E C aRow zs t1 acc (F + 0xb20 + 256) 4215 S mem rds buf _ hP hc1 hc2 hc3 L
      (C.jd 4215 (by decide)),
      ⟨mem, F, aRow, zs, t1, key, i, z, cHat, hT, hZ, hC, hR, hK, hkq, htq, hacc, ha96, ha1, hzs, hF, hD1, hD2, hD3,
        hD4, hD5, hX, rfl, fun _ _ _ => rfl⟩, ?_⟩
    intro x hx hr
    have h1 : x < acc + 32 ∨ acc + 2080 ≤ x := hr _ (List.Mem.head _)
    exact mvMem_fr E _ t1 zs (acc + 32) (F + 0xb20 + 256) 4215 L mem 16 (Nat.le_refl _) x (by omega) hx
  invTail := by
    intro S mem rds buf F row v hT hAc hrow h96 h1 hF hD
    have hT' := hT
    obtain ⟨mem0, _, h02, _, _⟩ := hT'
    have L : IvLay row (F + 0xb20) := by
      unfold K.tabSize at hF
      exact ⟨by omega, by omega, by omega, by omega⟩
    refine ⟨ivOut E row (F + 0xb20) mem, iv_run E C row (F + 0xb20) 4225 S mem rds buf L (C.jd 4225 (by decide)),
      hA mem F row v hT hAc hrow h96 h1 hF hD, ?_⟩
    intro x hx hr
    exact ivOut_fr E row (F + 0xb20) L mem x (hr _ (List.mem_singleton_self _)) hx

/-- **`L21d.kernelSpecs`**: the kernel obligations (L21c's interface with the hypotheses of
    `L21d/Kernels.lean`) hold for the pinned runtime, given the arithmetic obligation `ArithOK`. -/
theorem kernelSpecs (E : Env3) (C : ECode E) (hA : ArithOK E) : KernelSpecs E :=
  ⟨TabR E, SplitR E, AccR E, kernelSpecsWith E C hA⟩

/-! ## Non-vacuity -/

/-- The tables representation is inhabited (by the output of `_tablesDot` itself). -/
theorem tabR_witness (E : Env3) (mem : Nat → Nat) (F : Nat) (hF : wordAt mem 64 = F) (h0 : 96 ≤ F)
    (h1 : F + tabSize < 2 ^ 32) : TabR E (tdRun_mem E 3996 mem) F :=
  ⟨mem, hF, h0, h1, fun _ _ _ => rfl⟩

/-- A memory with a row at 0x100 whose four pointers are 0x1000 + 1056 j (the key blob layout). -/
def rowMem : Nat → Nat :=
  mstore (mstore (mstore (mstore (fun _ => 0) 0x120 0x1000) 0x140 0x1420) 0x160 0x1840) 0x180 0x1c60

/-- `MvExtra` is satisfiable. -/
theorem mvExtra_witness : MvExtra rowMem 0x100 0x10000 0x20000 := by
  refine ⟨by decide, by decide +kernel, by decide +kernel, ?_, by decide, by decide, by decide⟩
  intro j hj
  rcases j with _ | _ | _ | _ | j
  · rfl
  · decide +kernel
  · decide +kernel
  · decide +kernel
  · omega

/-- The environment of the pinned runtime meets `ECode` (L19f), so `kernelSpecs` applies to it. -/
theorem kernelSpecs_envOf (cd : Nat → UInt8) (cdsize self : Nat) (hA : ArithOK (envOf cd cdsize self)) :
    KernelSpecs (envOf cd cdsize self) :=
  kernelSpecs _ (ecode_envOf cd cdsize self) hA

end L21d

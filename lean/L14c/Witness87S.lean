/- SPDX-License-Identifier: MIT
   L14c: **closed joint non-vacuity** of the selector forms `dfq87x2_correct_sel` and `dfq87x2_correct_ctx_sel`
   (as L14a/Witness.lean for DFQ44X2): every hypothesis holds together for the ACVP ML-DSA-87 key of L14b, in
   L14b's witness world, with the calldata `cdA87` (resp. `cdB87`). `dfq87x2_correct_sel_fires`: the theorem
   applied to the witness. -/
import L14c.Sound87
import L14c.Witness87F
set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L14c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q
open MLDSA.KS.Host (Abi3 Abi4 SigAt verdict)
open MLDSA.KS.Deploy (Codes Installed RunsCode ExtCodeOf Ctx Returns helperImg)
open L10 (CallModelD)
open L5j (ExtSizeOf)
open L14b (CtorCtx imgLit KeyReg87 trLit_length)

/-- The hypotheses of `dfq87x2_correct_sel` (resp. `_ctx_sel` with selector `s` = 0x67874cf) after the key
    ones. -/
def CorrectSel87Hyps (key : Key) (s : Nat) : Prop :=
  ∃ (C : Ctx) (helper : Nat) (out : List Nat) (T : Nat) (W : Codes) (E : Env3) (xs : Nat → Nat)
    (addr : Nat → Nat) (dir : Nat → List UInt8),
    CtorCtx C helper ∧ Returns C out [(T, imgLit)] ∧ Installed W C out [(T, imgLit)] ∧
    RunsCode E (W C.self) ∧ CallModelD E W C.self helper ∧ ExtCodeOf E W ∧ ExtSizeOf xs W ∧
    E.codehash helper = C.codehash helper ∧ (∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) ∧ W helper = helperImg ∧
    (∀ I, Helper.HugeLen I.length → E.toEnv.call helper I = some (Host.shakeK (I.map (· % 256)))) ∧
    KeyReg87 E W key addr dir ∧
    MLDSA.KS.Dec.selector E.toEnv.cd = s ∧ 4 ≤ E.cdsize ∧ E.cdsize < 2^64

/-- **Every hypothesis of `dfq87x2_correct_sel` holds together**, `hkey` and `hpk` included. -/
theorem dfq87x2_correct_sel_nonvacuous_closed :
    ∃ (pk : Bytes) (key : Key), (∃ a c, expandNoble .l87 (fips a c) pk = some key) ∧ pk.length = 2592 ∧
      CorrectSel87Hyps key 0x24ad318 := by
  obtain ⟨C, helper, out, T, W, E, xs, addr, dir, po, so, msg, sig, D, hret, hW, hE, CM, hX, hXS, hhash, hcdz, hH,
    hhuge, Kr, A, -⟩ := dfq87x2_correct_full_nonvacuous L14b.K.keyLit trLit_length
  exact ⟨L14b.K.pkLit, L14b.K.keyLit, L14b.K.hkey_pkLit87.1, L14b.K.hkey_pkLit87.2, C, helper, out, T, W, E, xs, addr,
    dir, D, hret, hW, hE, CM, hX, hXS, hhash, hcdz, hH, hhuge, Kr, A.sel, by have := A.head; omega, A.size⟩

/-- **Every hypothesis of `dfq87x2_correct_ctx_sel` holds together**, `hkey` and `hpk` included. -/
theorem dfq87x2_correct_ctx_sel_nonvacuous_closed :
    ∃ (pk : Bytes) (key : Key), (∃ a c, expandNoble .l87 (fips a c) pk = some key) ∧ pk.length = 2592 ∧
      CorrectSel87Hyps key 0x67874cf := by
  obtain ⟨C, helper, out, T, W, E, xs, addr, dir, po, mo, so, co, msg, sig, ctx, D, hret, hW, hE, CM, hX, hXS, hhash,
    hcdz, hH, hhuge, Kr, A, -⟩ := dfq87x2_correct_ctx_nonvacuous L14b.K.keyLit trLit_length
  exact ⟨L14b.K.pkLit, L14b.K.keyLit, L14b.K.hkey_pkLit87.1, L14b.K.hkey_pkLit87.2, C, helper, out, T, W, E, xs, addr,
    dir, D, hret, hW, hE, CM, hX, hXS, hhash, hcdz, hH, hhuge, Kr, A.sel, by have := A.head; omega, A.size⟩

/-- **`dfq87x2_correct_sel` fires on the witness.** -/
theorem dfq87x2_correct_sel_fires :
    ∃ (E : Env3) (xs : Nat → Nat),
      (Ends5 E xs (.ret (verdict true)) ↔ ∃ po so, Abi3 E po so 4627 ∧
        FIPS204.Verdict .l87 L14b.K.pkLit (Host.cdBytes E 36 32) (Host.cdBytes E (4 + so + 32) 4627) [] true) := by
  obtain ⟨C, helper, out, T, W, E, xs, addr, dir, po, so, msg, sig, D, hret, hW, hE, CM, hX, hXS, hhash, hcdz, hH,
    hhuge, Kr, A, -⟩ := dfq87x2_correct_full_nonvacuous L14b.K.keyLit trLit_length
  exact ⟨E, xs, (dfq87x2_correct_sel L14b.K.pkLit L14b.K.keyLit L14b.K.hkey_pkLit87.1 L14b.K.hkey_pkLit87.2 C helper
    D out T hret W hW E xs hE CM hX hXS hhash hcdz hH hhuge addr dir Kr A.sel (by have := A.head; omega) A.size).1⟩

/-- **`dfq87x2_correct_ctx_sel` fires on the witness.** -/
theorem dfq87x2_correct_ctx_sel_fires :
    ∃ (E : Env3) (xs : Nat → Nat),
      (Ends5 E xs (.ret (wordBytes 1)) ↔ ∃ po mo so co ml cl, Abi4 E po mo so co ml 4627 cl ∧ cl ≤ 255 ∧
        FIPS204.Verdict .l87 L14b.K.pkLit (Host.cdBytes E (4 + mo + 32) ml) (Host.cdBytes E (4 + so + 32) 4627)
          (Host.cdBytes E (4 + co + 32) cl) true) := by
  obtain ⟨C, helper, out, T, W, E, xs, addr, dir, po, mo, so, co, msg, sig, ctx, D, hret, hW, hE, CM, hX, hXS, hhash,
    hcdz, hH, hhuge, Kr, A, -⟩ := dfq87x2_correct_ctx_nonvacuous L14b.K.keyLit trLit_length
  exact ⟨E, xs, (dfq87x2_correct_ctx_sel L14b.K.pkLit L14b.K.keyLit L14b.K.hkey_pkLit87.1 L14b.K.hkey_pkLit87.2 C
    helper D out T hret W hW E xs hE CM hX hXS hhash hcdz hH hhuge addr dir Kr A.sel (by have := A.head; omega)
    A.size).1⟩

end L14c

/- SPDX-License-Identifier: MIT
   L14a: **closed joint non-vacuity** of `dfq44x2_correct_full` and `dfq44x2_correct_ctx`.

   Every hypothesis of each theorem, `hkey` and `hpk` included, holds together for the ACVP ML-DSA-44 sigVer
   key (tgId 1, tcId 3, ExpandA evaluated in the kernel: L5j/Key.lean), in L5j's witness world (`C0`, `W0`,
   `envW0`, `xs0`, `addr0`, `dir0`: constructor run, installed runtime, helper image, terminal kernel, three
   key contracts), with the zero signature of 2420 bytes:
   * `verify(bytes,bytes32,bytes)`: L5j's calldata `cdA44` (`abi3_44`, which also gives `hcdz`);
   * `verify(bytes,bytes,bytes,bytes)`: the calldata `cdB44` below (empty key, message and context).
   `…_fires`: the theorems applied to the witnesses. The same for the selector forms `dfq44x2_correct_sel` and
   `dfq44x2_correct_ctx_sel` (L14a/Sound.lean), whose calldata hypotheses (selector, 4 ≤ CALLDATASIZE < 2^64)
   follow from `Abi3`/`Abi4`. -/
import L14a.Sound
import L5j.Witness
set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L14a
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q
open MLDSA.KS.Host (Abi3 Abi4 SigAt verdict verdictC)
open MLDSA.KS.Deploy (Codes Installed RunsCode ExtCodeOf Ctx Returns helperImg)
open L10 (CallModelD)
open L5j (ExtSizeOf KeyReg44 CtorCtx imgLit correct44_hyps_nonvacuous abi3_44 cdA44 msgA trLit_length)

/-- The hypotheses of `dfq44x2_correct_full` after the key ones. -/
def CorrectFull44Hyps (key : Key) : Prop :=
  ∃ (C : Ctx) (helper : Nat) (out : List Nat) (T : Nat) (W : Codes) (E : Env3) (xs : Nat → Nat)
    (addr : Nat → Nat) (dir : Nat → List UInt8) (po so : Nat) (msg sig : Bytes),
    CtorCtx C helper ∧ Returns C out [(T, imgLit)] ∧ Installed W C out [(T, imgLit)] ∧
    RunsCode E (W C.self) ∧ CallModelD E W C.self helper ∧ ExtCodeOf E W ∧ ExtSizeOf xs W ∧
    E.codehash helper = C.codehash helper ∧ (∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) ∧ W helper = helperImg ∧
    (∀ I, Helper.HugeLen I.length → E.toEnv.call helper I = some (Host.shakeK (I.map (· % 256)))) ∧
    KeyReg44 E W key addr dir ∧
    Abi3 E po so sig.length ∧ msg.length = 32 ∧ (∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0) ∧
    SigAt E.toEnv.cd (4 + so + 32) sig

/-- The hypotheses of `dfq44x2_correct_ctx` after the key ones. -/
def CorrectCtx44Hyps (key : Key) : Prop :=
  ∃ (C : Ctx) (helper : Nat) (out : List Nat) (T : Nat) (W : Codes) (E : Env3) (xs : Nat → Nat)
    (addr : Nat → Nat) (dir : Nat → List UInt8) (po mo so co : Nat) (msg sig ctx : Bytes),
    CtorCtx C helper ∧ Returns C out [(T, imgLit)] ∧ Installed W C out [(T, imgLit)] ∧
    RunsCode E (W C.self) ∧ CallModelD E W C.self helper ∧ ExtCodeOf E W ∧ ExtSizeOf xs W ∧
    E.codehash helper = C.codehash helper ∧ (∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) ∧ W helper = helperImg ∧
    (∀ I, Helper.HugeLen I.length → E.toEnv.call helper I = some (Host.shakeK (I.map (· % 256)))) ∧
    KeyReg44 E W key addr dir ∧
    Abi4 E po mo so co msg.length sig.length ctx.length ∧ sig.length = 2420 ∧ ctx.length ≤ 255 ∧
    SigAt E.toEnv.cd (4 + mo + 32) msg ∧ SigAt E.toEnv.cd (4 + so + 32) sig ∧ SigAt E.toEnv.cd (4 + co + 32) ctx

/-- **Non-vacuity of `dfq44x2_correct_full`** for every key with a 64-byte `tr`. -/
theorem dfq44x2_correct_full_nonvacuous (key : Key) (htr : key.tr.length = 64) : CorrectFull44Hyps key := by
  obtain ⟨C, helper, out, T, W, E, xs, addr, dir, hcd, hn, hv, D, hret, hW, hE, CM, hX, hXS, hhash, hH, hhuge, Kr⟩ :=
    correct44_hyps_nonvacuous key htr cdA44 2584 0
  obtain ⟨A, hml, hm, hs, hcdz⟩ := abi3_44 E hcd hn hv
  exact ⟨C, helper, out, T, W, E, xs, addr, dir, 96, 128, msgA, L5j.K.sig0, D, hret, hW, hE, CM, hX, hXS, hhash,
    hcdz, hH, hhuge, Kr, A, hml, hm, hs⟩

/-- **Every hypothesis of `dfq44x2_correct_full` holds together**, `hkey` and `hpk` included. -/
theorem dfq44x2_correct_full_nonvacuous_closed :
    ∃ (pk : Bytes) (key : Key), (∃ a c, expandNoble .l44 (fips a c) pk = some key) ∧ pk.length = 1312 ∧
      CorrectFull44Hyps key :=
  ⟨L5j.K.pkLit, L5j.K.keyLit, L5j.K.hkey_pkLit44.1, L5j.K.hkey_pkLit44.2,
    dfq44x2_correct_full_nonvacuous L5j.K.keyLit trLit_length⟩

/-- **`dfq44x2_correct_full` fires on the witness.** -/
theorem dfq44x2_correct_full_fires :
    ∃ (E : Env3) (xs : Nat → Nat) (msg sig : Bytes),
      (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 L5j.K.pkLit msg sig [] true) ∧
      (Ends5 E xs (.ret (verdict true)) ↔ L7.AVerify .l44 L5j.K.pkLit msg sig [] = some true) := by
  obtain ⟨C, helper, out, T, W, E, xs, addr, dir, po, so, msg, sig, D, hret, hW, hE, CM, hX, hXS, hhash, hcdz, hH,
    hhuge, Kr, A, hml, hm, hs⟩ := dfq44x2_correct_full_nonvacuous L5j.K.keyLit trLit_length
  exact ⟨E, xs, msg, sig, dfq44x2_correct_full L5j.K.pkLit L5j.K.keyLit L5j.K.hkey_pkLit44.1 L5j.K.hkey_pkLit44.2
    C helper D out T hret W hW E xs hE CM hX hXS hhash hcdz hH hhuge addr dir Kr po so msg sig A hml hm hs⟩

/-! A calldata of `verify(bytes,bytes,bytes,bytes)`: empty key, message and context, zero signature. -/

/-- Selector 0x067874cf; offsets 128 (key), 160 (message), 224 (signature), 192 (context); lengths 0 at 132,
    164 and 196, 2420 (0x0974) at 228; signature at 260; 2680 bytes. -/
def cdB44 (i : Nat) : UInt8 :=
  if i = 0 then 0x06 else if i = 1 then 0x78 else if i = 2 then 0x74 else if i = 3 then 0xcf
  else if i = 35 then 128 else if i = 67 then 160 else if i = 99 then 224 else if i = 131 then 192
  else if i = 258 then 0x09 else if i = 259 then 0x74 else 0

theorem cdB44_zero (i : Nat) (h : 260 ≤ i) : cdB44 i = 0 := by
  unfold cdB44
  rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega),
    if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega)]

theorem abi4_44 (E : Env3) (hcd : E.toEnv.cd = cdB44) (hn : E.cdsize = 2680) (hv : E.callvalue = 0) :
    Abi4 E 128 160 224 192 ([] : Bytes).length L5j.K.sig0.length ([] : Bytes).length ∧
      SigAt E.toEnv.cd (4 + 160 + 32) [] ∧ SigAt E.toEnv.cd (4 + 224 + 32) L5j.K.sig0 ∧
      SigAt E.toEnv.cd (4 + 192 + 32) [] ∧ (∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) := by
  have hz : ∀ (k i : Nat), (List.replicate k (0 : UInt8)).getD i 0 = 0 := by
    intro k i
    rw [List.getD_eq_getElem?_getD, List.getElem?_replicate]
    split <;> rfl
  refine ⟨⟨?_, hv, by rw [hn]; decide, by rw [hn]; decide, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, by rw [hn]; decide,
    by rw [hn]; decide, by rw [hn]; decide, by rw [hn]; decide⟩, fun _ h => absurd h (Nat.not_lt_zero _), ?_,
    fun _ h => absurd h (Nat.not_lt_zero _), ?_⟩
  all_goals first
    | (rw [hcd]; decide)
    | skip
  · intro i _; rw [hcd, cdB44_zero _ (by omega), L5j.K.sig0, hz]
  · intro i hi; rw [hn] at hi; rw [hcd, cdB44_zero _ (by omega)]

/-- **Non-vacuity of `dfq44x2_correct_ctx`** for every key with a 64-byte `tr`. -/
theorem dfq44x2_correct_ctx_nonvacuous (key : Key) (htr : key.tr.length = 64) : CorrectCtx44Hyps key := by
  obtain ⟨C, helper, out, T, W, E, xs, addr, dir, hcd, hn, hv, D, hret, hW, hE, CM, hX, hXS, hhash, hH, hhuge, Kr⟩ :=
    correct44_hyps_nonvacuous key htr cdB44 2680 0
  obtain ⟨A, hm, hs, hc, hcdz⟩ := abi4_44 E hcd hn hv
  exact ⟨C, helper, out, T, W, E, xs, addr, dir, 128, 160, 224, 192, [], L5j.K.sig0, [], D, hret, hW, hE, CM, hX,
    hXS, hhash, hcdz, hH, hhuge, Kr, A, rfl, by decide, hm, hs, hc⟩

/-- **Every hypothesis of `dfq44x2_correct_ctx` holds together**, `hkey` and `hpk` included. -/
theorem dfq44x2_correct_ctx_nonvacuous_closed :
    ∃ (pk : Bytes) (key : Key), (∃ a c, expandNoble .l44 (fips a c) pk = some key) ∧ pk.length = 1312 ∧
      CorrectCtx44Hyps key :=
  ⟨L5j.K.pkLit, L5j.K.keyLit, L5j.K.hkey_pkLit44.1, L5j.K.hkey_pkLit44.2,
    dfq44x2_correct_ctx_nonvacuous L5j.K.keyLit trLit_length⟩

/-- **`dfq44x2_correct_ctx` fires on the witness.** -/
theorem dfq44x2_correct_ctx_fires :
    ∃ (E : Env3) (xs : Nat → Nat) (msg sig ctx : Bytes),
      (Ends5 E xs (.ret (wordBytes 1)) ↔ FIPS204.Verdict .l44 L5j.K.pkLit msg sig ctx true) ∧
      (Ends5 E xs (.ret (wordBytes 1)) ↔ L7.AVerify .l44 L5j.K.pkLit msg sig ctx = some true) := by
  obtain ⟨C, helper, out, T, W, E, xs, addr, dir, po, mo, so, co, msg, sig, ctx, D, hret, hW, hE, CM, hX, hXS, hhash,
    hcdz, hH, hhuge, Kr, A, hsl, hcl, hm, hs, hc⟩ := dfq44x2_correct_ctx_nonvacuous L5j.K.keyLit trLit_length
  exact ⟨E, xs, msg, sig, ctx, dfq44x2_correct_ctx L5j.K.pkLit L5j.K.keyLit L5j.K.hkey_pkLit44.1
    L5j.K.hkey_pkLit44.2 C helper D out T hret W hW E xs hE CM hX hXS hhash hcdz hH hhuge addr dir Kr po mo so co msg
    sig ctx A hsl hcl hm hs hc⟩

/-- The deployed-form `PermEnv` (the one new environment hypothesis of L5h's frame theorems) holds in the
    witness world jointly with `HostEnv44`, as derived by `deployed_full44`. -/
theorem deployed_full44_nonvacuous :
    ∃ (E : Env3) (xs : Nat → Nat) (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
      (dir : Nat → List UInt8),
      MLDSA.KS.H44.HostEnv44 E xs L5j.K.keyLit Helper.shakeH impl helper hash fw T callee addr dir ∧
      Host.PermEnv E helper Host.keccakF := by
  obtain ⟨C, helper, out, T, W, E, xs, addr, dir, po, so, msg, sig, D, hret, hW, hE, CM, hX, hXS, hhash, hcdz, hH,
    hhuge, Kr, -⟩ := dfq44x2_correct_full_nonvacuous L5j.K.keyLit trLit_length
  exact ⟨E, xs, _, _, _, _, _, _, addr, dir,
    deployed_full44 L5j.K.keyLit C helper D out T hret W hW E xs hE CM hX hXS hhash hcdz hH hhuge addr dir Kr⟩

/-! The selector forms. -/

/-- The hypotheses of `dfq44x2_correct_sel` (resp. `_ctx_sel` with selector `s` = 0x67874cf) after the key
    ones. -/
def CorrectSel44Hyps (key : Key) (s : Nat) : Prop :=
  ∃ (C : Ctx) (helper : Nat) (out : List Nat) (T : Nat) (W : Codes) (E : Env3) (xs : Nat → Nat)
    (addr : Nat → Nat) (dir : Nat → List UInt8),
    CtorCtx C helper ∧ Returns C out [(T, imgLit)] ∧ Installed W C out [(T, imgLit)] ∧
    RunsCode E (W C.self) ∧ CallModelD E W C.self helper ∧ ExtCodeOf E W ∧ ExtSizeOf xs W ∧
    E.codehash helper = C.codehash helper ∧ (∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) ∧ W helper = helperImg ∧
    (∀ I, Helper.HugeLen I.length → E.toEnv.call helper I = some (Host.shakeK (I.map (· % 256)))) ∧
    KeyReg44 E W key addr dir ∧
    MLDSA.KS.Dec.selector E.toEnv.cd = s ∧ 4 ≤ E.cdsize ∧ E.cdsize < 2^64

/-- **Every hypothesis of `dfq44x2_correct_sel` holds together**, `hkey` and `hpk` included. -/
theorem dfq44x2_correct_sel_nonvacuous_closed :
    ∃ (pk : Bytes) (key : Key), (∃ a c, expandNoble .l44 (fips a c) pk = some key) ∧ pk.length = 1312 ∧
      CorrectSel44Hyps key 0x24ad318 := by
  obtain ⟨C, helper, out, T, W, E, xs, addr, dir, po, so, msg, sig, D, hret, hW, hE, CM, hX, hXS, hhash, hcdz, hH,
    hhuge, Kr, A, -⟩ := dfq44x2_correct_full_nonvacuous L5j.K.keyLit trLit_length
  exact ⟨L5j.K.pkLit, L5j.K.keyLit, L5j.K.hkey_pkLit44.1, L5j.K.hkey_pkLit44.2, C, helper, out, T, W, E, xs, addr,
    dir, D, hret, hW, hE, CM, hX, hXS, hhash, hcdz, hH, hhuge, Kr, A.sel, by have := A.head; omega, A.size⟩

/-- **Every hypothesis of `dfq44x2_correct_ctx_sel` holds together**, `hkey` and `hpk` included. -/
theorem dfq44x2_correct_ctx_sel_nonvacuous_closed :
    ∃ (pk : Bytes) (key : Key), (∃ a c, expandNoble .l44 (fips a c) pk = some key) ∧ pk.length = 1312 ∧
      CorrectSel44Hyps key 0x67874cf := by
  obtain ⟨C, helper, out, T, W, E, xs, addr, dir, po, mo, so, co, msg, sig, ctx, D, hret, hW, hE, CM, hX, hXS, hhash,
    hcdz, hH, hhuge, Kr, A, -⟩ := dfq44x2_correct_ctx_nonvacuous L5j.K.keyLit trLit_length
  exact ⟨L5j.K.pkLit, L5j.K.keyLit, L5j.K.hkey_pkLit44.1, L5j.K.hkey_pkLit44.2, C, helper, out, T, W, E, xs, addr,
    dir, D, hret, hW, hE, CM, hX, hXS, hhash, hcdz, hH, hhuge, Kr, A.sel, by have := A.head; omega, A.size⟩

/-- **`dfq44x2_correct_sel` fires on the witness.** -/
theorem dfq44x2_correct_sel_fires :
    ∃ (E : Env3) (xs : Nat → Nat),
      (Ends5 E xs (.ret (verdict true)) ↔ ∃ po so, Abi3 E po so 2420 ∧
        FIPS204.Verdict .l44 L5j.K.pkLit (Host.cdBytes E 36 32) (Host.cdBytes E (4 + so + 32) 2420) [] true) := by
  obtain ⟨C, helper, out, T, W, E, xs, addr, dir, po, so, msg, sig, D, hret, hW, hE, CM, hX, hXS, hhash, hcdz, hH,
    hhuge, Kr, A, -⟩ := dfq44x2_correct_full_nonvacuous L5j.K.keyLit trLit_length
  exact ⟨E, xs, (dfq44x2_correct_sel L5j.K.pkLit L5j.K.keyLit L5j.K.hkey_pkLit44.1 L5j.K.hkey_pkLit44.2 C helper D out
    T hret W hW E xs hE CM hX hXS hhash hcdz hH hhuge addr dir Kr A.sel (by have := A.head; omega) A.size).1⟩

end L14a

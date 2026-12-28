/- SPDX-License-Identifier: MIT
   L14c: **closed joint non-vacuity** of `dfq87x2_correct_full` (as L14a/Witness.lean for DFQ44X2).

   Every hypothesis of the theorem, `hkey`, `hpk` and the new `hcdz` included, holds together for the ACVP
   ML-DSA-87 key of L14b (`K.pkLit`, `K.keyLit`), in L14b's witness world (constructor run, installed runtime,
   helper image, terminal kernel, six key contracts) with L14b's calldata `cdA87` (zero message, zero
   signature of 4627 bytes; `abi3_87` also gives `hcdz`). `dfq87x2_correct_full_fires`: the theorem applied to
   the witness. `deployed_full87_nonvacuous`: the three environment structures (`HostEnv87`, `HostCode87X`,
   `PermEnv`) hold together. The same for `dfq87x2_correct_ctx`, with the calldata `cdB87` below (empty key,
   message and context, zero signature of 4627 bytes). -/
import L14c.Headline87
import L14b.Witness87
set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L14c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q
open MLDSA.KS.Host (Abi3 Abi4 SigAt verdict)
open MLDSA.KS.Deploy (Codes Installed RunsCode ExtCodeOf Ctx Returns helperImg)
open L10 (CallModelD)
open L5j (ExtSizeOf)
open L14b (CtorCtx imgLit KeyReg87 correct87_hyps_nonvacuous abi3_87 cdA87 msgA trLit_length)

/-- The hypotheses of `dfq87x2_correct_full` after the key ones. -/
def CorrectFull87Hyps (key : Key) : Prop :=
  ∃ (C : Ctx) (helper : Nat) (out : List Nat) (T : Nat) (W : Codes) (E : Env3) (xs : Nat → Nat)
    (addr : Nat → Nat) (dir : Nat → List UInt8) (po so : Nat) (msg sig : Bytes),
    CtorCtx C helper ∧ Returns C out [(T, imgLit)] ∧ Installed W C out [(T, imgLit)] ∧
    RunsCode E (W C.self) ∧ CallModelD E W C.self helper ∧ ExtCodeOf E W ∧ ExtSizeOf xs W ∧
    E.codehash helper = C.codehash helper ∧ (∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) ∧ W helper = helperImg ∧
    (∀ I, Helper.HugeLen I.length → E.toEnv.call helper I = some (Host.shakeK (I.map (· % 256)))) ∧
    KeyReg87 E W key addr dir ∧
    Abi3 E po so sig.length ∧ msg.length = 32 ∧ (∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0) ∧
    SigAt E.toEnv.cd (4 + so + 32) sig

/-- **Non-vacuity of `dfq87x2_correct_full`** for every key with a 64-byte `tr`. -/
theorem dfq87x2_correct_full_nonvacuous (key : Key) (htr : key.tr.length = 64) : CorrectFull87Hyps key := by
  obtain ⟨C, helper, out, T, W, E, xs, addr, dir, hcd, hn, hv, D, hret, hW, hE, CM, hX, hXS, hhash, hH, hhuge, Kr⟩ :=
    correct87_hyps_nonvacuous key htr cdA87 4791 0
  obtain ⟨A, hml, hm, hs, hcdz⟩ := abi3_87 E hcd hn hv
  exact ⟨C, helper, out, T, W, E, xs, addr, dir, 96, 128, msgA, L14b.K.sig0, D, hret, hW, hE, CM, hX, hXS, hhash,
    hcdz, hH, hhuge, Kr, A, hml, hm, hs⟩

/-- **Every hypothesis of `dfq87x2_correct_full` holds together**, `hkey` and `hpk` included. -/
theorem dfq87x2_correct_full_nonvacuous_closed :
    ∃ (pk : Bytes) (key : Key), (∃ a c, expandNoble .l87 (fips a c) pk = some key) ∧ pk.length = 2592 ∧
      CorrectFull87Hyps key :=
  ⟨L14b.K.pkLit, L14b.K.keyLit, L14b.K.hkey_pkLit87.1, L14b.K.hkey_pkLit87.2,
    dfq87x2_correct_full_nonvacuous L14b.K.keyLit trLit_length⟩

/-- **`dfq87x2_correct_full` fires on the witness.** -/
theorem dfq87x2_correct_full_fires :
    ∃ (E : Env3) (xs : Nat → Nat) (msg sig : Bytes),
      (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l87 L14b.K.pkLit msg sig [] true) ∧
      (Ends5 E xs (.ret (verdict true)) ↔ L7.AVerify .l87 L14b.K.pkLit msg sig [] = some true) := by
  obtain ⟨C, helper, out, T, W, E, xs, addr, dir, po, so, msg, sig, D, hret, hW, hE, CM, hX, hXS, hhash, hcdz, hH,
    hhuge, Kr, A, hml, hm, hs⟩ := dfq87x2_correct_full_nonvacuous L14b.K.keyLit trLit_length
  exact ⟨E, xs, msg, sig, dfq87x2_correct_full L14b.K.pkLit L14b.K.keyLit L14b.K.hkey_pkLit87.1
    L14b.K.hkey_pkLit87.2 C helper D out T hret W hW E xs hE CM hX hXS hhash hcdz hH hhuge addr dir Kr po so msg sig A
    hml hm hs⟩

/-- The three environment structures of L14c's frame theorems hold together in the witness world, as
    derived by `deployed_full87` (non-vacuity of `HostCode87X` jointly with `HostEnv87` and `PermEnv`). -/
theorem deployed_full87_nonvacuous :
    ∃ (E : Env3) (xs : Nat → Nat) (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
      (dir : Nat → List UInt8),
      MLDSA.KS.H87.HostEnv87 E xs L14b.K.keyLit Helper.shakeH impl helper hash fw T callee addr dir ∧
      MLDSA.KS.H87.HostCode87X E ∧ Host.PermEnv E helper Host.keccakF := by
  obtain ⟨C, helper, out, T, W, E, xs, addr, dir, po, so, msg, sig, D, hret, hW, hE, CM, hX, hXS, hhash, hcdz, hH,
    hhuge, Kr, -⟩ := dfq87x2_correct_full_nonvacuous L14b.K.keyLit trLit_length
  exact ⟨E, xs, _, _, _, _, _, _, addr, dir,
    deployed_full87 L14b.K.keyLit C helper D out T hret W hW E xs hE CM hX hXS hhash hcdz hH hhuge addr dir Kr⟩

/-! A calldata of `verify(bytes,bytes,bytes,bytes)`: empty key, message and context, zero signature. -/

/-- The hypotheses of `dfq87x2_correct_ctx` after the key ones. -/
def CorrectCtx87Hyps (key : Key) : Prop :=
  ∃ (C : Ctx) (helper : Nat) (out : List Nat) (T : Nat) (W : Codes) (E : Env3) (xs : Nat → Nat)
    (addr : Nat → Nat) (dir : Nat → List UInt8) (po mo so co : Nat) (msg sig ctx : Bytes),
    CtorCtx C helper ∧ Returns C out [(T, imgLit)] ∧ Installed W C out [(T, imgLit)] ∧
    RunsCode E (W C.self) ∧ CallModelD E W C.self helper ∧ ExtCodeOf E W ∧ ExtSizeOf xs W ∧
    E.codehash helper = C.codehash helper ∧ (∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) ∧ W helper = helperImg ∧
    (∀ I, Helper.HugeLen I.length → E.toEnv.call helper I = some (Host.shakeK (I.map (· % 256)))) ∧
    KeyReg87 E W key addr dir ∧
    Abi4 E po mo so co msg.length sig.length ctx.length ∧ sig.length = 4627 ∧ ctx.length ≤ 255 ∧
    SigAt E.toEnv.cd (4 + mo + 32) msg ∧ SigAt E.toEnv.cd (4 + so + 32) sig ∧ SigAt E.toEnv.cd (4 + co + 32) ctx

/-- Selector 0x067874cf; offsets 128 (key), 160 (message), 224 (signature), 192 (context); lengths 0 at 132,
    164 and 196, 4627 (0x1213) at 228; signature at 260; 4887 bytes. -/
def cdB87 (i : Nat) : UInt8 :=
  if i = 0 then 0x06 else if i = 1 then 0x78 else if i = 2 then 0x74 else if i = 3 then 0xcf
  else if i = 35 then 128 else if i = 67 then 160 else if i = 99 then 224 else if i = 131 then 192
  else if i = 258 then 0x12 else if i = 259 then 0x13 else 0

theorem cdB87_zero (i : Nat) (h : 260 ≤ i) : cdB87 i = 0 := by
  unfold cdB87
  rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega),
    if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega)]

theorem abi4_87 (E : Env3) (hcd : E.toEnv.cd = cdB87) (hn : E.cdsize = 4887) (hv : E.callvalue = 0) :
    Abi4 E 128 160 224 192 ([] : Bytes).length L14b.K.sig0.length ([] : Bytes).length ∧
      SigAt E.toEnv.cd (4 + 160 + 32) [] ∧ SigAt E.toEnv.cd (4 + 224 + 32) L14b.K.sig0 ∧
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
  · intro i _; rw [hcd, cdB87_zero _ (by omega), L14b.K.sig0, hz]
  · intro i hi; rw [hn] at hi; rw [hcd, cdB87_zero _ (by omega)]

/-- **Non-vacuity of `dfq87x2_correct_ctx`** for every key with a 64-byte `tr`. -/
theorem dfq87x2_correct_ctx_nonvacuous (key : Key) (htr : key.tr.length = 64) : CorrectCtx87Hyps key := by
  obtain ⟨C, helper, out, T, W, E, xs, addr, dir, hcd, hn, hv, D, hret, hW, hE, CM, hX, hXS, hhash, hH, hhuge, Kr⟩ :=
    correct87_hyps_nonvacuous key htr cdB87 4887 0
  obtain ⟨A, hm, hs, hc, hcdz⟩ := abi4_87 E hcd hn hv
  exact ⟨C, helper, out, T, W, E, xs, addr, dir, 128, 160, 224, 192, [], L14b.K.sig0, [], D, hret, hW, hE, CM, hX,
    hXS, hhash, hcdz, hH, hhuge, Kr, A, rfl, by decide, hm, hs, hc⟩

/-- **Every hypothesis of `dfq87x2_correct_ctx` holds together**, `hkey` and `hpk` included. -/
theorem dfq87x2_correct_ctx_nonvacuous_closed :
    ∃ (pk : Bytes) (key : Key), (∃ a c, expandNoble .l87 (fips a c) pk = some key) ∧ pk.length = 2592 ∧
      CorrectCtx87Hyps key :=
  ⟨L14b.K.pkLit, L14b.K.keyLit, L14b.K.hkey_pkLit87.1, L14b.K.hkey_pkLit87.2,
    dfq87x2_correct_ctx_nonvacuous L14b.K.keyLit trLit_length⟩

/-- **`dfq87x2_correct_ctx` fires on the witness.** -/
theorem dfq87x2_correct_ctx_fires :
    ∃ (E : Env3) (xs : Nat → Nat) (msg sig ctx : Bytes),
      (Ends5 E xs (.ret (wordBytes 1)) ↔ FIPS204.Verdict .l87 L14b.K.pkLit msg sig ctx true) ∧
      (Ends5 E xs (.ret (wordBytes 1)) ↔ L7.AVerify .l87 L14b.K.pkLit msg sig ctx = some true) := by
  obtain ⟨C, helper, out, T, W, E, xs, addr, dir, po, mo, so, co, msg, sig, ctx, D, hret, hW, hE, CM, hX, hXS, hhash,
    hcdz, hH, hhuge, Kr, A, hsl, hcl, hm, hs, hc⟩ := dfq87x2_correct_ctx_nonvacuous L14b.K.keyLit trLit_length
  exact ⟨E, xs, msg, sig, ctx, dfq87x2_correct_ctx L14b.K.pkLit L14b.K.keyLit L14b.K.hkey_pkLit87.1
    L14b.K.hkey_pkLit87.2 C helper D out T hret W hW E xs hE CM hX hXS hhash hcdz hH hhuge addr dir Kr po mo so co msg
    sig ctx A hsl hcl hm hs hc⟩

end L14c

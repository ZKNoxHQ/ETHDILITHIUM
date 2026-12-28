/- SPDX-License-Identifier: MIT
   L18f: **non-vacuity of the closed headlines of DFQ87G3**, with the ACVP ML-DSA-87 key (L14b `K.pkLit`/`K.keyLit`,
   ExpandA evaluated in the kernel) in L18c's witness world (L15's `X0`/`wE`: the constructor's actual run creates the
   contract at 1; the three compiled key contracts at 2, 3, 4 with the root's directory, slot 0 = 2; inputs `cdA87`,
   `cdB87`).

   * `hostEnvS_nonvacuous`: in the transaction frame of that world, L18f's `HostEnv87G3S` (every field, tail and
     terminal included) holds **jointly** with `PermEnv … keccakF`, with `FwdSpec87G KC87`, `FwdRaw87G KC87` and
     with `KC87` of every self-call frame; also `TailSpec87G3S` and `TermRoute87` on their own.
   * `dfq87g3_closed_nonvacuous`: every hypothesis of `dfq87g3_correct_closed`, `_ctx_closed`, `_closed_sides`
     holds together with `hkey` and `hpk` (L18c's `Hyps87G`, `Hyps87Gctx`); `dfq87g3_sel_nonvacuous`: those of
     `dfq87g3_correct_sel_closed`; `dfq87g3_world_nonvacuous`: those of the world headlines.
   * `_fires`: the closed headlines applied to the witnesses (the success word ⇔ FIPS 204 ⇔ L7 on the witness
     input; the world forms). -/
import L18f.Closed
import L18c.Witness

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L18f.W
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q
open MLDSA.KS.Host (Abi3 PermEnv verdict keccakF)
open MLDSA.KS.Deploy (Codes Ctx Returns Installed RunsCode ExtCodeOf)
open L3c (selfOfG CtorCtxG CallModelG)
open L5j (ExtSizeOf)
open L18c (Env87G KeyReg87G)
open L18c.W (Hyps87G Hyps87Gctx HypsW87 HypsW87ctx)

/-- **The corrected host environment of DFQ87G3 is satisfiable, jointly with the raw permutation, the forward
    kernel and the self-call code**, in the transaction frame of the closed witness world (ACVP key). -/
theorem hostEnvS_nonvacuous :
    ∃ (E : Env3) (xs : Nat → Nat) (s : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8),
      HostEnv87G3S E xs L14b.K.keyLit L16i.hS s s s s KC87 callee addr dir ∧ PermEnv E s keccakF ∧
      L18b.FwdSpec87G KC87 ∧ L18e.FwdRaw87G KC87 ∧ (∀ K, KC87 (callee K)) := by
  obtain ⟨E, xs, W, s, addr, dir, V⟩ := L18c.W.env87g3_nonvacuous
  exact ⟨E, xs, s, selfOfG V.cm, addr, dir, hostEnvS_env V, permEnv_env V, fwdSpec87G3, fwdRaw87G3, selfKC V⟩

/-- `TailSpec87G3S` and `TermRoute87` hold in the witness (the transaction frame and its self-call frames). -/
theorem tailS_termRoute_nonvacuous :
    (∃ (E : Env3), TailSpec87G3S E L14b.K.keyLit L16i.hS) ∧ ∃ (F : Env3), TermRoute87 F := by
  obtain ⟨E, xs, W, s, addr, dir, V⟩ := L18c.W.env87g3_nonvacuous
  exact ⟨⟨E, T.tailSpec87G3S_env V _ _⟩,
    ⟨_, G3c.termRoute_of_rt _ s (V.selfCode []) (V.selfFrame []).jd⟩⟩

/-- **Closed: every hypothesis of `dfq87g3_correct_closed`, `dfq87g3_correct_ctx_closed` and
    `dfq87g3_closed_sides` holds together with `hkey` and `hpk`** (ACVP key; L18c's witness). -/
theorem dfq87g3_closed_nonvacuous :
    ∃ (pk : Bytes) (key : Key), (∃ a c, expandNoble .l87 (fips a c) pk = some key) ∧ pk.length = 2592 ∧
      Hyps87G L18c.G3.initCode key ∧ Hyps87Gctx L18c.G3.initCode key :=
  L18c.W.dfq87g3_correct_nonvacuous_closed

/-- **Closed: every hypothesis of `dfq87g3_correct_sel_closed` holds together** (the witness calldata has the
    selector of `verify(bytes,bytes32,bytes)`). -/
theorem dfq87g3_sel_nonvacuous :
    ∃ (pk : Bytes) (key : Key) (C : Ctx) (out : List Nat) (made : List (Nat × List Nat)) (W : Codes) (E : Env3)
      (xs : Nat → Nat) (addr : Nat → Nat) (dir : Nat → List UInt8),
      (∃ a c, expandNoble .l87 (fips a c) pk = some key) ∧ pk.length = 2592 ∧
      CtorCtxG C L18c.G3.initCode ∧ Returns C out made ∧ Installed W C out made ∧ RunsCode E (W C.self) ∧
      CallModelG E W C.self ∧ ExtCodeOf E W ∧ ExtSizeOf xs W ∧ KeyReg87G E W key addr dir ∧
      (∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) ∧
      Dec.selector E.toEnv.cd = 0x24ad318 ∧ 4 ≤ E.cdsize ∧ E.cdsize < 2^64 := by
  obtain ⟨pk, key, hkey, hpk, ⟨C, out, made, W, E, xs, addr, dir, po, so, msg, sig, D, hret, hW, hE, CM, hX, hXS,
    K, A, -, -, -, hcdz⟩, -⟩ := L18c.W.dfq87g3_correct_nonvacuous_closed
  exact ⟨pk, key, C, out, made, W, E, xs, addr, dir, hkey, hpk, D, hret, hW, hE, CM, hX, hXS, K, hcdz, A.sel,
    by have := A.head; omega, A.size⟩

/-- **Closed: every hypothesis of the world headlines holds together with `hkey` and `hpk`.** -/
theorem dfq87g3_world_nonvacuous :
    ∃ (pk : Bytes) (key : Key), (∃ a c, expandNoble .l87 (fips a c) pk = some key) ∧ pk.length = 2592 ∧
      HypsW87 L18c.G3.initCode key ∧ HypsW87ctx L18c.G3.initCode key :=
  L18c.W.dfq87g3_world_nonvacuous_closed

/-- **`dfq87g3_correct_closed` fires on the closed witness** (ACVP key, zero 4,627-byte signature). -/
theorem dfq87g3_closed_fires :
    ∃ (E : Env3) (xs : Nat → Nat) (msg : Bytes),
      (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l87 L14b.K.pkLit msg L14b.K.sig0 [] true) ∧
      (Ends5 E xs (.ret (verdict true)) ↔ L7.AVerify .l87 L14b.K.pkLit msg L14b.K.sig0 [] = some true) :=
  L18c.W.dfq87g3_correct_fires (fun _ => True)
    (verifyIff87G3 _ _ L14b.K.hkey_pkLit87.1 L14b.K.hkey_pkLit87.2) trivial

/-- **`dfq87g3_correct_ctx_closed` fires on the closed witness.** -/
theorem dfq87g3_ctx_closed_fires :
    ∃ (E : Env3) (xs : Nat → Nat),
      (Ends5 E xs (.ret (wordBytes 1)) ↔ FIPS204.Verdict .l87 L14b.K.pkLit [] L14b.K.sig0 [] true) ∧
      (Ends5 E xs (.ret (wordBytes 1)) ↔ L7.AVerify .l87 L14b.K.pkLit [] L14b.K.sig0 [] = some true) :=
  L18c.W.dfq87g3_correct_ctx_fires (verifyIff87G3Ctx _ _ L14b.K.hkey_pkLit87.1 L14b.K.hkey_pkLit87.2)

/-- **The world headlines fire on the closed world witness.** -/
theorem dfq87g3_world_closed_fires :
    (∃ (X : L15.Ext) (w : L15.World) (s : Nat) (I : List Nat) (v : Nat) (msg : Bytes),
      L18c.WorldIff87 X w s I v L14b.K.pkLit msg L14b.K.sig0 [] (verdict true)) ∧
    (∃ (X : L15.Ext) (w : L15.World) (s : Nat) (I : List Nat) (v : Nat),
      L18c.WorldIff87 X w s I v L14b.K.pkLit [] L14b.K.sig0 [] (wordBytes 1)) :=
  ⟨L18c.W.dfq87g3_world_fires (fun _ => True)
      (verifyIff87G3 _ _ L14b.K.hkey_pkLit87.1 L14b.K.hkey_pkLit87.2) trivial,
    L18c.W.dfq87g3_ctx_world_fires (verifyIff87G3Ctx _ _ L14b.K.hkey_pkLit87.1 L14b.K.hkey_pkLit87.2)⟩

/-- **The closed sides fire**: on the witness (ACVP key), the run returns FIPS's verdict word whenever FIPS 204 has
    a verdict, and the success word exactly when FIPS 204 accepts. -/
theorem dfq87g3_sides_fires :
    ∃ (pk : Bytes) (E : Env3) (xs : Nat → Nat) (msg sig : Bytes),
      (∀ b, FIPS204.Verdict .l87 pk msg sig [] b → RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdict b))) ∧
      (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l87 pk msg sig [] true) := by
  obtain ⟨pk, key, hkey, hpk, ⟨C, out, made, W, E, xs, addr, dir, po, so, msg, sig, D, hret, hW, hE, CM, hX, hXS,
    K, A, hml, hm, hs, hcdz⟩, -⟩ := L18c.W.dfq87g3_correct_nonvacuous_closed
  have S := dfq87g3_closed_sides pk key hkey hpk C D out made hret W hW E xs hE CM hX hXS addr dir K po so msg sig A
    hml hm hs hcdz
  exact ⟨pk, E, xs, msg, sig, S.1, S.2.1⟩

end L18f.W

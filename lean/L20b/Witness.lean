/- SPDX-License-Identifier: MIT
   L20b: **non-vacuity of the DFQ44G3 headlines** (port of L18f/Witness.lean), ACVP ML-DSA-44 key (L5j's
   `K.pkLit`/`K.keyLit`, ExpandA evaluated in the kernel), in L19e's witness world.

   * `hostEnvS_nonvacuous`: given `TailRt44G3` (L20a's `tailSpec44G3S_rt`), `HostEnv44G3S` holds in the
     transaction frame of L19e's witness world **jointly** with `PermEnv … keccakF`, `FwdSpec44G KC44`,
     `FwdRaw44G KC44` and `KC44` of every self-call frame.
   * `dfq44g3_closed_nonvacuous`, `dfq44g3_world_nonvacuous`: every hypothesis of `dfq44g3_correct_closed`,
     `dfq44g3_closed_sides`, `dfq44g3_correct_world` but `TR` holds together with `hkey`, `hpk` (L19e).
   * `_fires`: the headlines applied to the witnesses, given `TR`. -/
import L20b.Closed
import L19e.Witness

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L20b.W
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q
open MLDSA.KS.Host (Abi3 PermEnv verdict keccakF)
open L3c (selfOfG)
open L19e.W (Hyps44G Hyps44Gctx HypsW44 HypsW44ctx)

/-- **The host environment of DFQ44G3 is satisfiable** (given the tail), jointly with the raw permutation, the
    forward kernel and the self-call code, in the transaction frame of the witness world (ACVP key). -/
theorem hostEnvS_nonvacuous (TR : TailRt44G3) :
    ∃ (E : Env3) (xs : Nat → Nat) (s : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8),
      HostEnv44G3S E xs L5j.K.keyLit L16i.hS s s s s L19e.KC44 callee addr dir ∧ PermEnv E s keccakF ∧
      L19e.FwdSpec44G L19e.KC44 ∧ FwdRaw44G L19e.KC44 ∧ (∀ K, L19e.KC44 (callee K)) := by
  obtain ⟨E, xs, W, s, addr, dir, V⟩ := L19e.W.env44g3_nonvacuous
  exact ⟨E, xs, s, selfOfG V.cm, addr, dir, hostEnvS_env V TR, L19e.permEnv_env V, L19e.fwdSpec44G3,
    fwdRaw44G3_of, L19e.selfKC V⟩

/-- `HostCode44G` (without any hypothesis) and `SelfCall44G` hold in the witness frame. -/
theorem hostCode_nonvacuous :
    ∃ (E : Env3) (s : Nat) (callee : List Nat → Env3), HostCode44G E s s s s ∧ SelfCall44G E s L19e.KC44 callee := by
  obtain ⟨E, xs, W, s, addr, dir, V⟩ := L19e.W.env44g3_nonvacuous
  exact ⟨E, s, selfOfG V.cm, HC.hostCode_of_rt E s V.code V.jdOK V.selfLt256, selfCall_env V⟩

/-- **Every hypothesis of `dfq44g3_correct_closed` and `dfq44g3_closed_sides` but `TR` holds together with `hkey`
    and `hpk`** (ACVP key; L19e's witness). -/
theorem dfq44g3_closed_nonvacuous :
    ∃ (pk : Bytes) (key : Key), (∃ a c, expandNoble .l44 (fips a c) pk = some key) ∧ pk.length = 1312 ∧
      Hyps44G L19e.G3.initCode key ∧ Hyps44Gctx L19e.G3.initCode key :=
  L19e.W.dfq44g3_correct_nonvacuous_closed

/-- **Every hypothesis of `dfq44g3_correct_world` but `TR` holds together with `hkey` and `hpk`.** -/
theorem dfq44g3_world_nonvacuous :
    ∃ (pk : Bytes) (key : Key), (∃ a c, expandNoble .l44 (fips a c) pk = some key) ∧ pk.length = 1312 ∧
      HypsW44 L19e.G3.initCode key ∧ HypsW44ctx L19e.G3.initCode key :=
  L19e.W.dfq44g3_world_nonvacuous_closed

/-- **`dfq44g3_correct_closed` fires on the closed witness** (ACVP key, zero 2,420-byte signature). -/
theorem dfq44g3_closed_fires (TR : TailRt44G3) :
    ∃ (E : Env3) (xs : Nat → Nat) (msg : Bytes),
      (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 L5j.K.pkLit msg L5j.K.sig0 [] true) ∧
      (Ends5 E xs (.ret (verdict true)) ↔ L7.AVerify .l44 L5j.K.pkLit msg L5j.K.sig0 [] = some true) :=
  L19e.W.dfq44g3_correct_fires (fun _ => True)
    (verifyIff44G3 TR _ _ L5j.K.hkey_pkLit44.1 L5j.K.hkey_pkLit44.2) trivial

/-- **The world headline fires on the closed world witness.** -/
theorem dfq44g3_world_closed_fires (TR : TailRt44G3) :
    ∃ (X : L15.Ext) (w : L15.World) (s : Nat) (I : List Nat) (v : Nat) (msg : Bytes),
      L19e.WorldIff44 X w s I v L5j.K.pkLit msg L5j.K.sig0 [] (verdict true) :=
  L19e.W.dfq44g3_world_fires (fun _ => True)
    (verifyIff44G3 TR _ _ L5j.K.hkey_pkLit44.1 L5j.K.hkey_pkLit44.2) trivial

/-- **The closed sides fire** (given the tail): on the witness, the run returns FIPS's verdict word whenever FIPS
    204 has a verdict, and the success word exactly when FIPS 204 accepts. -/
theorem dfq44g3_sides_fires (TR : TailRt44G3) :
    ∃ (pk : Bytes) (E : Env3) (xs : Nat → Nat) (msg sig : Bytes),
      (∀ b, FIPS204.Verdict .l44 pk msg sig [] b → RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdict b))) ∧
      (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 pk msg sig [] true) := by
  obtain ⟨pk, key, hkey, hpk, ⟨C, out, made, W, E, xs, addr, dir, po, so, msg, sig, D, hret, hW, hE, CM, hX, hXS,
    K, A, hml, hm, hs, hcdz⟩, -⟩ := L19e.W.dfq44g3_correct_nonvacuous_closed
  have S := dfq44g3_closed_sides TR pk key hkey hpk C D out made hret W hW E xs hE CM hX hXS addr dir K po so msg sig
    A hml hm hs hcdz
  exact ⟨pk, E, xs, msg, sig, S.1, S.2.1⟩

/-- **Every hypothesis of `dfq44g3_correct_sel_closed` but `TR` holds together** (the witness calldata has the
    selector of `verify(bytes,bytes32,bytes)`). -/
theorem dfq44g3_sel_nonvacuous :
    ∃ (pk : Bytes) (key : Key) (C : MLDSA.KS.Deploy.Ctx) (out : List Nat) (made : List (Nat × List Nat))
      (W : MLDSA.KS.Deploy.Codes) (E : Env3) (xs : Nat → Nat) (addr : Nat → Nat) (dir : Nat → List UInt8),
      (∃ a c, expandNoble .l44 (fips a c) pk = some key) ∧ pk.length = 1312 ∧
      L3c.CtorCtxG C L19e.G3.initCode ∧ MLDSA.KS.Deploy.Returns C out made ∧ MLDSA.KS.Deploy.Installed W C out made ∧
      MLDSA.KS.Deploy.RunsCode E (W C.self) ∧ L3c.CallModelG E W C.self ∧ MLDSA.KS.Deploy.ExtCodeOf E W ∧
      L5j.ExtSizeOf xs W ∧ L19e.KeyReg44G E W key addr dir ∧
      (∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) ∧
      Dec.selector E.toEnv.cd = 0x24ad318 ∧ 4 ≤ E.cdsize ∧ E.cdsize < 2^64 := by
  obtain ⟨pk, key, hkey, hpk, ⟨C, out, made, W, E, xs, addr, dir, po, so, msg, sig, D, hret, hW, hE, CM, hX, hXS,
    K, A, -, -, -, hcdz⟩, -⟩ := L19e.W.dfq44g3_correct_nonvacuous_closed
  exact ⟨pk, key, C, out, made, W, E, xs, addr, dir, hkey, hpk, D, hret, hW, hE, CM, hX, hXS, K, hcdz, A.sel,
    by have := A.head; omega, A.size⟩

end L20b.W

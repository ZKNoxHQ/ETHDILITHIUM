/- SPDX-License-Identifier: MIT
   L3b: the NIST theorem of a deployed DFQ65X2 with the hypotheses of `RuntimeRest` that depend on the
   bytes of the runtime derived from them, and those on the self-calls and the terminal kernel derived
   from the account model of World.lean.

   Derived here (L3 had them as hypotheses):
   * the jump destinations of the host, of the challenge stage, of the glue (`rt_isJD`, one walk over
     the runtime image), given that the frame's jump destinations include the JUMPDESTs of its code;
   * the inlined inverse kernel at 13745 (`deployed_inv`, three kernel chunks);
   * `SelfCall`: the callee frames run the deployed runtime (`kernelCode_of_rt`), and `hraw`
     (`rawCode_of_rt`), from `CallModel.frame` and `Installed.self`;
   * `term`: the terminal kernel created by the constructor is `termImage` (`imgLit_image`), from
     `CallModel.straight` and `Installed.made`;
   * `helperHash`: from `HelperHash` (EXTCODEHASH is keccak of the code, the helper's code unchanged).

   L3's `RuntimeRest` is not used: its field `term` is stated with `termImage` as an auto-bound implicit
   variable (`∀ {termImage}`), which no world satisfies.

   What remains (`KeyHelperRest`, `PermEnv`, the ABI): the helper's answers, the registration of the key
   (storage slot 0, the four key contracts and the directory). -/
import MLDSA.KS.Deploy.World
import MLDSA.KS.Deploy.RtInv

set_option linter.deprecated false

namespace MLDSA.KS.Deploy
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Fwd MLDSA.KS.Host

/-- The hypotheses that are not properties of the deployed bytes: the answers of the SHAKE helper and the
    registration of the key (slot 0 of the storage, the code of the key contracts and their directory). -/
structure KeyHelperRest (E : Env3) (key : Key) (H : List Nat → List Nat) (helper : Nat)
    (addr : Nat → Nat) (dir : Nat → List UInt8) : Prop where
  shake : ∀ I, I.length ≠ 800 → E.toEnv.call helper I = some (H I)
  shakeLen : ∀ I, (H I).length = 136
  shakeBytes : ∀ I, ∀ v ∈ H I, v < 256
  root : E.sload 0 = addr 0
  addrLt : ∀ cc, addr cc < 2^256
  codeBytes : ∀ i, E.extcode (addr 0) i < 256
  dirAddr : ∀ cc, cc < 3 → ∀ i, i < 32 → E.extcode (addr 0) (22074 + 32 * cc + i) = Dec.bt i (addr (cc + 1))
  dirTr : ∀ i, i < 64 → E.extcode (addr 0) (22074 + 96 + i) = (key.tr.getD i 0).toNat
  trLen : key.tr.length = 64
  slab : ∀ cc, cc < 4 → ∀ I, E.toEnv.call (addr cc) I = runCode (Slab.slabCode key 1 cc ++ dir cc) I

theorem hostJD_rt : hostJD.all (rtJDs.contains ·) = true := by decide +kernel
theorem recJD_rt : Rec.recJD.all (rtJDs.contains ·) = true := by decide +kernel
theorem gjd_rt : ([13343, 13406, 13469, 13532, 13595, 13658, 13721, 13745, 22241, 22289, 13182] : List Nat).all
    (rtJDs.contains ·) = true := by decide +kernel

/-- `HostEnv` for a frame running the deployed runtime, in a world whose calls run code. (L3's
    `RuntimeRest` is not used: its field `term` binds `termImage` as an implicit variable, so it asks the
    calls to T to agree with every code, which no world satisfies.) -/
theorem hostEnv_of_world (C : Ctx) (helper : Nat) (D : CtorCtx C helper) (T : Nat) (hT : T < 2 ^ 160) (W : Codes)
    (hWs : W C.self = rtOut helper C.self (C.codehash helper) T) (hWT : W T = imgLit)
    (E : Env3) (hE : RunsCode E (W C.self)) (CM : CallModel E W) (HH : HelperHash C E W helper)
    (key : Key) (H : List Nat → List Nat) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (R : KeyHelperRest E key H helper addr dir) :
    HostEnv E key H C.self helper (C.codehash helper) C.self T (calleeOf CM C.self) addr dir := by
  have hc : ∀ p, E.toEnv.code p = (rtOut helper C.self (C.codehash helper) T).getD p 0 := by
    intro p; rw [hE.code p, hWs]
  have g := jd_rt_all E _ _ _ _ hc hE.jd _ gjd_rt
  have hh : helper < 2 ^ 256 := by have := D.helperLt; omega
  exact
  { host := hostCode_of_rt E helper C.self (C.codehash helper) T hc hh D.self (D.codehash helper)
      (jd_rt_all E _ _ _ _ hc hE.jd _ hostJD_rt) (g 22241 (by decide)) (g 22289 (by decide))
    stage := recCode_of_rt E helper C.self (C.codehash helper) T hc (by omega)
      (jd_rt_all E _ _ _ _ hc hE.jd _ recJD_rt) (g 13182 (by decide))
    glue := (deployed_regions _ _ _ _ _ hc).2.2.2.2.2.2.2.2.2.2.2.2.2.2.2.2.2.2.2.2.2.2.2
    inv := deployed_inv _ _ _ _ _ hc
    gjd := fun t ht => g t (by simp only [List.mem_cons, List.mem_nil_iff, or_false] at ht ⊢; omega)
    tLt := by omega
    self := selfCall_of_world E W CM _ _ _ _ hWs D.self
    helperHash := HH.eq
    shake := R.shake, shakeLen := R.shakeLen, shakeBytes := R.shakeBytes
    term := term_of_world E W CM T hWT
    root := R.root, addrLt := R.addrLt, codeBytes := R.codeBytes, dirAddr := R.dirAddr, dirTr := R.dirTr,
    trLen := R.trLen, slab := R.slab }

/-- **`verify(bytes,bytes32,bytes)` of a deployed DFQ65X2 returns the verdict of FIPS 204 ML-DSA.Verify**,
    with the hypotheses on the runtime's own bytes (jump destinations, inlined inverse kernel, forward
    kernel of the self-calls, terminal kernel) derived from the deployment:
    * `hret`: the constructor (init code with argument `helper`, `CtorCtx`) returns `out` and creates T;
    * `hW`: the creation transaction installs these codes (`Installed`);
    * `hE`: the frame of the call runs the code of the deployed address;
    * `CM`: calls run the code of the callee; `HH`: EXTCODEHASH is keccak of the (unchanged) code;
    * `R`, `Y`: the helper's answers and the key registration; `A`, `hm`, `hs`: the calldata. -/
theorem dfq65x2_verify_nist_deployed2 (blocksA n : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l65 (fips blocksA (n + 1)) pk = some key)
    (C : Ctx) (helper : Nat) (D : CtorCtx C helper) (out : List Nat) (T : Nat) (hret : Returns C out [(T, imgLit)])
    (W : Codes) (hW : Installed W C out [(T, imgLit)])
    (E : Env3) (hE : RunsCode E (W C.self)) (CM : CallModel E W) (HH : HelperHash C E W helper)
    (addr : Nat → Nat) (dir : Nat → List UInt8)
    (R : KeyHelperRest E key shakeK helper addr dir)
    (Y : PermEnv E helper keccakF)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hpk : pk.length = 1952)
    (hc : (FIPS204.SampleInBall .l65 (FIPS204.shake blocksA (n + 1)) (FIPS204.sigDecode .l65 sig).1).isSome)
    (b : Bool) (hb : FIPS204.Verify .l65 (FIPS204.shake blocksA (n + 1)) pk msg sig [] = some b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdict b), m'), buf') := by
  obtain ⟨T', _, hT', hm', hout⟩ := deploy_returns C helper D out _ hret
  have hTT : T = T' := congrArg (fun l => (l.headD (0, [])).1) hm'
  subst hTT
  have hWs : W C.self = rtOut helper C.self (C.codehash helper) T := by rw [hW.self, hout]
  have hWT : W T = imgLit := hW.made (T, imgLit) (List.mem_singleton.mpr rfl)
  exact dfq65x2_verify_nist blocksA n pk key hkey E C.self helper (C.codehash helper) C.self T (calleeOf CM C.self)
    addr dir (hostEnv_of_world C helper D T hT' W hWs hWT E hE CM HH key shakeK addr dir R) Y
    (rawCode_of_world E W CM _ _ _ _ hWs) po so msg sig A hml hm hs hpk hc b hb

end MLDSA.KS.Deploy

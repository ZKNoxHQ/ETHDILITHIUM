/- SPDX-License-Identifier: MIT
   L3b: the SHAKE helper in the account model. If the helper's code is the image of L2
   (fast/f1600_65.hex, `helperImg`), its calls run that code (`CallModel4`, frames of the pc-based model
   with RETURNDATA, Evm4, which the helper needs for MSTORE8), and L2's `permEnv_of_code` gives the
   hypothesis `PermEnv` of the FIPS 204 theorem. The identity of the helper's code follows from its hash
   under collision resistance (`KecCR`): keccak256 of the image is 0x884bab6d…fe51, the last of the 15
   hashes that the constructor accepts (a fact about keccak256, a hypothesis here since `C.kec` is abstract). -/
import MLDSA.KS.Deploy.Keys
import MLDSA.KS.Helper.Main

set_option linter.deprecated false

namespace MLDSA.KS.Deploy
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q

/-- The helper image of L2 as bytes. -/
def helperImg : List Nat := (List.range Helper.helperLen).map Helper.helperByte

theorem helperImg_getD (p : Nat) (hp : p < Helper.helperLen) : helperImg.getD p 0 = Helper.helperByte p := by
  unfold helperImg
  rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hp]
  rfl

/-- The hash that the constructor accepts for the image of L2 (the last of `allowedHashes`). -/
theorem helperHash_allowed :
    (0x884bab6dfcac095c4da5dbe61200523fe64c215d97253910900f2b456452fe51 : Nat) ∈ allowedHashes := by decide

/-- The calls of frame E run the code of the callee, for frames of the model Evm4. -/
structure CallModel4 (E : Env3) (W : Codes) : Prop where
  frame : ∀ a I, ∃ F : Env3, FrameOf F (W a) a I ∧
    ∀ B m' buf', Reach4 F ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret B, m'), buf') → E.toEnv.call a I = some B

theorem walk_of_reaches (code : Nat → Nat) (t : Nat) (hc : ∀ p, p ≤ t → code p = Helper.helperByte p) :
    ∀ f pc, Helper.reaches f pc t = true → walk code f pc t = true
  | 0, _, h => by simp [Helper.reaches] at h
  | f + 1, pc, h => by
    unfold Helper.reaches at h
    unfold walk
    split
    · rfl
    · next hne =>
      rw [if_neg hne] at h
      split
      · next hlt => rw [if_pos hlt] at h; exact h
      · next hlt =>
        rw [if_neg hlt] at h
        rw [hc pc (by omega)]
        exact walk_of_reaches code t hc f _ h

theorem rawJds_lt : ∀ d ∈ Helper.rawJds, d < Helper.helperLen := by decide

/-- A frame running the image of L2 holds the jump destinations of its 800-byte path. -/
theorem helper_jd (F : Env3) (hR : RunsCode F helperImg) (d : Nat) (hd : d ∈ Helper.rawJds) : F.toEnv.jd d = true := by
  have hlt := rawJds_lt d hd
  obtain ⟨r, b⟩ := Helper.rawJds_valid d hd
  have hc : ∀ p, p ≤ d → F.toEnv.code p = Helper.helperByte p := fun p hp => by
    rw [hR.code, helperImg_getD p (by omega)]
  apply hR.jd
  unfold isJD
  have w := walk_fuel _ _ _ _ (walk_of_reaches _ d hc _ 0 r)
  rw [Nat.sub_zero] at w
  rw [w, hc d (Nat.le_refl d), b]
  rfl

/-- The callee frame of a call to the helper (the frame of `CallModel4.frame`). -/
noncomputable def calleeOf4 {E : Env3} {W : Codes} (CM : CallModel4 E W) (a : Nat) (K : List Nat) : Env3 :=
  Classical.choose (CM.frame a K)

theorem calleeOf4_spec {E : Env3} {W : Codes} (CM : CallModel4 E W) (a : Nat) (K : List Nat) :
    FrameOf (calleeOf4 CM a K) (W a) a K ∧
    ∀ B m' buf', Reach4 (calleeOf4 CM a K) ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret B, m'), buf') →
      E.toEnv.call a K = some B :=
  Classical.choose_spec (CM.frame a K)

/-- **L2's `HelperCall` from the account model**: the helper's code is the image of L2. -/
theorem helperCall_of_world (E : Env3) (W : Codes) (CM : CallModel4 E W) (helper : Nat) (hH : W helper = helperImg) :
    Helper.HelperCall E helper (calleeOf4 CM helper) where
  cd K := (calleeOf4_spec CM helper K).1.cd
  size K := (calleeOf4_spec CM helper K).1.size
  code K p hp := by rw [(calleeOf4_spec CM helper K).1.code p, hH, helperImg_getD p hp]
  jd K d hd := helper_jd _ (hH ▸ (calleeOf4_spec CM helper K).1.toRunsCode) d hd
  ret K := (calleeOf4_spec CM helper K).2

/-- The helper's code from its hash, under collision resistance. -/
theorem helper_code_of_cr (C : Ctx) (E : Env3) (W : Codes) (helper : Nat) (HH : HelperHash C E W helper)
    (CR : KecCR C.kec) (hk : C.kec helperImg = C.codehash helper) : W helper = helperImg :=
  CR _ _ (HH.dep.symm.trans hk.symm)

/-- **`dfq65x2_verify_nist_deployed3` with the hypothesis `PermEnv` on the helper's answers replaced by
    the helper's identity**: collision resistance of keccak256 (`CR`) and keccak256 of L2's image equal
    to the code hash of the helper (`hk`; the constructor accepts this hash, `helperHash_allowed`), with
    the calls running code in the model Evm4 (`CM4`) and zero calldata past its size (`hcdz`). -/
@[deprecated "vacuous: see L10 REPORT (VACUOUS.md)" (since := "2026-12-25")]
theorem dfq65x2_verify_nist_deployed4 (blocksA n : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l65 (fips blocksA (n + 1)) pk = some key)
    (C : Ctx) (helper : Nat) (D : CtorCtx C helper) (out : List Nat) (T : Nat) (hret : Returns C out [(T, imgLit)])
    (W : Codes) (hW : Installed W C out [(T, imgLit)])
    (E : Env3) (hE : RunsCode E (W C.self)) (CM : CallModel E W) (CM4 : CallModel4 E W) (hX : ExtCodeOf E W)
    (HH : HelperHash C E W helper) (CR : KecCR C.kec) (hk : C.kec helperImg = C.codehash helper)
    (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyReg E W key addr dir)
    (R : HelperRest E Host.shakeK helper)
    (po so : Nat) (msg sig : Bytes) (A : Host.Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : Host.SigAt E.toEnv.cd (4 + so + 32) sig)
    (hpk : pk.length = 1952)
    (hc : (FIPS204.SampleInBall .l65 (FIPS204.shake blocksA (n + 1)) (FIPS204.sigDecode .l65 sig).1).isSome)
    (b : Bool) (hb : FIPS204.Verify .l65 (FIPS204.shake blocksA (n + 1)) pk msg sig [] = some b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (Host.verdict b), m'), buf') :=
  dfq65x2_verify_nist_deployed3 blocksA n pk key hkey C helper D out T hret W hW E hE CM hX HH addr dir K R
    (Helper.permEnv_of_code E helper _
      (helperCall_of_world E W CM4 helper (helper_code_of_cr C E W helper HH CR hk)) hcdz)
    po so msg sig A hml hm hs hpk hc b hb

end MLDSA.KS.Deploy

/- SPDX-License-Identifier: MIT
   L9 finding: L3b's `dfq65x2_verify_nist_deployed4` is vacuous.

   Its hypotheses contain `D : CtorCtx C helper`, whose field `kec` bounds every value of the abstract
   KECCAK256 (`∀ l, C.kec l < 2 ^ 256`), and `CR : KecCR C.kec`, which says that `C.kec` is injective on
   all of `List Nat`. An injective map from an infinite type into `{0, …, 2^256 - 1}` does not exist
   (pigeonhole: the 2^256 + 1 lists `[0], …, [2^256]`), so no `C` satisfies both (`ctorCtx_kecCR_false`).

   `dfq65x2_verify_nist_deployed5` is the same theorem with `CR` replaced by the one instance that the
   proof uses: no collision between the helper's installed code and L2's image (`CRh`). `CRh` holds,
   whatever `C.kec` is, when the installed helper is L2's image (`crh_of_eq`), so it does not contradict
   `CtorCtx`. -/
import MLDSA.KS.Deploy.HelperW
set_option autoImplicit false
set_option relaxedAutoImplicit false

namespace L9
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Deploy

/-- Pigeonhole on Nat: N + 1 arguments with values below N collide. -/
theorem pigeonhole : ∀ (N : Nat) (f : Nat → Nat), (∀ n, n ≤ N → f n < N) →
    ∃ a b, a < b ∧ b ≤ N ∧ f a = f b := by
  intro N
  induction N with
  | zero => intro f h; exact absurd (h 0 (Nat.le_refl 0)) (Nat.not_lt_zero _)
  | succ N ih =>
    intro f h
    by_cases hc : ∃ a, a ≤ N ∧ f a = f (N + 1)
    · obtain ⟨a, ha, he⟩ := hc
      exact ⟨a, N + 1, by omega, Nat.le_refl _, he⟩
    · have hne : ∀ a, a ≤ N → f a ≠ f (N + 1) := fun a ha he => hc ⟨a, ha, he⟩
      let g : Nat → Nat := fun n => if f n = N then f (N + 1) else f n
      have hg : ∀ n, n ≤ N → g n < N := by
        intro n hn
        have h1 := h n (by omega)
        have h2 := h (N + 1) (Nat.le_refl _)
        have h3 := hne n hn
        simp only [g]
        split
        · rename_i hfn
          have : f (N + 1) ≠ N := fun e => h3 (hfn.trans e.symm)
          omega
        · omega
      obtain ⟨a, b, hab, hb, he⟩ := ih g hg
      simp only [g] at he
      by_cases ha' : f a = N <;> by_cases hb' : f b = N <;> simp only [ha', hb', if_true, if_false] at he
      · exact ⟨a, b, by omega, by omega, ha'.trans hb'.symm⟩
      · exact absurd he.symm (hne b (by omega))
      · exact absurd he (hne a (by omega))
      · exact ⟨a, b, by omega, by omega, he⟩

/-- No injective map from `List Nat` takes all its values below a bound. -/
theorem not_injective_bounded (kec : List Nat → Nat) (N : Nat) (hb : ∀ l, kec l < N) : ¬ KecCR kec := by
  intro CR
  obtain ⟨a, b, hab, _, he⟩ := pigeonhole N (fun n => kec [n]) (fun n _ => hb [n])
  have := CR _ _ he
  simp at this
  omega

/-- **The hypotheses `CtorCtx` and `KecCR` of `dfq65x2_verify_nist_deployed4` contradict each other.** -/
theorem ctorCtx_kecCR_false (C : Ctx) (helper : Nat) (D : CtorCtx C helper) (CR : KecCR C.kec) : False :=
  not_injective_bounded C.kec (2 ^ 256) D.kec CR

/-- Hence `dfq65x2_verify_nist_deployed4` holds for every conclusion: here, `False`. -/
theorem deployed4_hyps_inconsistent (C : Ctx) (helper : Nat) :
    ¬ (CtorCtx C helper ∧ KecCR C.kec) := fun h => ctorCtx_kecCR_false C helper h.1 h.2

/-- **`dfq65x2_verify_nist_deployed4` with satisfiable hypotheses**: global collision resistance `CR` is
    replaced by its only use, "the helper's installed code and L2's image do not collide" (`CRh`). -/
@[deprecated "vacuous: see L10 REPORT (VACUOUS.md)" (since := "2026-12-25")]
theorem dfq65x2_verify_nist_deployed5 (blocksA n : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l65 (fips blocksA (n + 1)) pk = some key)
    (C : Ctx) (helper : Nat) (D : CtorCtx C helper) (out : List Nat) (T : Nat) (hret : Returns C out [(T, imgLit)])
    (W : Codes) (hW : Installed W C out [(T, imgLit)])
    (E : Env3) (hE : RunsCode E (W C.self)) (CM : CallModel E W) (CM4 : CallModel4 E W) (hX : ExtCodeOf E W)
    (HH : HelperHash C E W helper)
    (CRh : C.kec (W helper) = C.kec helperImg → W helper = helperImg)
    (hk : C.kec helperImg = C.codehash helper)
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
      (helperCall_of_world E W CM4 helper (CRh (HH.dep.symm.trans hk.symm))) hcdz)
    po so msg sig A hml hm hs hpk hc b hb

/-- `CRh` holds when the installed helper code is L2's image, for every `kec`. -/
theorem crh_of_eq (kec : List Nat → Nat) (W : Codes) (helper : Nat) (h : W helper = helperImg) :
    kec (W helper) = kec helperImg → W helper = helperImg := fun _ => h

end L9

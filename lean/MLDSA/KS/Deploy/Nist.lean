/- SPDX-License-Identifier: MIT
   The NIST theorem of DFQ65X2 (Host/Nist.lean) for a deployed contract: the hypotheses of `HostEnv` on
   the code of the runtime (`HostCode`, `RecCode`, the glue) and on the terminal kernel's address come from
   a run of the constructor (`deploy_returns`); `RuntimeRest` holds the hypotheses that remain. -/
import MLDSA.KS.Deploy.Host
import MLDSA.KS.Host.Nist

set_option linter.deprecated false

namespace MLDSA.KS.Deploy
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Fwd MLDSA.KS.Host

/-- The code of the runtime environment is the runtime that the constructor returned. -/
def RunsDeployed (E : Env3) (out : List Nat) : Prop := ∀ p, E.toEnv.code p = out.getD p 0

theorem hostCode_of_rt (E : Env3) (h s hs T : Nat) (hc : ∀ p, E.toEnv.code p = (rtOut h s hs T).getD p 0)
    (hh : h < 2 ^ 256) (hsl : s < 2 ^ 256) (hhs : hs < 2 ^ 256)
    (jd : ∀ p, p ∈ hostJD → E.toEnv.jd p = true) (jt : E.toEnv.jd 22241 = true) (jk : E.toEnv.jd 22289 = true) :
    HostCode E s h hs s := by
  obtain ⟨a, b, c, d, e, f, g, hH, i, j, k, l, m, n, o, p, q, r, s', _, _, _, _, _⟩ :=
    deployed_regions h s hs T E.toEnv.code hc
  exact
  { implLt := hsl, helperLt := hh, hashLt := hhs, fwLt := hsl
    i0 := codeAt_push h s hs T 0 .self rt_push0 hsl _ hc
    i448 := codeAt_push h s hs T 448 .arg rt_push448 hh _ hc
    i482 := codeAt_push h s hs T 482 (.xh .arg) rt_push482 hhs _ hc
    i793 := codeAt_push h s hs T 793 .arg rt_push793 hh _ hc
    i827 := codeAt_push h s hs T 827 (.xh .arg) rt_push827 hhs _ hc
    i21963 := codeAt_push h s hs T 21963 .arg rt_push21963 hh _ hc
    i21996 := codeAt_push h s hs T 21996 .self rt_push21996 hsl _ hc
    i152 := codeAt_push h s hs T 152 .arg rt_push152 hh _ hc
    a := a, b := b, c := c, d := d, e := e, f := f, g := g, h := hH, i := i, j := j, k := k, l := l, m := m,
    n := n, o := o, p := p, q := q, r := r, s := s'
    jd := jd, jt := jt, jk := jk }

theorem recCode_of_rt (E : Env3) (h s hs T : Nat) (hc : ∀ p, E.toEnv.code p = (rtOut h s hs T).getD p 0)
    (hT : T < 2 ^ 256) (jd : ∀ p, p ∈ Rec.recJD → E.toEnv.jd p = true) (jt : E.toEnv.jd 13182 = true) :
    Rec.RecCode E T := by
  obtain ⟨_, _, _, _, _, _, _, _, _, _, _, _, _, _, _, _, _, _, _, ra, rt, rb, rc, _⟩ :=
    deployed_regions h s hs T E.toEnv.code hc
  exact
  { a := ra, imm := codeAt_push h s hs T 22351 (.var 0) rt_push22351 hT _ hc, t := rt, b := rb, c := rc,
    jd := jd, jt := jt }

/-- The hypotheses of `HostEnv` that a run of the constructor does not give: the jump destinations of
    the runtime (valid JUMPDESTs of its code), the inlined inverse kernel at 13745, the self-call, the
    SHAKE helper (its code hash at run time, its answers), the terminal kernel's calls, the storage and the
    key contracts. -/
structure RuntimeRest (E : Env3) (key : Key) (H : List Nat → List Nat) (impl helper hash fw T : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8) : Prop where
  jdHost : ∀ p, p ∈ hostJD → E.toEnv.jd p = true
  jt : E.toEnv.jd 22241 = true
  jk : E.toEnv.jd 22289 = true
  jdRec : ∀ p, p ∈ Rec.recJD → E.toEnv.jd p = true
  jg : E.toEnv.jd 13182 = true
  inv : CodeAt E.toEnv.code 13745 (invCode 3360)
  gjd : ∀ t ∈ ([13343, 13406, 13469, 13532, 13595, 13658, 13721, 13745] : List Nat), E.toEnv.jd t = true
  self : SelfCall E fw callee
  helperHash : E.codehash helper = hash
  shake : ∀ I, I.length ≠ 800 → E.toEnv.call helper I = some (H I)
  shakeLen : ∀ I, (H I).length = 136
  shakeBytes : ∀ I, ∀ v ∈ H I, v < 256
  term : ∃ pad : List UInt8, ∀ I, E.toEnv.call T I = runCode (QTerm.termImage ++ pad) I
  root : E.sload 0 = addr 0
  addrLt : ∀ cc, addr cc < 2^256
  codeBytes : ∀ i, E.extcode (addr 0) i < 256
  dirAddr : ∀ cc, cc < 3 → ∀ i, i < 32 → E.extcode (addr 0) (22074 + 32 * cc + i) = Dec.bt i (addr (cc + 1))
  dirTr : ∀ i, i < 64 → E.extcode (addr 0) (22074 + 96 + i) = (key.tr.getD i 0).toNat
  trLen : key.tr.length = 64
  slab : ∀ cc, cc < 4 → ∀ I, E.toEnv.call (addr cc) I = runCode (Slab.slabCode key 1 cc ++ dir cc) I

/-- `HostEnv` for the contract deployed by the init code with argument `helper`: impl and fw are the
    address of deployment, hash is EXTCODEHASH of helper at deployment, T is the account created. -/
theorem hostEnv_of_deploy (C : Ctx) (helper : Nat) (D : CtorCtx C helper) (out : List Nat) (T : Nat)
    (hret : Returns C out [(T, imgLit)]) (E : Env3) (hE : RunsDeployed E out) (key : Key) (H : List Nat → List Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (R : RuntimeRest E key H C.self helper (C.codehash helper) C.self T callee addr dir) :
    HostEnv E key H C.self helper (C.codehash helper) C.self T callee addr dir := by
  obtain ⟨T', _, hT', hm, hout⟩ := deploy_returns C helper D out _ hret
  have hTT : T = T' := by
    have := congrArg (fun l => (l.headD (0, [])).1) hm
    exact this
  subst hTT
  have hc : ∀ p, E.toEnv.code p = (rtOut helper C.self (C.codehash helper) T).getD p 0 := by
    intro p; rw [hE p, hout]
  have hh : helper < 2 ^ 256 := by have := D.helperLt; omega
  exact
  { host := hostCode_of_rt E helper C.self (C.codehash helper) T hc hh D.self (D.codehash helper) R.jdHost R.jt R.jk
    stage := recCode_of_rt E helper C.self (C.codehash helper) T hc (by omega) R.jdRec R.jg
    glue := (deployed_regions _ _ _ _ _ hc).2.2.2.2.2.2.2.2.2.2.2.2.2.2.2.2.2.2.2.2.2.2.2
    inv := R.inv, gjd := R.gjd, tLt := by omega, self := R.self, helperHash := R.helperHash, shake := R.shake,
    shakeLen := R.shakeLen, shakeBytes := R.shakeBytes, term := R.term, root := R.root, addrLt := R.addrLt,
    codeBytes := R.codeBytes, dirAddr := R.dirAddr, dirTr := R.dirTr, trLen := R.trLen, slab := R.slab }

/-- **`verify(bytes,bytes32,bytes)` of a deployed DFQ65X2** returns the verdict of FIPS 204
    ML-DSA.Verify: `dfq65x2_verify_nist` whose runtime and immutable hypotheses come from a run of the
    constructor (`Returns C out [(T, imgLit)]`, the runtime environment runs `out`). -/
theorem dfq65x2_verify_nist_deployed (blocksA n : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l65 (fips blocksA (n + 1)) pk = some key)
    (C : Ctx) (helper : Nat) (D : CtorCtx C helper) (out : List Nat) (T : Nat) (hret : Returns C out [(T, imgLit)])
    (E : Env3) (hE : RunsDeployed E out)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (R : RuntimeRest E key shakeK C.self helper (C.codehash helper) C.self T callee addr dir)
    (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hpk : pk.length = 1952)
    (hc : (FIPS204.SampleInBall .l65 (FIPS204.shake blocksA (n + 1)) (FIPS204.sigDecode .l65 sig).1).isSome)
    (b : Bool) (hb : FIPS204.Verify .l65 (FIPS204.shake blocksA (n + 1)) pk msg sig [] = some b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdict b), m'), buf') :=
  dfq65x2_verify_nist blocksA n pk key hkey E C.self helper (C.codehash helper) C.self T callee addr dir
    (hostEnv_of_deploy C helper D out T hret E hE key shakeK callee addr dir R) Y hraw po so msg sig A hml hm hs hpk hc b hb

end MLDSA.KS.Deploy

/- SPDX-License-Identifier: MIT
   DFQ65X2H with its helper: the same theorems as H4/Z65X2.lean without any hypothesis on what the hash calls answer.
   They follow from the code of helper65x.hex. -/
import H4.Z65X2
import H4.Link
import H4.Old65x
set_option autoImplicit false

namespace MLDSA.KS.H4.V65X2
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.H4.Sim MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Host (verify_core core_cases_x OKW FAILW shakeP keccakF rm_of_getD SigAt getD_map_toNat Abi3 verdict verify_lift key_at)
open MLDSA.KS.H4
open MLDSA.KS.Host.M (shakeM shakeM_length shakeM_lt)
open MLDSA.KS.Host (kHint kPoly AtTail65 Pre65 pretail65)
open MLDSA.KS.Dec (ZRange zcoef)
open MLDSA.KS.Hint (idxOf cntOf)
open MLDSA.KS.Host (OKW FAILW shakeP squeeze absorb keccakF PermEnv tapeN rm_of_getD)
open MLDSA.KS.Rec (sgnOf)
open MLDSA.KS.Dec (bt)

/-- What DFQ65X2H finds around it. Its calls to `F 1` run helper65x.hex: what the hash calls answer is then a consequence (`World65X2.henv`)
    and not a hypothesis. The other fields are those of `HEnv65`. -/
structure World65X2 (E : Env3) (xs : Nat → Nat) (key : Key) (F : Nat → Nat) (cal : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (hf : List Nat → Env3) : Prop where
  code : I1.Ok F E
  codeEnd : ∀ p, 24246 ≤ p → E.toEnv.code p ≠ 0x3b
  lt : ∀ i, i < 5 → F i < 2^256
  helper : HelperAt E (F 1) X65x.N X65x.size VL65.I1.J hf
  cdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0
  self : SelfH F E cal
  helperHash : E.codehash (F 1) = F 2
  term : ∀ I, I.length = 12288 → E.toEnv.call (F 4) I = runCode QTerm.termImage I
  termNe : F 4 ≠ F 1
  fwNe : F 3 ≠ F 1
  root : E.sload 0 = addr 0
  addrLt : ∀ cc, addr cc < 2^256
  addrNe : ∀ cc, cc < 4 → addr cc ≠ F 1
  codeBytes : ∀ i, E.extcode (addr 0) i < 256
  dirAddr : ∀ cc, cc < 3 → ∀ i, i < 32 → E.extcode (addr 0) (22074 + 32 * cc + i) = bt i (addr (cc + 1))
  dirTr : ∀ i, i < 64 → E.extcode (addr 0) (22074 + 96 + i) = (key.tr.getD i 0).toNat
  trLen : key.tr.length = 64
  slab : ∀ cc, cc < 4 → ∀ I, E.toEnv.call (addr cc) I =
    runCode (Slab.slabCode key 1 cc ++ dir cc) I

variable {F : Nat → Nat} {E : Env3} {xs : Nat → Nat} {key : Key} {cal : List Nat → Env3} {addr : Nat → Nat} {dir : Nat → List UInt8} {hf : List Nat → Env3}

theorem World65X2.henv (X : World65X2 E xs key F cal addr dir hf) : HEnv65 E xs key F cal addr dir where
  code := X.code
  codeEnd := X.codeEnd
  lt := X.lt
  self := X.self
  helperHash := X.helperHash
  shake := fun I hl => VL65.shake65x X.helper I (Or.inr hl)
  perm := VL65.perm65x X.helper X.cdz
  hint := hint65x (VL65.weaken X.helper)
  term := X.term
  termNe := X.termNe
  fwNe := X.fwNe
  root := X.root
  addrLt := X.addrLt
  addrNe := X.addrNe
  codeBytes := X.codeBytes
  dirAddr := X.dirAddr
  dirTr := X.dirTr
  trLen := X.trLen
  slab := X.slab

/-- **DFQ65X2H accepts if and only if FIPS 204 accepts the signature and the 600 bytes after it are its hint.** -/
theorem world_iff (pk : Bytes) (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952)
    (X : World65X2 E xs key F cal addr dir hf) (po so : Nat) (msg s : Bytes) (A : Abi3 E po so s.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0) (hs : SigAt E.toEnv.cd (4 + so + 32) s) :
    Ends5 E xs (.ret (verdict true)) ↔ s.length = 3909 ∧ FIPS204.Verdict .l65 pk msg (s.take 3309) [] true ∧
      HintFor hint65 .l65 key msg (s.take 3309) [] ((s.drop 3309).map UInt8.toNat) :=
  verify_iff pk hkey hpk X.henv po so msg s A hml hm hs

/-- What the contract accepts, FIPS 204 accepts, whatever the 600 bytes are. -/
theorem world_sound (pk : Bytes) (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952)
    (X : World65X2 E xs key F cal addr dir hf) (po so : Nat) (msg s : Bytes) (A : Abi3 E po so s.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0) (hs : SigAt E.toEnv.cd (4 + so + 32) s)
    (h : Ends5 E xs (.ret (verdict true))) : FIPS204.Verdict .l65 pk msg (s.take 3309) [] true :=
  verify_sound pk hkey hpk X.henv po so msg s A hml hm hs h

end MLDSA.KS.H4.V65X2

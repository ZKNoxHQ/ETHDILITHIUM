/- SPDX-License-Identifier: MIT
   DFQ44X2H with its helper: the same theorems as H4/Z44X2.lean without any hypothesis on what the hash calls answer.
   They follow from the code of helper65x.hex. -/
import H4.Z44X2
import H4.Link
import H4.Old65x
set_option autoImplicit false

namespace MLDSA.KS.H4.V44X2
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.H4.Sim MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.H44 (verify_core44 verify_of_core44)
open MLDSA.KS.Dec (bt)
open MLDSA.KS.Host (OKW FAILW shakeP keccakF rm_of_getD SigAt getD_map_toNat Abi3 verdict verify_lift key_at)
open MLDSA.KS.H4
open MLDSA.KS.Host.M (shakeM shakeM_length shakeM_lt)
open MLDSA.KS.H44 (kHint44 kPoly44 AtTail44 Pre44 pretail44)
open MLDSA.KS.L5e (ZRange44 zcoef44 idxOf44 cntOf44)
open MLDSA.KS.Host (OKW FAILW shakeP squeeze absorb keccakF PermEnv tapeN rm_of_getD)
open MLDSA.KS.Rec (sgnOf)

/-- What DFQ44X2H finds around it. Its calls to `F 1` run helper65x.hex: what the hash calls answer is then a consequence (`World44X2.henv`)
    and not a hypothesis. The other fields are those of `HEnv44`. -/
structure World44X2 (E : Env3) (xs : Nat → Nat) (key : Key) (F : Nat → Nat) (cal : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (hf : List Nat → Env3) : Prop where
  code : I1.Ok F E
  codeEnd : ∀ p, 23964 ≤ p → E.toEnv.code p ≠ 0x3b
  lt : ∀ i, i < 5 → F i < 2^256
  helper : HelperAt E (F 1) X65x.N X65x.size VL65.I1.J hf
  cdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0
  self : SelfH F E cal
  helperHash : E.codehash (F 1) = F 2
  term : ∀ I, I.length = 10240 → E.toEnv.call (F 4) I = runCode QT44.termImage I
  termNe : F 4 ≠ F 1
  root : E.sload 0 = addr 0
  rootSize : xs (addr 0) = 18026
  addrLt : ∀ cc, addr cc < 2^256
  addrNe : ∀ cc, cc < 3 → addr cc ≠ F 1
  codeBytes : ∀ i, E.extcode (addr 0) i < 256
  dirAddr : ∀ cc, cc < 2 → ∀ i, i < 32 → E.extcode (addr 0) (17898 + 32 * cc + i) = bt i (addr (cc + 1))
  dirTr : ∀ i, i < 64 → E.extcode (addr 0) (17898 + 64 + i) = (key.tr.getD i 0).toNat
  trLen : key.tr.length = 64
  slab : ∀ cc, cc < 3 → ∀ I, E.toEnv.call (addr cc) I =
    runCode (S44.slabCode key (L5c.first44 cc) (L5c.nq44 cc) (L5c.st44 cc) ++ dir cc) I

variable {F : Nat → Nat} {E : Env3} {xs : Nat → Nat} {key : Key} {cal : List Nat → Env3} {addr : Nat → Nat} {dir : Nat → List UInt8} {hf : List Nat → Env3}

theorem World44X2.henv (X : World44X2 E xs key F cal addr dir hf) : HEnv44 E xs key F cal addr dir where
  code := X.code
  codeEnd := X.codeEnd
  lt := X.lt
  self := X.self
  helperHash := X.helperHash
  shake := fun I hl => VL65.shake65x X.helper I (Or.inl hl)
  perm := VL65.perm65x X.helper X.cdz
  hint := hint65x (VL65.weaken X.helper)
  term := X.term
  termNe := X.termNe
  root := X.root
  rootSize := X.rootSize
  addrLt := X.addrLt
  addrNe := X.addrNe
  codeBytes := X.codeBytes
  dirAddr := X.dirAddr
  dirTr := X.dirTr
  trLen := X.trLen
  slab := X.slab

/-- **DFQ44X2H accepts if and only if FIPS 204 accepts the signature and the 600 bytes after it are its hint.** -/
theorem world_iff (pk : Bytes) (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (X : World44X2 E xs key F cal addr dir hf) (po so : Nat) (msg s : Bytes) (A : Abi3 E po so s.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0) (hs : SigAt E.toEnv.cd (4 + so + 32) s) :
    Ends5 E xs (.ret (verdict true)) ↔ s.length = 3020 ∧ FIPS204.Verdict .l44 pk msg (s.take 2420) [] true ∧
      HintFor hint65 .l44 key msg (s.take 2420) [] ((s.drop 2420).map UInt8.toNat) :=
  verify_iff pk hkey hpk X.henv po so msg s A hml hm hs

/-- What the contract accepts, FIPS 204 accepts, whatever the 600 bytes are. -/
theorem world_sound (pk : Bytes) (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (X : World44X2 E xs key F cal addr dir hf) (po so : Nat) (msg s : Bytes) (A : Abi3 E po so s.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0) (hs : SigAt E.toEnv.cd (4 + so + 32) s)
    (h : Ends5 E xs (.ret (verdict true))) : FIPS204.Verdict .l44 pk msg (s.take 2420) [] true :=
  verify_sound pk hkey hpk X.henv po so msg s A hml hm hs h

end MLDSA.KS.H4.V44X2

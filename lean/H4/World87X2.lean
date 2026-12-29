/- SPDX-License-Identifier: MIT
   DFQ87X2H with its helper: the same theorems as H4/Z87X2.lean without any hypothesis on what the hash calls answer.
   They follow from the code of helper87x.hex. -/
import H4.Z87X2
import H4.Link
import H4.Raw87x
set_option autoImplicit false

namespace MLDSA.KS.H4.V87X2
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.H4.Sim MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.H87 (verify_core87 core_cases87 verify_of_core87)
open MLDSA.KS.Dec (bt)
open MLDSA.KS.Host (OKW FAILW shakeP keccakF rm_of_getD SigAt getD_map_toNat Abi3 verdict verify_lift key_at)
open MLDSA.KS.H4
open MLDSA.KS.Host.M (shakeM shakeM_length shakeM_lt)
open MLDSA.KS.H87 (AtTail87 Pre87 pretail87)
open MLDSA.KS.L5d (firstC nqC)
open MLDSA.KS.Host (OKW FAILW shakeP squeeze absorb keccakF PermEnv tapeN rm_of_getD)
open MLDSA.KS.Rec (sgnOf)

/-- What DFQ87X2H finds around it. Its calls to `F 1` run helper87x.hex: what the hash calls answer is then a consequence (`World87X2.henv`)
    and not a hypothesis. The other fields are those of `HEnv87`. -/
structure World87X2 (E : Env3) (xs : Nat → Nat) (key : Key) (F : Nat → Nat) (cal : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (hf : List Nat → Env3) : Prop where
  code : I1.Ok F E
  codeEnd : ∀ p, 24365 ≤ p → E.toEnv.code p ≠ 0x3b
  lt : ∀ i, i < 5 → F i < 2^256
  helper : HelperAt E (F 1) X87x.N X87x.size X87x.dests hf
  cdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0
  self : SelfH F E cal
  helperHash : E.codehash (F 1) = F 2
  term : ∀ I, I.length = 8192 → E.toEnv.call (F 4) I = runCode QT87.termImage I
  termNe : F 4 ≠ F 1
  root : E.sload 0 = addr 0
  rootSize : xs (addr 0) = 23842
  addrLt : ∀ cc, addr cc < 2^256
  addrNe : ∀ cc, cc < 6 → addr cc ≠ F 1
  codeBytes : ∀ i, E.extcode (addr 0) i < 256
  dirAddr : ∀ cc, cc < 5 → ∀ i, i < 32 → E.extcode (addr 0) (23618 + 32 * cc + i) = bt i (addr (cc + 1))
  dirTr : ∀ i, i < 64 → E.extcode (addr 0) (23618 + 160 + i) = (key.tr.getD i 0).toNat
  trLen : key.tr.length = 64
  slab : ∀ cc, cc < 6 → ∀ I, E.toEnv.call (addr cc) I =
    runCode (S87.slabCode key (firstC cc) (nqC cc) 384 ++ dir cc) I

variable {F : Nat → Nat} {E : Env3} {xs : Nat → Nat} {key : Key} {cal : List Nat → Env3} {addr : Nat → Nat} {dir : Nat → List UInt8} {hf : List Nat → Env3}

theorem World87X2.henv (X : World87X2 E xs key F cal addr dir hf) : HEnv87 E xs key F cal addr dir where
  code := X.code
  codeEnd := X.codeEnd
  lt := X.lt
  self := X.self
  helperHash := X.helperHash
  shake := fun I hl => shake87_of X.helper X87x.v87 I hl
  perm := X87x.perm87x X.helper X.cdz
  hint1 := fun s H T h1 h2 h3 h4 h5 h6 => hint87a_of X.helper X87x.v87 (wordBytes TAG1) s H T (by simp [wordBytes]) (by decide +kernel) (wb_bytes _) h1 h2 h3 h4 h5 h6
  hint2 := fun w H Y T s h1 h2 h3 h4 h5 h6 h7 => hint87b_of X.helper X87x.v87 (wordBytes TAG2) w H Y T s (by simp [wordBytes]) (by decide +kernel) (wb_bytes _) h1 h2 h3 h4 h5 h6 h7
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

/-- **DFQ87X2H accepts if and only if FIPS 204 accepts the signature and the 600 bytes after it are its hint.** -/
theorem world_iff (pk : Bytes) (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key) (hpk : pk.length = 2592)
    (X : World87X2 E xs key F cal addr dir hf) (po so : Nat) (msg s : Bytes) (A : Abi3 E po so s.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0) (hs : SigAt E.toEnv.cd (4 + so + 32) s) :
    Ends5 E xs (.ret (verdict true)) ↔ s.length = 5227 ∧ FIPS204.Verdict .l87 pk msg (s.take 4627) [] true ∧
      HintFor hint87 .l87 key msg (s.take 4627) [] ((s.drop 4627).map UInt8.toNat) :=
  verify_iff pk hkey hpk X.henv po so msg s A hml hm hs

/-- What the contract accepts, FIPS 204 accepts, whatever the 600 bytes are. -/
theorem world_sound (pk : Bytes) (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key) (hpk : pk.length = 2592)
    (X : World87X2 E xs key F cal addr dir hf) (po so : Nat) (msg s : Bytes) (A : Abi3 E po so s.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0) (hs : SigAt E.toEnv.cd (4 + so + 32) s)
    (h : Ends5 E xs (.ret (verdict true))) : FIPS204.Verdict .l87 pk msg (s.take 4627) [] true :=
  verify_sound pk hkey hpk X.henv po so msg s A hml hm hs h

end MLDSA.KS.H4.V87X2

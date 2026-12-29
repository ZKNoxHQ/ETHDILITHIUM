/- SPDX-License-Identifier: MIT
   DFQ87G3H with its helper: the same theorems as H4/Z87G3.lean without any hypothesis on what the hash calls answer.
   They follow from the code of helper87g.hex and of the contract itself. -/
import H4.Z87G3
import H4.Link
import H4.Self87G3
set_option autoImplicit false

namespace MLDSA.KS.H4.V87G3
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.H4.Sim MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.H87 (verify_core87 core_cases87 verify_of_core87)
open MLDSA.KS.Dec (bt)
open MLDSA.KS.Host (OKW FAILW shakeP keccakF rm_of_getD SigAt getD_map_toNat Abi3 verdict verify_lift key_at)
open MLDSA.KS.H4
open MLDSA.KS.Host.M (shakeM shakeM_length shakeM_lt)
open MLDSA.KS.H87G (AtTail87 Pre87 pretail87)
open L18b (slabG)
open MLDSA.KS.Host (OKW FAILW shakeP squeeze absorb keccakF PermEnv tapeN rm_of_getD)
open MLDSA.KS.Rec (sgnOf)

/-- What DFQ87G3H finds around it. Its calls to itself run its own code, and its calls to `F 1` run helper87g.hex: what the hash calls answer is then a consequence (`World87G3.henv`)
    and not a hypothesis. The other fields are those of `HEnv87`. -/
structure World87G3 (E : Env3) (xs : Nat → Nat) (key : Key) (F : Nat → Nat) (cal : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (hf : List Nat → Env3) : Prop where
  code : I1.Ok F E
  codeEnd : ∀ p, 59801 ≤ p → E.toEnv.code p ≠ 0x3b
  lt : ∀ i, i < 5 → F i < 2^256
  self : SelfRun F E cal
  helper : HelperAt E (F 1) X87g.N X87g.size X87g.dests hf
  cdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0
  self2 : F 2 = F 0
  self3 : F 3 = F 0
  self4 : F 4 = F 0
  termNe : F 4 ≠ F 1
  root : E.sload 0 = addr 0
  rootSize : xs (addr 0) = 47242
  addrLt : ∀ cc, addr cc < 2^256
  addrNe : ∀ cc, cc < 3 → addr cc ≠ F 1
  codeBytes : ∀ i, E.extcode (addr 0) i < 256
  dirAddr : ∀ cc, cc < 2 → ∀ i, i < 32 → E.extcode (addr 0) (47114 + 32 * cc + i) = bt i (addr (cc + 1))
  dirTr : ∀ i, i < 64 → E.extcode (addr 0) (47114 + 64 + i) = (key.tr.getD i 0).toNat
  trLen : key.tr.length = 64
  slab : ∀ cc, cc < 3 → ∀ I, E.toEnv.call (addr cc) I = runCode (slabG key cc dir) I

variable {F : Nat → Nat} {E : Env3} {xs : Nat → Nat} {key : Key} {cal : List Nat → Env3} {addr : Nat → Nat} {dir : Nat → List UInt8} {hf : List Nat → Env3}

theorem World87G3.henv (X : World87G3 E xs key F cal addr dir hf) : HEnv87 E xs key F cal addr dir where
  code := X.code
  codeEnd := X.codeEnd
  lt := X.lt
  self := X.self.selfH X.self3
  shake := fun I hl => by rw [X.self2]; exact self_shake X.lt X.self I (Or.inr (Or.inr hl))
  perm := by rw [X.self2]; exact self_perm X.lt X.self X.cdz
  hint1 := fun s H T h1 h2 h3 h4 h5 h6 => hint87a_of X.helper X87g.v87 (wordBytes TAG1) s H T (by simp [wordBytes]) (by decide +kernel) (wb_bytes _) h1 h2 h3 h4 h5 h6
  hint2 := fun w H Y T s h1 h2 h3 h4 h5 h6 h7 => hint87b_of X.helper X87g.v87 (wordBytes TAG2) w H Y T s (by simp [wordBytes]) (by decide +kernel) (wb_bytes _) h1 h2 h3 h4 h5 h6 h7
  term := fun I hl hs => by rw [X.self4]; exact self_term X.lt X.self I hl hs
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

/-- **DFQ87G3H accepts if and only if FIPS 204 accepts the signature and the 600 bytes after it are its hint.** -/
theorem world_iff (pk : Bytes) (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key) (hpk : pk.length = 2592)
    (X : World87G3 E xs key F cal addr dir hf) (po so : Nat) (msg s : Bytes) (A : Abi3 E po so s.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0) (hs : SigAt E.toEnv.cd (4 + so + 32) s) :
    Ends5 E xs (.ret (verdict true)) ↔ s.length = 5227 ∧ FIPS204.Verdict .l87 pk msg (s.take 4627) [] true ∧
      HintFor hint87 .l87 key msg (s.take 4627) [] ((s.drop 4627).map UInt8.toNat) :=
  verify_iff pk hkey hpk X.henv po so msg s A hml hm hs

/-- What the contract accepts, FIPS 204 accepts, whatever the 600 bytes are. -/
theorem world_sound (pk : Bytes) (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key) (hpk : pk.length = 2592)
    (X : World87G3 E xs key F cal addr dir hf) (po so : Nat) (msg s : Bytes) (A : Abi3 E po so s.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0) (hs : SigAt E.toEnv.cd (4 + so + 32) s)
    (h : Ends5 E xs (.ret (verdict true))) : FIPS204.Verdict .l87 pk msg (s.take 4627) [] true :=
  verify_sound pk hkey hpk X.henv po so msg s A hml hm hs h

end MLDSA.KS.H4.V87G3

/- SPDX-License-Identifier: MIT
   DFS44G3H with its helper: the same theorems as H4/Z44G3.lean without any hypothesis on what the hash calls answer.
   They follow from the code of helper65g.hex and of the contract itself. -/
import H4.Z44G3
import H4.Link
import H4.Self44G3
set_option autoImplicit false

namespace MLDSA.KS.H4.V44G3
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.H4.Sim MLDSA.KS.Q
open MLDSA.KS.H44 (verify_core44 verify_of_core44)
open MLDSA.KS.Dec (bt)
open MLDSA.KS.Host (OKW FAILW shakeP keccakF rm_of_getD SigAt getD_map_toNat Abi3 verdict verify_lift key_at)
open MLDSA.KS.H4.V65G3 (cdB cdB_len cdB_sig xor_z ret_unique run_ret)
open MLDSA.KS.H4
open MLDSA.KS.Host.M (shakeM shakeM_length shakeM_lt)
open MLDSA.KS.Host (OKW FAILW shakeP squeeze absorb blocks keccakF PermEnv PolyAt poly_frame tapeN rm_of_getD SigAt)
open MLDSA.KS.Rec (sgnOf)
open MLDSA.KS.Dec (bt accepted)
open L16d.H (AtTail sm1 MARK)
open L16h (KeyCall)
open L16j (doneMem sample_lt)
open MLDSA.KS.H4.V65G3 (cdB cdB_len cdB_lt cdB_w rm_lst rm_wb wb_inj exits)

/-- What DFS44G3H finds around it. Its calls to itself run its own code, and its calls to `F 1` run helper65g.hex: what the hash calls answer is then a consequence (`World44G3.henv`)
    and not a hypothesis. The other fields are those of `HEnv44`. -/
structure World44G3 (E : Env3) (xs : Nat → Nat) (key : Key) (F : Nat → Nat) (cal : List Nat → Env3) (hf : List Nat → Env3) : Prop where
  code : I1.Ok F E
  codeEnd : ∀ p, 50949 ≤ p → E.toEnv.code p ≠ 0x3b
  lt : ∀ i, i < 5 → F i < 2^256
  self : SelfRun F E cal
  helper : HelperAt E (F 1) X65g.N X65g.size X65g.dests hf
  cdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0
  self2 : F 2 = F 0
  self3 : F 3 = F 0
  keyCall : KeyCall E (E.sload 0) key
  rootSize : xs (E.sload 0) = 53110
  codeBytes : ∀ i, E.extcode (E.sload 0) i < 256
  dirTr : ∀ i, i < 64 → E.extcode (E.sload 0) (53046 + i) = (key.tr.getD i 0).toNat
  trLen : key.tr.length = 64

variable {F : Nat → Nat} {E : Env3} {xs : Nat → Nat} {key : Key} {cal : List Nat → Env3} {hf : List Nat → Env3}

theorem World44G3.henv (X : World44G3 E xs key F cal hf) : HEnv44 E xs key F cal where
  code := X.code
  codeEnd := X.codeEnd
  lt := X.lt
  self := X.self.selfH X.self3
  shake := fun I hl => by rw [X.self2]; exact self_shake X.lt X.self I (Or.inl hl)
  perm := by rw [X.self2]; exact self_perm X.lt X.self X.cdz
  hint := hint65g X.helper
  keyCall := X.keyCall
  rootSize := X.rootSize
  codeBytes := X.codeBytes
  dirTr := X.dirTr
  trLen := X.trLen

/-- **DFS44G3H accepts if and only if FIPS 204 accepts the signature and the 600 bytes after it are its hint.** -/
theorem world_iff (pk : Bytes) (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (X : World44G3 E xs key F cal hf) (po so : Nat) (msg s : Bytes) (A : Abi3 E po so s.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0) (hs : SigAt E.toEnv.cd (4 + so + 32) s) :
    Ends5 E xs (.ret (verdict true)) ↔ s.length = 3020 ∧ FIPS204.Verdict .l44 pk msg (s.take 2420) [] true ∧
      HintFor hint65 .l44 key msg (s.take 2420) [] ((s.drop 2420).map UInt8.toNat) :=
  verify_iff pk hkey hpk X.henv po so msg s A hml hm hs

/-- What the contract accepts, FIPS 204 accepts, whatever the 600 bytes are. -/
theorem world_sound (pk : Bytes) (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (X : World44G3 E xs key F cal hf) (po so : Nat) (msg s : Bytes) (A : Abi3 E po so s.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0) (hs : SigAt E.toEnv.cd (4 + so + 32) s)
    (h : Ends5 E xs (.ret (verdict true))) : FIPS204.Verdict .l44 pk msg (s.take 2420) [] true :=
  verify_sound pk hkey hpk X.henv po so msg s A hml hm hs h

end MLDSA.KS.H4.V44G3

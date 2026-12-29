/- SPDX-License-Identifier: MIT
   The hypotheses of the final theorems of DFQ87G3H (H4/World87G3.lean) hold together: for every public key, message and
   signature there is a model of the calls and a calldata with all of them (`world_exists`). In this model a correct
   signature with its hint is accepted (`accepts`). -/
import H4.World87G3
import H4.Wit
set_option autoImplicit false

namespace MLDSA.KS.H4.V87G3.W
open MLDSA MLDSA.KS MLDSA.KS.H4 MLDSA.KS.H4.Wit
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

def F (i : Nat) : Nat := if i = 1 then 101 else 100

theorem F_lt (i : Nat) : F i < 2^256 := by unfold F; (repeat' split) <;> decide

/-- The accounts other than the contract and its helper. -/
def kc (key : Key) (a : Nat) (K : List Nat) : Option (List Nat) := runCode (slabG key (a-110) fun _ => []) K

theorem world (key : Key) (htr : key.tr.length = 64) (C : List Nat) :
    World87G3 (topE I1 F X87g.N X87g.size X87g.dests (kc key) (dirB 47114 2 key) C) (fun _ => 47242) key F (Wit.cF I1 F) addr (fun _ => []) (hF X87g.N X87g.size X87g.dests) where
  code := mkCode_ok I1 F (by decide +kernel) (fun e he => F_lt e.2) _ rfl fun _ h => h
  codeEnd := fun p hp => Wit.codeEnd (by decide +kernel) (by decide +kernel) p hp
  lt := fun i _ => F_lt i
  self := { cd := fun _ => rfl, size := fun _ => rfl, lt := fun _ p => mkCode_lt I1 F p, self := fun _ => rfl,
            ok := fun K => mkCode_ok I1 F (by decide +kernel) (fun e he => F_lt e.2) _ rfl fun _ h => h,
            ret := fun _ _ _ _ h => ⟨call_self h, frame_bytes _ _ _ h⟩ }
  helper := helperAt
  cdz := Wit.cdz
  self2 := rfl
  self3 := rfl
  self4 := rfl
  termNe := by decide
  root := rfl
  rootSize := rfl
  addrLt := addr_lt
  addrNe := fun cc h => addr_ne (by omega)
  codeBytes := dirB_lt 47114 2 key
  dirAddr := fun cc h i hi => dirB_addr 47114 2 key cc h i hi
  dirTr := fun i _ => dirB_tr 47114 2 key i
  trLen := htr
  slab := fun cc hcc K => by
    rw [addr_eq (by omega)]
    refine (call_other (by omega) (by omega) K).trans ?_
    show (runCode (slabG key (110 + cc - 110) fun _ => []) K) = _
    rw [show 110 + cc - 110 = cc by omega]

theorem tr_length (pk : Bytes) (key : Key) (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key) : key.tr.length = 64 := by
  obtain ⟨a, c, h⟩ := hkey
  exact tr_len h

/-- **For every public key, message and signature the hypotheses of `world_iff` hold together.** -/
theorem world_exists (pk : Bytes) (key : Key) (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key)
    (msg s : Bytes) (hm : msg.length = 32) (hs : s.length < 2^32) :
    ∃ E xs F cal addr dir hf, World87G3 E xs key F cal addr dir hf ∧ Abi3 E 96 128 s.length ∧
      (∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0) ∧ SigAt E.toEnv.cd (4 + 128 + 32) s :=
  ⟨_, _, _, _, _, _, _, world key (tr_length pk key hkey) (cdV msg s), abi msg s hm hs, msgAt msg s hm, sigAt msg s hm⟩

/-- In a model of the calls, a signature that FIPS 204 accepts is accepted with some 600 bytes after it. -/
theorem accepts (pk : Bytes) (key : Key) (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key) (hpk : pk.length = 2592)
    (msg sig : Bytes) (hm : msg.length = 32) (hl : sig.length = 4627) (h : FIPS204.Verdict .l87 pk msg sig [] true) :
    ∃ (H : Bytes) (E : Env3) (xs : Nat → Nat), H.length = 600 ∧
      (∀ i, i < 5227 → E.toEnv.cd (164 + i) = (sig ++ H).getD i 0) ∧ Ends5 E xs (.ret (verdict true)) := by
  obtain ⟨H, hH, hh, -⟩ := honest_exists pk key hkey hpk msg sig [] (by decide) h
  have hlen : (sig ++ H).length = 5227 := by rw [List.length_append, hl, hH]
  obtain ⟨E, xs, F, cal, addr, dir, hf, X, A, h1, h2⟩ := world_exists pk key hkey msg (sig ++ H) hm (by rw [hlen]; decide)
  refine ⟨H, E, xs, hH, fun i hi => h2 i (by rw [hlen]; exact hi), ?_⟩
  refine (world_iff pk hkey hpk X 96 128 msg (sig ++ H) A hm h1 h2).mpr ⟨hlen, ?_, ?_⟩
  · rw [show (sig ++ H).take 4627 = sig from by rw [← hl]; exact List.take_left]; exact h
  · rw [show (sig ++ H).take 4627 = sig from by rw [← hl]; exact List.take_left, show (sig ++ H).drop 4627 = H from by rw [← hl]; exact List.drop_left]
    exact hh

end MLDSA.KS.H4.V87G3.W

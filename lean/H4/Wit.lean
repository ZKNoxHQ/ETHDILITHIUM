/- SPDX-License-Identifier: MIT
   A model of the calls in which the hypotheses of the final theorems hold together (H4/Wit44X2.lean, ...).

   `topE`: the frame of a call to the contract with the calldata C. The contract is the account 100, the hinted helper 101, the
   terminal kernel 104, the key contracts 110, 111, ... A call to the contract or to the helper answers what a run of their code
   returns (`ans`), a call to another account what `kc` says. -/
import H4.Glue
import H4.Link
import L15.Sem
import L9.Witness
import L12.Reject65
set_option autoImplicit false

namespace MLDSA.KS.H4.Wit
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.H4 MLDSA.KS.H4.Sim MLDSA.KS.Q
open MLDSA.KS.Dec (bt)
open MLDSA.KS.Host (Abi3 SigAt)

abbrev st0 : (Res × Nat) × List Nat := ((.run ⟨0, [], fun _ => 0, 0⟩, 0), [])

open Classical in
/-- What the frame E returns, if it does. -/
noncomputable def ans (E : Env3) : Option (List Nat) :=
  if h : ∃ B m' b', Reach4 E st0 ((.ret B, m'), b') then some h.choose else none

theorem ans_eq {E : Env3} {B : List Nat} {m' : Nat} {b' : List Nat} (h : Reach4 E st0 ((.ret B, m'), b')) : ans E = some B := by
  have h' : ∃ B m' b', Reach4 E st0 ((.ret B, m'), b') := ⟨B, m', b', h⟩
  unfold ans
  rw [dif_pos h']
  obtain ⟨m1, b1, h1⟩ := h'.choose_spec
  rw [L9.reach4_ret_unique E _ _ _ _ _ _ _ h1 h]

/-- A frame that calls no one. -/
def frame (code : Nat → Nat) (jd : Nat → Bool) (K : List Nat) : Env3 where
  toEnv := { code := code, jd := jd, cd := cdOfL K, gas := 0, call := fun _ _ => none }
  cdsize := K.length
  self := 100

theorem frame_bytes (code : Nat → Nat) (jd : Nat → Bool) (K : List Nat) {B : List Nat} {m' : Nat} {b' : List Nat}
    (h : Reach4 (frame code jd K) st0 ((.ret B, m'), b')) : ∀ v ∈ B, v < 256 :=
  L15.reach4_ret_bytes _ ⟨fun a I o h => (by cases h), fun _ _ => (by decide : (0 : Nat) < 256)⟩ B m' b' h

/-- The frame of a call to the helper. -/
def hF (N n : Nat) (J : List Nat) : List Nat → Env3 := frame (natCode N n) fun d => decide (d ∈ J)

/-- The frame of a call of the contract to itself. -/
def cF (I : Img) (F : Nat → Nat) : List Nat → Env3 := frame (mkCode I F) I.jd

def addr (cc : Nat) : Nat := if cc < 8 then 110 + cc else 0

theorem addr_lt (cc : Nat) : addr cc < 2^256 := by unfold addr; split <;> omega
theorem addr_eq {cc : Nat} (h : cc < 8) : addr cc = 110 + cc := by unfold addr; rw [if_pos h]
theorem addr_ne {cc : Nat} (h : cc < 8) : addr cc ≠ 101 := by rw [addr_eq h]; omega

theorem tr_len {l : Level} {a c : Nat} {pk : Bytes} {key : Key} (hk : expandNoble l (fips a c) pk = some key) : key.tr.length = 64 := by
  have h : key.tr = (fips a c).hash pk 64 := by
    unfold expandNoble at hk
    generalize fips a c = H at hk ⊢
    unfold expandWith at hk
    simp only [bind, Option.bind] at hk
    split at hk
    · cases hk
    · simp only [pure, Option.some.injEq] at hk
      rw [← hk]
  rw [h, Host.fips_hash]
  exact shake256_length _ 64

/-- The bytes that the root key contract holds after its code of b bytes: the addresses of the n other ones, then tr. -/
def dirB (b n : Nat) (key : Key) (i : Nat) : Nat :=
  if i < b then 0 else if i < b + 32 * n then bt ((i - b) % 32) (addr ((i - b) / 32 + 1)) else (key.tr.getD (i - b - 32 * n) 0).toNat

theorem dirB_lt (b n : Nat) (key : Key) (i : Nat) : dirB b n key i < 256 := by
  unfold dirB
  split
  · decide
  split
  · exact bt_lt _ _
  · exact UInt8.toNat_lt _

theorem dirB_addr (b n : Nat) (key : Key) (cc : Nat) (h : cc < n) (i : Nat) (hi : i < 32) :
    dirB b n key (b + 32 * cc + i) = bt i (addr (cc + 1)) := by
  unfold dirB
  rw [if_neg (by omega), if_pos (by omega), show (b + 32 * cc + i - b) % 32 = i by omega, show (b + 32 * cc + i - b) / 32 = cc by omega]

theorem dirB_tr (b n : Nat) (key : Key) (i : Nat) : dirB b n key (b + 32 * n + i) = (key.tr.getD i 0).toNat := by
  unfold dirB
  rw [if_neg (by omega), if_neg (by omega), show b + 32 * n + i - b - 32 * n = i by omega]

noncomputable def topE (I : Img) (F : Nat → Nat) (N n : Nat) (J : List Nat) (kc : Nat → List Nat → Option (List Nat))
    (dir : Nat → Nat) (C : List Nat) : Env3 where
  toEnv := { code := mkCode I F, jd := I.jd, cd := cdOfL C, gas := 0,
             call := fun a K => if a = 101 then ans (hF N n J K) else if a = 100 then ans (cF I F K) else kc a K }
  cdsize := C.length
  self := 100
  sload := fun _ => addr 0
  codehash := fun _ => 102
  extcode := fun _ i => dir i

section
variable {I : Img} {F : Nat → Nat} {N n : Nat} {J : List Nat} {kc : Nat → List Nat → Option (List Nat)} {dir : Nat → Nat} {C : List Nat}

theorem call_other {a : Nat} (h1 : a ≠ 101) (h2 : a ≠ 100) (K : List Nat) : (topE I F N n J kc dir C).toEnv.call a K = kc a K := by
  show (if a = 101 then _ else if a = 100 then _ else _) = _
  rw [if_neg h1, if_neg h2]

theorem call_self {K B : List Nat} {m' : Nat} {b' : List Nat} (h : Reach4 (cF I F K) st0 ((.ret B, m'), b')) :
    (topE I F N n J kc dir C).toEnv.call 100 K = some B := by
  show (if 100 = 101 then ans (hF N n J K) else if 100 = 100 then ans (cF I F K) else kc 100 K) = _
  rw [if_neg (by decide), if_pos rfl]
  exact ans_eq h

theorem call_self3 {K B : List Nat} {m' : Nat} (h : Reach3 (cF I F K) (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret B, m')) :
    (topE I F N n J kc dir C).toEnv.call 100 K = some B ∧ ∀ v ∈ B, v < 256 := by
  obtain ⟨b', h⟩ := reach4_of_reach3 _ _ _ [] h nofun
  exact ⟨call_self h, frame_bytes _ _ _ h⟩

theorem helperAt : HelperAt (topE I F N n J kc dir C) 101 N n J (hF N n J) where
  code K := ⟨fun p _ => rfl, fun d hd => decide_eq_true hd⟩
  cd K _ := ⟨by show K.length = _; rw [List.length_map], fun x => by
    show (cdOfL K x).toNat = _
    rw [L12.cdOfL_toNat]
    simp only [List.getD_eq_getElem?_getD, List.getElem?_map]
    cases K[x]? <;> rfl⟩
  ret K B _ h := by
    obtain ⟨m', b', h⟩ := h 0
    show (if 101 = 101 then ans (hF N n J K) else if 101 = 100 then ans (cF I F K) else kc 101 K) = _
    rw [if_pos rfl]
    exact ans_eq h

theorem codeEnd (hI : (I.im.all fun e => Nat.ble (e.1 + 33) I.n) = true) (hl : I.N % 256 ≠ 0x3b) (p : Nat) (hp : I.n ≤ p) :
    (topE I F N n J kc dir C).toEnv.code p ≠ 0x3b := by
  show mkCode I F p ≠ _
  unfold mkCode
  rw [immB_none F I.im p fun e he => by have := List.all_eq_true.mp hI e he; rw [Nat.ble_eq] at this; omega]
  show natCode I.N I.n p ≠ _
  unfold natCode
  rw [show I.n - 1 - p = 0 by omega, Nat.pow_zero, Nat.div_one]
  exact hl

theorem cdz (i : Nat) (h : C.length ≤ i) : (topE I F N n J kc dir C).toEnv.cd i = 0 := by
  show UInt8.ofNat (C.getD i 0) = 0
  rw [List.getD_eq_getElem?_getD, List.getElem?_eq_none h]
  rfl
end

/-! The calldata of `verify(bytes,bytes32,bytes)` with an empty key, the message msg and the signature s. -/

def L0 : List Nat := [2, 74, 211, 24] ++ wordBytes 96
def cdV (msg s : Bytes) : List Nat :=
  L0 ++ (msg.map UInt8.toNat ++ (wordBytes 128 ++ (wordBytes 0 ++ (wordBytes s.length ++ s.map UInt8.toNat))))

theorem wb_len (x : Nat) : (wordBytes x).length = 32 := by simp [wordBytes]
theorem L0_len : L0.length = 36 := by rfl

section
variable {I : Img} {F : Nat → Nat} {N n : Nat} {J : List Nat} {kc : Nat → List Nat → Option (List Nat)} {dir : Nat → Nat}
variable (msg s : Bytes) (hm : msg.length = 32)
include hm

theorem cdV_len : (cdV msg s).length = 164 + s.length := by
  simp only [cdV, List.length_append, List.length_map, wb_len, L0_len, hm]; omega

theorem abi (hs : s.length < 2^32) : Abi3 (topE I F N n J kc dir (cdV msg s)) 96 128 s.length where
  sel := by
    have e : cdV msg s = [] ++ (Wire.wbytes (0x24ad318 * 2^224) ++ ([0, 0, 0, 96] ++ (msg.map UInt8.toNat ++ (wordBytes 128 ++ (wordBytes 0 ++ (wordBytes s.length ++ s.map UInt8.toNat)))))) := by
      unfold cdV
      rw [show L0 = Wire.wbytes (0x24ad318 * 2^224) ++ [0, 0, 0, 96] from by decide +kernel, List.append_assoc]; rfl
    show wshr 224 (cdword (cdOfL (cdV msg s)) 0) = _
    rw [e]
    have h := L12.cdword_mid [] ([0, 0, 0, 96] ++ (msg.map UInt8.toNat ++ (wordBytes 128 ++ (wordBytes 0 ++ (wordBytes s.length ++ s.map UInt8.toNat))))) (0x24ad318 * 2^224) (by decide)
    exact (congrArg (wshr 224) h).trans (by decide)
  value := rfl
  size := by show (cdV msg s).length < _; rw [cdV_len msg s hm]; omega
  head := by show _ ≤ (cdV msg s).length; rw [cdV_len msg s hm]; omega
  hpo := L12.cdword_mid [2, 74, 211, 24] _ 96 (by decide)
  hso := by
    have h := L12.cdword_mid (L0 ++ msg.map UInt8.toNat) (wordBytes 0 ++ (wordBytes s.length ++ s.map UInt8.toNat)) 128 (by decide)
    rw [List.length_append, List.length_map, hm, L0_len, List.append_assoc] at h
    exact h
  hpk := by
    have h := L12.cdword_mid (L0 ++ msg.map UInt8.toNat ++ wordBytes 128) (wordBytes s.length ++ s.map UInt8.toNat) 0 (by decide)
    simp only [List.length_append, List.length_map, hm, L0_len, wb_len, List.append_assoc] at h
    exact h
  hsl := by
    have h := L12.cdword_mid (L0 ++ msg.map UInt8.toNat ++ wordBytes 128 ++ wordBytes 0) (s.map UInt8.toNat) s.length (by omega)
    simp only [List.length_append, List.length_map, hm, L0_len, wb_len, List.append_assoc] at h
    exact h
  pob := by show _ ≤ (cdV msg s).length; rw [cdV_len msg s hm]; omega
  sob := by show _ ≤ (cdV msg s).length; rw [cdV_len msg s hm]; omega

omit hm in
theorem at_mid (P R : List Nat) (b : Bytes) (i : Nat) (hi : i < b.length) : cdOfL (P ++ (b.map UInt8.toNat ++ R)) (P.length + i) = b.getD i 0 := by
  unfold cdOfL
  rw [L12.getD_app_r, L12.getD_app_l _ _ _ (by rw [List.length_map]; exact hi)]
  simp only [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_eq_getElem hi, Option.map_some, Option.getD_some]
  exact UInt8.ofNat_toNat

theorem msgAt (i : Nat) (hi : i < 32) : (topE I F N n J kc dir (cdV msg s)).toEnv.cd (36 + i) = msg.getD i 0 :=
  at_mid L0 _ msg i (by omega)

theorem sigAt : SigAt (topE I F N n J kc dir (cdV msg s)).toEnv.cd (4 + 128 + 32) s := by
  intro i hi
  have h := at_mid (L0 ++ msg.map UInt8.toNat ++ wordBytes 128 ++ wordBytes 0 ++ wordBytes s.length) [] s i hi
  simp only [List.length_append, List.length_map, hm, L0_len, wb_len, List.append_assoc, List.append_nil] at h
  exact h
end

end MLDSA.KS.H4.Wit

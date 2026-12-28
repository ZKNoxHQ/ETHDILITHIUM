/- SPDX-License-Identifier: MIT
   L3c: non-vacuity of the hypotheses of `dfq65g{2,3}_correct_deployed` (+ `_ctx`).

   For every key whose `tr` has 64 bytes (every key that ExpandA returns, L10's `tr_length`) one world satisfies
   all the hypotheses other than `hkey`/`hpk` together:
   * the creation frame `ctx0` runs the artifact's init code at address 1 with CALLVALUE 0; the constructor
     returns `rtO TOP N ps 1` (`deployG2_exists`, the forward direction of the symbolic run);
   * accounts: 1 the returned runtime, 4 and 5 the two slab contracts of the key (4 with the directory: the
     address 5, then tr), every other account no code;
   * a call to 1 runs a fresh frame of the runtime (`frameW`): its answer is the unique Evm4 return of that
     frame (which is also its Evm3 return when there is one), except on marked inputs of at least 2^256 − 168
     bytes (`HugeG`), answered by `shakeM`. Evm3 runs on marked inputs never return (L4e's `noRet3_marked`,
     from the code of the runtime), so the two clauses of `CallModelG.self` and `hhuge` do not conflict;
   * a call to any other account is `exec` of its code; `exec` fails on the runtime (PUSH32, DUP1, then ADDRESS
     which `exec` does not know), so `CallModelG.straight` holds at 1 too;
   * the calldata of L10's `abi3_example` / `abi4_example` (zero signature of 3309 bytes).
   `hkey` is the same obstacle as in L10: it needs ExpandA (30 RejNTTPoly on SHAKE128) to terminate on one concrete
   pk inside the kernel. -/
import L3c.Headline
import Headline.Witness
import L4e.Witness

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L3c.W
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Deploy
open MLDSA.KS.L4e (HugeG)
open MLDSA.KS.Host.M (shakeM)

/-! `exec` fails on a code that starts with PUSH32, DUP1, ADDRESS. -/

theorem run_failed (cd : Nat → UInt8) : ∀ prog : List Op, run cd prog .failed = .failed
  | [] => rfl
  | _ :: prog => run_failed cd prog

theorem exec_push32_dup_addr (b0 : UInt8) (rest : List UInt8) (b1 b : UInt8) (rest' : List UInt8)
    (h0 : b0.toNat = 0x7f) (hd : rest.drop 32 = b1 :: b :: rest') (h1 : b1.toNat = 0x80) (hb : b.toNat = 0x30)
    (cd : Nat → UInt8) : exec (b0 :: rest) cd = .failed := by
  have hl : 34 ≤ rest.length := by
    have := congrArg List.length hd
    rw [List.length_drop, List.length_cons, List.length_cons] at this
    omega
  obtain ⟨f, hf⟩ : ∃ f, rest.length = f + 2 := ⟨rest.length - 2, by omega⟩
  unfold exec
  rw [List.length_cons, hf, decode, if_pos (by rw [h0]; omega)]
  show run cd (_ :: decode (f + 2) (rest.drop (b0.toNat - 0x5f))) _ = _
  rw [h0, show (127 - 95 : Nat) = 32 from rfl, hd, decode, if_neg (by rw [h1]; omega), h1, decode,
    if_neg (by rw [hb]; omega), hb]
  unfold run
  rw [List.foldl_cons, List.foldl_cons, List.foldl_cons]
  exact run_failed cd _

/-- `exec` fails on a runtime whose bytes 0, 33, 34 are PUSH32, DUP1, ADDRESS. -/
theorem exec_rt_failed (rt : List Nat) (hl : 35 ≤ rt.length) (h0 : rt.getD 0 0 = 0x7f) (h33 : rt.getD 33 0 = 0x80)
    (h34 : rt.getD 34 0 = 0x30) (cd : Nat → UInt8) : exec (rt.map UInt8.ofNat) cd = .failed := by
  match e : rt.map UInt8.ofNat with
  | [] => rw [← List.length_map (f := UInt8.ofNat), e] at hl; cases hl
  | b0 :: rest =>
    have g : ∀ p, p < rt.length → (b0 :: rest).getD p 0 = UInt8.ofNat (rt.getD p 0) := fun p hp => by
      rw [← e, List.getD_eq_getElem?_getD, List.getElem?_map, List.getD_eq_getElem?_getD,
        List.getElem?_eq_getElem hp]
      rfl
    have hrl : rest.length + 1 = rt.length := by
      have := congrArg List.length e
      rw [List.length_map, List.length_cons] at this
      omega
    obtain ⟨b1, b, rest', hd⟩ : ∃ b1 b rest', rest.drop 32 = b1 :: b :: rest' := by
      match h : rest.drop 32 with
      | [] => have := congrArg List.length h; rw [List.length_drop] at this; simp at this; omega
      | [_] => have := congrArg List.length h; rw [List.length_drop] at this; simp at this; omega
      | b1 :: b :: rest' => exact ⟨b1, b, rest', rfl⟩
    have hb0 : b0 = UInt8.ofNat 0x7f := by
      have := g 0 (by omega)
      rw [h0] at this
      simpa using this
    have e1 : rest[32]? = some b1 := by
      have := congrArg (fun l : List UInt8 => l[0]?) hd
      simpa [List.getElem?_drop] using this
    have e2 : rest[33]? = some b := by
      have := congrArg (fun l : List UInt8 => l[1]?) hd
      simpa [List.getElem?_drop] using this
    have hb1 : b1 = UInt8.ofNat 0x80 := by
      have := g 33 (by omega)
      rw [h33, List.getD_eq_getElem?_getD, List.getElem?_cons_succ, e1] at this
      exact this
    have hb : b = UInt8.ofNat 0x30 := by
      have := g 34 (by omega)
      rw [h34, List.getD_eq_getElem?_getD, List.getElem?_cons_succ, e2] at this
      exact this
    exact exec_push32_dup_addr b0 rest b1 b rest' (by rw [hb0]; rfl) hd (by rw [hb1]; rfl) (by rw [hb]; rfl) cd

/-! The world, for a runtime `rt` installed at address 1. -/

/-- The frame of a call to 1 with calldata K: it runs `rt`; every pc is a jump destination. -/
def frameW (rt : List Nat) (K : List Nat) : Env3 :=
  { toEnv := { code := fun p => rt.getD p 0, jd := fun _ => true, cd := cdOfL K, gas := 0, call := fun _ _ => none },
    cdsize := K.length, self := 1 }

open Classical in
/-- What the frame returns in Evm4 (none if it does not return). -/
noncomputable def ans4 (rt : List Nat) (K : List Nat) : Option (List Nat) :=
  if h : ∃ B m' buf', Reach4 (frameW rt K) L9.start4 ((.ret B, m'), buf') then some (Classical.choose h) else none

theorem ans4_spec (rt K B : List Nat) (m' : Nat) (buf' : List Nat)
    (h : Reach4 (frameW rt K) L9.start4 ((.ret B, m'), buf')) : ans4 rt K = some B := by
  have hx : ∃ B m' buf', Reach4 (frameW rt K) L9.start4 ((.ret B, m'), buf') := ⟨B, m', buf', h⟩
  unfold ans4
  rw [dif_pos hx]
  obtain ⟨m0, b0, h0⟩ := Classical.choose_spec hx
  rw [L9.reach4_ret_unique _ _ _ _ _ _ _ _ h0 h]

open Classical in
/-- The answers of the contract to itself. -/
noncomputable def callS (rt : List Nat) (K : List Nat) : Option (List Nat) :=
  if K.take 32 = wordBytes markG ∧ HugeG (K.length - 32) then some (shakeM (K.drop 32)) else ans4 rt K

/-- The directory of key contract 0: the address 5 as a 32-byte word, then tr. -/
def dirW (key : Key) (k : Nat) : List UInt8 :=
  if k = 0 then (List.range 32).map (fun i => UInt8.ofNat (Dec.bt i 5)) ++ key.tr else []

def addrW (k : Nat) : Nat := if k < 2 then 4 + k else 0

/-- The codes: 1 the runtime, 4 and 5 the slab contracts, every other account none. -/
def W0 (rt : List Nat) (key : Key) : Codes := fun a =>
  if a = 1 then rt else if 4 ≤ a ∧ a < 6 then (Slab.slabCode key 2 (a - 4) ++ dirW key (a - 4)).map UInt8.toNat
  else []

open Classical in
noncomputable def callW (rt : List Nat) (key : Key) (a : Nat) (I : List Nat) : Option (List Nat) :=
  if a = 1 then callS rt I else runCode ((W0 rt key a).map UInt8.ofNat) I

/-- The frame of `verify`, for any calldata `cd`, size `n` and value `v`. -/
noncomputable def envW (rt : List Nat) (key : Key) (cd : Nat → UInt8) (n v : Nat) : Env3 :=
  { toEnv := { code := fun p => rt.getD p 0, jd := fun _ => true, cd := cd, gas := 0, call := callW rt key },
    cdsize := n, self := 1, callvalue := v, sload := fun _ => 4,
    extcode := fun a i => (W0 rt key a).getD i 0 }

theorem W0_1 (rt : List Nat) (key : Key) : W0 rt key 1 = rt := rfl

theorem W0_key (rt : List Nat) (key : Key) (k : Nat) (hk : k < 2) :
    W0 rt key (addrW k) = (Slab.slabCode key 2 k ++ dirW key k).map UInt8.toNat := by
  unfold W0 addrW
  rw [if_pos hk, if_neg (by omega), if_pos (by omega), show 4 + k - 4 = k by omega]

/-- What the witness needs of the runtime: `exec` fails on it, and no Evm3 run of a frame of it on a marked input
    returns. -/
structure RtW (rt : List Nat) : Prop where
  exec : ∀ cd, exec (rt.map UInt8.ofNat) cd = .failed
  marked : ∀ J B m', ¬ Reach3 (frameW rt (wordBytes markG ++ J)) L9.start3 (.ret B, m')

theorem frameW_byte (rt K : List Nat) : L9.ByteEnv (frameW rt K) :=
  ⟨fun _ _ _ h => by simp [frameW] at h, fun _ _ => by simp [frameW]⟩

theorem hugeG_bound (K : List Nat) (h : HugeG (K.length - 32)) : 2 ^ 256 ≤ K.length + 136 := by
  unfold HugeG at h
  by_cases hk : 32 ≤ K.length
  · omega
  · rw [show K.length - 32 = 0 by omega] at h
    exact absurd h (by decide)

section
variable (rt : List Nat) (R : RtW rt) (key : Key) (cd : Nat → UInt8) (n v : Nat)
include R

theorem callModelW : CallModelG (envW rt key cd n v) (W0 rt key) 1 where
  straight a I o h := by
    show callW rt key a I = some o
    unfold callW
    by_cases h1 : a = 1
    · subst h1
      rw [W0_1, R.exec] at h
      cases h
    · rw [if_neg h1]
      exact runCode_of _ _ _ h
  self I := by
    refine ⟨frameW rt I, ⟨⟨fun _ => rfl, fun _ _ => rfl⟩, rfl, rfl, rfl⟩, fun B m' h => ?_, fun hb B m' buf' h => ?_⟩
    · refine ⟨?_, L9.reach3_ret_bytes _ (frameW_byte rt I) _ 0 (fun _ => (by decide : (0 : Nat) < 256)) B m' h⟩
      show callW rt key 1 I = some B
      unfold callW callS
      rw [if_pos rfl]
      split
      · next hm =>
        exfalso
        have e : I = wordBytes markG ++ I.drop 32 := by rw [← hm.1, List.take_append_drop]
        rw [e] at h
        exact R.marked _ B m' h
      · obtain ⟨buf', h4⟩ := reach4_of_reach3 _ _ _ [] h (by intro h; cases h)
        exact ans4_spec rt I B m' buf' h4
    · show callW rt key 1 I = some B
      unfold callW callS
      rw [if_pos rfl, if_neg (fun hm => by have := hugeG_bound I hm.2; omega)]
      exact ans4_spec rt I B m' buf' h

omit R in
theorem hhugeW : ∀ J, HugeG J.length →
    (envW rt key cd n v).toEnv.call 1 (wordBytes markG ++ J) = some (shakeM J) := by
  intro J hJ
  have hl : (wordBytes markG).length = 32 := Helper.G.markG_len
  show callW rt key 1 _ = _
  unfold callW callS
  rw [if_pos rfl, if_pos ⟨List.take_left' hl, by rw [List.length_append, hl, Nat.add_sub_cancel_left]; exact hJ⟩,
    List.drop_left' hl]

end

theorem keyRegW (rt : List Nat) (key : Key) (htr : key.tr.length = 64) (cd : Nat → UInt8) (n v : Nat) :
    KeyRegG (envW rt key cd n v) (W0 rt key) key addrW (dirW key) where
  root := rfl
  addrLt k := by
    unfold addrW; split
    · have : k < 2 := by assumption
      have : 4 + k < 6 := by omega
      exact Nat.lt_of_lt_of_le this (by decide)
    · exact Nat.two_pow_pos 256
  code k hk := W0_key rt key k hk
  dirAddr i hi := by
    have hb : Dec.bt i 5 < 256 := by unfold Dec.bt; split <;> omega
    unfold dirW addrW
    rw [if_pos rfl, if_pos (by decide), List.getD_eq_getElem?_getD, List.getElem?_append_left (by simp; omega),
      List.getElem?_map, List.getElem?_range hi]
    simp only [Option.map_some, Option.getD_some]
    exact Nat.mod_eq_of_lt hb
  dirTr i hi := by
    unfold dirW
    rw [if_pos rfl, List.getD_eq_getElem?_getD, List.getElem?_append_right (by simp), List.length_map,
      List.length_range, show 32 + i - 32 = i by omega, ← List.getD_eq_getElem?_getD]
  trLen := htr

/-- The creation frame: init code `init` at address 1, CALLVALUE 0. -/
def ctx0 (init : Nat → Nat) : Ctx where
  code := init
  size := 0
  self := 1
  value := 0
  codehash _ := 0
  kec _ := 0
  create _ _ := none

theorem ctx0_ctor (init : Nat → Nat) : CtorCtxG (ctx0 init) init := ⟨rfl, show 1 < 2 ^ 160 by decide⟩

/-- **All the hypotheses of the deployed headline theorems other than `hkey`, `hpk` and the calldata layout hold
    together**, for a runtime with `RtW` that the constructor returns. -/
theorem hyps_nonvacuous (init : Nat → Nat) (rt : List Nat) (R : RtW rt) (hret : Returns (ctx0 init) rt [])
    (key : Key) (htr : key.tr.length = 64) (cd : Nat → UInt8) (n v : Nat) (hcdz : ∀ i, n ≤ i → cd i = 0) :
    ∃ (C : Ctx) (out : List Nat) (made : List (Nat × List Nat)) (W : Codes) (E : Env3) (addr : Nat → Nat)
      (dir : Nat → List UInt8),
      E.toEnv.cd = cd ∧ E.cdsize = n ∧ E.callvalue = v ∧
      CtorCtxG C init ∧ Returns C out made ∧ Installed W C out made ∧ RunsCode E (W C.self) ∧
      CallModelG E W C.self ∧ ExtCodeOf E W ∧ (∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) ∧
      (∀ J, HugeG J.length → E.toEnv.call C.self (wordBytes markG ++ J) = some (shakeM J)) ∧
      KeyRegG E W key addr dir :=
  ⟨ctx0 init, rt, [], W0 rt key, envW rt key cd n v, addrW, dirW key, rfl, rfl, rfl, ctx0_ctor init, hret,
    ⟨rfl, fun _ h => by cases h⟩, ⟨fun _ => rfl, fun _ _ => rfl⟩, callModelW rt R key cd n v, fun _ _ => rfl, hcdz,
    hhugeW rt key cd n v, keyRegW rt key htr cd n v⟩

end L3c.W

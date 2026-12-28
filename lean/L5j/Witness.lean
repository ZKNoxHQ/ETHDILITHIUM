/- SPDX-License-Identifier: MIT
   L5j: **joint non-vacuity of the hypotheses of `dfq44x2_correct`** (the port of L10's Headline/Witness.lean
   and L11's closed witnesses to DFQ44X2).

   `correct44_hyps_nonvacuous`: for every key whose `tr` has 64 bytes and every calldata (`cd`, size `n`,
   value `v`) there are a constructor context `C0`, an installed world `W0`, a frame `envW0` and EXTCODESIZE
   `xs0` in which all the deployment, world, helper and key hypotheses of `dfq44x2_correct` hold together:
   * the constructor runs on init code ++ helper 2, at address 1; the helper's EXTCODEHASH is 0x884bab6d…fe51
     (L2's image, among the 14 hashes that the DFQ44X2 constructor accepts); KECCAK256 maps the terminal
     kernel to K_JOIN_HASH; CREATE of the stub returns account 3 with the terminal kernel (`deploy_exists44`:
     the constructor then returns, along L5j's symbolic run);
   * account 1 holds the runtime that the constructor returned, 2 the helper image, 3 the terminal kernel,
     4..6 the three key contracts of `key` (4 with its 128-byte directory); every other account no code;
   * self-calls return the unique return of a fresh Evm3 frame running the runtime, helper calls the unique
     return of an Evm4 frame running the image (and `shakeK` on huge inputs), every other call `exec` of the
     callee's code (`exec` fails on the runtime: PUSH32 then ADDRESS).

   `abi3_44`: a calldata of `verify(bytes,bytes32,bytes)` (empty key, zero message, zero signature of 2420 bytes)
   satisfying `Abi3`, `hml`, `hm`, `hs`; the one-block condition `hc` holds for the zero signature
   (`K.oneBlock_zero`).

   **`dfq44x2_correct_nonvacuous_closed`**: every hypothesis of `dfq44x2_correct` holds together, `hkey`, `hpk`
   and `hc` included (`pk` = ACVP ML-DSA-44 sigVer tcId 3, ExpandA in the kernel: L5j/Key.lean), and
   `dfq44x2_correct_fires`: the headline theorem applied to this witness. -/
import L5j.Headline
import L5j.Key
import Headline.Witness
set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L5j
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q
open MLDSA.KS.Deploy (Codes Installed RunsCode ExtCodeOf Ctx Returns helperImg Reach FI start reach_trans reach_step
  Res codeOf CreateOK HelperHash AsmOK)
open MLDSA.KS.Host (Abi3 SigAt verdict)
open MLDSA.KS.Helper (shakeH)
open L10 (CallModelD selfOf helperImg_length exec_push32_other)

/-! The constructor's world. -/

/-- keccak256 of L2's helper image. -/
def H0 : Nat := 0x884bab6dfcac095c4da5dbe61200523fe64c215d97253910900f2b456452fe51

theorem H0_allowed : H0 ∈ allowedHashes := by decide

theorem helperImg_ne_imgLit : helperImg ≠ imgLit := by
  intro e
  have := congrArg List.length e
  rw [helperImg_length, imgLit_length] at this
  exact absurd this (by decide)

open Classical in
/-- The context of the constructor: init code with argument 2, address 1. -/
noncomputable def C0 : Ctx where
  code := initCode 2
  size := initLen + 32
  self := 1
  value := 0
  codehash a := if a = 2 then H0 else 0
  kec l := if l = imgLit then KJ else if l = helperImg then H0 else 0
  create _ I := if I = stubLit ++ imgLit then some (3, imgLit) else none

theorem C0_ctor : CtorCtx C0 2 where
  code := rfl
  size := rfl
  self := by decide
  value := rfl
  helperLt := by decide
  codehash a := by
    show (if a = 2 then H0 else 0) < 2 ^ 256
    split
    · unfold H0; decide
    · decide
  kec l := by
    dsimp only [C0]
    split
    · exact KJ_lt
    · split
      · unfold H0; decide
      · decide
  allowed := by show (if (2 : Nat) = 2 then H0 else 0) ∈ allowedHashes; rw [if_pos rfl]; exact H0_allowed
  kecImg := by dsimp only [C0]; exact if_pos rfl
  create := by
    intro v I a c h
    have h' := h
    dsimp only [C0] at h'
    split at h'
    · rename_i hI
      cases h'
      refine ⟨by decide, by decide, Or.inl (show (if (3 : Nat) = 2 then H0 else 0) = 0 by rw [if_neg (by decide)]),
        { C0 with code := codeOf I, size := I.length }, rfl, rfl, [], 7, ?_⟩
      subst hI
      exact stub_run _ rfl
    · cases h'

/-- **The constructor of DFQ44X2 returns** when CREATE of the stub succeeds with the terminal kernel (the
    forward direction of `deploy_returns`, along the same symbolic run). -/
theorem deploy_exists44 (C : Ctx) (helper : Nat) (H : CtorCtx C helper) (x : Nat)
    (hc : C.create 0 (stubLit ++ imgLit) = some (x, imgLit)) : ∃ out, Returns C out [(x, imgLit)] := by
  have hV := vok0 C helper H
  obtain ⟨k, hk, hkk⟩ : ∃ k, k < 14 ∧ C.codehash helper = allowedHashes.getD k 0 := by
    obtain ⟨k, hk, he⟩ := List.mem_iff_getElem.mp H.allowed
    refine ⟨k, by simpa [allowedHashes] using hk, ?_⟩
    rw [List.getD_eq_getElem?_getD, List.getElem?_eq_getElem hk, ← he]
    rfl
  have r1 := ssim44_run _ hV _ (asmK_ok C helper H k hkk) (119 + 8 * k) _ _ (srel_start (V0 C helper))
  rw [preAll k hk] at r1
  obtain ⟨s1, h1, R1⟩ := r1
  obtain ⟨n2, hn2⟩ := toCreate
  have r2 := ssim44_run _ hV _ (asmL_ok (V0 C helper)) n2 _ _ R1
  rw [hn2] at r2
  obtain ⟨s2, h2, R2⟩ := r2
  have hst : Reach FI C start (.run s2) := reach_trans h1 h2
  obtain ⟨hx0, hx1, hxh, -⟩ := H.create 0 _ x imgLit hc
  have hxne : x ≠ helper % 2 ^ 160 := by
    rw [Nat.mod_eq_of_lt H.helperLt]
    intro e
    subst e
    rcases hxh with h | h
    · exact allowed_ne.1 (h ▸ H.allowed)
    · exact allowed_ne.2 (h ▸ H.allowed)
  obtain ⟨s3, h3, R3⟩ := create_some (V0 C helper) hV rfl s2 R2 x imgLit hc hxne
  have hVa := vokA _ hV x (by omega) imgLit
  have hA : AsmOK ((V0 C helper).after44 x imgLit) asmP := asmP_ok (V0 C helper) x hx0 hx1 H.kecImg
  obtain ⟨s4, h4, R4⟩ := ssim_eq ((V0 C helper).after44 x imgLit) hVa asmP hA post s3 R3
  have h5 := ssim44_step ((V0 C helper).after44 x imgLit) hVa asmP hA s4 R R4
  rw [sstep_ret asmP R 23744 24155 _ r_pc.1 r_pc.2 r_st] at h5
  have hfin := reach_trans hst (reach_trans (reach_step h3) (reach_trans h4 (reach_step h5)))
  exact ⟨_, hfin⟩

/-- The runtime that the constructor of `C0` returns. -/
def rt0 : List Nat := rtOut 2 1 H0 3

theorem C0_returns : Returns C0 rt0 [(3, imgLit)] := by
  obtain ⟨out, h⟩ := deploy_exists44 C0 2 C0_ctor 3 (by dsimp only [C0]; exact if_pos rfl)
  obtain ⟨T, -, -, hm, hout⟩ := deploy_returns C0 2 C0_ctor out _ h
  have hT : T = 3 := by
    have := congrArg (fun l => (l.headD (0, [])).1) hm
    exact this.symm
  subst hT
  have e : out = rt0 := by rw [hout]; rfl
  rw [e] at h
  exact h

/-! `exec` fails on the runtime. -/

theorem rt0_getD (p : Nat) (hp : patchAt p = none) : rt0.getD p 0 = rtK p := rtOut_off 2 1 H0 3 p hp

theorem rt0_length : rt0.length = 24155 := rtOut_length 2 1 H0 3

theorem exec_rt_failed (cd : Nat → UInt8) : exec (rt0.map UInt8.ofNat) cd = .failed := by
  have h0 : rt0.getD 0 0 = 0x7f := by rw [rt0_getD 0 (by decide)]; decide +kernel
  have h33 : rt0.getD 33 0 = 0x30 := by rw [rt0_getD 33 (by decide)]; decide +kernel
  have hl := rt0_length
  match e : rt0.map UInt8.ofNat with
  | [] => rw [← List.length_map (f := UInt8.ofNat), e] at hl; cases hl
  | b0 :: rest =>
    have g : ∀ p, p < 24155 → (b0 :: rest).getD p 0 = UInt8.ofNat (rt0.getD p 0) := fun p hp => by
      rw [← e, List.getD_eq_getElem?_getD, List.getElem?_map, List.getD_eq_getElem?_getD,
        List.getElem?_eq_getElem (by omega)]
      rfl
    have hrl : rest.length = 24154 := by
      have := congrArg List.length e
      rw [List.length_map, hl, List.length_cons] at this
      omega
    obtain ⟨b, rest', hd⟩ : ∃ b rest', rest.drop 32 = b :: rest' := by
      match h : rest.drop 32 with
      | [] => have := congrArg List.length h; rw [List.length_drop, hrl] at this; cases this
      | b :: rest' => exact ⟨b, rest', rfl⟩
    have hb0 : b0 = UInt8.ofNat 0x7f := by
      have := g 0 (by decide)
      rw [h0] at this
      simpa using this
    have hb : b = UInt8.ofNat 0x30 := by
      have e1 : rest[32]? = some b := by
        have := congrArg (fun l : List UInt8 => l[0]?) hd
        simpa [List.getElem?_drop] using this
      have := g 33 (by decide)
      rw [h33, List.getD_eq_getElem?_getD, List.getElem?_cons_succ, e1] at this
      exact this
    exact exec_push32_other b0 rest b rest' (by rw [hb0]; rfl) hd (by rw [hb]; rfl) cd

/-! The world at run time. -/

/-- The key contracts at 4, 5, 6. -/
def addr0 (cc : Nat) : Nat := if cc < 3 then 4 + cc else 0

/-- The directory of key contract 0: the addresses 5, 6 as 32-byte words, then tr. -/
def dir0 (key : Key) (cc : Nat) : List UInt8 :=
  if cc = 0 then (List.range 64).map (fun i => UInt8.ofNat (Dec.bt (i % 32) (5 + i / 32))) ++ key.tr else []

/-- The codes: 1 the runtime, 2 the helper image, 3 the terminal kernel, 4..6 the key contracts. -/
def W0 (key : Key) : Codes := fun a =>
  if a = 1 then rt0 else if a = 2 then helperImg else if a = 3 then imgLit
  else if 4 ≤ a ∧ a < 7 then
    (S44.slabCode key (L5c.first44 (a - 4)) (L5c.nq44 (a - 4)) (L5c.st44 (a - 4)) ++ dir0 key (a - 4)).map UInt8.toNat
  else []

theorem W0_1 (key : Key) : W0 key 1 = rt0 := rfl
theorem W0_2 (key : Key) : W0 key 2 = helperImg := by unfold W0; rw [if_neg (by decide), if_pos rfl]
theorem W0_3 (key : Key) : W0 key 3 = imgLit := by unfold W0; rw [if_neg (by decide), if_neg (by decide), if_pos rfl]
theorem W0_key (key : Key) (cc : Nat) (hcc : cc < 3) :
    W0 key (addr0 cc) = (S44.slabCode key (L5c.first44 cc) (L5c.nq44 cc) (L5c.st44 cc) ++ dir0 key cc).map UInt8.toNat := by
  unfold W0 addr0
  rw [if_pos hcc, if_neg (by omega), if_neg (by omega), if_neg (by omega), if_pos (by omega),
    show 4 + cc - 4 = cc by omega]

/-- EXTCODESIZE: the length of the code. -/
def xs0 (key : Key) (a : Nat) : Nat := (W0 key a).length

/-- The frame of a self-call with calldata K. -/
def selfFrame0 (K : List Nat) : Env3 :=
  { toEnv := { code := fun p => rt0.getD p 0, jd := fun _ => true, cd := cdOfL K, gas := 0, call := fun _ _ => none },
    cdsize := K.length, self := 1 }

open Classical in
/-- What the self-call frame returns. -/
noncomputable def selfAns0 (K : List Nat) : Option (List Nat) :=
  if h : ∃ B m', Reach3 (selfFrame0 K) L9.start3 (.ret B, m') then some (Classical.choose h) else none

theorem selfAns0_spec (K B : List Nat) (m' : Nat) (h : Reach3 (selfFrame0 K) L9.start3 (.ret B, m')) :
    selfAns0 K = some B := by
  have hx : ∃ B m', Reach3 (selfFrame0 K) L9.start3 (.ret B, m') := ⟨B, m', h⟩
  unfold selfAns0
  rw [dif_pos hx]
  obtain ⟨m0, h0⟩ := Classical.choose_spec hx
  rw [L9.reach3_ret_unique _ _ _ _ _ _ h0 h]

open Classical in
/-- The calls: self-calls and helper calls run frames, every other account `exec` of its code. -/
noncomputable def callW0 (key : Key) (a : Nat) (I : List Nat) : Option (List Nat) :=
  if a = 1 then selfAns0 I
  else if a = 2 then (if Helper.HugeLen I.length then some (Host.shakeK (I.map (· % 256))) else L9.helperAns I)
  else runCode ((W0 key a).map UInt8.ofNat) I

/-- The frame of `verify`, for any calldata `cd`, size `n` and value `v`. -/
noncomputable def envW0 (key : Key) (cd : Nat → UInt8) (n v : Nat) : Env3 :=
  { toEnv := { code := fun p => rt0.getD p 0, jd := fun _ => true, cd := cd, gas := 0, call := callW0 key },
    cdsize := n, self := 1, callvalue := v, sload := fun _ => 4,
    codehash := fun a => if a = 2 then H0 else 0,
    extcode := fun a i => (W0 key a).getD i 0 }

theorem C0_codehash2 : C0.codehash 2 = H0 := rfl

theorem C0_kec_helper : C0.kec helperImg = H0 := by
  dsimp only [C0]
  rw [if_neg helperImg_ne_imgLit]
  exact if_pos rfl

theorem installed0 (key : Key) : Installed (W0 key) C0 rt0 [(3, imgLit)] where
  self := rfl
  made p hp := by
    rw [List.mem_singleton] at hp
    subst hp
    exact W0_3 key

theorem runsCode0 (key : Key) (cd : Nat → UInt8) (n v : Nat) : RunsCode (envW0 key cd n v) (W0 key C0.self) :=
  ⟨fun _ => rfl, fun _ _ => rfl⟩

theorem selfFrame0_byte (K : List Nat) : L9.ByteEnv (selfFrame0 K) :=
  ⟨fun _ _ _ h => by simp [selfFrame0] at h, fun _ _ => by simp [selfFrame0]⟩

theorem callModelD0 (key : Key) (cd : Nat → UInt8) (n v : Nat) :
    CallModelD (envW0 key cd n v) (W0 key) C0.self 2 where
  straight a ha I o h := by
    show callW0 key a I = some o
    unfold callW0
    by_cases h1 : a = 1
    · subst h1
      rw [W0_1, exec_rt_failed] at h
      cases h
    · rw [if_neg h1, if_neg ha]
      exact runCode_of _ _ _ h
  self I := ⟨selfFrame0 I, ⟨⟨fun _ => rfl, fun _ _ => rfl⟩, rfl, rfl, rfl⟩, fun B m' h => by
    refine ⟨?_, L9.reach3_ret_bytes (selfFrame0 I) (selfFrame0_byte I) _ 0 (fun _ => (by decide : (0 : Nat) < 256))
      B m' h⟩
    show callW0 key 1 I = some B
    unfold callW0
    rw [if_pos rfl]
    exact selfAns0_spec I B m' h⟩
  helper I hb := ⟨L9.hFrame I, ⟨⟨fun p => by rw [W0_2]; rfl, fun _ _ => rfl⟩, rfl, rfl, rfl⟩, fun B m' buf' h => by
    show callW0 key 2 I = some B
    unfold callW0
    rw [if_neg (by decide), if_pos rfl, if_neg (by unfold Helper.HugeLen; omega)]
    exact L9.helperAns_spec I B m' buf' h⟩

theorem keyReg44_0 (key : Key) (htr : key.tr.length = 64) (cd : Nat → UInt8) (n v : Nat) :
    KeyReg44 (envW0 key cd n v) (W0 key) key addr0 (dir0 key) where
  root := rfl
  addrLt cc := by
    unfold addr0; split
    · have : cc < 3 := by assumption
      have : 4 + cc < 7 := by omega
      exact Nat.lt_of_lt_of_le this (by decide)
    · exact Nat.two_pow_pos 256
  code cc hcc := W0_key key cc hcc
  dirLen := by unfold dir0; rw [if_pos rfl, List.length_append, List.length_map, List.length_range, htr]
  dirAddr cc hcc i hi := by
    have hb : Dec.bt i (5 + cc) < 256 := by unfold Dec.bt; split <;> omega
    unfold dir0 addr0
    rw [if_pos rfl, if_pos (by omega), List.getD_eq_getElem?_getD, List.getElem?_append_left (by simp; omega),
      List.getElem?_map, List.getElem?_range (by omega)]
    simp only [Option.map_some, Option.getD_some]
    rw [show (32 * cc + i) % 32 = i by omega, show (32 * cc + i) / 32 = cc by omega, show 4 + (cc + 1) = 5 + cc by omega]
    exact Nat.mod_eq_of_lt hb
  dirTr i hi := by
    unfold dir0
    rw [if_pos rfl, List.getD_eq_getElem?_getD, List.getElem?_append_right (by simp), List.length_map,
      List.length_range, show 64 + i - 64 = i by omega, ← List.getD_eq_getElem?_getD]
  trLen := htr

/-- **The deployment, world, helper and key hypotheses of `dfq44x2_correct` hold together**, for every key
    with a 64-byte `tr` and every calldata. -/
theorem correct44_hyps_nonvacuous (key : Key) (htr : key.tr.length = 64) (cd : Nat → UInt8) (n v : Nat) :
    ∃ (C : Ctx) (helper : Nat) (out : List Nat) (T : Nat) (W : Codes) (E : Env3) (xs : Nat → Nat)
      (addr : Nat → Nat) (dir : Nat → List UInt8),
      E.toEnv.cd = cd ∧ E.cdsize = n ∧ E.callvalue = v ∧
      CtorCtx C helper ∧ Returns C out [(T, imgLit)] ∧ Installed W C out [(T, imgLit)] ∧
      RunsCode E (W C.self) ∧ CallModelD E W C.self helper ∧ ExtCodeOf E W ∧ ExtSizeOf xs W ∧
      E.codehash helper = C.codehash helper ∧ W helper = helperImg ∧
      (∀ I, Helper.HugeLen I.length → E.toEnv.call helper I = some (Host.shakeK (I.map (· % 256)))) ∧
      KeyReg44 E W key addr dir :=
  ⟨C0, 2, rt0, 3, W0 key, envW0 key cd n v, xs0 key, addr0, dir0 key, rfl, rfl, rfl, C0_ctor, C0_returns,
    installed0 key, runsCode0 key cd n v, callModelD0 key cd n v, fun _ _ => rfl, fun _ => rfl, rfl, W0_2 key,
    fun I hI => by
      show callW0 key 2 I = _
      unfold callW0
      rw [if_neg (by decide), if_pos rfl, if_pos hI],
    keyReg44_0 key htr cd n v⟩

/-! A calldata of `verify(bytes,bytes32,bytes)`: empty key, zero message, zero signature of 2420 bytes. -/

/-- Selector 0x024ad318, key offset 96, message 0, signature offset 128, key length 0 at 100, signature
    length 2420 (0x0974) at 132, signature at 164. -/
def cdA44 (i : Nat) : UInt8 :=
  if i = 0 then 0x02 else if i = 1 then 0x4a else if i = 2 then 0xd3 else if i = 3 then 0x18
  else if i = 35 then 96 else if i = 99 then 128 else if i = 162 then 0x09 else if i = 163 then 0x74 else 0

theorem cdA44_zero (i : Nat) (h : 164 ≤ i ∨ (36 ≤ i ∧ i < 68)) : cdA44 i = 0 := by
  unfold cdA44
  rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega),
    if_neg (by omega), if_neg (by omega), if_neg (by omega)]

def msgA : Bytes := List.replicate 32 0

theorem abi3_44 (E : Env3) (hcd : E.toEnv.cd = cdA44) (hn : E.cdsize = 2584) (hv : E.callvalue = 0) :
    Abi3 E 96 128 K.sig0.length ∧ msgA.length = 32 ∧ (∀ i, i < 32 → E.toEnv.cd (36 + i) = msgA.getD i 0) ∧
      SigAt E.toEnv.cd (4 + 128 + 32) K.sig0 ∧ (∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) := by
  have hz : ∀ (k i : Nat), (List.replicate k (0 : UInt8)).getD i 0 = 0 := by
    intro k i
    rw [List.getD_eq_getElem?_getD, List.getElem?_replicate]
    split <;> rfl
  refine ⟨⟨?_, hv, by rw [hn]; decide, by rw [hn]; decide, ?_, ?_, ?_, ?_, by rw [hn]; decide, ?_⟩, rfl, ?_, ?_, ?_⟩
  · rw [hcd]; decide
  · rw [hcd]; decide
  · rw [hcd]; decide
  · rw [hcd]; decide
  · rw [hcd]; decide
  · rw [hn]; decide
  · intro i hi; rw [hcd, cdA44_zero _ (Or.inr ⟨by omega, by omega⟩), msgA, hz]
  · intro i _; rw [hcd, cdA44_zero _ (Or.inl (by omega)), K.sig0, hz]
  · intro i hi; rw [hn] at hi; rw [hcd, cdA44_zero _ (Or.inl (by omega))]

/-- The hypotheses of `dfq44x2_correct` after the key ones, for `pk`/`key`. -/
def Correct44Hyps (key : Key) : Prop :=
  ∃ (C : Ctx) (helper : Nat) (out : List Nat) (T : Nat) (W : Codes) (E : Env3) (xs : Nat → Nat)
    (addr : Nat → Nat) (dir : Nat → List UInt8) (po so : Nat) (msg sig : Bytes),
    CtorCtx C helper ∧ Returns C out [(T, imgLit)] ∧ Installed W C out [(T, imgLit)] ∧
    RunsCode E (W C.self) ∧ CallModelD E W C.self helper ∧ ExtCodeOf E W ∧ ExtSizeOf xs W ∧
    E.codehash helper = C.codehash helper ∧ W helper = helperImg ∧
    (∀ I, Helper.HugeLen I.length → E.toEnv.call helper I = some (Host.shakeK (I.map (· % 256)))) ∧
    KeyReg44 E W key addr dir ∧
    Abi3 E po so sig.length ∧ msg.length = 32 ∧ (∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0) ∧
    SigAt E.toEnv.cd (4 + so + 32) sig ∧
    (FIPS204.SampleInBall .l44 (FIPS204.shake 0 1) (FIPS204.sigDecode .l44 sig).1).isSome

/-- **Non-vacuity of `dfq44x2_correct`** for every key with a 64-byte `tr`: all its hypotheses other than
    `hkey`/`hpk` hold together. -/
theorem dfq44x2_correct_nonvacuous (key : Key) (htr : key.tr.length = 64) : Correct44Hyps key := by
  obtain ⟨C, helper, out, T, W, E, xs, addr, dir, hcd, hn, hv, D, hret, hW, hE, CM, hX, hXS, hhash, hH, hhuge, Kr⟩ :=
    correct44_hyps_nonvacuous key htr cdA44 2584 0
  obtain ⟨A, hml, hm, hs, -⟩ := abi3_44 E hcd hn hv
  exact ⟨C, helper, out, T, W, E, xs, addr, dir, 96, 128, msgA, K.sig0, D, hret, hW, hE, CM, hX, hXS, hhash, hH,
    hhuge, Kr, A, hml, hm, hs, K.oneBlock_zero⟩

theorem trLit_length : K.keyLit.tr.length = 64 := by
  obtain ⟨a, c, hk⟩ := K.hkey_pkLit44.1
  rw [L10.tr_of_expandWith (expandBatched 56) transformN .l44 (fips a c) _ _ hk, Host.fips_hash]
  exact shake256_length _ 64

/-- **Every hypothesis of `dfq44x2_correct` holds together**, `hkey`, `hpk` and `hc` included (the ACVP
    ML-DSA-44 public key `K.pkLit`, expanded in the kernel). -/
theorem dfq44x2_correct_nonvacuous_closed :
    ∃ (pk : Bytes) (key : Key), (∃ a c, expandNoble .l44 (fips a c) pk = some key) ∧ pk.length = 1312 ∧
      Correct44Hyps key :=
  ⟨K.pkLit, K.keyLit, K.hkey_pkLit44.1, K.hkey_pkLit44.2, dfq44x2_correct_nonvacuous K.keyLit trLit_length⟩

/-- **The headline theorem fires on the witness**: in the witness world of the ACVP key, the deployed DFQ44X2
    returns its success word on the zero signature iff FIPS 204 accepts, iff Anthropic's ML_DSA.Verify
    accepts. -/
theorem dfq44x2_correct_fires :
    ∃ (E : Env3) (xs : Nat → Nat) (msg sig : Bytes),
      (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 K.pkLit msg sig [] true) ∧
      (Ends5 E xs (.ret (verdict true)) ↔ L7.AVerify .l44 K.pkLit msg sig [] = some true) := by
  obtain ⟨C, helper, out, T, W, E, xs, addr, dir, po, so, msg, sig, D, hret, hW, hE, CM, hX, hXS, hhash, hH, hhuge,
    Kr, A, hml, hm, hs, hc⟩ := dfq44x2_correct_nonvacuous K.keyLit trLit_length
  exact ⟨E, xs, msg, sig, dfq44x2_correct K.pkLit K.keyLit K.hkey_pkLit44.1 K.hkey_pkLit44.2 C helper D out T hret W
    hW E xs hE CM hX hXS hhash hH hhuge addr dir Kr po so msg sig A hml hm hs hc⟩

/-! Non-vacuity of the new Prop definitions on their own. -/

/-- `VerifyIff44` (the verify-theorem parameter of `dfq44x2_correct_of`) holds for the ACVP key with L5f's
    one-block side condition. -/
theorem verifyIff44_nonvacuous : VerifyIff44 K.pkLit K.keyLit OneBlock44 :=
  verifyIff44_oneBlock K.pkLit K.keyLit K.hkey_pkLit44.1 K.hkey_pkLit44.2

/-- `OneBlock44` holds for the zero signature. -/
theorem oneBlock44_nonvacuous : OneBlock44 K.sig0 := K.oneBlock_zero

/-- `ExtSizeOf` and `KeyReg44` hold together in the witness world. -/
theorem keyReg44_nonvacuous : ExtSizeOf (xs0 K.keyLit) (W0 K.keyLit) ∧
    KeyReg44 (envW0 K.keyLit cdA44 2584 0) (W0 K.keyLit) K.keyLit addr0 (dir0 K.keyLit) :=
  ⟨fun _ => rfl, keyReg44_0 K.keyLit trLit_length cdA44 2584 0⟩

end L5j

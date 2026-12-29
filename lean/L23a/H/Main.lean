/- SPDX-License-Identifier: MIT
   L23a: the SHAKE helper V20 (f1600_65.hex of ETHDILITHIUM main, the helper deployed on the Hegota devnet) as code,
   on every input length.

   * `helper_long`, `helper_shake_all`: L2d's statements for V20 (U/Loop.lean with the checks of U/ChecksA.lean and
     U/Tails.lean, S/Short.lean for every length below 136, 48 included, T/HFirst.lean for 832 and 1088 bytes);
   * `helper_raw` (Perm.lean): the 800-byte route is Keccak-f[1600];
   * `imgV20`: the image as a byte list; `sJds_isJD`: the jump destinations of the proofs are JUMPDEST instructions
     for the jump-destination analysis of the model (`isJD`), from L2b's one-pass decoding `sJds_valid` (S/Dests),
     so that a frame running the image as code (L12g's `RunsC`) satisfies `HCode`;
   * `helperSpec170_v20`: **L12g's code-level `HelperSpec170` holds for V20** (the same specification as the generic
     helper f1600_170, `L12h.helperSpec170_img`): SHAKE256's first 136 bytes on n < 2^32 bytes, n ≠ 800, and
     Keccak-f on 800-byte states;
   * `helperCallV20_world`, `helperV20_world`: L12f's world forms (an L15 world whose account holds V20). -/
import L23a.H.U.Loop
import L23a.H.Dests
import L23a.H.S.Dests
import L23a.H.U.ChecksA
import L23a.H.U.Tails
import L23a.H.S.Short
import L23a.H.T.HFirst
import L12h.Discharge

set_option autoImplicit false

namespace MLDSA.KS.Helper.V
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host MLDSA.KS.Q

/-- **The generic sponge path of V20**: on an input of at least 136 bytes, other than 800, 832 and 1088, with
    `I.length + 136 < 2^256`, the helper returns `shakeK I`. -/
theorem helper_long (E : Env3) (hE : HCode E sJds) (I : List Nat) (hI : ∀ v ∈ I, v < 256)
    (hn : 136 ≤ I.length) (hb : I.length + 136 < 2 ^ 256)
    (h800 : I.length ≠ 800) (h832 : I.length ≠ 832) (h1088 : I.length ≠ 1088)
    (hcd : E.toEnv.cd = cdOfL I) (hsz : E.cdsize = I.length) (rds : Nat) (buf : List Nat) :
    RunEnd E ⟨0, [], fun _ => 0, rds⟩ buf (.ret (shakeK I)) :=
  helper_long_of E hE I hI hn hb h800 h832 h1088 hcd hsz rds buf chkG0_ok chkFull_ok chkTail_all

/-- **The sponge path of V20 on every length but 800** (bounded by `2^256 - 136`). -/
theorem helper_shake_all (E : Env3) (hE : HCode E sJds) (I : List Nat) (hI : ∀ v ∈ I, v < 256)
    (h800 : I.length ≠ 800) (hb : I.length + 136 < 2 ^ 256)
    (hcd : E.toEnv.cd = cdOfL I) (hsz : E.cdsize = I.length) (rds : Nat) (buf : List Nat) :
    RunEnd E ⟨0, [], fun _ => 0, rds⟩ buf (.ret (shakeK I)) := by
  by_cases hs : I.length < 136
  · exact helper_short E hE I hI hs hcd hsz rds buf
  · by_cases h832 : I.length = 832
    · exact helper_832 E hE I hI h832 hcd hsz rds buf
    · by_cases h1088 : I.length = 1088
      · exact helper_1088 E hE I hI h1088 hcd hsz rds buf
      · exact helper_long E hE I hI (by omega) hb h800 h832 h1088 hcd hsz rds buf

/-! The image as a byte list, and its jump destinations for the model's analysis. -/

/-- The runtime code of V20 (17,286 bytes). -/
def imgV20 : List UInt8 := (List.range helperLen).map fun p => UInt8.ofNat (helperByte p)

theorem imgV20_length : imgV20.length = 17286 := by simp [imgV20, helperLen]

theorem helperByte_lt (p : Nat) : helperByte p < 256 := Nat.mod_lt _ (by decide)

theorem imgV20_getD (p : Nat) (hp : p < helperLen) : (imgV20.getD p 0).toNat = helperByte p := by
  unfold imgV20
  rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hp, Option.map_some, Option.getD_some,
    UInt8.toNat_ofNat', Nat.mod_eq_of_lt (helperByte_lt p)]

theorem walk_mono (c : Nat → Nat) : ∀ f g pc t, f ≤ g → MLDSA.KS.Deploy.walk c f pc t = true →
    MLDSA.KS.Deploy.walk c g pc t = true
  | 0, _, _, _, _, h => by simp [MLDSA.KS.Deploy.walk] at h
  | f + 1, 0, _, _, hg, _ => by omega
  | f + 1, g + 1, pc, t, hg, h => by
    unfold MLDSA.KS.Deploy.walk at h ⊢
    split
    · rfl
    · next hne =>
      rw [if_neg hne] at h
      split at h
      · simp at h
      · next hlt => rw [if_neg hlt]; exact walk_mono c f g _ t (by omega) h

/-- L2b's decoding `reaches` is the model's `walk` on the image, with fuel `t - pc + 1`. -/
theorem reaches_walk : ∀ f pc t, reaches f pc t = true → MLDSA.KS.Deploy.walk helperByte (t - pc + 1) pc t = true
  | 0, _, _, h => by simp [reaches] at h
  | f + 1, pc, t, h => by
    have hle := reaches_le _ _ _ h
    unfold reaches at h
    by_cases he : pc = t
    · subst he; simp [MLDSA.KS.Deploy.walk]
    · rw [if_neg he, if_neg (by omega)] at h
      have ih := reaches_walk f _ t h
      have hle2 := reaches_le _ _ _ h
      rw [show t - pc + 1 = (t - pc) + 1 from rfl]
      unfold MLDSA.KS.Deploy.walk
      rw [if_neg he, if_neg (by omega)]
      have e : MLDSA.KS.Deploy.opLen (helperByte pc) =
          (if 0x60 ≤ helperByte pc ∧ helperByte pc ≤ 0x7f then helperByte pc - 0x5f + 1 else 1) := rfl
      rw [e]
      refine walk_mono _ _ _ _ _ ?_ ih
      split <;> omega

theorem sJds_lt : ∀ d ∈ sJds, d < helperLen := by decide

/-- **The jump destinations of the proofs are valid** for any code that agrees with V20 on its length. -/
theorem sJds_isJD (code : Nat → Nat) (hc : ∀ p, p < helperLen → code p = helperByte p) (d : Nat) (hd : d ∈ sJds) :
    MLDSA.KS.Deploy.isJD code d = true := by
  have hlt := sJds_lt d hd
  obtain ⟨r, b⟩ := sJds_valid d hd
  have w := reaches_walk _ _ _ r
  rw [Nat.sub_zero] at w
  unfold MLDSA.KS.Deploy.isJD
  rw [L12f.walk_congr code helperByte d (fun p hp => hc p (by omega)), w, hc d hlt, b]
  rfl

theorem rawJds_sub : ∀ d ∈ rawJds, d ∈ sJds := by decide

/-! L12g's code-level specification. -/

theorem hcode_of_runsC (G : Env3) (h : L12g.RunsC G imgV20) : HCode G sJds where
  code p hp := by rw [h.code p, imgV20_getD p hp]
  jd d hd := h.jd d (sJds_isJD _ (fun p hp => by rw [h.code p, imgV20_getD p hp]) d hd)

theorem hcodeRaw_of (G : Env3) (h : HCode G sJds) : HCode G rawJds :=
  ⟨h.code, fun d hd => h.jd d (rawJds_sub d hd)⟩

/-- **L12g's `HelperSpec170` holds for the helper V20.** -/
theorem helperSpec170_v20 : L12g.HelperSpec170 imgV20 where
  shake G I RC K hI h8 := by
    have hE := hcode_of_runsC G RC
    have hl : (I.map (· % 256)).length = I.length := List.length_map _
    have r := helper_shake_all G hE (I.map (· % 256))
      (fun v hv => by obtain ⟨a, -, rfl⟩ := List.mem_map.mp hv; exact Nat.mod_lt _ (by decide))
      (by rw [hl]; exact h8) (by rw [hl]; exact Nat.lt_trans (Nat.add_lt_add_right hI 136) (by decide))
      (by rw [L12h.cdOfL_mod]; exact K.cd) (by rw [hl]; exact K.size) 0 []
    exact r 0
  perm G S RC K hS := by
    have hE := hcodeRaw_of G (hcode_of_runsC G RC)
    have r := helper_raw G hE S (fun i _ => hS i) K.cd (by rw [K.size, MLDSA.KS.Host.encState_length]) 0 []
    exact r 0

/-! L12f's call-level and world-level forms. -/

/-- The calls of `E` to `hp` run V20 (L12f's `HelperCall170` with V20's image and jump destinations). -/
structure HelperCallV20 (E : Env3) (hp : Nat) (callee : List Nat → Env3) : Prop where
  cd : ∀ K, (callee K).toEnv.cd = cdOfL K
  size : ∀ K, (callee K).cdsize = K.length
  code : ∀ K, ∀ p, p < helperLen → (callee K).toEnv.code p = helperByte p
  jd : ∀ K, ∀ d ∈ sJds, (callee K).toEnv.jd d = true
  ret : ∀ K B m' buf', K.length < 2 ^ 32 →
    Reach4 (callee K) ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret B, m'), buf') → E.toEnv.call hp K = some B

/-- **V20 meets L12f's specification of the generic helper.** -/
theorem helperV20_spec (E : Env3) (hp : Nat) (callee : List Nat → Env3) (X : HelperCallV20 E hp callee) :
    L12f.Helper170Spec E.toEnv.call hp where
  shake I hI hn h800 := by
    have hE : HCode (callee I) sJds := ⟨X.code I, X.jd I⟩
    obtain ⟨m', bb, h⟩ := helper_shake_all (callee I) hE I hI h800
      (Nat.lt_trans (Nat.add_lt_add_right hn 136) (by decide)) (X.cd I) (X.size I) 0 [] 0
    exact X.ret I _ m' bb hn h
  perm S hS := by
    have hE : HCode (callee (encState S)) rawJds := hcodeRaw_of _ ⟨X.code _, X.jd _⟩
    obtain ⟨m', bb, h⟩ := helper_raw (callee (encState S)) hE S (fun i _ => hS i) (X.cd _)
      (by rw [X.size, encState_length]) 0 [] 0
    exact X.ret _ _ m' bb (by rw [encState_length]; decide) h

/-- **The frames of L15 for an account holding V20 satisfy `HelperCallV20`.** -/
theorem helperCallV20_world (X : L15.Ext) (w : L15.World) (hp k : Nat) (hH : (w hp).code = imgV20) :
    HelperCallV20 (L15.frame X w (L15.callI X w (k + 1)) hp [] 0) hp
      (fun K => L15.frame X w (L15.callI X w k) hp K 0) where
  cd _ := rfl
  size _ := rfl
  code K p hp' := by
    show L15.codeFn (w hp).code p = _
    rw [hH]
    exact imgV20_getD p hp'
  jd K d hd := by
    show MLDSA.KS.Deploy.isJD (L15.codeFn (w hp).code) d = true
    rw [hH]
    exact sJds_isJD _ (fun p hp' => imgV20_getD p hp') d hd
  ret K B m' buf' _ h := L12f.callI_of_reach4' X w k hp K B m' buf' h

/-- **World-level fact**: in a world whose account `hp` holds V20, the ideal calls with `k + 1` frames left satisfy
    the specification of the generic helper (L12f's `Helper170Spec`). -/
theorem helperV20_world (X : L15.Ext) (w : L15.World) (hp k : Nat) (hH : (w hp).code = imgV20) :
    L12f.Helper170Spec (L15.callI X w (k + 1)) hp :=
  helperV20_spec _ hp _ (helperCallV20_world X w hp k hH)

end MLDSA.KS.Helper.V

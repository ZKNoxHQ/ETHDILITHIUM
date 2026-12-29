/- SPDX-License-Identifier: MIT
   L20c: **the challenge stage of the generic ML-DSA-65 verifier with the free pointer bs symbolic** (pc 2417 ->
   2452; L12h's `ChalStage65`, proved by L12i/L12j at bs = 258), on a memory described by its facts only:

   `chalP`: from pc 2417 (the helper answered SHAKE256(ct) at slot + 1848, slot = bs + 16232), when nist-lean's
   SampleInBall on y blocks of SHAKE256(ct) gives c, the frame reaches 2452 with the forward kernel's answer Bc on c
   (`FwdOut65 Bc (NTT c)`) at the slot and in returndata, and the memory [96, slot) unchanged. The first-block case
   is `stage1P` + the forward kernel's draw mode, the refill case `stage_pre65P` + `refillRunP` + `post65P`.
   `tape_linkP` / `tape_firstP`: L12i's tape lemmas for any 48 bytes ct (not only c~ at the digest entry's offset). -/
import L20c.Pre
import L20c.Post
import L20c.RfRun

set_option autoImplicit false

namespace L20c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 L12 L12b L12g L12h L12i
open MLDSA.KS.Dec (accepted drawC draw_sample)
open MLDSA.KS.Q (wm_in wm_out)
open MLDSA.KS.Host (shakeK blocks absorb keccakF)

/-- A write of bytes keeps the memory bytes from an address on. -/
theorem wm_ltF (M : Nat → Nat) (b : Nat) (L : List Nat) {lo : Nat} (hM : ∀ x, lo ≤ x → M x < 256)
    (hL : ∀ v ∈ L, v < 256) : ∀ x, lo ≤ x → writeMem M b L x < 256 := by
  intro x hx
  by_cases h : b ≤ x ∧ x < b + L.length
  · rw [wm_in _ _ _ _ h.1 h.2]; exact L12h.getD_lt256 L hL _
  · rw [wm_out _ _ _ _ (by omega)]; exact hM x hx

/-! ### The tape for any 48 bytes -/

/-- A calldata whose c~ at the digest entry's offset 38276 is ct. -/
def cdOf (ct : List Nat) : Nat → UInt8 := fun a => UInt8.ofNat (ct.getD (a - 38276) 0)

theorem ctIn_cdOf (ct : List Nat) (hb : ∀ v ∈ ct, v < 256) (hl : ct.length = 48) : ctIn (cdOf ct) = ct := by
  apply List.ext_getElem
  · simp [ctIn, hl]
  · intro i h1 h2
    simp only [ctIn, cdOf, List.getElem_map, List.getElem_range]
    rw [show 38276 + i - 38276 = i by omega, List.getD_eq_getElem?_getD, List.getElem?_eq_getElem h2,
      Option.getD_some]
    rw [MLDSA.KS.Evm.u8]; exact Nat.mod_eq_of_lt (hb _ (List.getElem_mem _))

theorem tape_linkP (ct : List Nat) (hb : ∀ v ∈ ct, v < 256) (hl : ct.length = 48) (y : Nat) (c : Nat → Nat)
    (hc : sampleEvm .l65 (signs (shake256 (ct.map UInt8.ofNat) (136 * y)))
      (draws (shake256 (ct.map UInt8.ofNat) (136 * y))) = some c) :
    ∃ n, y = n + 1 ∧ sampleNoble .l65 (Rec.sgnOf (shakeK ct))
      ((shakeK ct).drop 8 ++ blocks keccakF n (absorb keccakF ct)) = some c := by
  have e := ctIn_cdOf ct hb hl
  have := tape_link (cdOf ct) y c (by rw [e]; exact hc)
  rw [e] at this
  exact this

theorem tape_firstP (ct : List Nat) (hb : ∀ v ∈ ct, v < 256) (hl : ct.length = 48) (y : Nat) (c : Nat → Nat)
    (hc : sampleEvm .l65 (signs (shake256 (ct.map UInt8.ofNat) (136 * y)))
      (draws (shake256 (ct.map UInt8.ofNat) (136 * y))) = some c)
    (hno : (accepted 49 207 ((shakeK ct).drop 8)).length = 49) :
    sampleNoble .l65 (Rec.sgnOf (shakeK ct)) ((shakeK ct).drop 8) = some c := by
  have e := ctIn_cdOf ct hb hl
  have := tape_first (cdOf ct) y c (by rw [e]; exact hc) (by rw [e]; exact hno)
  rw [e] at this
  exact this

/-! ### The stage -/

/-- **The challenge stage, free pointer bs.** -/
theorem chalP (F : Env3) (hp hh fw mx : Nat) (C : VCode65 F hp hh fw mx) (SC : SubCalls65 F hp fw mx L12f.img170)
    (cdz : ∀ i, F.cdsize ≤ i → F.toEnv.cd i = 0) (bs : Nat) (hbs : bs < 3 * 2^30)
    (x4 x5 x6 : Nat) (R : List Nat) (mem : Nat → Nat) (ct : List Nat)
    (hctb : ∀ v ∈ ct, v < 256) (hctl : ct.length = 48)
    (hmem : ∀ a, (a < 96 ∨ bs + 16232 ≤ a) → mem a < 256)
    (h64 : wordAt mem 64 = bs + 25664) (h48 : wordAt mem (bs + 16232) = 48)
    (hct : readMem mem (bs + 16264) 48 = ct)
    (hstr : ∀ j, j < 136 → mem (bs + 18080 + j) = (shakeK ct).getD j 0)
    (y : Nat) (c : Poly)
    (hc : sampleEvm .l65 (signs (shake256 (ct.map UInt8.ofNat) (136 * y)))
      (draws (shake256 (ct.map UInt8.ofNat) (136 * y))) = some c) :
    ∃ (M' : Nat → Nat) (Bc : List Nat),
      Run F ⟨2417, 1 :: (bs + 18080) :: fw :: 128 :: (bs + 16232) :: 0 :: x4 :: x5 :: x6 :: hp :: R, mem, 136⟩
        (shakeK ct) ⟨2452, 1 :: x4 :: x5 :: x6 :: hp :: R, M', 3080⟩ Bc ∧
      FwdOut65 Bc (fun k => (transformE false c).getD k 0) ∧
      (∀ x, x < 3080 → M' (bs + 16232 + x) = Bc.getD x 0) ∧
      (∀ a, 96 ≤ a → a < bs + 16232 → M' a = mem a) ∧
      (wordAt M' 64 = bs + 25664 ∨ wordAt M' 64 = bs + 26464) ∧ (∀ a, a < 96 → M' a < 256) ∧
      (∀ a, bs + 16232 ≤ a → M' a < 256) := by
  have hl := MLDSA.KS.Host.shakeK_length ct
  have hb := MLDSA.KS.Host.shakeK_lt ct
  have hmem' : ∀ a, bs + 16232 ≤ a → mem a < 256 := fun a ha => hmem a (Or.inr ha)
  by_cases hno : (accepted 49 207 ((shakeK ct).drop 8)).length = 49
  · -- the first block supplies the draws
    obtain ⟨M7, ⟨hKl, _, hrec⟩, hlow, hb7, s⟩ := stage1P C hbs (x4 :: x5 :: x6 :: hp :: R) mem (shakeK ct) hl hb
      hmem' hstr hno
    have hcall := fwd_draw_call SC _ hKl _ _ hrec
    have s2 := run_call F 2451 2452 rfl F.toEnv.gas fw (bs + 18280) 128 (bs + 16232) 0xc08
      (x4 :: x5 :: x6 :: hp :: R) M7 136 (shakeK ct) (C.byte 2451 250 (by decide +kernel)) _ hcall
    have hs := tape_firstP ct hctb hctl y c hc hno
    have eC : drawC (fun i => (accepted 49 207 ((shakeK ct).drop 8)).getD i 0)
        (fun i => MLDSA.KS.Rec.sgnOf (shakeK ct) / 2 ^ i % 2) = c := by
      funext k
      have := draw_sample _ _ c hs k
      rw [MLDSA.KS.Rec.map_mod _ (fun v hv => hb v (List.mem_of_mem_drop hv))] at this
      exact this
    rw [eC] at s2
    have hBl := L12e.fwdOut_length (fun k => (transformE false c).getD k 0)
    rw [hBl] at s2
    refine ⟨writeMem M7 (bs + 16232) ((L12e.fwdOut fun k => (transformE false c).getD k 0).take 3080),
      L12e.fwdOut fun k => (transformE false c).getD k 0, ?_, fwdOut65_ntt c, ?_, ?_, ?_, ?_, ?_⟩
    · rw [← hl] at s ⊢
      exact run_trans s s2
    · intro x hx
      rw [wm_in _ _ _ _ (by omega) (by rw [List.length_take, hBl]; omega), show bs + 16232 + x - (bs + 16232) = x by omega,
        List.take_of_length_le (by rw [hBl]; exact Nat.le_refl _)]
    · intro a _ ha
      rw [wm_out _ _ _ _ (Or.inl ha), hlow a (by omega)]
    · left
      rw [← h64]
      exact Rec.wordAt_congr _ _ 64 (fun j hj => by rw [wm_out _ _ _ _ (Or.inl (by omega)), hlow _ (by omega)])
    · intro a ha
      rw [wm_out _ _ _ _ (Or.inl (by omega)), hlow a (by omega)]
      exact hmem a (Or.inl ha)
    · intro a ha
      exact wm_ltF _ _ _ (fun x hx => hb7 x hx) (fun v hv => (fwdOut65_ntt c).2.1 v (List.mem_of_mem_take hv)) a ha
  · -- the refill
    obtain ⟨M1, hlow1, hb1, s1⟩ := stage_pre65P C hbs cdz x4 x5 x6 hp R mem (shakeK ct) hl hmem' hstr hno
    obtain ⟨n, -, hs⟩ := tape_linkP ct hctb hctl y c hc
    obtain ⟨M2, rds2, buf2, s2, hb2, hpoly, hlow2, h64', hlo2⟩ := refillRunP hp hh fw mx F C SC cdz bs hbs
      (fw :: 0x800 :: (bs + 16232) :: 0xc08 :: x4 :: x5 :: x6 :: hp :: R) M1 136 (shakeK ct) ct n c
      (fun x hx => by
        rcases hx with hx | hx
        · rw [hlow1 x (by omega)]; exact hmem x (Or.inl hx)
        · exact hb1 x hx)
      (by rw [Rec.wordAt_congr _ _ 64 (fun j hj => hlow1 _ (by omega))]; exact h64)
      (by rw [Rec.wordAt_congr _ _ (bs + 16232) (fun j hj => hlow1 _ (by omega))]; exact h48)
      (by rw [MLDSA.KS.Q.rm_ext _ mem (bs + 16264) (bs + 16264) 48 (fun j hj => hlow1 _ (by omega))]; exact hct)
      hs
    have s3 := post65P C hbs SC (x4 :: x5 :: x6 :: hp :: R) M2 rds2 buf2 hb2 c (fun k _ => sample_lt65 _ _ c hs k) hpoly
    refine ⟨writeMem M2 (bs + 16232) (L12e.fwdOut fun k => (transformE false c).getD k 0),
      L12e.fwdOut fun k => (transformE false c).getD k 0, ?_, fwdOut65_ntt c, ?_, ?_, ?_, ?_, ?_⟩
    · rw [← hl] at s1 ⊢
      exact run_trans s1 (run_trans s2 s3)
    · intro x hx
      have hBl := L12e.fwdOut_length (fun k => (transformE false c).getD k 0)
      rw [wm_in _ _ _ _ (by omega) (by rw [hBl]; omega), show bs + 16232 + x - (bs + 16232) = x by omega]
    · intro a h1 h2
      rw [wm_out _ _ _ _ (Or.inl h2), hlow2 a h1 h2, hlow1 a (by omega)]
    · right
      rw [← h64']
      exact Rec.wordAt_congr _ _ 64 (fun j hj => by rw [wm_out _ _ _ _ (Or.inl (by omega))])
    · intro a ha
      rw [wm_out _ _ _ _ (Or.inl (by omega))]
      exact hlo2 a ha
    · intro a ha
      exact wm_ltF _ _ _ (fun x hx => hb2 x hx) (fun v hv => (fwdOut65_ntt c).2.1 v hv) a ha

end L20c

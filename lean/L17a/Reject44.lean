/- SPDX-License-Identifier: MIT
   L17a: the reject paths of `verify(bytes,bytes32,bytes)` of the generic ML-DSA-44 verifier (ZKNOX_dilithium),
   on the calldata `verifyInput blob digest sig` that the wire front end writes, from pc 0 to the end
   (the ML-DSA-44 instance of L12/Reject65.lean, whose level-free calldata lemmas are reused):
   * a signature whose length is not 2420 bytes: RETURN of the word 0xffffffff‖0^28 (`walletCode false`);
   * a 2420-byte signature and a key whose `shape` is false: REVERT (BadPubKeyBlob()).
   These are the answers of nist-lean's `walletCall .l44` on such inputs, after `replyOut`. -/
import L17a.Paths44
import L12.Reject65
set_option autoImplicit false

namespace L17a
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire MLDSA.KS.Q
open L12 (cdword_mid vi_sel vi_c4 vi_c68 vi_c100 vi_cS vi_length wslt_lt wor_eq_zero wxor_eq_zero ret_word vi_word)

/-- A frame of the generic ML-DSA-44 verifier (deployed with helper `hp`, selected hash `hh`, kernels `fw`, `mx`)
    called with input `I`, no value, while the helper's code hash is the selected one. -/
structure Frame44 (F : Env3) (hp hh fw mx : Nat) (I : List Nat) : Prop where
  code : VCode44 F hp hh fw mx
  cd : F.toEnv.cd = cdOfL I
  size : F.cdsize = I.length
  value : F.callvalue = 0
  hash : F.codehash hp = hh

/-- **From pc 0 to the signature length test (722)**, on `verifyInput blob digest sig`. -/
theorem abi44 (F : Env3) (hp hh fw mx : Nat) (blob dig sig : List Nat) (Fr : Frame44 F hp hh fw mx (verifyInput blob dig sig))
    (hd : dig.length = 32) (hb : blob.length < 2^32) (hs : sig.length < 2^32)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run F ⟨0, S, mem, rds⟩ buf ⟨722, sig.length :: (164 + blob.length) :: 0x974 :: blob.length :: 132 :: 0x24ad318 :: S,
      mstore mem 64 128, rds⟩ buf := by
  have c0 : wshr 224 (cdword F.toEnv.cd 0) = 0x24ad318 := by rw [Fr.cd]; exact cd_sel _ (vi_sel blob dig sig)
  have c4 : cdword F.toEnv.cd 4 = 96 := by rw [Fr.cd]; exact vi_c4 blob dig sig
  have c68 : cdword F.toEnv.cd 68 = 128 + blob.length := by rw [Fr.cd]; exact vi_c68 blob dig sig hd hb
  have c100 : cdword F.toEnv.cd 100 = blob.length := by rw [Fr.cd]; exact vi_c100 blob dig sig hd hb
  have cS : cdword F.toEnv.cd (132 + blob.length) = sig.length := by rw [Fr.cd]; exact vi_cS blob dig sig hd hs
  have csz : F.cdsize = 164 + blob.length + ceil32 sig.length := by rw [Fr.size]; exact vi_length blob dig sig hd
  have hcs := ceil32_le sig.length
  have w100 : wadd 4 96 = 100 := by decide +kernel
  have w132 : wadd 4 (128 + blob.length) = 132 + blob.length := by rw [wadd_of_lt 4 (128 + blob.length) (by omega)]; omega
  have s0 := gAbi F hp hh fw mx Fr.code S mem rds buf
    (by rw [csz]; (repeat' split) <;> omega) (by rw [c0]; decide) Fr.value
    (by rw [csz, wadd_neg (164 + blob.length + ceil32 sig.length) 4 _ (by decide) (by omega) (by omega),
      wslt_lt (164 + blob.length + ceil32 sig.length - 4) 96 (by omega) (by decide)]; (repeat' split) <;> omega)
    (by rw [c4]; decide)
    (by rw [c4, w100, show wadd 100 31 = 131 by decide +kernel, csz,
      wslt_lt 131 (164 + blob.length + ceil32 sig.length) (by decide) (by omega)]; (repeat' split) <;> omega)
    (by rw [c4, w100, c100]; (repeat' split) <;> omega)
    (by rw [c4, w100, c100, csz, wadd_of_lt 100 blob.length (by omega), wadd_of_lt (100 + blob.length) 32 (by omega)];
        (repeat' split) <;> omega)
    (by rw [c68]; (repeat' split) <;> omega)
    (by rw [c68, w132, wadd_of_lt (132 + blob.length) 31 (by omega), csz,
      wslt_lt (132 + blob.length + 31) (164 + blob.length + ceil32 sig.length) (by omega) (by omega)];
        (repeat' split) <;> omega)
    (by rw [c68, w132, cS]; (repeat' split) <;> omega)
    (by rw [c68, w132, cS, csz, wadd_of_lt (132 + blob.length) sig.length (by omega),
      wadd_of_lt (132 + blob.length + sig.length) 32 (by omega)]; (repeat' split) <;> omega)
  rw [c4, w100, c100, c68, w132, cS, c0, show wadd 100 32 = 132 by decide +kernel,
    wadd_of_lt (132 + blob.length) 32 (by omega), show 132 + blob.length + 32 = 164 + blob.length by omega] at s0
  exact s0

/-! ### The three reject paths -/

/-- **A signature whose length is not 2420 bytes**: the frame returns the word 0xffffffff‖0^28. -/
theorem sig44 (F : Env3) (hp hh fw mx : Nat) (blob dig sig : List Nat) (Fr : Frame44 F hp hh fw mx (verifyInput blob dig sig))
    (hd : dig.length = 32) (hb : blob.length < 2^32) (hs : sig.length < 2^32) (hsig : sig.length ≠ 2420)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    RunEnd F ⟨0, S, mem, rds⟩ buf (.ret (wbytes (0xffffffff * 2^224))) := by
  have r := run_end (abi44 F hp hh fw mx blob dig sig Fr hd hb hs S mem rds buf)
    (gSig F hp hh fw mx Fr.code _ _ _ _ _ _ _ _ _
      (fun h => hsig ((wxor_eq_zero _ _).1 h).symm))
  rw [ret_word] at r
  exact r

theorem wsub_ne44 (b : Nat) (hb : b < 2^32) (h : b ≠ 21216) : wsub 0x52e0 b ≠ 0 := by
  unfold wsub W
  rw [Nat.mod_eq_of_lt (show b < 2^256 by omega)]
  omega

theorem wsub_eq44 (b : Nat) (h : b = 21216) : wsub 0x52e0 b = 0 := by subst h; decide

/-- **A 2420-byte signature and a key of length ≠ 21216**: the frame reverts. -/
theorem len44 (F : Env3) (hp hh fw mx : Nat) (blob dig sig : List Nat) (Fr : Frame44 F hp hh fw mx (verifyInput blob dig sig))
    (hd : dig.length = 32) (hb : blob.length < 2^32) (hsig : sig.length = 2420) (hlen : blob.length ≠ 21216)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    ∃ out, RunEnd F ⟨0, S, mem, rds⟩ buf (.rev out) := by
  have r := run_trans (abi44 F hp hh fw mx blob dig sig Fr hd hb (by omega) S mem rds buf)
    (gGo F hp hh fw mx Fr.code _ _ _ _ _ _ _ _ _ (by rw [hsig]; decide))
  exact ⟨_, run_end r (gLen F hp hh fw mx Fr.code _ _ _ _ _ _ _ _ _ _
    (by rw [Fr.hash]; exact (wxor_eq_zero _ _).2 rfl) (wsub_ne44 _ hb hlen))⟩

/-- **A 2420-byte signature and a 21216-byte key whose `shape` is false**: the frame reverts. -/
theorem hdr44 (F : Env3) (hp hh fw mx : Nat) (B : List UInt8) (dig sig : List Nat)
    (Fr : Frame44 F hp hh fw mx (verifyInput (B.map UInt8.toNat) dig sig))
    (hd : dig.length = 32) (hsig : sig.length = 2420) (hlen : B.length = 21216) (hsh : shape .l44 B = false)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    ∃ out, RunEnd F ⟨0, S, mem, rds⟩ buf (.rev out) := by
  have hbl : (B.map UInt8.toNat).length = 21216 := by rw [List.length_map, hlen]
  have r := run_trans (abi44 F hp hh fw mx _ dig sig Fr hd (by omega) (by omega) S mem rds buf)
    (gGo F hp hh fw mx Fr.code _ _ _ _ _ _ _ _ _ (by rw [hsig]; decide))
  rw [hbl] at r
  have r2 := run_trans r (gVal F hp hh fw mx Fr.code _ _ _ _ _ _ _ _ _ _
    (by rw [Fr.hash]; exact (wxor_eq_zero _ _).2 rfl) (wsub_eq44 _ rfl))
  refine ⟨_, run_end r2 (gHdr F hp hh fw mx Fr.code _ _ _ _ _ _ _ _ _ (by decide) ?_)⟩
  intro h0
  simp only [wor_eq_zero, wxor_eq_zero] at h0
  have hw : ∀ k, k + 32 ≤ 21216 → cdword F.toEnv.cd (132 + k) = blobWord B k := by
    intro k hk; rw [Fr.cd]; exact vi_word dig sig hd B k (by omega)
  have hall : ∀ i, i < 20 → blobWord B (1056 * i) = 32 := by
    intro i hi
    rw [← hw (1056 * i) (by omega)]
    have : i = 0 ∨ i = 1 ∨ i = 2 ∨ i = 3 ∨ i = 4 ∨ i = 5 ∨ i = 6 ∨ i = 7 ∨ i = 8 ∨ i = 9 ∨ i = 10 ∨ i = 11 ∨ i = 12 ∨ i = 13 ∨ i = 14 ∨ i = 15 ∨ i = 16 ∨ i = 17 ∨ i = 18 ∨ i = 19 := by omega
    rcases this with rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl <;> simp only [Nat.reduceMul, Nat.reduceAdd] <;> simp only [h0]
  have htr : blobWord B (1056 * 20) = 64 := by
    rw [← hw (1056 * 20) (by omega)]; simp only [Nat.reduceMul, Nat.reduceAdd]; simp only [h0]
  have : shape .l44 B = true := by
    unfold shape
    simp only [Bool.and_eq_true, decide_eq_true_eq, List.all_eq_true, List.mem_range]
    exact ⟨⟨by rw [hlen]; rfl, fun i hi => hall i hi⟩, htr⟩
  rw [this] at hsh
  exact Bool.noConfusion hsh

end L17a

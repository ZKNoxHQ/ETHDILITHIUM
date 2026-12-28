/- SPDX-License-Identifier: MIT
   L17b: the reject paths of `verify(bytes,bytes32,bytes)` of the generic ML-DSA-87 verifier, on the calldata
   `verifyInput blob digest sig` that the wire front end writes, from pc 0 to the end (port of L12/Reject65.lean;
   the calldata lemmas `vi_*` of L12 are level-independent and reused):
   * a signature whose length is not 4627 bytes: RETURN of the word 0xffffffff‖0^28 (`walletCode false`);
   * a 4627-byte signature and a key of length ≠ 67680: REVERT (BadPubKeyBlob());
   * a 4627-byte signature and a key whose `shape` (MLDSA/Public.lean) is false: REVERT. -/
import L17b.Paths87
import L12.Reject65
set_option autoImplicit false

namespace L17b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire MLDSA.KS.Q
open L12 (vi_sel vi_c4 vi_c68 vi_c100 vi_cS vi_length vi_word wslt_lt ret_word wor_eq_zero wxor_eq_zero)

/-- A frame of the generic ML-DSA-87 verifier (deployed with helper `hp`, selected hash `hh`, kernels `fw`, `mx`)
    called with input `I`, no value, while the helper's code hash is the selected one. -/
structure Frame87 (F : Env3) (hp hh fw mx : Nat) (I : List Nat) : Prop where
  code : VCode87 F hp hh fw mx
  cd : F.toEnv.cd = cdOfL I
  size : F.cdsize = I.length
  value : F.callvalue = 0
  hash : F.codehash hp = hh

/-- **From pc 0 to the signature length test (725)**, on `verifyInput blob digest sig`. -/
theorem abi87 (F : Env3) (hp hh fw mx : Nat) (blob dig sig : List Nat) (Fr : Frame87 F hp hh fw mx (verifyInput blob dig sig))
    (hd : dig.length = 32) (hb : blob.length < 2^32) (hs : sig.length < 2^32)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run F ⟨0, S, mem, rds⟩ buf ⟨725, sig.length :: (164 + blob.length) :: 0x1213 :: blob.length :: 132 :: 0x24ad318 :: S,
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

/-- **A signature whose length is not 4627 bytes**: the frame returns the word 0xffffffff‖0^28. -/
theorem sig87 (F : Env3) (hp hh fw mx : Nat) (blob dig sig : List Nat) (Fr : Frame87 F hp hh fw mx (verifyInput blob dig sig))
    (hd : dig.length = 32) (hb : blob.length < 2^32) (hs : sig.length < 2^32) (hsig : sig.length ≠ 4627)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    RunEnd F ⟨0, S, mem, rds⟩ buf (.ret (wbytes (0xffffffff * 2^224))) := by
  have r := run_end (abi87 F hp hh fw mx blob dig sig Fr hd hb hs S mem rds buf)
    (gSig F hp hh fw mx Fr.code _ _ _ _ _ _ _ _ _
      (fun h => hsig ((wxor_eq_zero _ _).1 h).symm))
  rw [ret_word] at r
  exact r

theorem wsub87_ne (b : Nat) (hb : b < 2^32) (h : b ≠ 67680) : wsub 0x10860 b ≠ 0 := by
  unfold wsub W
  rw [Nat.mod_eq_of_lt (show b < 2^256 by omega)]
  omega

theorem wsub87_eq (b : Nat) (h : b = 67680) : wsub 0x10860 b = 0 := by subst h; decide

/-- **A 4627-byte signature and a key of length ≠ 67680**: the frame reverts. -/
theorem len87 (F : Env3) (hp hh fw mx : Nat) (blob dig sig : List Nat) (Fr : Frame87 F hp hh fw mx (verifyInput blob dig sig))
    (hd : dig.length = 32) (hb : blob.length < 2^32) (hsig : sig.length = 4627) (hlen : blob.length ≠ 67680)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    ∃ out, RunEnd F ⟨0, S, mem, rds⟩ buf (.rev out) := by
  have r := run_trans (abi87 F hp hh fw mx blob dig sig Fr hd hb (by omega) S mem rds buf)
    (gGo F hp hh fw mx Fr.code _ _ _ _ _ _ _ _ _ (by rw [hsig]; decide))
  exact ⟨_, run_end r (gLen F hp hh fw mx Fr.code _ _ _ _ _ _ _ _ _ _
    (by rw [Fr.hash]; exact (wxor_eq_zero _ _).2 rfl) (wsub87_ne _ hb hlen))⟩

set_option maxRecDepth 200000 in
/-- **A 4627-byte signature and a 67680-byte key whose `shape` is false**: the frame reverts. -/
theorem hdr87 (F : Env3) (hp hh fw mx : Nat) (B : List UInt8) (dig sig : List Nat)
    (Fr : Frame87 F hp hh fw mx (verifyInput (B.map UInt8.toNat) dig sig))
    (hd : dig.length = 32) (hsig : sig.length = 4627) (hlen : B.length = 67680) (hsh : shape .l87 B = false)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    ∃ out, RunEnd F ⟨0, S, mem, rds⟩ buf (.rev out) := by
  have hbl : (B.map UInt8.toNat).length = 67680 := by rw [List.length_map, hlen]
  have r := run_trans (abi87 F hp hh fw mx _ dig sig Fr hd (by omega) (by omega) S mem rds buf)
    (gGo F hp hh fw mx Fr.code _ _ _ _ _ _ _ _ _ (by rw [hsig]; decide))
  rw [hbl] at r
  have r2 := run_trans r (gVal F hp hh fw mx Fr.code _ _ _ _ _ _ _ _ _ _
    (by rw [Fr.hash]; exact (wxor_eq_zero _ _).2 rfl))
  rw [wsub87_eq 67680 rfl] at r2
  refine ⟨_, run_end r2 (gHdr F hp hh fw mx Fr.code _ _ _ _ _ _ _ _ _ _ rfl (by decide) ?_)⟩
  intro h0
  simp only [wor_eq_zero, wxor_eq_zero] at h0
  have hw : ∀ k, k + 32 ≤ 67680 → cdword F.toEnv.cd (132 + k) = blobWord B k := by
    intro k hk; rw [Fr.cd]; exact vi_word dig sig hd B k (by omega)
  have hall : ∀ i, i < 64 → blobWord B (1056 * i) = 32 := by
    intro i hi
    rw [← hw (1056 * i) (by omega)]
    have : i = 0 ∨ i = 1 ∨ i = 2 ∨ i = 3 ∨ i = 4 ∨ i = 5 ∨ i = 6 ∨ i = 7 ∨ i = 8 ∨ i = 9 ∨ i = 10 ∨ i = 11 ∨ i = 12 ∨ i = 13 ∨ i = 14 ∨ i = 15 ∨ i = 16 ∨ i = 17 ∨ i = 18 ∨ i = 19 ∨ i = 20 ∨ i = 21 ∨ i = 22 ∨ i = 23 ∨ i = 24 ∨ i = 25 ∨ i = 26 ∨ i = 27 ∨ i = 28 ∨ i = 29 ∨ i = 30 ∨ i = 31 ∨ i = 32 ∨ i = 33 ∨ i = 34 ∨ i = 35 ∨ i = 36 ∨ i = 37 ∨ i = 38 ∨ i = 39 ∨ i = 40 ∨ i = 41 ∨ i = 42 ∨ i = 43 ∨ i = 44 ∨ i = 45 ∨ i = 46 ∨ i = 47 ∨ i = 48 ∨ i = 49 ∨ i = 50 ∨ i = 51 ∨ i = 52 ∨ i = 53 ∨ i = 54 ∨ i = 55 ∨ i = 56 ∨ i = 57 ∨ i = 58 ∨ i = 59 ∨ i = 60 ∨ i = 61 ∨ i = 62 ∨ i = 63 := by omega
    rcases this with rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl <;> simp only [Nat.reduceMul, Nat.reduceAdd] <;> simp only [h0]
  have htr : blobWord B (1056 * 64) = 64 := by
    rw [← hw (1056 * 64) (by omega)]; simp only [Nat.reduceMul, Nat.reduceAdd]; simp only [h0]
  have : shape .l87 B = true := by
    unfold shape
    simp only [Bool.and_eq_true, decide_eq_true_eq, List.all_eq_true, List.mem_range]
    exact ⟨⟨by rw [hlen]; rfl, fun i hi => hall i hi⟩, htr⟩
  rw [this] at hsh
  exact Bool.noConfusion hsh

end L17b

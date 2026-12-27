/- SPDX-License-Identifier: MIT
   L12: the reject paths of `verify(bytes,bytes32,bytes)` of the generic ML-DSA-65 verifier, on the calldata
   `verifyInput blob digest sig` that the wire front end writes (Wire/VBase.lean), from pc 0 to the end:
   * a signature whose length is not 3309 bytes: RETURN of the word 0xffffffff‖0^28 (`walletCode false`);
   * a 3309-byte signature and a key whose `shape` (MLDSA/Public.lean) is false: REVERT (BadPubKeyBlob()).
   These are the answers of nist-lean's `walletCall .l65` on such inputs, after `replyOut`. -/
import L12.Paths65
import MLDSA.KS.Wire.VBase
import MLDSA.KS.Wire.Explicit
import MLDSA.KS.Wire.Verify44
import MLDSA.KS.Q.Tail
import L9.Verifier
set_option autoImplicit false

namespace L12
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire MLDSA.KS.Q

theorem getD_app_r (P R : List Nat) (i : Nat) : (P ++ R).getD (P.length + i) 0 = R.getD i 0 := by
  simp only [List.getD_eq_getElem?_getD, List.getElem?_append_right (Nat.le_add_right _ _), Nat.add_sub_cancel_left]

theorem getD_app_l (P R : List Nat) (i : Nat) (h : i < P.length) : (P ++ R).getD i 0 = P.getD i 0 := by
  simp only [List.getD_eq_getElem?_getD, List.getElem?_append_left h]

/-! ### The calldata `verifyInput` -/

theorem cdOfL_toNat (L : List Nat) (x : Nat) : (cdOfL L x).toNat = L.getD x 0 % 256 := rfl

/-- A word of the calldata in the middle of a list. -/
theorem cdword_mid (P R : List Nat) (w : Nat) (hw : w < 2^256) :
    cdword (cdOfL (P ++ (wbytes w ++ R))) P.length = w := by
  apply cdword_of _ _ _ hw
  intro i hi
  rw [cdOfL_toNat, getD_app_r, getD_app_l _ _ _ (by rw [wbytes_length]; exact hi)]
  have : ∀ v ∈ wbytes w, v < 256 := L9.wbytes_lt w
  rw [List.getD_eq_getElem?_getD, List.getElem?_eq_getElem (by rw [wbytes_length]; exact hi)]
  simp only [Option.getD_some]
  exact Nat.mod_eq_of_lt (this _ (List.getElem_mem _))

theorem bytes_lt (l : List UInt8) : ∀ v ∈ l.map UInt8.toNat, v < 256 := by
  intro v hv
  obtain ⟨b, _, rfl⟩ := List.mem_map.1 hv
  exact b.toNat_lt

/-- A byte of the calldata in the middle of a list of bytes. -/
theorem cd_mid (P R : List Nat) (B : List UInt8) (i : Nat) (hi : i < B.length) :
    (cdOfL (P ++ (B.map UInt8.toNat ++ R)) (P.length + i)).toNat = (B.getD i 0).toNat := by
  rw [cdOfL_toNat, getD_app_r, getD_app_l _ _ _ (by rw [List.length_map]; exact hi)]
  rw [List.getD_eq_getElem?_getD, List.getElem?_eq_getElem (by rw [List.length_map]; exact hi),
    List.getD_eq_getElem?_getD, List.getElem?_eq_getElem hi]
  simp only [Option.getD_some, List.getElem_map]
  exact Nat.mod_eq_of_lt (UInt8.toNat_lt _)

section
variable (blob dig sig : List Nat)

def pre4 : List Nat := [0x02, 0x4a, 0xd3, 0x18]

theorem vi_eq : verifyInput blob dig sig = pre4 ++ (wbytes 96 ++ (dig ++ (wbytes (128 + blob.length) ++
    (wbytes blob.length ++ (blob ++ (wbytes sig.length ++ (sig ++ List.replicate (ceil32 sig.length - sig.length) 0))))))) := rfl

theorem vi_length (hd : dig.length = 32) :
    (verifyInput blob dig sig).length = 164 + blob.length + ceil32 sig.length := by
  have := (ceil32_le sig.length).1
  simp only [vi_eq, pre4, List.length_append, List.length_cons, List.length_nil, wbytes_length, List.length_replicate, hd]
  omega

theorem vi_sel : ∀ i, i < 4 → (cdOfL (verifyInput blob dig sig) i).toNat = ([0x02, 0x4a, 0xd3, 0x18] : List Nat).getD i 0 := by
  intro i hi
  rw [cdOfL_toNat, vi_eq, getD_app_l _ _ _ (by simpa [pre4] using hi)]
  have : ∀ j, j < 4 → pre4.getD j 0 < 256 := by decide
  exact Nat.mod_eq_of_lt (this i hi)

theorem vi_c4 : cdword (cdOfL (verifyInput blob dig sig)) 4 = 96 := by
  rw [vi_eq]; exact cdword_mid pre4 _ 96 (by decide)

theorem vi_c68 (hd : dig.length = 32) (hb : blob.length < 2^32) :
    cdword (cdOfL (verifyInput blob dig sig)) 68 = 128 + blob.length := by
  rw [vi_eq]
  have := cdword_mid (pre4 ++ (wbytes 96 ++ dig)) (wbytes blob.length ++ (blob ++ (wbytes sig.length ++
    (sig ++ List.replicate (ceil32 sig.length - sig.length) 0)))) (128 + blob.length) (by omega)
  simp only [List.append_assoc, List.length_append, pre4, wbytes_length, hd, List.length_cons, List.length_nil] at this
  exact this

theorem vi_c100 (hd : dig.length = 32) (hb : blob.length < 2^32) :
    cdword (cdOfL (verifyInput blob dig sig)) 100 = blob.length := by
  rw [vi_eq]
  have := cdword_mid (pre4 ++ (wbytes 96 ++ (dig ++ wbytes (128 + blob.length)))) (blob ++ (wbytes sig.length ++
    (sig ++ List.replicate (ceil32 sig.length - sig.length) 0))) blob.length (by omega)
  simp only [List.append_assoc, List.length_append, pre4, wbytes_length, hd, List.length_cons, List.length_nil] at this
  exact this

theorem vi_cS (hd : dig.length = 32) (hs : sig.length < 2^32) :
    cdword (cdOfL (verifyInput blob dig sig)) (132 + blob.length) = sig.length := by
  rw [vi_eq]
  have e : (pre4 ++ (wbytes 96 ++ (dig ++ (wbytes (128 + blob.length) ++ (wbytes blob.length ++ blob))))).length =
      132 + blob.length := by
    simp only [List.length_append, pre4, wbytes_length, hd, List.length_cons, List.length_nil]; omega
  have := cdword_mid (pre4 ++ (wbytes 96 ++ (dig ++ (wbytes (128 + blob.length) ++ (wbytes blob.length ++ blob)))))
    (sig ++ List.replicate (ceil32 sig.length - sig.length) 0) sig.length (by omega)
  rw [e] at this
  simpa only [List.append_assoc] using this

/-- A byte of the key in the calldata. -/
theorem vi_blob (hd : dig.length = 32) (B : List UInt8) (hB : blob = B.map UInt8.toNat) (i : Nat) (hi : i < B.length) :
    (cdOfL (verifyInput blob dig sig) (132 + i)).toNat = (B.getD i 0).toNat := by
  rw [vi_eq, hB]
  have e : (pre4 ++ (wbytes 96 ++ (dig ++ (wbytes (128 + (B.map UInt8.toNat).length) ++
      wbytes (B.map UInt8.toNat).length)))).length = 132 := by
    simp only [List.length_append, pre4, wbytes_length, hd, List.length_cons, List.length_nil]
  have := cd_mid (pre4 ++ (wbytes 96 ++ (dig ++ (wbytes (128 + (B.map UInt8.toNat).length) ++
    wbytes (B.map UInt8.toNat).length)))) (wbytes sig.length ++ (sig ++ List.replicate (ceil32 sig.length - sig.length) 0)) B i hi
  rw [e] at this
  simpa only [List.append_assoc] using this

end

/-! ### The frame -/

/-- A frame of the generic ML-DSA-65 verifier (deployed with helper `hp`, selected hash `hh`, kernels `fw`, `mx`)
    called with input `I`, no value, while the helper's code hash is the selected one. -/
structure Frame65 (F : Env3) (hp hh fw mx : Nat) (I : List Nat) : Prop where
  code : VCode65 F hp hh fw mx
  cd : F.toEnv.cd = cdOfL I
  size : F.cdsize = I.length
  value : F.callvalue = 0
  hash : F.codehash hp = hh

theorem wslt_lt (a b : Nat) (ha : a < 2^255) (hb : b < 2^255) : wslt a b = if a < b then 1 else 0 :=
  wslt_small' a b ha hb

/-- **From pc 0 to the signature length test (722)**, on `verifyInput blob digest sig`. -/
theorem abi65 (F : Env3) (hp hh fw mx : Nat) (blob dig sig : List Nat) (Fr : Frame65 F hp hh fw mx (verifyInput blob dig sig))
    (hd : dig.length = 32) (hb : blob.length < 2^32) (hs : sig.length < 2^32)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run F ⟨0, S, mem, rds⟩ buf ⟨722, sig.length :: (164 + blob.length) :: 0xced :: blob.length :: 132 :: 0x24ad318 :: S,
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

theorem wor_eq_zero (a b : Nat) : wor a b = 0 ↔ a = 0 ∧ b = 0 := by
  unfold wor
  constructor
  · intro h
    constructor <;> apply Nat.eq_of_testBit_eq <;> intro i <;>
      have := congrArg (fun x => x.testBit i) h <;> simp only [Nat.testBit_or, Nat.zero_testBit, Bool.or_eq_false_iff] at this <;>
      simp [this]
  · rintro ⟨rfl, rfl⟩; rfl

theorem wxor_eq_zero (a b : Nat) : wxor a b = 0 ↔ a = b := by
  unfold wxor
  constructor
  · exact xor_eq_zero' a b
  · rintro rfl; exact Nat.xor_self a

theorem ret_word (mem : Nat → Nat) :
    readMem (mstore (mstore (mstore mem 64 128) 0 0xffffffff) 32 0) 28 32 = wbytes (0xffffffff * 2^224) := by
  have e : readMem (mstore (mstore (mstore mem 64 128) 0 0xffffffff) 32 0) 28 32 =
      readMem (mstore (mstore (mstore (fun _ => 0) 64 128) 0 0xffffffff) 32 0) 28 32 := by
    unfold readMem
    apply List.map_congr_left
    intro i hi
    have hi' := List.mem_range.1 hi
    unfold mstore
    by_cases h : 28 + i < 32
    · rw [if_neg (by omega), if_pos (by omega), if_neg (by omega), if_pos (by omega)]
    · rw [if_pos (by omega), if_pos (by omega)]
  rw [e]
  decide

/-- **A signature whose length is not 3309 bytes**: the frame returns the word 0xffffffff‖0^28. -/
theorem sig65 (F : Env3) (hp hh fw mx : Nat) (blob dig sig : List Nat) (Fr : Frame65 F hp hh fw mx (verifyInput blob dig sig))
    (hd : dig.length = 32) (hb : blob.length < 2^32) (hs : sig.length < 2^32) (hsig : sig.length ≠ 3309)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    RunEnd F ⟨0, S, mem, rds⟩ buf (.ret (wbytes (0xffffffff * 2^224))) := by
  have r := run_end (abi65 F hp hh fw mx blob dig sig Fr hd hb hs S mem rds buf)
    (gSig F hp hh fw mx Fr.code _ _ _ _ _ _ _ _ _
      (fun h => hsig ((wxor_eq_zero _ _).1 h).symm))
  rw [ret_word] at r
  exact r

theorem wsub_ne (b : Nat) (hb : b < 2^32) (h : b ≠ 38112) : wsub 0x94e0 b ≠ 0 := by
  unfold wsub W
  rw [Nat.mod_eq_of_lt (show b < 2^256 by omega)]
  omega

theorem wsub_eq (b : Nat) (h : b = 38112) : wsub 0x94e0 b = 0 := by subst h; decide

/-- **A 3309-byte signature and a key of length ≠ 38112**: the frame reverts. -/
theorem len65 (F : Env3) (hp hh fw mx : Nat) (blob dig sig : List Nat) (Fr : Frame65 F hp hh fw mx (verifyInput blob dig sig))
    (hd : dig.length = 32) (hb : blob.length < 2^32) (hsig : sig.length = 3309) (hlen : blob.length ≠ 38112)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    ∃ out, RunEnd F ⟨0, S, mem, rds⟩ buf (.rev out) := by
  have r := run_trans (abi65 F hp hh fw mx blob dig sig Fr hd hb (by omega) S mem rds buf)
    (gGo F hp hh fw mx Fr.code _ _ _ _ _ _ _ _ _ (by rw [hsig]; decide))
  exact ⟨_, run_end r (gLen F hp hh fw mx Fr.code _ _ _ _ _ _ _ _ _ _
    (by rw [Fr.hash]; exact (wxor_eq_zero _ _).2 rfl) (wsub_ne _ hb hlen))⟩

/-- A header word of the key is a word of the calldata. -/
theorem vi_word (dig sig : List Nat) (hd : dig.length = 32) (B : List UInt8) (k : Nat) (hk : k + 32 ≤ B.length) :
    cdword (cdOfL (verifyInput (B.map UInt8.toNat) dig sig)) (132 + k) = blobWord B k := by
  unfold blobWord
  have e : (B.drop k).take 32 = (List.range 32).map fun i => cdOfL (verifyInput (B.map UInt8.toNat) dig sig) (132 + k + i) := by
    apply List.ext_getElem
    · simp only [List.length_take, List.length_drop, List.length_map, List.length_range]; omega
    · intro i h1 h2
      simp only [List.getElem_take, List.getElem_drop, List.getElem_map, List.getElem_range]
      apply UInt8.toNat_inj.mp
      have hi : i < 32 := by simpa using h2
      rw [show 132 + k + i = 132 + (k + i) by omega,
        vi_blob (B.map UInt8.toNat) dig sig hd B rfl (k + i) (by omega)]
      simp only [List.getD_eq_getElem?_getD, List.getElem?_eq_getElem (show k + i < B.length by omega), Option.getD_some]
  rw [e, big_bytes, cdword_eq]

/-- **A 3309-byte signature and a 38112-byte key whose `shape` is false**: the frame reverts. -/
theorem hdr65 (F : Env3) (hp hh fw mx : Nat) (B : List UInt8) (dig sig : List Nat)
    (Fr : Frame65 F hp hh fw mx (verifyInput (B.map UInt8.toNat) dig sig))
    (hd : dig.length = 32) (hsig : sig.length = 3309) (hlen : B.length = 38112) (hsh : shape .l65 B = false)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    ∃ out, RunEnd F ⟨0, S, mem, rds⟩ buf (.rev out) := by
  have hbl : (B.map UInt8.toNat).length = 38112 := by rw [List.length_map, hlen]
  have r := run_trans (abi65 F hp hh fw mx _ dig sig Fr hd (by omega) (by omega) S mem rds buf)
    (gGo F hp hh fw mx Fr.code _ _ _ _ _ _ _ _ _ (by rw [hsig]; decide))
  rw [hbl] at r
  have r2 := run_trans r (gVal F hp hh fw mx Fr.code _ _ _ _ _ _ _ _ _ _
    (by rw [Fr.hash]; exact (wxor_eq_zero _ _).2 rfl) (wsub_eq _ rfl))
  refine ⟨_, run_end r2 (gHdr F hp hh fw mx Fr.code _ _ _ _ _ _ _ _ _ (by decide) ?_)⟩
  intro h0
  simp only [wor_eq_zero, wxor_eq_zero] at h0
  have hw : ∀ k, k + 32 ≤ 38112 → cdword F.toEnv.cd (132 + k) = blobWord B k := by
    intro k hk; rw [Fr.cd]; exact vi_word dig sig hd B k (by omega)
  have hall : ∀ i, i < 36 → blobWord B (1056 * i) = 32 := by
    intro i hi
    rw [← hw (1056 * i) (by omega)]
    have : i = 0 ∨ i = 1 ∨ i = 2 ∨ i = 3 ∨ i = 4 ∨ i = 5 ∨ i = 6 ∨ i = 7 ∨ i = 8 ∨ i = 9 ∨ i = 10 ∨ i = 11 ∨ i = 12 ∨ i = 13 ∨ i = 14 ∨ i = 15 ∨ i = 16 ∨ i = 17 ∨ i = 18 ∨ i = 19 ∨ i = 20 ∨ i = 21 ∨ i = 22 ∨ i = 23 ∨ i = 24 ∨ i = 25 ∨ i = 26 ∨ i = 27 ∨ i = 28 ∨ i = 29 ∨ i = 30 ∨ i = 31 ∨ i = 32 ∨ i = 33 ∨ i = 34 ∨ i = 35 := by omega
    rcases this with rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl <;> simp only [Nat.reduceMul, Nat.reduceAdd] <;> simp only [h0]
  have htr : blobWord B (1056 * 36) = 64 := by
    rw [← hw (1056 * 36) (by omega)]; simp only [Nat.reduceMul, Nat.reduceAdd]; simp only [h0]
  have : shape .l65 B = true := by
    unfold shape
    simp only [Bool.and_eq_true, decide_eq_true_eq, List.all_eq_true, List.mem_range]
    exact ⟨⟨by rw [hlen]; rfl, fun i hi => hall i hi⟩, htr⟩
  rw [this] at hsh
  exact Bool.noConfusion hsh

end L12

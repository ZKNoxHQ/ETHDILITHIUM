/- SPDX-License-Identifier: MIT
   L21c: the final hash of `verifyInternal` on the bytecode (pc 2887, after `dilithiumCore2DotPacked`, to RETURN):
   the five KECCAK256 of the path (2920, 2941, 2980, 3006, 3016) cut through `run6_keccak`, and the answer is
   `decide (c̃ = prngBlock(keccak256(prngBlock(st, 0) ‖ prngBlock(st, 1) ‖ w1), 0))` with
   st = keccak256(tr ‖ mPrime): the last lines of `L19f.EthMLDSA.contractCore`. -/
import L21c.Paths
import L20f.Evm6
import L19f.Contract
import L20f.Blob
import MLDSA.KS.RowCode
set_option autoImplicit false

namespace L21c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire L19f L20f

theorem wadd_s (a b : Nat) (h : a + b < 2^256) : wadd a b = a + b := Nat.mod_eq_of_lt h

/-- The memory of `fin0` (`abi.encodePacked(pk.tr, mPrime)` at the free pointer F). -/
theorem fin0_facts (E : Env3) (mem : Nat → Nat) (F pk trp mP L : Nat) (tr mPr : List Nat)
    (hF : wordAt mem 64 = F) (htrp : wordAt mem (wadd pk 32) = trp) (htrl : wordAt mem trp = 64)
    (htrb : readMem mem (trp + 32) 64 = tr) (hmpl : wordAt mem mP = L) (hmpb : readMem mem (mP + 32) L = mPr)
    (h1 : 96 ≤ trp) (h2 : trp + 96 ≤ F) (h3 : 96 ≤ mP) (h4 : mP + 32 + L ≤ F) (h5 : F + 2048 + L < 2 ^ 64) :
    readMem (fin0_mem E mem mP pk) (F + 32) (64 + L) = tr ++ mPr := by
  unfold fin0_mem
  rw [hF, htrp, htrl]
  rw [wadd_s F 32 (by omega), wadd_s (F + 32) 64 (by omega), wadd_s 32 trp (by omega)]
  have e1 : wordAt (mstore (writeMem mem (F + 32) (readMem mem (32 + trp) 64)) (F + 32 + 64) 0) mP = L := by
    rw [rd_ne _ _ _ _ (by omega), rd_wm _ _ _ _ (by rw [rm_length]; omega), hmpl]
  rw [e1, wadd_s 32 mP (by omega), wadd_s (F + 32 + 64) L (by omega)]
  rw [rm_mstore_out _ 64 _ (F + 32) (64 + L) (by omega), rm_mstore_out _ F _ (F + 32) (64 + L) (by omega),
    rm_mstore_out _ (F + 32 + 64 + L) 0 (F + 32) (64 + L) (by omega)]
  rw [rm_split _ (F + 32) (64 + L) 64 L (F + 32 + 64) rfl rfl, rm_wm_out _ (F + 32 + 64) _ (F + 32) 64 (by right; omega),
    rm_mstore_out _ (F + 32 + 64) 0 (F + 32) 64 (by omega), rm_wm_exact _ _ _ _ (by rw [rm_length]),
    rm_wm_exact _ _ _ _ (by rw [rm_length]),
    rm_mstore_out _ (F + 32 + 64) 0 (32 + mP) L (by omega), rm_wm_out _ (F + 32) _ (32 + mP) L (by rw [rm_length]; omega), Nat.add_comm 32 trp, htrb, Nat.add_comm 32 mP, hmpb]

theorem wsub_s (a b : Nat) (h : b ≤ a) (ha : a < 2^256) : wsub a b = a - b := by
  unfold wsub W
  rw [Nat.mod_eq_of_lt (show b < 2^256 by omega)]
  rw [show a + (2^256 - b) = (a - b) + 2^256 by omega, Nat.add_mod_right, Nat.mod_eq_of_lt (by omega)]

theorem wand_le (a b : Nat) : wand a b ≤ a := Nat.and_le_left

theorem mstore_out (m : Nat → Nat) (p v x : Nat) (h : x < p ∨ p + 32 ≤ x) : mstore m p v x = m x := by
  unfold mstore
  rw [if_neg (by omega)]

theorem wm_out (m : Nat → Nat) (d : Nat) (o : List Nat) (x : Nat) (h : x < d ∨ d + o.length ≤ x) :
    writeMem m d o x = m x := writeMem_out m d o x h

/-- solc's allocation check `or(gt(newptr, 0xffffffffffffffff), lt(newptr, ptr))` passes when the rounded end is
    below 2^64. -/
theorem alloc_ok (F e : Nat) (h1 : F ≤ e) (h : e + 31 < 2 ^ 64) :
    wor (if 0xffffffffffffffff < wadd F (wand (wadd (wsub e F) 31)
        115792089237316195423570985008687907853269984665640564039457584007913129639904) then 1 else 0)
      (if wadd F (wand (wadd (wsub e F) 31)
        115792089237316195423570985008687907853269984665640564039457584007913129639904) < F then 1 else 0) = 0 := by
  have hw := wand_le (wadd (wsub e F) 31)
    115792089237316195423570985008687907853269984665640564039457584007913129639904
  rw [wsub_s _ _ h1 (by omega), wadd_s (e - F) 31 (by omega)] at hw ⊢
  rw [wadd_s F _ (by omega), if_neg (by omega), if_neg (by omega)]
  rfl

/-- The length word and the new free pointer after `fin0`. -/
theorem fin0_len (E : Env3) (mem : Nat → Nat) (F pk trp mP L : Nat)
    (hF : wordAt mem 64 = F) (htrp : wordAt mem (wadd pk 32) = trp) (htrl : wordAt mem trp = 64)
    (hmpl : wordAt mem mP = L) (h2 : trp + 96 ≤ F) (h4 : mP + 32 + L ≤ F) (h5 : F + 2048 + L < 2 ^ 64) :
    wordAt (fin0_mem E mem mP pk) F = 64 + L ∧
    F ≤ wordAt (fin0_mem E mem mP pk) 64 ∧ wordAt (fin0_mem E mem mP pk) 64 ≤ F + 127 + L ∧
    (∀ x, 96 ≤ x → x < F → fin0_mem E mem mP pk x = mem x) := by
  have e1 : wordAt (mstore (writeMem mem (F + 32) (readMem mem (32 + trp) 64)) (F + 32 + 64) 0) mP = L := by
    rw [rd_ne _ _ _ _ (by omega), rd_wm _ _ _ _ (by rw [rm_length]; omega), hmpl]
  have hw : wand (wadd (wsub (F + 32 + 64 + L) F) 31)
      115792089237316195423570985008687907853269984665640564039457584007913129639904 ≤ 96 + L + 31 := by
    have := wand_le (wadd (wsub (F + 32 + 64 + L) F) 31)
      115792089237316195423570985008687907853269984665640564039457584007913129639904
    rw [wsub_s _ _ (by omega) (by omega), show F + 32 + 64 + L - F = 96 + L by omega, wadd_s _ _ (by omega)] at this ⊢
    exact this
  unfold fin0_mem
  rw [hF, htrp, htrl]
  rw [wadd_s F 32 (by omega), wadd_s (F + 32) 64 (by omega), wadd_s 32 trp (by omega)]
  rw [e1, wadd_s 32 mP (by omega), wadd_s (F + 32 + 64) L (by omega)]
  refine ⟨?_, ?_, ?_, ?_⟩
  · rw [rd_ne _ _ _ _ (by omega), rd_same, wsub_s _ _ (by omega) (by omega), show F + 32 + 64 + L - F = 96 + L by omega]
    unfold wadd W
    omega
  · rw [rd_same, wadd_s _ _ (by omega), Nat.mod_eq_of_lt (by omega)]
    omega
  · rw [rd_same, wadd_s _ _ (by omega), Nat.mod_eq_of_lt (by omega)]
    omega
  · intro x hx1 hx2
    rw [mstore_out _ _ _ _ (by omega), mstore_out _ _ _ _ (by omega), mstore_out _ _ _ _ (by omega),
      wm_out _ _ _ _ (by left; omega), mstore_out _ _ _ _ (by omega), wm_out _ _ _ _ (by left; omega)]

/-- The 40 bytes of the scratch space after `mstore(0, s)`, `mstore(32, c)`: s, then the first 8 bytes of c. -/
theorem scratch40 (M : Nat → Nat) (s c : Nat) :
    readMem (mstore (mstore M 0 s) 32 c) 0 40 = wbytes s ++ (wbytes c).take 8 := by
  rw [rm_split _ 0 40 32 8 32 rfl rfl, rm_mstore_out _ 32 c 0 32 (by omega), rm_mstore_at _ _ _ _ (by decide),
    rm_mstore_at _ _ _ _ (by decide), List.take_of_length_le (by rw [wbytes_length]; exact Nat.le_refl _)]

/-- The memory of `fin3` (`abi.encodePacked(b0, b1, w1)` at the free pointer G). -/
theorem fin3_facts (E : Env3) (M : Nat → Nat) (G wP b0 b1 : Nat) (w : List Nat)
    (hG : wordAt M 64 = G) (hwl : wordAt M wP = 768) (hwb : readMem M (wP + 32) 768 = w)
    (h6 : 96 ≤ wP) (h7 : wP + 800 ≤ G) (h5 : G + 2048 < 2 ^ 64) :
    readMem (fin3_mem E M b1 wP b0) (G + 32) 832 = wbytes b0 ++ wbytes b1 ++ w ∧
    wordAt (fin3_mem E M b1 wP b0) G = 832 ∧
    G ≤ wordAt (fin3_mem E M b1 wP b0) 64 ∧ wordAt (fin3_mem E M b1 wP b0) 64 ≤ G + 2000 := by
  have e1 : wordAt (mstore (mstore M (G + 32) b0) (G + 32 + 32) b1) wP = 768 := by
    rw [rd_ne _ _ _ _ (by omega), rd_ne _ _ _ _ (by omega), hwl]
  have hw : wand (wadd (wsub (G + 32 + 64 + 768) G) 31)
      115792089237316195423570985008687907853269984665640564039457584007913129639904 ≤ 96 + 768 + 31 := by
    have := wand_le (wadd (wsub (G + 32 + 64 + 768) G) 31)
      115792089237316195423570985008687907853269984665640564039457584007913129639904
    rw [wsub_s _ _ (by omega) (by omega), show G + 32 + 64 + 768 - G = 96 + 768 by omega, wadd_s _ _ (by omega)] at this ⊢
    exact this
  unfold fin3_mem
  rw [hG, wadd_s G 32 (by omega), wadd_s (G + 32) 32 (by omega), wadd_s (G + 32) 64 (by omega), e1,
    wadd_s 32 wP (by omega), wadd_s (G + 32 + 64) 768 (by omega)]
  refine ⟨?_, ?_, ?_, ?_⟩
  · rw [rm_mstore_out _ 64 _ (G + 32) 832 (by omega), rm_mstore_out _ G _ (G + 32) 832 (by omega),
      rm_mstore_out _ (G + 32 + 64 + 768) 0 (G + 32) 832 (by omega)]
    rw [rm_split _ (G + 32) 832 64 768 (G + 32 + 64) rfl rfl, rm_wm_out _ (G + 32 + 64) _ (G + 32) 64 (by right; omega),
      rm_wm_exact _ _ _ _ (by rw [rm_length]), rm_mstore_out _ (G + 32 + 32) b1 (32 + wP) 768 (by omega),
      rm_mstore_out _ (G + 32) b0 (32 + wP) 768 (by omega), Nat.add_comm 32 wP, hwb,
      rm_split _ (G + 32) 64 32 32 (G + 32 + 32) rfl rfl, rm_mstore_out _ (G + 32 + 32) b1 (G + 32) 32 (by omega),
      rm_mstore_at _ _ _ _ (by decide), rm_mstore_at _ _ _ _ (by decide),
      List.take_of_length_le (by rw [wbytes_length]; exact Nat.le_refl _), List.take_of_length_le (by rw [wbytes_length]; exact Nat.le_refl _)]
  · rw [rd_ne _ _ _ _ (by omega), rd_same, wsub_s _ _ (by omega) (by omega), show G + 32 + 64 + 768 - G = 96 + 768 by omega]
    unfold wadd W
    omega
  · rw [rd_same, wadd_s _ _ (by omega), Nat.mod_eq_of_lt (by omega)]
    omega
  · rw [rd_same, wadd_s _ _ (by omega), Nat.mod_eq_of_lt (by omega)]
    omega

/-! ## The hashes of the specification -/

open L19f.EthMLDSA in
/-- `prngBlock(keccak256(prngBlock(st, 0) ‖ prngBlock(st, 1) ‖ w), 0)` with st = keccak256(tr ‖ m'): the final hash of
    `contractCore`. -/
def finHash (kec : List Nat → Nat) (tr mPr w : Bytes) : Bytes :=
  block kec (keccak kec (block kec (keccak kec (tr ++ mPr)) 0 ++ block kec (keccak kec (tr ++ mPr)) 1 ++ w)) 0

theorem wordBytes_map (v : Nat) : (EthMLDSA.wordBytes v).map UInt8.toNat = wbytes v := by
  unfold EthMLDSA.wordBytes wbytes
  rw [List.map_map]
  apply List.map_congr_left
  intro i _
  simp only [Function.comp, UInt8.toNat_ofNat]
  exact Nat.mod_mod_of_dvd _ (by decide)

theorem be64_0 : (EthMLDSA.be64 0).map UInt8.toNat = (wbytes 0).take 8 := by decide +kernel
theorem be64_1 : (EthMLDSA.be64 1).map UInt8.toNat =
    (wbytes 0x1000000000000000000000000000000000000000000000000).take 8 := by decide +kernel

theorem block_eq (kec : List Nat → Nat) (K i : Nat) (c : Nat) (hc : (EthMLDSA.be64 i).map UInt8.toNat = (wbytes c).take 8) :
    EthMLDSA.block kec (EthMLDSA.wordBytes K) i = EthMLDSA.wordBytes (kec (wbytes K ++ (wbytes c).take 8)) := by
  unfold EthMLDSA.block EthMLDSA.keccak
  rw [List.map_append, wordBytes_map, hc]

theorem keccak_eq (kec : List Nat → Nat) (x : Bytes) :
    EthMLDSA.keccak kec x = EthMLDSA.wordBytes (kec (x.map UInt8.toNat)) := rfl

/-- A block of the PRNG on the state word K: Keccak-256 of the 32 bytes of K and the first 8 bytes of the word c
    (c = 0 for block 0, c = 2^192 for block 1: `shl(192, counter)`). -/
def blk (kec : List Nat → Nat) (K c : Nat) : Nat := kec (wbytes K ++ (wbytes c).take 8)

/-- `finHash` as the chain of the five hashes that the bytecode computes. -/
theorem finHash_eq (kec : List Nat → Nat) (tr mPr w : Bytes) :
    finHash kec tr mPr w = EthMLDSA.wordBytes (blk kec (kec (wbytes (blk kec (kec ((tr ++ mPr).map UInt8.toNat)) 0) ++
      wbytes (blk kec (kec ((tr ++ mPr).map UInt8.toNat)) 0x1000000000000000000000000000000000000000000000000) ++
      w.map UInt8.toNat)) 0) := by
  unfold finHash blk
  rw [keccak_eq kec (tr ++ mPr), block_eq _ _ 0 0 be64_0, block_eq _ _ 1 _ be64_1, keccak_eq, List.map_append,
    List.map_append, wordBytes_map, wordBytes_map, block_eq _ _ 0 0 be64_0]

theorem wbytes_inj (a b : Nat) (ha : a < 2 ^ 256) (hb : b < 2 ^ 256) (h : wbytes a = wbytes b) : a = b := by
  have e1 := wl_wbytes' a
  have e2 := wl_wbytes' b
  rw [h, e2, Nat.mod_eq_of_lt hb, Nat.mod_eq_of_lt ha] at e1
  exact e1.symm

theorem wordBytes_inj (a b : Nat) (ha : a < 2 ^ 256) (hb : b < 2 ^ 256) :
    EthMLDSA.wordBytes a = EthMLDSA.wordBytes b ↔ a = b := by
  constructor
  · intro h
    apply wbytes_inj a b ha hb
    rw [← wordBytes_map, ← wordBytes_map, h]
  · intro h; rw [h]

/-! ## The run -/

theorem word_agree (f g : Nat → Nat) (a : Nat) (h : ∀ i, i < 32 → f (a + i) = g (a + i)) : wordAt f a = wordAt g a := by
  rw [wordAt_eq, wordAt_eq]
  exact wordN_congr _ _ _ _ h

theorem read_agree (f g : Nat → Nat) (a n : Nat) (h : ∀ i, i < n → f (a + i) = g (a + i)) :
    readMem f a n = readMem g a n := by
  unfold readMem
  apply List.map_congr_left
  intro i hi
  exact h i (List.mem_range.mp hi)

/-- Two stores in the scratch space [0, 64) keep everything from 64 on. -/
theorem scr_out (M : Nat → Nat) (s c x : Nat) (h : 64 ≤ x) : mstore (mstore M 0 s) 32 c x = M x := by
  rw [mstore_out _ _ _ _ (by omega), mstore_out _ _ _ _ (by omega)]

/-- **The final hash on the bytecode.** At pc 2887 (the return of `dilithiumCore2DotPacked`, with wPrimeBytes on
    top of the stack and the return pcs of `verifyInternal` and `verify` below), with tr (64 bytes, pointed to by
    `pk.tr`), mPrime (L bytes) and w1 (768 bytes) below the free pointer F, the frame returns the word 1 if
    signature[0:32] (the calldata word at `so`) is `finHash` and 0 otherwise. The five KECCAK256 run on the bytes
    of the specification (`run6_keccak`). -/
theorem final_run (X : Env6) (C : ECode X.E) (hk : ∀ x, X.keccak x < 2 ^ 256)
    (wP mP pk sl so sel : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (F trp L : Nat) (tr mPr w : Bytes)
    (hF : wordAt mem 64 = F) (htrp : wordAt mem (wadd pk 32) = trp) (htrl : wordAt mem trp = 64)
    (htrb : readMem mem (trp + 32) 64 = tr.map UInt8.toNat) (hmpl : wordAt mem mP = L)
    (hmpb : readMem mem (mP + 32) L = mPr.map UInt8.toNat)
    (hwl : wordAt mem wP = 768) (hwb : readMem mem (wP + 32) 768 = w.map UInt8.toNat)
    (h1 : 96 ≤ trp) (h2 : trp + 96 ≤ F) (h3 : 96 ≤ mP) (h4 : mP + 32 + L ≤ F) (h6 : 96 ≤ wP) (h7 : wP + 800 ≤ F)
    (h5 : F + 4096 + L < 2 ^ 64) (hsl : 32 ≤ sl) :
    RunEnd6 X ⟨2887, wP :: 32 :: 2917 :: 948 :: mP :: pk :: 3019 :: sl :: 3025 :: 3031 :: so :: 1697 :: 486 :: 504 ::
      sel :: S, mem, rds⟩ buf
      (.ret (wbytes (if EthMLDSA.wordBytes (cdword X.E.toEnv.cd so) = finHash X.keccak tr mPr w then 1 else 0))) := by
  -- piece 0: abi.encodePacked(pk.tr, mPrime), KECCAK256 at 2920
  obtain ⟨l0, f0a, f0b, f0c⟩ := fin0_len X.E mem F pk trp mP L hF htrp htrl hmpl h2 h4 (by omega)
  have r0 := fin0_facts X.E mem F pk trp mP L _ _ hF htrp htrl htrb hmpl hmpb h1 h2 h3 h4 (by omega)
  have s0 : Run X.E ⟨2887, wP :: 32 :: 2917 :: 948 :: mP :: pk :: 3019 :: sl :: 3025 :: 3031 :: so :: 1697 :: 486 ::
      504 :: sel :: S, mem, rds⟩ buf
      ⟨2920, wadd (wordAt mem 64) 32 :: wordAt (fin0_mem X.E mem mP pk) (wordAt mem 64) :: wP :: 3019 :: sl :: 3025 ::
        3031 :: so :: 1697 :: 486 :: 504 :: sel :: S, fin0_mem X.E mem mP pk, rds⟩ buf :=
    fin0 X.E C wP mP pk sl so sel S mem rds buf (by
      have e1 : wordAt (mstore (writeMem mem (F + 32) (readMem mem (32 + trp) 64)) (F + 32 + 64) 0) mP = L := by
        rw [rd_ne _ _ _ _ (by omega), rd_wm _ _ _ _ (by rw [rm_length]; omega), hmpl]
      rw [hF, htrp, htrl, wadd_s F 32 (by omega), wadd_s (F + 32) 64 (by omega), wadd_s 32 trp (by omega), e1,
        wadd_s (F + 32 + 64) L (by omega)]
      exact alloc_ok F (F + 32 + 64 + L) (by omega) (by omega))
  rw [hF, l0, wadd_s F 32 (by omega)] at s0
  have k0 := run6_keccak X 2920 2921 rfl (F + 32) (64 + L) (wP :: 3019 :: sl :: 3025 :: 3031 :: so :: 1697 :: 486 ::
    504 :: sel :: S) (fin0_mem X.E mem mP pk) rds buf (C.byte 2920 0x20 (by decide +kernel))
  rw [r0] at k0
  generalize hK1 : X.keccak (List.map UInt8.toNat tr ++ List.map UInt8.toNat mPr) = K1 at k0
  generalize hM1 : fin0_mem X.E mem mP pk = M1 at k0 s0 f0a f0b f0c
  -- pieces 1, 2: prngBlock(state, 0), prngBlock(state, 1)
  have s1 := fin1 X.E C K1 wP sl so sel S M1 rds buf
  have k1 := run6_keccak X 2941 2942 rfl 0 40 (0xb80 :: 0xba7 :: 0xbbb :: wP :: K1 :: 0xbcb :: sl :: 0xbd1 :: 0xbd7 ::
    so :: 0x6a1 :: 486 :: 504 :: sel :: S) (fin1_mem X.E M1 K1) rds buf (C.byte 2941 0x20 (by decide +kernel))
  rw [show readMem (fin1_mem X.E M1 K1) 0 40 = wbytes K1 ++ (wbytes 0).take 8 from scratch40 M1 K1 0] at k1
  have s2 := fin2 X.E C (blk X.keccak K1 0) wP K1 sl so sel S (fin1_mem X.E M1 K1) rds buf
  have k2 := run6_keccak X 2980 2981 rfl 0 40 (0xba7 :: 0xbbb :: wP :: blk X.keccak K1 0 :: 0xbcb :: sl :: 0xbd1 ::
    0xbd7 :: so :: 0x6a1 :: 486 :: 504 :: sel :: S) (fin2_mem X.E (fin1_mem X.E M1 K1) K1) rds buf
    (C.byte 2980 0x20 (by decide +kernel))
  rw [show readMem (fin2_mem X.E (fin1_mem X.E M1 K1) K1) 0 40 =
    wbytes K1 ++ (wbytes 0x1000000000000000000000000000000000000000000000000).take 8 from scratch40 _ K1 _] at k2
  -- piece 3: abi.encodePacked(b0, b1, wPrimeBytes)
  generalize hG : wordAt M1 64 = G at f0a f0b
  have m3 : ∀ x, 96 ≤ x → x < F → fin2_mem X.E (fin1_mem X.E M1 K1) K1 x = mem x := by
    intro x hx1 hx2
    show mstore (mstore (mstore (mstore M1 0 K1) 32 0) 0 K1) 32 _ x = mem x
    rw [scr_out _ _ _ _ (by omega), scr_out _ _ _ _ (by omega), f0c x hx1 hx2]
  have hG3 : wordAt (fin2_mem X.E (fin1_mem X.E M1 K1) K1) 64 = G := by
    rw [← hG]
    apply word_agree
    intro i _
    show mstore (mstore (mstore (mstore M1 0 K1) 32 0) 0 K1) 32 _ (64 + i) = M1 (64 + i)
    rw [scr_out _ _ _ _ (by omega), scr_out _ _ _ _ (by omega)]
  have hw3 : wordAt (fin2_mem X.E (fin1_mem X.E M1 K1) K1) wP = 768 := by
    rw [← hwl]
    exact word_agree _ _ _ (fun i _ => m3 _ (by omega) (by omega))
  have hwb3 : readMem (fin2_mem X.E (fin1_mem X.E M1 K1) K1) (wP + 32) 768 = w.map UInt8.toNat := by
    rw [← hwb]
    exact read_agree _ _ _ _ (fun i _ => m3 _ (by omega) (by omega))
  obtain ⟨r3, l3, f3a, f3b⟩ := fin3_facts X.E (fin2_mem X.E (fin1_mem X.E M1 K1) K1) G wP (blk X.keccak K1 0)
    (blk X.keccak K1 0x1000000000000000000000000000000000000000000000000) _ hG3 hw3 hwb3 h6 (by omega) (by omega)
  have s3 : Run X.E ⟨2981, blk X.keccak K1 0x1000000000000000000000000000000000000000000000000 :: 0xba7 :: 0xbbb :: wP ::
      blk X.keccak K1 0 :: 0xbcb :: sl :: 0xbd1 :: 0xbd7 :: so :: 0x6a1 :: 486 :: 504 :: sel :: S,
      fin2_mem X.E (fin1_mem X.E M1 K1) K1, rds⟩ buf
      ⟨3006, wadd (wordAt (fin2_mem X.E (fin1_mem X.E M1 K1) K1) 64) 32 ::
        wordAt (fin3_mem X.E (fin2_mem X.E (fin1_mem X.E M1 K1) K1) (blk X.keccak K1 0x1000000000000000000000000000000000000000000000000) wP (blk X.keccak K1 0))
          (wordAt (fin2_mem X.E (fin1_mem X.E M1 K1) K1) 64) :: 0xbcb :: sl :: 0xbd1 :: 0xbd7 :: so :: 0x6a1 :: 486 :: 504 :: sel :: S,
        fin3_mem X.E (fin2_mem X.E (fin1_mem X.E M1 K1) K1) (blk X.keccak K1 0x1000000000000000000000000000000000000000000000000) wP (blk X.keccak K1 0), rds⟩ buf :=
    fin3 X.E C _ wP _ sl so sel S _ rds buf (by
      have e1 : wordAt (mstore (mstore (fin2_mem X.E (fin1_mem X.E M1 K1) K1) (G + 32) (blk X.keccak K1 0)) (G + 32 + 32)
          (blk X.keccak K1 0x1000000000000000000000000000000000000000000000000)) wP = 768 := by
        rw [rd_ne _ _ _ _ (by omega), rd_ne _ _ _ _ (by omega), hw3]
      rw [hG3, wadd_s G 32 (by omega), wadd_s (G + 32) 32 (by omega), wadd_s (G + 32) 64 (by omega), e1,
        wadd_s (G + 32 + 64) 768 (by omega)]
      exact alloc_ok G (G + 32 + 64 + 768) (by omega) (by omega))
  rw [hG3, l3, wadd_s G 32 (by omega)] at s3
  generalize hM4 : fin3_mem X.E (fin2_mem X.E (fin1_mem X.E M1 K1) K1)
    (blk X.keccak K1 0x1000000000000000000000000000000000000000000000000) wP (blk X.keccak K1 0) = M4 at s3 r3 f3a f3b
  have k3 := run6_keccak X 3006 3007 rfl (G + 32) 832 (0xbcb :: sl :: 0xbd1 :: 0xbd7 :: so :: 0x6a1 :: 486 :: 504 ::
    sel :: S) M4 rds buf (C.byte 3006 0x20 (by decide +kernel))
  rw [r3] at k3
  generalize hK4 : X.keccak (wbytes (blk X.keccak K1 0) ++ wbytes (blk X.keccak K1 0x1000000000000000000000000000000000000000000000000) ++
    List.map UInt8.toNat w) = K4 at k3
  -- pieces 4, 5: finalHash = prngBlock(·, 0), compare, return
  have s4 := fin4 X.E C K4 sl so sel S M4 rds buf
  have k4 := run6_keccak X 3016 3017 rfl 0 40 (0xbcb :: sl :: 0xbd1 :: 0xbd7 :: so :: 0x6a1 :: 486 :: 504 :: sel :: S)
    (fin4_mem X.E M4 K4) rds buf (C.byte 3016 0x20 (by decide +kernel))
  rw [show readMem (fin4_mem X.E M4 K4) 0 40 = wbytes K4 ++ (wbytes 0).take 8 from scratch40 M4 K4 0] at k4
  have s5 := fin5 X.E C (blk X.keccak K4 0) sl so sel S (fin4_mem X.E M4 K4) rds buf
    (by rw [if_neg (by omega)])
  have hG5 : wordAt (fin4_mem X.E M4 K4) 64 = wordAt M4 64 := by
    apply word_agree
    intro i _
    show mstore (mstore M4 0 K4) 32 0 (64 + i) = M4 (64 + i)
    rw [scr_out _ _ _ _ (by omega)]
  rw [hG5] at s5
  have hres : readMem (fin5_mem X.E (fin4_mem X.E M4 K4) (blk X.keccak K4 0) so) (wordAt M4 64)
      (wsub (wadd (wordAt M4 64) 32) (wordAt M4 64)) =
      wbytes (if EthMLDSA.wordBytes (cdword X.E.toEnv.cd so) = finHash X.keccak tr mPr w then 1 else 0) := by
    have hG4 : wordAt M4 64 ≤ G + 2000 := f3b
    unfold fin5_mem
    rw [hG5, wadd_s _ 32 (by omega), wsub_s _ _ (by omega) (by omega), Nat.add_sub_cancel_left,
      rm_mstore_at _ _ _ _ (Nat.le_refl _), List.take_of_length_le (by rw [wbytes_length]; exact Nat.le_refl _)]
    rw [finHash_eq, List.map_append, hK1, hK4]
    have hI := wordBytes_inj _ (blk X.keccak K4 0) (MLDSA.KS.Row.cdword_lt X.E.toEnv.cd so) (hk _)
    by_cases hA : cdword X.E.toEnv.cd so = blk X.keccak K4 0
    · rw [if_pos hA, if_pos (hI.mpr hA)]; rfl
    · rw [if_neg hA, if_neg (fun h => hA (hI.mp h))]; rfl
  rw [hres] at s5
  exact run6_end (run6_trans (run6_trans (run6_trans (run6_trans (run6_trans (run6_trans (run6_trans (run6_trans
    (run6_trans (run6_of_run X s0) k0) (run6_of_run X s1)) k1) (run6_of_run X s2)) k2) (run6_of_run X s3)) k3)
    (run6_of_run X s4)) k4) (end6_of_end X (by simp) s5)

end L21c

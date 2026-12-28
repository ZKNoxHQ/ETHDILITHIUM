/- SPDX-License-Identifier: MIT
   The tail glue of DFQ65G2 (runtime bytes [52307, 52849) and the inlined
   inverse kernel at 52849), executed in the pc-based model. Same as
   DFQ65X2 with rows at 3296, two slab contracts of two slabs each, and a
   32-byte mark stored before µ for the SHAKE helper.

   glueG2_run: from the end of the forward kernel, if the terminal returns
   13248 bytes, each slab contract its 6544 bytes and the SHAKE helper 136
   bytes, the contract returns the 32 bytes at 2272 when the first 48
   bytes of the helper output equal c̃, and the 32 bytes at 2304 otherwise.
   The helper is called on the mark, µ and the w1 bytes of the six rows. -/
import MLDSA.KS.Q.GlueX2

namespace MLDSA.KS.Q
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Inv

/-! ## Memory after the three calls -/

def memCallsG (M0 : Nat → Nat) (outT : List Nat) (outP : Nat → List Nat) : Nat → Nat :=
  writeMem (writeMem (writeMem M0 3296 outT) 3328 (outP 0)) 9952 (outP 1)

theorem memCallsG_low (M0 : Nat → Nat) (outT : List Nat) (outP : Nat → List Nat) (x : Nat) (hx : x < 3296) :
    memCallsG M0 outT outP x = M0 x := by
  unfold memCallsG
  rw [wm_out _ _ _ _ (by omega), wm_out _ _ _ _ (by omega), wm_out _ _ _ _ (by omega)]

theorem memCallsG_pair (M0 : Nat → Nat) (outT : List Nat) (outP : Nat → List Nat)
    (hPl : ∀ k, k < 2 → (outP k).length = 6544) (k j : Nat) (hk : k < 2) (hj : j < 6544) :
    memCallsG M0 outT outP (3328 + 6624 * k + j) = (outP k).getD j 0 := by
  unfold memCallsG
  have l0 := hPl 0 (by decide); have l1 := hPl 1 (by decide)
  rcases (show k = 0 ∨ k = 1 by omega) with rfl | rfl
  · rw [wm_out _ _ _ _ (by omega), wm_in _ _ _ _ (by omega) (by omega)]
    exact congrArg (fun i => (outP 0).getD i 0) (by omega)
  · rw [wm_in _ _ _ _ (by omega) (by omega)]
    exact congrArg (fun i => (outP 1).getD i 0) (by omega)

theorem memCallsG_bytes (M0 : Nat → Nat) (hM0 : ∀ a, M0 a < 256) (outT : List Nat) (hTb : ∀ v ∈ outT, v < 256)
    (outP : Nat → List Nat) (hPb : ∀ k, k < 2 → ∀ v ∈ outP k, v < 256) : ∀ x, memCallsG M0 outT outP x < 256 := by
  unfold memCallsG
  exact wm_bytes _ (wm_bytes _ (wm_bytes _ hM0 _ _ hTb) _ _ (hPb 0 (by decide))) _ _ (hPb 1 (by decide))

/-! ## The three calls -/

def offsG : Nat → Nat
  | 6 => 418
  | r => 103 + 63 * (r - 1)

set_option maxRecDepth 100000 in
theorem callsG_ok : callOK glueBG 1 13248 3296 12288 3296 2144 13248 52836 = true ∧
    (List.range 2).all (fun k => callOK glueBG (30 + 29 * k) 6544 (3328 + 6624 * k) 6624 (3296 + 6624 * k)
      (2336 + 32 * k) 6544 52836) = true := by decide +kernel

theorem calls_G2 (E : Env) (hg : CodeAt E.code 52307 glueBG) (M0 : Nat → Nat) (S : List Nat) (rds : Nat)
    (outT : List Nat) (hT : E.call (wordAt M0 2144) (readMem M0 3296 12288) = some outT) (hTl : outT.length = 13248)
    (outP : Nat → List Nat)
    (hP : ∀ k, k < 2 → E.call (wordAt M0 (2336 + 32 * k)) ((outT.drop (6624 * k)).take 6624) = some (outP k))
    (hPl : ∀ k, k < 2 → (outP k).length = 6544) :
    Reach E (.run ⟨52308, S, M0, rds⟩) (.run ⟨52395, S, memCallsG M0 outT outP, 6544⟩) := by
  obtain ⟨hct, hcs⟩ := callsG_ok
  have cs (k : Nat) (hk : k < 2) := List.all_eq_true.mp hcs k (List.mem_range.mpr hk)
  have tk (l : List Nat) (n : Nat) (h : l.length = n) : l.take n = l := List.take_of_length_le (by omega)
  have s0 := call_ok E 52307 glueBG hg 1 13248 3296 12288 3296 2144 13248 52836 hct S M0 rds outT hT hTl (by decide)
  rw [tk outT 13248 hTl] at s0
  generalize hM1 : writeMem M0 3296 outT = M1 at s0
  have low1 : ∀ x, x < 3296 → M1 x = M0 x := by intro x hx; rw [← hM1, wm_out _ _ _ _ (by omega)]
  have in1 (k : Nat) (hk : k < 2) : readMem M1 (3296 + 6624 * k) 6624 = (outT.drop (6624 * k)).take 6624 := by
    apply (rm_eq_iff _ _ _ _ (by simp [hTl]; omega)).mpr
    intro j hj
    rw [drop_take_getD _ _ _ _ hj, ← hM1, wm_in _ _ _ _ (by omega) (by omega)]
    exact congrArg (fun i => outT.getD i 0) (by omega)
  have wslot (M : Nat → Nat) (hM : ∀ x, x < 3296 → M x = M0 x) (k : Nat) (hk : k < 2) :
      wordAt M (2336 + 32 * k) = wordAt M0 (2336 + 32 * k) := by
    apply word_congr; intro j hj; exact hM _ (by omega)
  have s1 : Reach E (.run ⟨52337, S, M1, 13248⟩) (.run ⟨52366, S, writeMem M1 3328 (outP 0), 6544⟩) := by
    have h := call_ok E 52307 glueBG hg 30 6544 3328 6624 3296 2336 6544 52836 (cs 0 (by decide)) S M1 13248 (outP 0)
      (by rw [wslot M1 low1 0 (by decide)]; have := in1 0 (by decide); simp only [Nat.mul_zero, Nat.add_zero] at this
          rw [this]; exact hP 0 (by decide)) (hPl 0 (by decide)) (by decide)
    rw [tk _ 6544 (hPl 0 (by decide))] at h
    exact h
  generalize hM2 : writeMem M1 3328 (outP 0) = M2 at s1
  have l0 := hPl 0 (by decide)
  have low2 : ∀ x, x < 3296 → M2 x = M0 x := by intro x hx; rw [← hM2, wm_out _ _ _ _ (by omega), low1 x hx]
  have in2 : readMem M2 (3296 + 6624 * 1) 6624 = (outT.drop (6624 * 1)).take 6624 := by
    rw [← in1 1 (by decide)]; apply rm_ext; intro j hj; rw [← hM2, wm_out _ _ _ _ (by omega)]
  have s2 : Reach E (.run ⟨52366, S, M2, 6544⟩) (.run ⟨52395, S, writeMem M2 9952 (outP 1), 6544⟩) := by
    have h := call_ok E 52307 glueBG hg 59 6544 9952 6624 9920 2368 6544 52836 (cs 1 (by decide)) S M2 6544 (outP 1)
      (by rw [show (2368 : Nat) = 2336 + 32 * 1 from rfl, wslot M2 low2 1 (by decide),
              show (9920 : Nat) = 3296 + 6624 * 1 from rfl, in2]; exact hP 1 (by decide)) (hPl 1 (by decide)) (by decide)
    rw [tk _ 6544 (hPl 1 (by decide))] at h
    exact h
  have e : writeMem M2 9952 (outP 1) = memCallsG M0 outT outP := by rw [← hM2, ← hM1]; rfl
  rw [e] at s2
  exact reach_trans s0 (reach_trans s1 s2)

/-! ## The final block: w1 of row 5, the mark, the SHAKE helper, the comparison -/

def markG : Nat := 113442879825381756780770289421709976554868651339350757724360209099554990063616

/-- The 32 bytes of a word, big-endian. -/
def wordBytes (v : Nat) : List Nat := (List.range 32).map fun j => v / 256 ^ (31 - j) % 256

def finSegG : List Op := [.push 1 128, .push 0 0, .push 2 3168]
def helperPreG : List Op :=
  [.push 32 markG, .push 2 2432, .mstore, .push 1 48, .push 0 0, .push 2 864, .push 2 2432, .push 2 2176, .mload]

set_option maxRecDepth 100000 in
theorem glueG_ok : glueBG.length = 542 ∧ glueBG.getD 0 0 = 0x5b ∧ glueBG.getD 418 0 = 0x5b ∧
    sliceOK glueBG 419 (asmN finSegG) = true ∧ glueBG.getD 425 0 = 0x5e ∧
    sliceOK glueBG 426 (asmN helperPreG) = true ∧ sliceOK glueBG 476 [0x5a, 0xfa, 0x15, 0x3d] = true ∧
    sliceOK glueBG 480 (asmN (postQ 1 136 2 52836)) = true ∧ glueBG.getD 487 0 = 0x57 ∧
    segOK finSegG = true ∧ segOK helperPreG = true ∧ segOK (postQ 1 136 2 52836) = true ∧
    cmpOK 52825 glueBG 488 518 = true ∧ row0OK 3104 52410 52849 glueBG 88 = true ∧
    (List.range 5).all (fun i => rowOK LG (i + 1) (52307 + offsG (i + 2)) 52849 glueBG (offsG (i + 1))) = true ∧
    (assemble helperPreG).length = 50 := by
  decide +kernel

theorem final_G2 (E : Env) (hg : CodeAt E.code 52307 glueBG) (hj : E.jd 52825 = true) (N : Nat → Nat)
    (hN : ∀ a, N a < 256) (T : List Nat) (rds : Nat) (M0 : Nat → Nat) (hM0 : ∀ a, M0 a < 256)
    (hlow : ∀ x, 2104 ≤ x → x < 2528 → writeMem N 3168 (readMem N 0 128) x = M0 x)
    (outH : List Nat)
    (hH : E.call (wordAt M0 2176) (wordBytes markG ++ readMem (writeMem N 3168 (readMem N 0 128)) 2464 832) = some outH)
    (hHl : outH.length = 136) (hHb : ∀ v ∈ outH, v < 256) :
    Reach E (.run ⟨52725, T, N, rds⟩)
      (.ret (if readMem M0 2208 32 = outH.take 32 ∧ readMem M0 2240 32 = (outH.drop 16).take 32
        then readMem M0 2272 32 else readMem M0 2304 32)) := by
  obtain ⟨hlen, -, b418, s419, b425, s426, s476, s480, b487, okF, okH, okQ, okC, -, -, lH⟩ := glueG_ok
  have byte (o b : Nat) (ho : o < 542) (hb : glueBG.getD o 0 = b) : E.code (52307 + o) = b :=
    byte_of _ _ _ hg o b (by rw [hlen]; exact ho) hb
  have s0 := reach_step (st_jumpdest E 52725 T N rds (byte 418 _ (by decide) b418))
  have s1 := reach_seg E finSegG (segOK_sound _ okF) 52726 T N rds (3168 :: 0 :: 128 :: T) N
    (codeAt_of_slice _ _ _ hg 419 _ s419) rfl
  have s2 := reach_step (st_mcopy E 52732 3168 0 128 T N rds (byte 425 _ (by decide) b425))
  generalize hMF : writeMem N 3168 (readMem N 0 128) = MF at s2 hlow hH
  have hMFb : ∀ x, MF x < 256 := by rw [← hMF]; exact wm_bytes _ hN _ _ (rm_bytes _ hN _ _)
  generalize hMK : mstore MF 2432 markG = MK
  have hMKb : ∀ x, MK x < 256 := by rw [← hMK]; exact mstore_bytes _ hMFb _ _
  have w2176 : wordAt MK 2176 = wordAt M0 2176 := by
    apply word_congr; intro j hj
    rw [← hMK, mstore_out _ _ _ _ (by omega)]; exact hlow _ (by omega) (by omega)
  have hin : readMem MK 2432 864 = wordBytes markG ++ readMem MF 2464 832 := by
    have split : readMem MK 2432 864 = readMem MK 2432 32 ++ readMem MK (2432 + 32) 832 := by
      have e0 : (864 : Nat) = 32 + 832 := rfl
      unfold readMem
      rw [e0, List.range_add, List.map_append, List.map_map]
      refine congrArg (fun L => List.map _ (List.range 32) ++ L) ?_
      apply List.map_congr_left; intro j _; simp only [Function.comp]; exact congrArg MK (by omega)
    have hk : readMem MK 2432 32 = wordBytes markG := by
      apply (rm_eq_iff _ _ _ _ (by simp [wordBytes])).mpr
      intro j hj
      rw [← hMK]; unfold mstore; rw [if_pos (by omega), show 2432 + 31 - (2432 + j) = 31 - j by omega]
      simp only [wordBytes, List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hj, Option.map_some,
        Option.getD_some]
    have hr : readMem MK (2432 + 32) 832 = readMem MF 2464 832 := by
      apply rm_ext; intro j hj; rw [← hMK, mstore_out _ _ _ _ (by omega)]
    rw [split, hk, hr]
  have s3 := call_gen E 52733 helperPreG 1 136 2 52836 okH okQ (codeAt_of_slice _ _ _ hg 426 _ s426)
    (by rw [lH]; exact codeAt_of_slice _ _ _ hg 476 _ s476) (by rw [lH]; exact codeAt_of_slice _ _ _ hg 480 _ s480)
    (by rw [lH]; exact byte 487 _ (by decide) b487)
    T MF rds (wordAt MK 2176) 2432 864 0 48 MK (by rw [← hMK]; rfl) outH (by rw [w2176, hin]; exact hH) hHl
  rw [lH] at s3
  generalize hMH : writeMem MK 0 (outH.take 48) = MH at s3
  have hMHb : ∀ x, MH x < 256 := by
    rw [← hMH]; exact wm_bytes _ hMKb _ _ (fun v hv => hHb v (List.mem_of_mem_take hv))
  have s4 := cmp_ok E 52825 52307 glueBG hg 488 518 rfl okC hj T MH 136 hMHb
  have hi (a : Nat) (ha1 : 2104 ≤ a) (ha2 : a + 32 ≤ 2432) : readMem MH a 32 = readMem M0 a 32 := by
    apply rm_ext; intro j hj
    rw [← hMH, wm_out _ _ _ _ (by right; simp; omega), ← hMK, mstore_out _ _ _ _ (by omega),
      hlow _ (by omega) (by omega)]
  have ho (a : Nat) (ha : a + 32 ≤ 48) : readMem MH a 32 = (outH.drop a).take 32 := by
    apply (rm_eq_iff _ _ _ _ (by simp; omega)).mpr
    intro j hj
    rw [← hMH, wm_in _ _ _ _ (by omega) (by simp; omega), Nat.sub_zero, take_getD _ _ _ (by omega),
      drop_take_getD _ _ _ _ hj]
  have c1 : wordAt MH 2208 = wordAt MH 0 ↔ readMem M0 2208 32 = outH.take 32 := by
    rw [word_bytes_iff _ _ hMHb hMHb, hi 2208 (by decide) (by decide), ho 0 (by decide), List.drop_zero]
  have c2 : wordAt MH 2240 = wordAt MH 16 ↔ readMem M0 2240 32 = (outH.drop 16).take 32 := by
    rw [word_bytes_iff _ _ hMHb hMHb, hi 2240 (by decide) (by decide), ho 16 (by decide)]
  have e : (if wordAt MH 2208 = wordAt MH 0 ∧ wordAt MH 2240 = wordAt MH 16 then readMem MH 2272 32
      else readMem MH 2304 32) = (if readMem M0 2208 32 = outH.take 32 ∧ readMem M0 2240 32 = (outH.drop 16).take 32
      then readMem M0 2272 32 else readMem M0 2304 32) := by
    rw [hi 2272 (by decide) (by decide), hi 2304 (by decide) (by decide)]
    by_cases h : readMem M0 2208 32 = outH.take 32 ∧ readMem M0 2240 32 = (outH.drop 16).take 32
    · rw [if_pos h, if_pos ⟨c1.mpr h.1, c2.mpr h.2⟩]
    · rw [if_neg h, if_neg (fun h' => h ⟨c1.mp h'.1, c2.mp h'.2⟩)]
  rw [e] at s4
  exact reach_trans s0 (reach_trans s1 (reach_trans s2 (reach_trans s3 s4)))

/-! ## The whole tail -/

theorem glueG2_run (E : Env) (hg : CodeAt E.code 52307 glueBG) (hi : CodeAt E.code 52849 (invCode 3296))
    (hjd : ∀ t ∈ ([52410, 52473, 52536, 52599, 52662, 52725, 52825, 52849] : List Nat), E.jd t = true)
    (M0 : Nat → Nat) (hM0 : ∀ a, M0 a < 256) (S : List Nat) (rds : Nat)
    (outT : List Nat) (hT : E.call (wordAt M0 2144) (readMem M0 3296 12288) = some outT)
    (hTl : outT.length = 13248) (hTb : ∀ v ∈ outT, v < 256)
    (outP : Nat → List Nat)
    (hP : ∀ k, k < 2 → E.call (wordAt M0 (2336 + 32 * k)) ((outT.drop (6624 * k)).take 6624) = some (outP k))
    (hPl : ∀ k, k < 2 → (outP k).length = 6544) (hPb : ∀ k, k < 2 → ∀ v ∈ outP k, v < 256)
    (y : Nat → Nat → Nat → Nat) (hy : ∀ r n l, y r n l < 8380417)
    (hY : ∀ k, k < 2 → ∀ u, u < 2 → ∀ r, r < 6 → ∀ m, m < 16 →
      wordN 32 (fun j => (outP k).getD j 0) (3312 * u + 544 * r + 32 * m) =
        pk (y r (16 * (2 * k + u) + m) 0) (y r (16 * (2 * k + u) + m) 1) (y r (16 * (2 * k + u) + m) 2)
          (y r (16 * (2 * k + u) + m) 3))
    (outH : List Nat)
    (hH : E.call (wordAt M0 2176) (wordBytes markG ++ readMem M0 2464 64 ++ (List.range 6).flatMap
      (fun r => w1Bytes (y r) (wordAt M0 (3104 + 32 * r)))) = some outH)
    (hHl : outH.length = 136) (hHb : ∀ v ∈ outH, v < 256) :
    Reach E (.run ⟨52307, S, M0, rds⟩)
      (.ret (if readMem M0 2208 32 = outH.take 32 ∧ readMem M0 2240 32 = (outH.drop 16).take 32
        then readMem M0 2272 32 else readMem M0 2304 32)) := by
  obtain ⟨hlen, b0, -, -, -, -, -, -, -, -, -, -, -, ok0, okR, -⟩ := glueG_ok
  have jd (t : Nat) (ht : t ∈ ([52410, 52473, 52536, 52599, 52662, 52725, 52825, 52849] : List Nat)) := hjd t ht
  have s0 := reach_step (st_jumpdest E 52307 S M0 rds (byte_of _ _ _ hg 0 _ (by rw [hlen]; decide) b0))
  have s1 := calls_G2 E hg M0 S rds outT hT hTl outP hP hPl
  generalize hMC : memCallsG M0 outT outP = MC at s1
  have hMCb : ∀ a, MC a < 256 := by rw [← hMC]; exact memCallsG_bytes M0 hM0 outT hTb outP hPb
  have hlowC : ∀ x, 2072 ≤ x → x < LG.zs → MC x = M0 x := by
    intro x _ hx; rw [← hMC]; exact memCallsG_low M0 outT outP x hx
  have s2 := row0_ok E 3104 52410 52849 52307 glueBG hg 88 ok0 (jd 52849 (by simp)) S MC 6544
  have h0 := row_first LG LG_ok M0 MC (w1Of LG M0 y) hMCb hlowC
  have C : RowsCtx E LG 52307 glueBG 52849 offsG M0 MC y := {
    lay := LG_ok
    zs := by decide
    glue := hg
    inv := hi
    plain := inl_plain 3296 inlG_plainB
    jiv := jd 52849 (by simp)
    jret := by
      intro r h1 h2
      rcases (show r = 1 ∨ r = 2 ∨ r = 3 ∨ r = 4 ∨ r = 5 ∨ r = 6 by omega) with rfl | rfl | rfl | rfl | rfl | rfl <;>
        exact jd _ (by simp [offsG])
    rows := by
      intro r h1 h2
      have := List.all_eq_true.mp okR (r - 1) (List.mem_range.mpr (by omega))
      rwa [show r - 1 + 1 = r by omega, show r - 1 + 2 = r + 1 by omega] at this
    bytesC := hMCb
    lowC := hlowC
    lt := hy
    words := by
      intro i hi n hn
      rw [← hMC, show LG.slot (n / 16) = 3328 + 3312 * (n / 16) from rfl]
      have hw := hY (n / 32) (by omega) (n / 16 % 2) (Nat.mod_lt _ (by decide)) i hi (n % 16) (Nat.mod_lt _ (by decide))
      rw [show 16 * (2 * (n / 32) + n / 16 % 2) + n % 16 = n by omega] at hw
      rw [← hw, wordAt_eq]
      apply wordN_shift
      intro j hj
      rw [show 3328 + 3312 * (n / 16) + 544 * i + 32 * (n % 16) + j =
          3328 + 6624 * (n / 32) + (3312 * (n / 16 % 2) + 544 * i + 32 * (n % 16) + j) by omega,
        memCallsG_pair M0 outT outP hPl _ _ (by omega) (by omega)] }
  obtain ⟨T, N5, M5, hr, hs5, hf5, hb5, hw5⟩ := rows_run C S _ 6544 h0 5 (Nat.le_refl _)
  have s3 : Reach E (.run ⟨52849, 52410 :: S, mstore MC 2072 (wordAt MC 3104), 6544⟩) (.run ⟨52725, T, N5, 6544⟩) := hr
  obtain ⟨hlowF, hw1⟩ := final_mem LG_ok M5 N5 hs5 hf5 hw5
  have s4 := final_G2 E hg (jd 52825 (by simp)) N5 hb5 T 6544 M0 hM0 hlowF outH (by
      have split (MF : Nat → Nat) : readMem MF 2464 832 = readMem MF 2464 64 ++ readMem MF (2464 + 64) 768 := by
        have e0 : (832 : Nat) = 64 + 768 := rfl
        unfold readMem
        rw [e0, List.range_add, List.map_append, List.map_map]
        refine congrArg (fun L => List.map _ (List.range 64) ++ L) ?_
        apply List.map_congr_left; intro j _; simp only [Function.comp]; exact congrArg MF (by omega)
      have hw1' : readMem (writeMem N5 3168 (readMem N5 0 128)) (2464 + 64) 768 =
          (List.range 6).flatMap (fun r => w1Bytes (y r) (wordAt M0 (3104 + 32 * r))) := hw1
      have hmu : readMem (writeMem N5 3168 (readMem N5 0 128)) 2464 64 = readMem M0 2464 64 :=
        rm_ext _ _ _ _ _ (fun j hj => hlowF _ (by omega) (show 2464 + j < 2528 by omega))
      rw [split, hw1', hmu, ← List.append_assoc]; exact hH) hHl hHb
  exact reach_trans s0 (reach_trans s1 (reach_trans s2 (reach_trans s3 s4)))

end MLDSA.KS.Q

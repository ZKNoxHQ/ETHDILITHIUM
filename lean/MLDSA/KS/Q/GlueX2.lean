/- SPDX-License-Identifier: MIT
   The tail glue of DFQ65X2 (runtime bytes [13182, 13745) and the inlined
   inverse kernel at 13745), executed in the pc-based model.

   glueX2_run: from the end of the forward kernel, if the terminal returns
   13248 bytes, each slab contract its 3232 bytes and the SHAKE helper 136
   bytes, the contract returns the 32 bytes at 2272 when the first 48
   bytes of the helper output equal c̃ (held at 2208 and 2240), and the 32
   bytes at 2304 otherwise. The helper is called on µ followed by the w1
   bytes of the six rows, each being Noble's w1 encoding of UseHint of the
   row (w1Bytes). The row words y come from the slab outputs. -/
import MLDSA.KS.Q.GlueRun

namespace MLDSA.KS.Q
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Inv

/-! ## Lists and words -/

theorem take_getD (l : List Nat) (n j : Nat) (hj : j < n) : (l.take n).getD j 0 = l.getD j 0 := by
  rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_take_of_lt hj]

theorem drop_take_getD (l : List Nat) (a n j : Nat) (hj : j < n) :
    ((l.drop a).take n).getD j 0 = l.getD (a + j) 0 := by
  rw [take_getD _ _ _ hj, List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_drop]

theorem word_bytes_iff (f g : Nat → Nat) (hf : ∀ x, f x < 256) (hg : ∀ x, g x < 256) (a b : Nat) :
    wordAt f a = wordAt g b ↔ readMem f a 32 = readMem g b 32 := by
  constructor
  · intro h
    apply rm_ext
    intro j hj
    have e1 := wordN_byte f a hf 32 j hj
    have e2 := wordN_byte g b hg 32 j hj
    rw [← wordAt_eq] at e1 e2
    rw [← e1, ← e2, h]
  · intro h
    apply word_congr
    intro j hj
    have := congrArg (fun L => L.getD j 0) h
    simp only [rm_getD _ _ _ _ hj] at this
    exact this

theorem readMem_list (l : List Nat) (n : Nat) (hl : n ≤ l.length) :
    readMem (fun x => l.getD x 0) 0 n = l.take n := by
  apply List.ext_getElem
  · simp [readMem]; omega
  · intro j h1 h2
    simp only [readMem, List.getElem_map, List.getElem_range, Nat.zero_add, List.getElem_take]
    rw [List.getD_eq_getElem?_getD, List.getElem?_eq_getElem (by simp at h2; omega)]
    rfl

/-! ## Memory after the five calls -/

def memCallsX (M0 : Nat → Nat) (outT : List Nat) (outS : Nat → List Nat) : Nat → Nat :=
  writeMem (writeMem (writeMem (writeMem (writeMem M0 3360 outT) 3392 (outS 0)) 6704 (outS 1)) 10016 (outS 2))
    13328 (outS 3)

theorem memCallsX_low (M0 : Nat → Nat) (outT : List Nat) (outS : Nat → List Nat) (x : Nat) (hx : x < 3360) :
    memCallsX M0 outT outS x = M0 x := by
  unfold memCallsX
  rw [wm_out _ _ _ _ (by omega), wm_out _ _ _ _ (by omega), wm_out _ _ _ _ (by omega), wm_out _ _ _ _ (by omega),
    wm_out _ _ _ _ (by omega)]

theorem memCallsX_slab (M0 : Nat → Nat) (outT : List Nat) (outS : Nat → List Nat)
    (hSl : ∀ c, c < 4 → (outS c).length = 3232) (c k : Nat) (hc : c < 4) (hk : k < 3232) :
    memCallsX M0 outT outS (3392 + 3312 * c + k) = (outS c).getD k 0 := by
  unfold memCallsX
  have l0 := hSl 0 (by decide); have l1 := hSl 1 (by decide); have l2 := hSl 2 (by decide)
  have l3 := hSl 3 (by decide)
  rcases (show c = 0 ∨ c = 1 ∨ c = 2 ∨ c = 3 by omega) with rfl | rfl | rfl | rfl
  · rw [wm_out _ _ _ _ (by omega), wm_out _ _ _ _ (by omega), wm_out _ _ _ _ (by omega),
      wm_in _ _ _ _ (by omega) (by omega)]
    exact congrArg (fun i => (outS 0).getD i 0) (by omega)
  · rw [wm_out _ _ _ _ (by omega), wm_out _ _ _ _ (by omega), wm_in _ _ _ _ (by omega) (by omega)]
    exact congrArg (fun i => (outS 1).getD i 0) (by omega)
  · rw [wm_out _ _ _ _ (by omega), wm_in _ _ _ _ (by omega) (by omega)]
    exact congrArg (fun i => (outS 2).getD i 0) (by omega)
  · rw [wm_in _ _ _ _ (by omega) (by omega)]
    exact congrArg (fun i => (outS 3).getD i 0) (by omega)

theorem memCallsX_bytes (M0 : Nat → Nat) (hM0 : ∀ a, M0 a < 256) (outT : List Nat) (hTb : ∀ v ∈ outT, v < 256)
    (outS : Nat → List Nat) (hSb : ∀ c, c < 4 → ∀ v ∈ outS c, v < 256) : ∀ x, memCallsX M0 outT outS x < 256 := by
  unfold memCallsX
  exact wm_bytes _ (wm_bytes _ (wm_bytes _ (wm_bytes _ (wm_bytes _ hM0 _ _ hTb) _ _ (hSb 0 (by decide))) _ _
    (hSb 1 (by decide))) _ _ (hSb 2 (by decide))) _ _ (hSb 3 (by decide))

/-! ## The five calls -/

/-- Offsets in glueBX. -/
def offsX : Nat → Nat
  | 6 => 476
  | r => 161 + 63 * (r - 1)

set_option maxRecDepth 100000 in
theorem callsX_ok : callOK glueBX 1 13248 3360 12288 3360 2144 13248 13732 = true ∧
    (List.range 4).all (fun c => callOK glueBX (30 + 29 * c) 3232 (3392 + 3312 * c) 3312 (3360 + 3312 * c)
      (2336 + 32 * c) 3232 13732) = true := by decide +kernel

theorem calls_X2 (E : Env) (hg : CodeAt E.code 13182 glueBX) (M0 : Nat → Nat) (S : List Nat) (rds : Nat)
    (outT : List Nat) (hT : E.call (wordAt M0 2144) (readMem M0 3360 12288) = some outT) (hTl : outT.length = 13248)
    (outS : Nat → List Nat)
    (hS : ∀ c, c < 4 → E.call (wordAt M0 (2336 + 32 * c)) ((outT.drop (3312 * c)).take 3312) = some (outS c))
    (hSl : ∀ c, c < 4 → (outS c).length = 3232) :
    Reach E (.run ⟨13183, S, M0, rds⟩) (.run ⟨13328, S, memCallsX M0 outT outS, 3232⟩) := by
  obtain ⟨hct, hcs⟩ := callsX_ok
  have cs (c : Nat) (hc : c < 4) := List.all_eq_true.mp hcs c (List.mem_range.mpr hc)
  have tk (l : List Nat) (n : Nat) (h : l.length = n) : l.take n = l := List.take_of_length_le (by omega)
  -- terminal
  have s0 := call_ok E 13182 glueBX hg 1 13248 3360 12288 3360 2144 13248 13732 hct S M0 rds outT hT hTl (by decide)
  rw [tk outT 13248 hTl] at s0
  generalize hM1 : writeMem M0 3360 outT = M1 at s0
  have low1 : ∀ x, x < 3360 → M1 x = M0 x := by intro x hx; rw [← hM1, wm_out _ _ _ _ (by omega)]
  have in1 (c : Nat) (hc : c < 4) : readMem M1 (3360 + 3312 * c) 3312 = (outT.drop (3312 * c)).take 3312 := by
    apply (rm_eq_iff _ _ _ _ (by simp [hTl]; omega)).mpr
    intro j hj
    rw [drop_take_getD _ _ _ _ hj, ← hM1, wm_in _ _ _ _ (by omega) (by omega)]
    exact congrArg (fun i => outT.getD i 0) (by omega)
  have wslot (M : Nat → Nat) (hM : ∀ x, x < 3360 → M x = M0 x) (c : Nat) (hc : c < 4) :
      wordAt M (2336 + 32 * c) = wordAt M0 (2336 + 32 * c) := by
    apply word_congr; intro j hj; exact hM _ (by omega)
  -- slab c: memory before it agrees with M1 on [3360 + 3312 c, +3312) and below 3360
  have slab (c : Nat) (hc : c < 4) (M : Nat → Nat) (hlow : ∀ x, x < 3360 → M x = M0 x)
      (hin : readMem M (3360 + 3312 * c) 3312 = (outT.drop (3312 * c)).take 3312) (pc : Nat) (hpc : pc = 13182 + (30 + 29 * c)) :
      Reach E (.run ⟨pc, S, M, 3232⟩) (.run ⟨pc + 29, S, writeMem M (3392 + 3312 * c) (outS c), 3232⟩) := by
    have h := call_ok E 13182 glueBX hg (30 + 29 * c) 3232 (3392 + 3312 * c) 3312 (3360 + 3312 * c) (2336 + 32 * c) 3232
      13732 (cs c hc) S M 3232 (outS c) (by rw [wslot M hlow c hc, hin]; exact hS c hc) (hSl c hc) (by decide)
    rw [tk _ 3232 (hSl c hc), ← hpc] at h
    exact h
  have s1 := slab 0 (by decide) M1 low1 (in1 0 (by decide)) 13212 rfl
  have st0 : Reach E (.run ⟨13183, S, M0, rds⟩) (.run ⟨13212, S, M1, 13248⟩) := s0
  -- the first slab call happens with rds = 13248
  have s1' : Reach E (.run ⟨13212, S, M1, 13248⟩) (.run ⟨13241, S, writeMem M1 3392 (outS 0), 3232⟩) := by
    have h := call_ok E 13182 glueBX hg 30 3232 3392 3312 3360 2336 3232 13732 (cs 0 (by decide)) S M1 13248 (outS 0)
      (by rw [wslot M1 low1 0 (by decide)]; have := in1 0 (by decide); simp only [Nat.mul_zero, Nat.add_zero] at this
          rw [this]; exact hS 0 (by decide)) (hSl 0 (by decide)) (by decide)
    rw [tk _ 3232 (hSl 0 (by decide))] at h
    exact h
  clear s1
  generalize hM2 : writeMem M1 3392 (outS 0) = M2 at s1'
  have l0 := hSl 0 (by decide)
  have low2 : ∀ x, x < 3360 → M2 x = M0 x := by intro x hx; rw [← hM2, wm_out _ _ _ _ (by omega), low1 x hx]
  have in2 (c : Nat) (hc1 : 1 ≤ c) (hc : c < 4) : readMem M2 (3360 + 3312 * c) 3312 = (outT.drop (3312 * c)).take 3312 := by
    rw [← in1 c hc]; apply rm_ext; intro j hj; rw [← hM2, wm_out _ _ _ _ (by omega)]
  have s2 := slab 1 (by decide) M2 low2 (in2 1 (by decide) (by decide)) 13241 rfl
  generalize hM3 : writeMem M2 (3392 + 3312 * 1) (outS 1) = M3 at s2
  have l1 := hSl 1 (by decide)
  have low3 : ∀ x, x < 3360 → M3 x = M0 x := by intro x hx; rw [← hM3, wm_out _ _ _ _ (by omega), low2 x hx]
  have in3 (c : Nat) (hc1 : 2 ≤ c) (hc : c < 4) : readMem M3 (3360 + 3312 * c) 3312 = (outT.drop (3312 * c)).take 3312 := by
    rw [← in2 c (by omega) hc]; apply rm_ext; intro j hj; rw [← hM3, wm_out _ _ _ _ (by omega)]
  have s3 := slab 2 (by decide) M3 low3 (in3 2 (by decide) (by decide)) 13270 rfl
  generalize hM4 : writeMem M3 (3392 + 3312 * 2) (outS 2) = M4 at s3
  have l2 := hSl 2 (by decide)
  have low4 : ∀ x, x < 3360 → M4 x = M0 x := by intro x hx; rw [← hM4, wm_out _ _ _ _ (by omega), low3 x hx]
  have in4 : readMem M4 (3360 + 3312 * 3) 3312 = (outT.drop (3312 * 3)).take 3312 := by
    rw [← in3 3 (by decide) (by decide)]; apply rm_ext; intro j hj; rw [← hM4, wm_out _ _ _ _ (by omega)]
  have s4 := slab 3 (by decide) M4 low4 in4 13299 rfl
  have e : writeMem M4 (3392 + 3312 * 3) (outS 3) = memCallsX M0 outT outS := by
    rw [← hM4, ← hM3, ← hM2, ← hM1]; rfl
  rw [e] at s4
  exact reach_trans st0 (reach_trans s1' (reach_trans s2 (reach_trans s3 s4)))

/-! ## The final block: w1 of row 5, the SHAKE helper, the comparison -/

def finSegX : List Op := [.push 1 128, .push 0 0, .push 2 3232]
def helperPreX : List Op := [.push 1 48, .push 0 0, .push 2 832, .push 2 2528, .push 2 2176, .mload]

set_option maxRecDepth 100000 in
theorem glueX_ok : glueBX.length = 563 ∧ glueBX.getD 0 0 = 0x5b ∧ glueBX.getD 476 0 = 0x5b ∧
    sliceOK glueBX 477 (asmN finSegX) = true ∧ glueBX.getD 483 0 = 0x5e ∧
    sliceOK glueBX 484 (asmN helperPreX) = true ∧ sliceOK glueBX 497 [0x5a, 0xfa, 0x15, 0x3d] = true ∧
    sliceOK glueBX 501 (asmN (postQ 1 136 2 13732)) = true ∧ glueBX.getD 508 0 = 0x57 ∧
    segOK finSegX = true ∧ segOK helperPreX = true ∧ segOK (postQ 1 136 2 13732) = true ∧
    cmpOK 13721 glueBX 509 539 = true ∧ row0OK 3168 13343 13745 glueBX 146 = true ∧
    (List.range 5).all (fun i => rowOK LX (i + 1) (13182 + offsX (i + 2)) 13745 glueBX (offsX (i + 1))) = true := by
  decide +kernel

theorem final_X2 (E : Env) (hg : CodeAt E.code 13182 glueBX) (hj : E.jd 13721 = true) (N : Nat → Nat)
    (hN : ∀ a, N a < 256) (T : List Nat) (rds : Nat) (M0 : Nat → Nat) (hM0 : ∀ a, M0 a < 256)
    (hlow : ∀ x, 2104 ≤ x → x < 2592 → writeMem N 3232 (readMem N 0 128) x = M0 x)
    (outH : List Nat) (hH : E.call (wordAt M0 2176) (readMem (writeMem N 3232 (readMem N 0 128)) 2528 832) = some outH)
    (hHl : outH.length = 136) (hHb : ∀ v ∈ outH, v < 256) :
    Reach E (.run ⟨13658, T, N, rds⟩)
      (.ret (if readMem M0 2208 32 = outH.take 32 ∧ readMem M0 2240 32 = (outH.drop 16).take 32
        then readMem M0 2272 32 else readMem M0 2304 32)) := by
  obtain ⟨hlen, -, b476, s477, b483, s484, s497, s501, b508, okF, okH, okQ, okC, -, -⟩ := glueX_ok
  have byte (o b : Nat) (ho : o < 563) (hb : glueBX.getD o 0 = b) : E.code (13182 + o) = b :=
    byte_of _ _ _ hg o b (by rw [hlen]; exact ho) hb
  have s0 := reach_step (st_jumpdest E 13658 T N rds (byte 476 _ (by decide) b476))
  have s1 := reach_seg E finSegX (segOK_sound _ okF) 13659 T N rds (3232 :: 0 :: 128 :: T) N
    (codeAt_of_slice _ _ _ hg 477 _ s477) rfl
  have s2 := reach_step (st_mcopy E 13665 3232 0 128 T N rds (byte 483 _ (by decide) b483))
  generalize hMF : writeMem N 3232 (readMem N 0 128) = MF at s2 hlow hH
  have hMFb : ∀ x, MF x < 256 := by rw [← hMF]; exact wm_bytes _ hN _ _ (rm_bytes _ hN _ _)
  have w2176 : wordAt MF 2176 = wordAt M0 2176 := by
    apply word_congr; intro j hj; exact hlow _ (by omega) (by omega)
  have s3 := call_gen E 13666 helperPreX 1 136 2 13732 okH okQ (codeAt_of_slice _ _ _ hg 484 _ s484)
    (codeAt_of_slice _ _ _ hg 497 _ s497) (codeAt_of_slice _ _ _ hg 501 _ s501) (byte 508 _ (by decide) b508)
    T MF rds (wordAt MF 2176) 2528 832 0 48 MF rfl outH (by rw [w2176]; exact hH) hHl
  generalize hMH : writeMem MF 0 (outH.take 48) = MH at s3
  have hMHb : ∀ x, MH x < 256 := by
    rw [← hMH]; exact wm_bytes _ hMFb _ _ (fun v hv => hHb v (List.mem_of_mem_take hv))
  have s4 := cmp_ok E 13721 13182 glueBX hg 509 539 rfl okC hj T MH 136 hMHb
  have hi (a : Nat) (ha1 : 2104 ≤ a) (ha2 : a + 32 ≤ 2592) : readMem MH a 32 = readMem M0 a 32 := by
    apply rm_ext; intro j hj
    rw [← hMH, wm_out _ _ _ _ (by right; simp; omega), hlow _ (by omega) (by omega)]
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

theorem glueX2_run (E : Env) (hg : CodeAt E.code 13182 glueBX) (hi : CodeAt E.code 13745 (invCode 3360))
    (hjd : ∀ t ∈ ([13343, 13406, 13469, 13532, 13595, 13658, 13721, 13745] : List Nat), E.jd t = true)
    (M0 : Nat → Nat) (hM0 : ∀ a, M0 a < 256) (S : List Nat) (rds : Nat)
    (outT : List Nat) (hT : E.call (wordAt M0 2144) (readMem M0 3360 12288) = some outT)
    (hTl : outT.length = 13248) (hTb : ∀ v ∈ outT, v < 256)
    (outS : Nat → List Nat)
    (hS : ∀ c, c < 4 → E.call (wordAt M0 (2336 + 32 * c)) ((outT.drop (3312 * c)).take 3312) = some (outS c))
    (hSl : ∀ c, c < 4 → (outS c).length = 3232) (hSb : ∀ c, c < 4 → ∀ v ∈ outS c, v < 256)
    (y : Nat → Nat → Nat → Nat) (hy : ∀ r n l, y r n l < 8380417)
    (hY : ∀ c, c < 4 → ∀ r, r < 6 → ∀ m, m < 16 → wordN 32 (fun j => (outS c).getD j 0) (544 * r + 32 * m) =
      pk (y r (16 * c + m) 0) (y r (16 * c + m) 1) (y r (16 * c + m) 2) (y r (16 * c + m) 3))
    (outH : List Nat)
    (hH : E.call (wordAt M0 2176) (readMem M0 2528 64 ++ (List.range 6).flatMap
      (fun r => w1Bytes (y r) (wordAt M0 (3168 + 32 * r)))) = some outH)
    (hHl : outH.length = 136) (hHb : ∀ v ∈ outH, v < 256) :
    Reach E (.run ⟨13182, S, M0, rds⟩)
      (.ret (if readMem M0 2208 32 = outH.take 32 ∧ readMem M0 2240 32 = (outH.drop 16).take 32
        then readMem M0 2272 32 else readMem M0 2304 32)) := by
  obtain ⟨hlen, b0, -, -, -, -, -, -, -, -, -, -, -, ok0, okR⟩ := glueX_ok
  have jd (t : Nat) (ht : t ∈ ([13343, 13406, 13469, 13532, 13595, 13658, 13721, 13745] : List Nat)) := hjd t ht
  -- calls
  have s0 := reach_step (st_jumpdest E 13182 S M0 rds (byte_of _ _ _ hg 0 _ (by rw [hlen]; decide) b0))
  have s1 := calls_X2 E hg M0 S rds outT hT hTl outS hS hSl
  generalize hMC : memCallsX M0 outT outS = MC at s1
  have hMCb : ∀ a, MC a < 256 := by rw [← hMC]; exact memCallsX_bytes M0 hM0 outT hTb outS hSb
  have hlowC : ∀ x, 2072 ≤ x → x < LX.zs → MC x = M0 x := by
    intro x _ hx; rw [← hMC]; exact memCallsX_low M0 outT outS x hx
  -- row 0
  have s2 := row0_ok E 3168 13343 13745 13182 glueBX hg 146 ok0 (jd 13745 (by simp)) S MC 3232
  have h0 := row_first LX LX_ok M0 MC (w1Of LX M0 y) hMCb hlowC
  -- the rows
  have C : RowsCtx E LX 13182 glueBX 13745 offsX M0 MC y := {
    lay := LX_ok
    zs := by decide
    glue := hg
    inv := hi
    plain := inl_plain 3360 inlX_plainB
    jiv := jd 13745 (by simp)
    jret := by
      intro r h1 h2
      rcases (show r = 1 ∨ r = 2 ∨ r = 3 ∨ r = 4 ∨ r = 5 ∨ r = 6 by omega) with rfl | rfl | rfl | rfl | rfl | rfl <;>
        exact jd _ (by simp [offsX])
    rows := by
      intro r h1 h2
      have := List.all_eq_true.mp okR (r - 1) (List.mem_range.mpr (by omega))
      rwa [show r - 1 + 1 = r by omega, show r - 1 + 2 = r + 1 by omega] at this
    bytesC := hMCb
    lowC := hlowC
    lt := hy
    words := by
      intro i hi n hn
      rw [← hMC, show LX.slot (n / 16) = 3392 + 3312 * (n / 16) from rfl]
      have hw := hY (n / 16) (by omega) i hi (n % 16) (Nat.mod_lt _ (by decide))
      rw [show 16 * (n / 16) + n % 16 = n by omega] at hw
      rw [← hw, wordAt_eq]
      apply wordN_shift
      intro j hj
      rw [show 3392 + 3312 * (n / 16) + 544 * i + 32 * (n % 16) + j = 3392 + 3312 * (n / 16) + (544 * i + 32 * (n % 16) + j) by omega,
        memCallsX_slab M0 outT outS hSl _ _ (by omega) (by omega)] }
  obtain ⟨T, N5, M5, hr, hs5, hf5, hb5, hw5⟩ := rows_run C S _ 3232 h0 5 (Nat.le_refl _)
  have s3 : Reach E (.run ⟨13745, 13343 :: S, mstore MC 2072 (wordAt MC 3168), 3232⟩) (.run ⟨13658, T, N5, 3232⟩) := hr
  -- final
  obtain ⟨hlowF, hw1⟩ := final_mem LX_ok M5 N5 hs5 hf5 hw5
  have s4 := final_X2 E hg (jd 13721 (by simp)) N5 hb5 T 3232 M0 hM0 hlowF outH (by
      have e : readMem (writeMem N5 3232 (readMem N5 0 128)) 2528 832 =
          readMem M0 2528 64 ++ (List.range 6).flatMap (fun r => w1Bytes (y r) (wordAt M0 (3168 + 32 * r))) := by
        have split (MF : Nat → Nat) : readMem MF 2528 832 = readMem MF 2528 64 ++ readMem MF (2528 + 64) 768 := by
          have e0 : (832 : Nat) = 64 + 768 := rfl
          unfold readMem
          rw [e0, List.range_add, List.map_append, List.map_map]
          refine congrArg (fun L => List.map _ (List.range 64) ++ L) ?_
          apply List.map_congr_left; intro j _; simp only [Function.comp]; exact congrArg MF (by omega)
        have hw1' : readMem (writeMem N5 3232 (readMem N5 0 128)) (2528 + 64) 768 =
            (List.range 6).flatMap (fun r => w1Bytes (y r) (wordAt M0 (3168 + 32 * r))) := hw1
        have hmu : readMem (writeMem N5 3232 (readMem N5 0 128)) 2528 64 = readMem M0 2528 64 :=
          rm_ext _ _ _ _ _ (fun j hj => hlowF _ (by omega) (show 2528 + j < 2592 by omega))
        rw [split, hw1', hmu]
      rw [e]; exact hH) hHl hHb
  exact reach_trans s0 (reach_trans s1 (reach_trans s2 (reach_trans s3 s4)))

end MLDSA.KS.Q

/- SPDX-License-Identifier: MIT
   The tail of DFS44G3 up to its last hash, from 19049 to 23108, with the memory that it leaves: the guard on z at 21062,
   then the four rows of w1 at 2496 (the last one still at 0). These are the runs of L16g and L16j cut before the last call
   of the helper, and the content of the memory from the proofs of L16m (`tail_gen`, `tail_refillG`). -/
import L16m.TailRG

set_option autoImplicit false

namespace L16g.T
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Deep
open L16b (Arg aval decIn fwdOut fwdE residVals)
open L16c (invB)

/-- The four rows, up to the return of the last call of s_inv. -/
theorem rows_to (E : Env3) (TC : TCode E) (CI : CodeAt E.toEnv.code 39897 invB) (f : Arg → Nat)
    (hf : ∀ i, i < 24 → f (.v i) = residVals.getD i 0) (W0 : Nat → Nat) (S : List Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨39897, wordAt W0 0xc40 :: 0x59ed :: ((fwdOut.tail.drop 128).map f ++ S), W0, rds⟩ buf
      ⟨23108, (fwdOut.tail.drop 128).map f ++ S, invMem (rowW W0 3) (wordAt (rowW W0 3) 3232), rds⟩ buf := by
  have hs := resid_stack f hf
  have r0 := inv_call E CI W0 (wordAt W0 0xc40) 0x59ed (fun j => f (.v (24 + j))) S rds buf (TC.jd 23021 (by decide))
  rw [← hs] at r0
  have w0 := pW0F E TC f S (invMem W0 (wordAt W0 0xc40)) rds buf
  have r1 := inv_call E CI (rowW W0 1) (wordAt (rowW W0 1) 0xc60) 0x5a0a (fun j => f (.v (24 + j))) S rds buf
    (TC.jd 23050 (by decide))
  rw [← hs] at r1
  have w1 := pW1F E TC f S (invMem (rowW W0 1) (wordAt (rowW W0 1) 0xc60)) rds buf
  have r2 := inv_call E CI (rowW W0 2) (wordAt (rowW W0 2) 0xc80) 0x5a27 (fun j => f (.v (24 + j))) S rds buf
    (TC.jd 23079 (by decide))
  rw [← hs] at r2
  have w2 := pW2F E TC f S (invMem (rowW W0 2) (wordAt (rowW W0 2) 0xc80)) rds buf
  have r3 := inv_call E CI (rowW W0 3) (wordAt (rowW W0 3) 0xca0) 0x5a44 (fun j => f (.v (24 + j))) S rds buf
    (TC.jd 23108 (by decide))
  rw [← hs] at r3
  exact run_trans r0 (run_trans w0 (run_trans r1 (run_trans w1 (run_trans r2 (run_trans w2 r3)))))

end L16g.T

namespace L16m
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q MLDSA.KS.Host
open MLDSA.KS.Dec (bt accepted)
open MLDSA.KS.H44 (kHint44 kHint44_idx kHint44_cnt core_cases44 fields44 cmp32)
open MLDSA.KS.L5e (idxOf44 cntOf44)
open L16d.H (AtTail MARK hOf)
open L16g.T (kMem kOut fC rowW invMem word_congr)
open L16h
open L16j

/-- What the tail reads in the memory of the host, but for the parts of the last hash. -/
structure HMemG (E : Env3) (sg : Nat) (B : List Nat) (M0 : Nat → Nat) : Prop where
  bytes : ∀ a, M0 a < 256
  zero : ∀ a, 96 ≤ a → a < 2048 → M0 a = 0
  z : ∀ i, i < 2304 → M0 (10912 + i) = (E.toEnv.cd (sg + 32 + i)).toNat
  hB : ∀ t, t < 128 → M0 (3136 + t) = B.getD t 0
  root : wordAt M0 0x920 = E.sload 0

/-- The run of the tail to its guard, and to its last hash when the guard accepts. `M`: the memory at 19049. -/
structure Mid44 (E : Env3) (key : Key) (sig : Bytes) (hr : Rows) (c : Nat → Nat) (R : List Nat) (M : Nat → Nat) (rds : Nat)
    (buf : List Nat) (a0 a1 a2 a3 : Nat) (st : List Nat) (M4 : Nat → Nat) : Prop where
  len : st.length = 24
  run : Run E ⟨19049, R, M, rds⟩ buf ⟨21062, a3 :: a2 :: a1 :: a0 :: (st ++ R), M4, rds⟩ buf
  frame : ∀ x, 213 ≤ x → x < 3264 → M4 x = M x
  good : L16b.guardVal a0 a1 a2 a3 = 0 ↔ goodN .l44 (fields .l44 sig) = true
  next : goodN .l44 (fields .l44 sig) = true → ∃ (st' : List Nat) (MF : Nat → Nat) (rds' : Nat) (buf' : List Nat), st'.length = 28 ∧
    Run E ⟨21062, a3 :: a2 :: a1 :: a0 :: (st ++ R), M4, rds⟩ buf ⟨23108, st' ++ R, MF, rds'⟩ buf' ∧
    (∀ x, MF x < 256) ∧ (∀ x, 2080 ≤ x → x < 2496 → MF x = M x) ∧ (∀ x, 13632 ≤ x → MF x = M x) ∧
    readMem (L16g.T.mcopyM MF 0xc00 0 192) 0x9c0 768 = (wN .l44 key (fields .l44 sig) hr c).map UInt8.toNat

theorem fin_rows (W0 : Nat → Nat) : readMem (L16g.T.mcopyM (invMem (rowW W0 3) (wordAt (rowW W0 3) 3232)) 0xc00 0 192) 0x9c0 768 =
    (List.range 4).flatMap (fun i => (List.range 192).map (rowB W0 i)) := by
  apply rm_of_getD _ _ _ _ (by simp only [List.length_flatMap, List.length_map, List.length_range]; rfl)
  intro t ht
  rw [getD_flat4 _ _ ht]
  by_cases h : t < 576
  · rw [L16g.T.mcopyM_out _ _ _ _ _ (Or.inl (by omega)), invMem_hi _ _ _ (by omega),
      show 0x9c0 + t = 2496 + 192 * (t / 192) + t % 192 by omega, rowW_rows W0 3 (by decide) _ _ (by omega) (Nat.mod_lt _ (by decide))]
  · rw [show 0x9c0 + t = 0xc00 + t % 192 by omega, L16g.T.mcopyM_in _ _ _ _ _ (Nat.mod_lt _ (by decide)), Nat.zero_add, show t / 192 = 3 by omega]

theorem drop4 (f : L16b.Arg → Nat) (S : List Nat) : (L16b.fwdOut.tail.drop 128).map f ++ S =
    f (.v 27) :: f (.v 26) :: f (.v 25) :: f (.v 24) :: ((L16b.fwdOut.tail.drop 132).map f ++ S) := rfl

set_option maxHeartbeats 4000000 in
/-- The tail after the first block of the challenge. -/
theorem tailMid (E : Env3) (key : Key) (helper : Nat)
    (TC : L16g.T.TCode E) (C44 : L16b.Code44 E) (CI : CodeAt E.toEnv.code 39897 L16c.invB)
    (KC : KeyCall E (E.sload 0) key)
    (sg : Nat) (sig : Bytes) (hs : SigAt E.toEnv.cd sg sig) (hl : sig.length = 2420) (hr : Rows)
    (B : List Nat) (hBw : ∀ r, r < 4 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (hr[r]?.getD (fun _ => false)) k)
    (M0 : Nat → Nat) (HM0 : HMemG E sg B M0)
    (out0 : List Nat) (hol : out0.length = 136) (hob : ∀ v ∈ out0, v < 256) (c : Nat → Nat)
    (hc : sampleNoble .l44 (MLDSA.KS.Rec.sgnOf out0) (out0.drop 8) = some c)
    (M : Nat → Nat) (hT : AtTail E helper sg M0 out0 M) (R buf : List Nat) :
    ∃ a0 a1 a2 a3 st M4, Mid44 E key sig hr c R M 136 buf a0 a1 a2 a3 st M4 := by
  have hMH : ∀ a, (a < 0x860 ∨ 0x8c0 ≤ a) → (a < 0xcc0 ∨ 0xce0 ≤ a) → (a < 0x33f8 ∨ 0x3540 ≤ a) →
      M a = M0 a := hT.frame
  obtain ⟨w, D, M4, f3, hg, hD, hE, hfr, hb4, hacc, hres, R1⟩ := L16g.T.resp_run E TC C44 M R buf hT.bytes
    (fun x h1 h2 => by
      rw [hMH x (Or.inl (by omega)) (Or.inl (by omega)) (Or.inl (by omega)),
        HM0.zero x (by omega) (by omega)])
  have hsz4 : wordAt M4 0x860 = 128 := by
    rw [← hT.size]; exact word_congr _ _ _ (fun i h1 h2 => hfr _ (by omega) (by omega))
  have hM4 : ∀ x, 213 ≤ x → x < 3264 → M4 x = M x := fun x h1 h2 => hfr x (Or.inr h1) (Or.inl h2)
  -- the responses
  have hDb : ∀ r, r < 4 → ∀ i, i < 576 → D r (10912 + i) = (((sig.drop 32).take 2304).getD (576 * r + i) 0).toNat := by
    intro r hr4 i hi
    rw [hD r hr4 i hi, show 10912 + 576 * r + i = 10912 + (576 * r + i) by omega,
      hMH _ (Or.inr (by omega)) (Or.inr (by omega)) (Or.inl (by omega)), HM0.z _ (by omega),
      getD_take' _ _ _ _ (by omega), getD_drop', show sg + 32 + (576 * r + i) = sg + (32 + (576 * r + i)) by omega,
      hs _ (by omega)]
  have hG := guard_good w D ((sig.drop 32).take 2304) hg hDb
  rw [← fields44 sig] at hG
  rw [drop4 f3 R] at R1
  rw [← hacc 3 (by omega), ← hacc 2 (by omega), ← hacc 1 (by omega), ← hacc 0 (by omega)] at hG
  refine ⟨f3 (.v 24), f3 (.v 25), f3 (.v 26), f3 (.v 27), (L16b.fwdOut.tail.drop 132).map f3, M4, ⟨rfl, R1, hM4, hG, ?_⟩⟩
  intro hgt
  have hguard := hG.mpr hgt
  -- the challenge
  obtain ⟨w1, w2, -, -, -, -, hd1, hd2, e1, e2, e3, e4⟩ := hT.draws
  have hw : ∀ a, 0x34c0 ≤ a → a < 0x3540 → wordAt M4 a = wordAt M a := fun a h1 h2 =>
    word_congr M4 M a (fun x h3 h4 => hfr x (Or.inr (by omega)) (Or.inr (by omega)))
  obtain ⟨hcq, hld⟩ := chal_words M4 out0 w1 w2
    (fun a h1 h2 => by
      rw [hM4 a (by omega) (by omega), hMH a (Or.inl (by omega)) (Or.inl (by omega)) (Or.inl (by omega)),
        HM0.zero a (by omega) h2])
    hol hob hd1 hd2
    (by rw [hw _ (by decide) (by decide)]; exact e1) (by rw [hw _ (by decide) (by decide)]; exact e2)
    (by rw [hw _ (by decide) (by decide)]; exact e3) (by rw [hw _ (by decide) (by decide)]; exact e4) c hc
  -- the five inputs of the forward kernel
  have hf4 : ∀ v, v < 64 → L16g.T.ldW (L16g.T.chMem M4) v = L16a.xword (L16f.fW (fields .l44 sig) c 4) v := by
    intro v hv
    rw [hld v hv]
    congr 1
    funext k
    unfold L16f.fW
    rw [if_neg (by decide), Nat.mod_eq_of_lt (hcq k)]
  have hfj : ∀ j, j < 4 → ∀ k, k < 256 → L16b.liftF (D j) k = L16f.fW (fields .l44 sig) c j k := by
    intro j hj k hk
    rw [liftF_field (D j) _ j (hDb j hj) k hk]
    unfold L16f.fW
    rw [if_pos hj]
    rfl
  have hcol : ∀ j n, j < 5 → n < 64 → wordAt (kMem f3 M4) (3264 + 2048 * j + 32 * n) =
      L16a.fwdE (L16a.xword (L16f.fW (fields .l44 sig) c j)) n := by
    intro j n hj hn
    by_cases h4 : j < 4
    · rw [word_congr (kMem f3 M4) M4 _ (fun x h1 h2 => kMem_lo f3 M4 x (by omega) (by omega)), hE j n h4 hn,
        fwdE_b, xword_b]
      exact fwdE_congr _ _ (fun v hv => xword_congr _ _ (hfj j h4) v hv) n
    · obtain rfl : j = 4 := by omega
      have hv : fC f3 M4 (.v (L16b.fwdE.getD n 0)) = L16a.fwdE (L16g.T.ldW (L16g.T.chMem M4)) n := by
        rw [← fwdE_b]; exact fwdVal_out _ _ n hn
      unfold L16g.T.kMem
      rw [L16g.T.colSt_word _ 4 _ n hn (by rw [hv]; exact phaseU_lt _), hv]
      exact fwdE_congr _ _ hf4 n
  -- the call of the key contract
  have hkb : ∀ x, kMem f3 M4 x < 256 := fun x => by
    unfold L16g.T.kMem; exact L16g.T.colSt_lt _ (chMem_lt M4 hb4) 4 _ x
  have hroot : wordAt (kMem f3 M4) 0x920 = E.sload 0 := by
    rw [word_congr _ M0 _ (fun x h1 h2 => by
      rw [kMem_lo f3 M4 x (by omega) (by omega), hM4 x (by omega) (by omega),
        hMH x (Or.inr (by omega)) (Or.inl (by omega)) (Or.inl (by omega))])]
    exact HM0.root
  obtain ⟨out1, hc1, hl1, hb1, hw1⟩ := KC.call (readMem (kMem f3 M4) 0xcc0 0x2800)
    (Rec.rm_lt _ _ _ hkb) (rm_length _ _ _)
  -- the memory after the key contract
  have hW0 : ∀ x, 2048 ≤ x → x < 3264 → kOut f3 M4 out1 x = M x := fun x h1 h2 => by
    rw [kOut_lo f3 M4 out1 x h1 h2, hM4 x (by omega) h2]
  have hW0b : ∀ x, kOut f3 M4 out1 x < 256 := fun x =>
    L16g.T.writeMem_lt' _ hkb _ _ (take_lt _ _ hb1) x
  have hKin : ∀ j n, j < 5 → n < 64 →
      wordAt (fun x => (readMem (kMem f3 M4) 0xcc0 0x2800).getD x 0) (2048 * j + 32 * n) =
        L16a.fwdE (L16a.xword (L16f.fW (fields .l44 sig) c j)) n := by
    intro j n hj hn
    rw [← hcol j n hj hn]
    apply word_shift_congr
    intro t ht
    show (readMem (kMem f3 M4) 0xcc0 0x2800).getD (2048 * j + 32 * n + t) 0 = _
    rw [rm_getD _ _ _ _ (by omega)]
    congr 1
    omega
  -- the rows
  have hrow : ∀ i, i < 4 →
      (List.range 192).map (fun d => UInt8.ofNat (rowB (kOut f3 M4 out1) i d)) =
        nobleRow .l44 key (responseN .l44 (fields .l44 sig)) (transformN false c) hr i := by
    intro i hi
    have hDi : ∀ idx, idx < 64 → L16c.Dw (rowW (kOut f3 M4 out1) i) idx =
        L16a.slabOut (fun j n => L16a.fwdE (L16a.xword (L16f.fW (fields .l44 sig) c j)) n)
          (fun n i j => L16a.slabConst (L16a.fromNtt (L16f.keyHat key i j) n) n) i idx := by
      intro idx hidx
      show wordAt (rowW (kOut f3 M4 out1) i) (3264 + 32 * idx) = _
      have e : wordAt (rowW (kOut f3 M4 out1) i) (3264 + 32 * idx) = wordAt (fun x => out1.getD x 0) (2048 * i + 32 * idx) := by
        apply word_shift_congr
        intro t ht
        rw [show 3264 + 32 * idx + t = 3264 + (32 * idx + t) by omega, rowW_zs _ _ _ (by omega) (by omega)]
        unfold L16g.T.kOut
        rw [wm_in _ _ _ _ (by omega) (by rw [List.length_take, hl1]; omega), getD_take' _ _ _ _ (by omega)]
        congr 1
        omega
      rw [e, hw1 i idx hi hidx]
      exact slabOut_congr _ _ _ hKin i idx
    have hMw : maskW (kOut f3 M4 out1) i = wordN 32 (fun x => B.getD x 0) (32 * i) := by
      show wordAt (rowW (kOut f3 M4 out1) i) (3136 + 32 * i) = _
      rw [word_congr _ (kOut f3 M4 out1) _ (fun x h1 h2 => rowW_mid _ _ _ (by omega) (Or.inr ⟨by omega, by omega⟩)),
        word_congr _ M0 _ (fun x h1 h2 => by
          rw [hW0 x (by omega) (by omega), hMH x (Or.inr (by omega)) (Or.inl (by omega)) (Or.inl (by omega))]),
        ← wordAt_eq]
      apply word_shift_congr
      intro t ht
      rw [show 3136 + 32 * i + t = 3136 + (32 * i + t) by omega, HM0.hB _ (by omega)]
    have R := L16f.row_nobleRow key (fields .l44 sig) c hr i (L16f.fW (fields .l44 sig) c) (L16f.fW_le _ c)
      (L16f.fW_z _ c) (L16f.fW_c _ c) (rowW (kOut f3 M4 out1) i) hDi (maskW (kOut f3 M4 out1) i)
      (Rec.wordAt_lt _ _ (rowW_lt _ hW0b i))
      (fun k hk => by rw [hMw]; exact hBw i hi k)
    rw [← R]
    rfl
  have hrows : (List.range 4).flatMap (fun i => (List.range 192).map (rowB (kOut f3 M4 out1) i)) =
      (wN .l44 key (fields .l44 sig) hr c).map UInt8.toNat := by
    rw [L16f.wN_rows, List.map_flatMap, flat4, flat4]
    rw [map_rowB _ (rowB_lt _ hW0b 0), map_rowB _ (rowB_lt _ hW0b 1), map_rowB _ (rowB_lt _ hW0b 2),
      map_rowB _ (rowB_lt _ hW0b 3), hrow 0 (by decide), hrow 1 (by decide), hrow 2 (by decide), hrow 3 (by decide)]
  -- the runs
  have G := L16b.guard_ok E C44 _ _ _ _ ((L16b.fwdOut.tail.drop 132).map f3 ++ R) M4 136 buf hguard
  rw [← drop4 f3 R] at G
  have K := L16g.T.ch_key_run E TC C44 f3 hres M4 R 136 buf hsz4 out1 (by rw [hroot]; exact hc1) hl1
  have W := L16g.T.rows_to E TC CI (fC f3 M4) (L16g.T.fC_res f3 hres M4) (kOut f3 M4 out1) R out1.length out1
  rw [← drop4 f3 R]
  refine ⟨_, _, _, _, rfl, run_trans G (run_trans K W), fun x => mstoreAll_lt _ _ (rowW_lt _ hW0b 3) x, ?_, ?_, (fin_rows _).trans hrows⟩
  · intro x h1 h2
    rw [invMem_hi _ _ _ (by omega), rowW_mid _ _ _ (by decide) (Or.inl ⟨by omega, h2⟩)]
    exact hW0 x (by omega) (by omega)
  · intro x h
    rw [invMem_hi _ _ _ (by omega), rowW_hi _ _ _ (by decide) (by omega)]
    unfold L16g.T.kOut
    rw [wm_out _ _ _ _ (Or.inr (by rw [List.length_take]; omega))]
    unfold L16g.T.kMem
    rw [L16g.T.colSt_out _ _ _ _ (Or.inr (by omega)), chMem_hi _ _ (by omega)]
    exact hfr x (Or.inr (by omega)) (Or.inr (by omega))

set_option maxHeartbeats 4000000 in
/-- The tail after a challenge that needs more than one block. -/
theorem tailMidR (E : Env3) (key : Key)
    (TC : L16g.T.TCode E) (C44 : L16b.Code44 E) (CI : CodeAt E.toEnv.code 39897 L16c.invB)
    (KC : KeyCall E (E.sload 0) key)
    (sg : Nat) (sig : Bytes) (hs : SigAt E.toEnv.cd sg sig) (hl : sig.length = 2420) (hr : Rows)
    (B : List Nat) (hBw : ∀ r, r < 4 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (hr[r]?.getD (fun _ => false)) k)
    (M0 : Nat → Nat) (HM0 : HMemG E sg B M0)
    (c : Nat → Nat) (hcq : ∀ k, c k < q)
    (M : Nat → Nat) (hMb : ∀ a, M a < 256)
    (hMH : ∀ a, 96 ≤ a → a < 0x33f8 → (a < 0x860 ∨ 0x8c0 ≤ a) → (a < 0xcc0 ∨ 0xce0 ≤ a) → M a = M0 a)
    (hsz : wordAt M 0x860 = 2048) (hP : PolyAt M 0x34c0 (fun k => c (Ball.lane k))) (R : List Nat) (rds : Nat) (buf : List Nat) :
    ∃ a0 a1 a2 a3 st M4, Mid44 E key sig hr c R M rds buf a0 a1 a2 a3 st M4 := by
  obtain ⟨w, D, M4, f3, hg, hD, hE, hfr, hb4, hacc, hres, R1⟩ := L16g.T.resp_runR E TC C44 M R buf rds hMb
    (fun x h1 h2 => by
      rw [hMH x (by omega) (by omega) (Or.inl (by omega)) (Or.inl (by omega)),
        HM0.zero x (by omega) (by omega)])
  have hsz4 : wordAt M4 0x860 = 2048 := by
    rw [← hsz]; exact word_congr _ _ _ (fun i h1 h2 => hfr _ (by omega) (by omega))
  have hM4 : ∀ x, 213 ≤ x → x < 3264 → M4 x = M x := fun x h1 h2 => hfr x (Or.inr h1) (Or.inl h2)
  -- the responses
  have hDb : ∀ r, r < 4 → ∀ i, i < 576 → D r (10912 + i) = (((sig.drop 32).take 2304).getD (576 * r + i) 0).toNat := by
    intro r hr4 i hi
    rw [hD r hr4 i hi, show 10912 + 576 * r + i = 10912 + (576 * r + i) by omega,
      hMH _ (by omega) (by omega) (Or.inr (by omega)) (Or.inr (by omega)), HM0.z _ (by omega),
      getD_take' _ _ _ _ (by omega), getD_drop', show sg + 32 + (576 * r + i) = sg + (32 + (576 * r + i)) by omega,
      hs _ (by omega)]
  have hG := guard_good w D ((sig.drop 32).take 2304) hg hDb
  rw [← fields44 sig] at hG
  rw [drop4 f3 R] at R1
  rw [← hacc 3 (by omega), ← hacc 2 (by omega), ← hacc 1 (by omega), ← hacc 0 (by omega)] at hG
  refine ⟨f3 (.v 24), f3 (.v 25), f3 (.v 26), f3 (.v 27), (L16b.fwdOut.tail.drop 132).map f3, M4, ⟨rfl, R1, hM4, hG, ?_⟩⟩
  intro hgt
  have hguard := hG.mpr hgt
  -- the challenge
  have hP4 : PolyAt M4 0x34c0 (fun k => c (Ball.lane k)) :=
    poly_frame M M4 0x34c0 _ hP (fun x h1 h2 => hfr x (Or.inr (by omega)) (Or.inr (by omega)))
  have h04 : ∀ i, i < 4 → M4 (252 + i) = 0 := fun i hi => by
    rw [hM4 _ (by omega) (by omega), hMH _ (by omega) (by omega) (Or.inl (by omega)) (Or.inl (by omega)),
      HM0.zero _ (by omega) (by omega)]
  have hf4 : ∀ v, v < 64 → L16g.T.ldW (rawMem M4) v = L16a.xword (L16f.fW (fields .l44 sig) c 4) v := by
    intro v hv
    rw [ldW_raw M4 hb4 c hP4 hcq h04 v hv]
    congr 1
    funext k
    unfold L16f.fW
    rw [if_neg (by decide), Nat.mod_eq_of_lt (hcq k)]
  have kMem_lo : ∀ x, 2080 ≤ x → x < 11456 → kMemR f3 M4 x = M4 x := fun x h1 h2 => by
    unfold kMemR
    rw [L16g.T.colSt_out _ _ _ _ (Or.inl (by omega)), rawMem_out M4 hb4 c hP4 hcq x (Or.inr (by omega))]
  -- the five inputs of the forward kernel
  have hfj : ∀ j, j < 4 → ∀ k, k < 256 → L16b.liftF (D j) k = L16f.fW (fields .l44 sig) c j k := by
    intro j hj k hk
    rw [liftF_field (D j) _ j (hDb j hj) k hk]
    unfold L16f.fW
    rw [if_pos hj]
    rfl
  have hcol : ∀ j n, j < 5 → n < 64 → wordAt (kMemR f3 M4) (3264 + 2048 * j + 32 * n) =
      L16a.fwdE (L16a.xword (L16f.fW (fields .l44 sig) c j)) n := by
    intro j n hj hn
    by_cases h4 : j < 4
    · rw [word_congr (kMemR f3 M4) M4 _ (fun x h1 h2 => kMem_lo x (by omega) (by omega)), hE j n h4 hn,
        fwdE_b, xword_b]
      exact fwdE_congr _ _ (fun v hv => xword_congr _ _ (hfj j h4) v hv) n
    · obtain rfl : j = 4 := by omega
      have hv : fCR f3 M4 (.v (L16b.fwdE.getD n 0)) = L16a.fwdE (L16g.T.ldW (rawMem M4)) n := by
        rw [← fwdE_b]; exact fwdVal_out _ _ n hn
      unfold kMemR
      rw [L16g.T.colSt_word _ 4 _ n hn (by rw [hv]; exact phaseU_lt _), hv]
      exact fwdE_congr _ _ hf4 n
  -- the call of the key contract
  have hkb : ∀ x, kMemR f3 M4 x < 256 := fun x => by
    unfold kMemR; exact L16g.T.colSt_lt _ (rawMem_lt M4 hb4 c hP4 hcq) 4 _ x
  have hroot : wordAt (kMemR f3 M4) 0x920 = E.sload 0 := by
    rw [word_congr _ M0 _ (fun x h1 h2 => by
      rw [kMem_lo x (by omega) (by omega), hM4 x (by omega) (by omega),
        hMH x (by omega) (by omega) (Or.inr (by omega)) (Or.inl (by omega))])]
    exact HM0.root
  obtain ⟨out1, hc1, hl1, hb1, hw1⟩ := KC.call (readMem (kMemR f3 M4) 0xcc0 0x2800)
    (Rec.rm_lt _ _ _ hkb) (rm_length _ _ _)
  -- the memory after the key contract
  have hW0 : ∀ x, 2080 ≤ x → x < 3264 → kOutR f3 M4 out1 x = M x := fun x h1 h2 => by
    unfold kOutR
    rw [wm_out _ _ _ _ (Or.inl (by omega)), kMem_lo x h1 (by omega), hM4 x (by omega) h2]
  have hW0b : ∀ x, kOutR f3 M4 out1 x < 256 := fun x =>
    L16g.T.writeMem_lt' _ hkb _ _ (take_lt _ _ hb1) x
  have hKin : ∀ j n, j < 5 → n < 64 →
      wordAt (fun x => (readMem (kMemR f3 M4) 0xcc0 0x2800).getD x 0) (2048 * j + 32 * n) =
        L16a.fwdE (L16a.xword (L16f.fW (fields .l44 sig) c j)) n := by
    intro j n hj hn
    rw [← hcol j n hj hn]
    apply word_shift_congr
    intro t ht
    show (readMem (kMemR f3 M4) 0xcc0 0x2800).getD (2048 * j + 32 * n + t) 0 = _
    rw [rm_getD _ _ _ _ (by omega)]
    congr 1
    omega
  -- the rows
  have hrow : ∀ i, i < 4 →
      (List.range 192).map (fun d => UInt8.ofNat (rowB (kOutR f3 M4 out1) i d)) =
        nobleRow .l44 key (responseN .l44 (fields .l44 sig)) (transformN false c) hr i := by
    intro i hi
    have hDi : ∀ idx, idx < 64 → L16c.Dw (rowW (kOutR f3 M4 out1) i) idx =
        L16a.slabOut (fun j n => L16a.fwdE (L16a.xword (L16f.fW (fields .l44 sig) c j)) n)
          (fun n i j => L16a.slabConst (L16a.fromNtt (L16f.keyHat key i j) n) n) i idx := by
      intro idx hidx
      show wordAt (rowW (kOutR f3 M4 out1) i) (3264 + 32 * idx) = _
      have e : wordAt (rowW (kOutR f3 M4 out1) i) (3264 + 32 * idx) = wordAt (fun x => out1.getD x 0) (2048 * i + 32 * idx) := by
        apply word_shift_congr
        intro t ht
        rw [show 3264 + 32 * idx + t = 3264 + (32 * idx + t) by omega, rowW_zs _ _ _ (by omega) (by omega)]
        unfold kOutR
        rw [wm_in _ _ _ _ (by omega) (by rw [List.length_take, hl1]; omega), getD_take' _ _ _ _ (by omega)]
        congr 1
        omega
      rw [e, hw1 i idx hi hidx]
      exact slabOut_congr _ _ _ hKin i idx
    have hMw : maskW (kOutR f3 M4 out1) i = wordN 32 (fun x => B.getD x 0) (32 * i) := by
      show wordAt (rowW (kOutR f3 M4 out1) i) (3136 + 32 * i) = _
      rw [word_congr _ (kOutR f3 M4 out1) _ (fun x h1 h2 => rowW_mid _ _ _ (by omega) (Or.inr ⟨by omega, by omega⟩)),
        word_congr _ M0 _ (fun x h1 h2 => by
          rw [hW0 x (by omega) (by omega), hMH x (by omega) (by omega) (Or.inr (by omega)) (Or.inl (by omega))]),
        ← wordAt_eq]
      apply word_shift_congr
      intro t ht
      rw [show 3136 + 32 * i + t = 3136 + (32 * i + t) by omega, HM0.hB _ (by omega)]
    have R := L16f.row_nobleRow key (fields .l44 sig) c hr i (L16f.fW (fields .l44 sig) c) (L16f.fW_le _ c)
      (L16f.fW_z _ c) (L16f.fW_c _ c) (rowW (kOutR f3 M4 out1) i) hDi (maskW (kOutR f3 M4 out1) i)
      (Rec.wordAt_lt _ _ (rowW_lt _ hW0b i))
      (fun k hk => by rw [hMw]; exact hBw i hi k)
    rw [← R]
    rfl
  have hrows : (List.range 4).flatMap (fun i => (List.range 192).map (rowB (kOutR f3 M4 out1) i)) =
      (wN .l44 key (fields .l44 sig) hr c).map UInt8.toNat := by
    rw [L16f.wN_rows, List.map_flatMap, flat4, flat4]
    rw [map_rowB _ (rowB_lt _ hW0b 0), map_rowB _ (rowB_lt _ hW0b 1), map_rowB _ (rowB_lt _ hW0b 2),
      map_rowB _ (rowB_lt _ hW0b 3), hrow 0 (by decide), hrow 1 (by decide), hrow 2 (by decide), hrow 3 (by decide)]
  -- the runs
  have G := L16b.guard_ok E C44 _ _ _ _ ((L16b.fwdOut.tail.drop 132).map f3 ++ R) M4 rds buf hguard
  rw [← drop4 f3 R] at G
  have K := ch_key_runR E TC C44 f3 hres M4 R rds buf hsz4 out1 (by rw [hroot]; exact hc1) hl1
  have W := L16g.T.rows_to E TC CI (fCR f3 M4) (fCR_res f3 hres M4) (kOutR f3 M4 out1) R out1.length out1
  rw [← drop4 f3 R]
  refine ⟨_, _, _, _, rfl, run_trans G (run_trans K W), fun x => mstoreAll_lt _ _ (rowW_lt _ hW0b 3) x, ?_, ?_, (fin_rows _).trans hrows⟩
  · intro x h1 h2
    rw [invMem_hi _ _ _ (by omega), rowW_mid _ _ _ (by decide) (Or.inl ⟨by omega, h2⟩)]
    exact hW0 x (by omega) (by omega)
  · intro x h
    rw [invMem_hi _ _ _ (by omega), rowW_hi _ _ _ (by decide) (by omega)]
    unfold kOutR
    rw [wm_out _ _ _ _ (Or.inr (by rw [List.length_take]; omega))]
    unfold kMemR
    rw [L16g.T.colSt_out _ _ _ _ (Or.inr (by omega)), rawMem_out M4 hb4 c hP4 hcq x (Or.inr (by omega))]
    exact hfr x (Or.inr (by omega)) (Or.inr (by omega))

end L16m

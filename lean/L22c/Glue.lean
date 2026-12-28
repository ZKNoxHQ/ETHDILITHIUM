/- SPDX-License-Identifier: MIT
   L22c: **the glue of `dilithiumCore2DotPacked`** (pc 3984 → 2887), against the kernel interface `KS2` and the
   specification `WpRun` of `writePhaseHint44`: `_tablesDot`, the length checks, the allocation of zs, the five
   forward transforms, `phaseHintBuffer(768)` (L21d `hbRun`), the four rows (matvec, inverse, writePhaseHint44),
   the return with w1 = `wN .l44 key x h c` (`FinState`). -/
import L22c.ILoop
set_option autoImplicit false

namespace L22c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 L19f L19f.EthMLDSA L20f L21c

theorem wordAt_mstore_same (m : Nat → Nat) (p v : Nat) : wordAt (mstore m p v) p = v % 2 ^ 256 := by
  rw [wordAt_eq, wordN_mstore_in 32 _ _ _ _ (Nat.le_refl _) (Nat.le_refl _),
    show p + 32 - p - 32 = 0 by omega, Nat.pow_zero, Nat.div_one]

theorem readMem_rows (m : Nat → Nat) (b : Nat) (f : Nat → List Nat) (hf : ∀ i, i < 4 → readMem m (b + 192 * i) 192 = f i) :
    readMem m b 768 = f 0 ++ f 1 ++ f 2 ++ f 3 := by
  rw [rm_split m b 768 192 576 (b + 192) rfl rfl, rm_split m (b + 192) 576 192 384 (b + 384) rfl (by omega),
    rm_split m (b + 384) 384 192 192 (b + 576) rfl (by omega)]
  have h0 := hf 0 (by decide); have h1 := hf 1 (by decide); have h2 := hf 2 (by decide); have h3 := hf 3 (by decide)
  simp only [Nat.mul_zero, Nat.add_zero, Nat.mul_one] at h0 h1
  rw [show b + 192 * 2 = b + 384 by omega] at h2
  rw [show b + 192 * 3 = b + 576 by omega] at h3
  rw [h0, h1, h2, h3, List.append_assoc, List.append_assoc]

theorem wN_bytes (key : Key) (x : Nat) (h : Rows) (c : Poly) :
    (wN .l44 key x h c).map UInt8.toNat =
      (nobleRow .l44 key (responseN .l44 x) (transformN false c) h 0).map UInt8.toNat ++
      (nobleRow .l44 key (responseN .l44 x) (transformN false c) h 1).map UInt8.toNat ++
      (nobleRow .l44 key (responseN .l44 x) (transformN false c) h 2).map UInt8.toNat ++
      (nobleRow .l44 key (responseN .l44 x) (transformN false c) h 3).map UInt8.toNat := by
  unfold wN
  show ((List.range 4).flatMap _).map _ = _
  simp only [show List.range 4 = [0, 1, 2, 3] from rfl, List.flatMap_cons, List.flatMap_nil, List.append_nil,
    List.map_append, List.append_assoc]

theorem core2_glue (X : Env6) (C : ECode X.E) (Tab : (Nat → Nat) → Nat → Prop)
    (Split : (Nat → Nat) → Nat → Array Nat → Prop) (Acc : (Nat → Nat) → Nat → Poly → Prop)
    (Ex : (Nat → Nat) → Nat → Nat → Nat → Prop) (K : KS2 X.E Tab Split Acc Ex) (W : WpRun X.E)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (F pk mP L zp cp hm so sel : Nat) (key : Key)
    (mPr : Bytes) (x : Nat) (h : Rows) (c : Poly)
    (I : Core2In mem F pk mP L zp cp hm key mPr x h c) (Lo : Core2Lo mem pk) (hc : ∀ k, k < 256 → c k < q)
    (hEx : ∀ m' : Nat → Nat, (∀ y, 96 ≤ y → y < zp → m' y = mem y) → ∀ i, i < 4 →
      Ex m' (rowP mem pk i) (F + tabSize) (t1P mem pk i)) :
    ∃ mem' F' wP, Run6 X ⟨3984, core2Stack pk zp cp hm mP so sel S, mem, rds⟩ buf
      ⟨2887, finStack wP pk mP so sel S, mem', rds⟩ buf ∧
      FinState mem' F' pk (wordAt mem (pk + 32)) mP L wP key.tr mPr (wN .l44 key x h c) := by
  obtain ⟨aP1, aP2, aP3⟩ := I.aP
  obtain ⟨tP1, tP2, tP3⟩ := I.tP
  obtain ⟨trB1, trB2⟩ := I.trB
  obtain ⟨pkB1, pkB2⟩ := I.pkB
  obtain ⟨mpB1, mpB2⟩ := I.mpB
  have hmB := I.hmB
  have zB := I.zB
  have cB := I.cB
  have FB := I.FB
  have zr := I.zr
  have hF := I.fp
  -- the tail of the stack
  generalize hR : (32 :: 2917 :: 948 :: mP :: pk :: 3019 :: 2420 :: 3025 :: 3031 :: so :: 1697 :: 486 :: 504 :: sel ::
    S : List Nat) = R
  have hcs : core2Stack pk zp cp hm mP so sel S = pk :: zp :: cp :: hm :: 2887 :: R := by rw [← hR]; rfl
  have hfs : ∀ wP, finStack wP pk mP so sel S = wP :: R := fun wP => by rw [← hR]; rfl
  rw [hcs]
  simp only [hfs]
  have hF96 : 96 ≤ F := by omega
  unfold tabSize at hEx
  -- stage 1: 3984 → tables → 3996
  have g0 := g0 X.E C pk zp cp hm R mem rds buf
  obtain ⟨m1, r1, hT1, hfp1, hFr1⟩ := K.tables (pk :: zp :: hm :: 2887 :: cp :: R) mem rds buf F hF hF96
    (by unfold tabSize; omega)
  unfold tabSize at hfp1 hFr1
  have l1 : ∀ y, 96 ≤ y → y < F → m1 y = mem y := fun y y1 y2 => frame1 hFr1 y y1 (Or.inl y2)
  have hcp1 : wordAt m1 cp = 64 := by
    rw [wordAt_agree mem m1 cp (fun y y1 y2 => l1 y (by omega) (by omega))]; exact I.cpk.1
  have hzp1 : wordAt m1 zp = 4 := by
    rw [wordAt_agree mem m1 zp (fun y y1 y2 => l1 y (by omega) (by omega))]; exact I.zl
  have g1 := g1 X.E C (F + 0xb20) (F + 32) pk zp hm cp R m1 rds buf
    (by rw [hcp1]; decide) (by rw [hzp1]; decide)
  rw [hfp1] at g1
  -- M1: the allocation of zs
  have eM1 : g1_mem X.E (F + 0xb20) (F + 32) pk zp hm cp m1 = mstore m1 64 (wadd (F + 0x1220) 0x5000) := by
    unfold g1_mem g1_m1; rw [hfp1]
  rw [eM1] at g1
  have l2 : ∀ y, 96 ≤ y → y < F → mstore m1 64 (wadd (F + 0x1220) 0x5000) y = mem y := fun y y1 y2 => by
    rw [L21d.mstore_out _ _ _ y (by omega)]; exact l1 y y1 y2
  have hTM1 : Tab (mstore m1 64 (wadd (F + 0x1220) 0x5000)) F :=
    K.tab_local m1 _ F hT1 (fun y y1 y2 => L21d.mstore_out _ _ _ y (by omega))
  have hzrM1 : ∀ j, j < 4 → wordAt (mstore m1 64 (wadd (F + 0x1220) 0x5000)) (zp + 32 + 32 * j) = zp + 2176 + 4096 * j ∧
      Packed (mstore m1 64 (wadd (F + 0x1220) 0x5000)) (zp + 2176 + 4096 * j) (fz x j) := fun j hj => by
    refine ⟨?_, packed_agree mem _ _ _ (fun y y1 y2 => l2 y (by omega) (by omega)) (zr j hj).2⟩
    rw [wordAt_agree mem _ _ (fun y y1 y2 => l2 y (by omega) (by omega))]; exact (zr j hj).1
  have hzlM1 : wordAt (mstore m1 64 (wadd (F + 0x1220) 0x5000)) zp = 4 := by
    rw [wordAt_agree mem _ _ (fun y y1 y2 => l2 y (by omega) (by omega))]; exact I.zl
  -- stage 2: the first loop
  obtain ⟨m4, r4, hT4, hS4, hU4⟩ := jloop X.E C Tab Split Acc Ex K R _ rds buf F zp cp hm pk x hTM1 (by omega)
    (by omega) (by omega) hzlM1 hzrM1 4 (Nat.le_refl _)
  unfold tabSize at hS4 hU4
  have gx := gJx X.E C (F + 32) cp (F + 0xb20) pk zp hm (F + 0x1220) R m4 rds buf
    (by rw [L21d.wadd_s (F + 0x1220) 0x4000 (by omega)]; exact ite_lt_zero _ _ (by omega))
  rw [L21d.wadd_s (F + 0x1220) 0x4000 (by omega)] at gx
  have l4 : ∀ y, 96 ≤ y → y < F → (∀ j, j < 4 → y < zp + 2176 + 4096 * j + 32 ∨ zp + 2176 + 4096 * j + 2080 ≤ y) →
      m4 y = mem y := fun y y1 y2 y3 => by
    rw [hU4 y (by omega) (fun j hj => ⟨y3 j hj, Or.inl (by omega)⟩)]; exact l2 y y1 y2
  have hPc : Packed m4 cp c := packed_agree mem m4 cp c (fun y y1 y2 => l4 y (by omega) (by omega)
    (fun j hj => Or.inr (by omega))) I.cpk
  obtain ⟨m5, r5, hSc, hFr5⟩ := K.ntt 4058 (Or.inr rfl)
    ((F + 0xb20) :: pk :: zp :: hm :: 2887 :: (F + 0x1220) :: R) m4 rds buf F cp (F + 0x1220 + 0x4000) c hT4 hPc
    (fun k hk => by have := hc k hk; omega) (by omega) (by omega) (by omega) (by omega) (by unfold tabSize; omega)
    (by unfold L21c.Disj; omega) (by unfold L21c.Disj tabSize; omega) (by unfold L21c.Disj tabSize; omega)
  have gc := gC X.E C (F + 0xb20) pk zp hm (F + 0x1220) R m5 rds buf
  -- the free pointer before phaseHintBuffer
  have hfp5 : wordAt m5 64 = F + 0x6220 := by
    rw [wordAt_agree m4 m5 64 (fun y y1 y2 => frame2 hFr5 y (by omega) (by omega) (by omega)),
      wordAt_agree (mstore m1 64 (wadd (F + 0x1220) 0x5000)) m4 64 (fun y y1 y2 => hU4 y (by omega)
        (fun j hj => ⟨Or.inl (by omega), Or.inl (by omega)⟩)), wordAt_mstore_same,
      L21d.wadd_s _ _ (by omega)]
    exact Nat.mod_eq_of_lt (by omega)
  have ghb := L21d.hbRun X.E C 4066 ((F + 0xb20) :: pk :: zp :: hm :: 2887 :: (F + 0x1220) :: R) m5 rds buf
    (hb_v1 X.E 4066 m5 (by omega))
  have gj := run_jump X.E 16677 4066 ((wordAt m5 64) :: (F + 0xb20) :: pk :: zp :: hm :: 2887 :: (F + 0x1220) :: R)
    (L21d.hbRun_mem X.E 4066 m5) rds buf (C.byte 16677 86 (by decide +kernel)) (C.jd 4066 (by decide))
  rw [hfp5] at ghb gj
  generalize hmh : L21d.hbRun_mem X.E 4066 m5 = mh at ghb gj
  have gi0 := gI0 X.E C (F + 0x6220) (F + 0xb20) pk zp hm (F + 0x1220) R mh rds buf
  have lh : ∀ y, 96 ≤ y → y < F + 0x6220 → mh y = m5 y := fun y y1 y2 => by
    rw [← hmh]; exact hb_fr X.E 4066 m5 y y1 (by omega) (by omega)
  have l5 : ∀ y, 96 ≤ y → y < F → (∀ j, j < 4 → y < zp + 2176 + 4096 * j + 32 ∨ zp + 2176 + 4096 * j + 2080 ≤ y) →
      (y < cp + 32 ∨ cp + 2080 ≤ y) → mh y = mem y := fun y y1 y2 y3 y4 => by
    rw [lh y y1 (by omega), frame2 hFr5 y (by omega) y4 (Or.inl (by omega))]; exact l4 y y1 y2 y3
  have lk : ∀ y, 96 ≤ y → y < zp + 160 → mh y = mem y := fun y y1 y2 =>
    l5 y y1 (by omega) (fun j hj => Or.inl (by omega)) (Or.inl (by omega))
  -- the facts at the second loop head
  have hT5 : Tab m5 F := K.tab_local m4 m5 F hT4 (fun y y1 y2 => by
    unfold tabSize at y2; exact frame2 hFr5 y (by omega) (by omega) (by omega))
  have hTh : Tab mh F := K.tab_local m5 mh F hT5 (fun y y1 y2 => by unfold tabSize at y2; exact lh y (by omega) (by omega))
  have La0 := Lo.a0
  have Lt0 := Lo.t0
  have eA : wordAt mh pk = wordAt mem pk := wordAt_agree mem mh pk (fun y y1 y2 => lk y (by omega) (by omega))
  have eTt : wordAt mh (pk + 64) = wordAt mem (pk + 64) :=
    wordAt_agree mem mh _ (fun y y1 y2 => lk y (by omega) (by omega))
  have eRow : ∀ i, i < 4 → rowP mh pk i = rowP mem pk i := fun i hi => by
    unfold rowP; rw [eA]
    exact wordAt_agree mem mh _ (fun y y1 y2 => lk y (by omega) (by omega))
  have eT1 : ∀ i, i < 4 → t1P mh pk i = t1P mem pk i := fun i hi => by
    unfold t1P; rw [eTt]
    have := (tP3 i hi).2
    exact wordAt_agree mem mh _ (fun y y1 y2 => lk y (by omega) (by omega))
  have rB : ∀ i, i < 4 → rowP mem pk i + 160 ≤ mP := fun i hi => (aP3 i hi).2.1
  have pB : ∀ i j, i < 4 → j < 4 → polyP mem pk i j + 1056 ≤ mP := fun i j hi hj => (aP3 i hi).2.2 j hj
  have ePoly : ∀ i j, i < 4 → j < 4 → polyP mh pk i j = polyP mem pk i j := fun i j hi hj => by
    unfold polyP; rw [eRow i hi]
    have := rB i hi
    have : 96 ≤ rowP mem pk i := Lo.a1 i hi
    exact wordAt_agree mem mh _ (fun y y1 y2 => lk y (by omega) (by omega))
  have II : IIn Tab Split mh F pk zp hm (F + 0x6220) key (responseN .l44 x) (transformN false c) h := {
    tab := hTh
    spz := fun j hj => by
      rw [response_getD x j hj]
      exact K.split_local m5 mh _ _ (K.split_local m4 m5 _ _ (hS4 j hj)
        (fun y y1 y2 => by unfold tabSize at y1 y2; exact frame2 hFr5 y (by omega) (by omega) (by omega)))
        (fun y y1 y2 => by unfold tabSize at y1 y2; exact lh y (by omega) (by omega))
    spc := by
      rw [← transformN_mod]
      exact K.split_local m5 mh _ _ hSc (fun y y1 y2 => by unfold tabSize at y1 y2; exact lh y (by omega) (by omega))
    zl := by rw [wordAt_agree mem mh zp (fun y y1 y2 => lk y (by omega) (by omega))]; exact I.zl
    zr := fun i hi => by
      refine ⟨?_, ?_⟩
      · rw [wordAt_agree mem mh _ (fun y y1 y2 => lk y (by omega) (by omega))]; exact (zr i hi).1
      · rw [wordAt_agree mem mh _ (fun y y1 y2 => l5 y (by omega) (by omega) (fun j hj => by
          by_cases hji : j < i
          · exact Or.inr (by omega)
          · exact Or.inl (by omega)) (Or.inl (by omega)))]
        exact (zr i hi).2.1
    al := by rw [eA, wordAt_agree mem mh _ (fun y y1 y2 => lk y (by omega) (by omega))]; exact aP2
    rows := fun i hi => by
      rw [eRow i hi]
      have := rB i hi
      have : 96 ≤ rowP mem pk i := Lo.a1 i hi
      exact keyRow_agree mem mh _ key i (fun y y1 y2 => lk y (by omega) (by omega))
        (fun j hj y y1 y2 => by
          have := pB i j hi hj; unfold polyP at this
          have : 96 ≤ wordAt mem (rowP mem pk i + 32 + 32 * j) := Lo.a2 i j hi hj
          exact lk y (by omega) (by omega))
        (aP3 i hi).1
    tl := by rw [eTt, wordAt_agree mem mh _ (fun y y1 y2 => lk y (by omega) (by omega))]; exact tP2
    t1s := fun i hi => by
      rw [eT1 i hi]
      have : t1P mem pk i + 1056 ≤ mP := (tP3 i hi).2
      have : 96 ≤ t1P mem pk i := Lo.t1 i hi
      exact keyPoly_agree mem mh _ _ (fun y y1 y2 => lk y (by omega) (by omega)) (tP3 i hi).1
    kq := fun i j k hi hj hk => I.key_lt.1 i j k hi hj hk
    tq := fun i k hi hk => I.key_lt.2 i k hi hk
    hb := fun i k hi hk => by
      rw [wordAt_agree mem mh _ (fun y y1 y2 => lk y (by omega) (by omega))]; exact I.hmb i k hi hk
    bpk := ⟨pkB1, by omega⟩
    ba := by rw [eA]; exact ⟨Lo.a0, by omega⟩
    br := fun i hi => by
      rw [eRow i hi]
      refine ⟨Lo.a1 i hi, by have := rB i hi; omega, fun j hj => ?_⟩
      rw [ePoly i j hi hj]
      exact ⟨Lo.a2 i j hi hj, by have := pB i j hi hj; omega⟩
    bt := by rw [eTt]; exact ⟨Lo.t0, by omega⟩
    bt1 := fun i hi => by rw [eT1 i hi]; exact ⟨Lo.t1 i hi, by have := (tP3 i hi).2; unfold t1P; omega⟩
    bhm := ⟨by omega, by omega⟩
    bzp := by omega
    bw := by unfold tabSize; omega
    bF := by omega }
  have hEx' : ∀ m' : Nat → Nat, (∀ y, 96 ≤ y → y < zp → m' y = mh y) → ∀ i, i < 4 →
      Ex m' (rowP mh pk i) (F + tabSize) (t1P mh pk i) := fun m' hm' i hi => by
    rw [eRow i hi, eT1 i hi]
    exact hEx m' (fun y y1 y2 => (hm' y y1 y2).trans (lk y y1 (by omega))) i hi
  obtain ⟨m6, r6, hU6, hO6⟩ := iloop X.E C Tab Split Acc Ex K W R mh rds buf F pk zp hm (F + 0x6220) key
    (responseN .l44 x) (transformN false c) h II hEx' 4 (Nat.le_refl _)
  have gx' := gIx X.E C (F + 0x1220) (F + 0xb20) pk zp hm (F + 0x6220) R m6 rds buf
  have lf : ∀ y, 96 ≤ y → y < zp + 160 → m6 y = mem y := fun y y1 y2 => by
    rw [hU6 y (by omega) (by omega) (fun i hi => Or.inl (by omega))]; exact lk y y1 y2
  refine ⟨m6, F + 0x6220 + 832, F + 0x6220, run6_of_run X (run_trans g0 (run_trans r1 (run_trans g1 (run_trans r4
    (run_trans gx (run_trans r5 (run_trans gc (run_trans ghb (run_trans gj (run_trans gi0 (run_trans r6 gx'))))))))))),
    ?_⟩
  have hb64 : wordAt m5 64 + 832 < 2 ^ 32 := by omega
  exact {
    fp := by
      rw [wordAt_agree mh m6 64 (fun y y1 y2 => hU6 y (by omega) (by omega) (fun i hi => Or.inl (by omega))), ← hmh,
        hb_fp X.E 4066 m5 hb64 (by omega), hfp5]
    tp := by
      rw [L21d.wadd_s pk 32 (by omega)]
      exact wordAt_agree mem m6 _ (fun y y1 y2 => lf y (by omega) (by omega))
    trl := by rw [wordAt_agree mem m6 _ (fun y y1 y2 => lf y (by omega) (by omega))]; exact I.trl
    trb := by rw [readMem_agree mem m6 _ _ (fun y y1 y2 => lf y (by omega) (by omega))]; exact I.trb
    mpl := by rw [wordAt_agree mem m6 _ (fun y y1 y2 => lf y (by omega) (by omega))]; exact I.mpl
    mpb := by rw [readMem_agree mem m6 _ _ (fun y y1 y2 => lf y (by omega) (by omega))]; exact I.mpb
    wl := by
      have e := hb_len X.E 4066 m5 hb64
      rw [hfp5, hmh] at e
      rw [wordAt_agree mh m6 _ (fun y y1 y2 => hU6 y (by omega) (by omega) (fun i hi => Or.inr (by omega)))]
      exact e
    wb := by
      rw [wN_bytes]
      exact readMem_rows m6 _ _ (fun i hi => hO6 i hi)
    h1 := trB1
    h2 := by omega
    h3 := mpB1
    h4 := by omega
    h6 := by omega
    h7 := by omega
    h5 := by omega }

end L22c

/- SPDX-License-Identifier: MIT
   L12d: what the phase tail `mphase` of the generic ML-DSA-65 matrix kernel returns.

   `mphase_spec`: from the state where L12c's `mtail_run` leaves the kernel (all 64 column words in memory, the
   two last ones stored at 856 and 1368, the stack [z4, dead, dead]), `mphase` returns the 128 bytes
   `w1Byte y (cdword cd 0x4830) b` of KS's tail: byte b holds the w1 values of coefficients 2b and 2b + 1, low
   nibble first, with the hint mask read in the calldata at 0x4830. Proof as KS's `tail_spec`: abstract execution in
   two phases (the mask permutation, then the rest with the permuted mask as fresh input bits) and truth tables. -/
import L12d.TailCheck65A
import L12d.TailCheck65B
import L12d.TailCheck65P
import MLDSA.KS.Inv.TailSpec
set_option autoImplicit false

namespace L12d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Bits MLDSA.KS.Inv L12c

/-! Memory at the start of `mphase`. -/

/-- The memory of `mphase`: KS's memory after the columns with the two last words stored. -/
def memP (y : Nat → Nat → Nat) (m0 : Nat → Nat) : Nat → Nat :=
  mstore (mstore (memCols y m0) 856 (colWord (uu y) 2 3)) 1368 (colWord (uu y) 2 5)

theorem wordAt_mstore_same (m : Nat → Nat) (a V : Nat) (hV : V < 2^256) : wordAt (mstore m a V) a = V := by
  rw [wordAt_eq, wordN_mstore_in 32 m a V a (by omega) (by omega), show a + 32 - a - 32 = 0 by omega,
    Nat.pow_zero, Nat.div_one]
  exact Nat.mod_eq_of_lt (Nat.lt_of_lt_of_le hV (by decide))

theorem wordAt_mstore_other (m : Nat → Nat) (a V b : Nat) (h : b + 32 ≤ a ∨ a + 32 ≤ b) :
    wordAt (mstore m a V) b = wordAt m b := by
  rw [wordAt_eq, wordAt_eq]
  apply wordN_congr
  intro i hi
  unfold mstore
  rw [if_neg (by omega)]

theorem colWord_lt (y : Nat → Nat → Nat) (c j : Nat) : colWord (uu y) c j < 2^256 := ipk_lt _ _ _ _

theorem memP_get (y : Nat → Nat → Nat) (m0 : Nat → Nat) (c j : Nat) (hc : c < 8) (hj : j < 8) :
    wordAt (memP y m0) (slotAddr j c) = colWord (uu y) c j := by
  unfold memP
  by_cases h25 : c = 2 ∧ j = 5
  · obtain ⟨rfl, rfl⟩ := h25
    exact wordAt_mstore_same _ _ _ (colWord_lt _ _ _)
  · rw [wordAt_mstore_other _ _ _ _ (by unfold slotAddr; omega)]
    by_cases h23 : c = 2 ∧ j = 3
    · obtain ⟨rfl, rfl⟩ := h23
      exact wordAt_mstore_same _ _ _ (colWord_lt _ _ _)
    · rw [wordAt_mstore_other _ _ _ _ (by unfold slotAddr; omega)]
      exact memCols_get y m0 c j hc hj (by omega)

theorem memP_lt (y : Nat → Nat → Nat) (m0 : Nat → Nat) (h : ∀ a, m0 a < 256) (a : Nat) : memP y m0 a < 256 :=
  mstore_lt _ _ _ _ (mstore_lt _ _ _ _ (memCols_lt y m0 h a))

/-! Agreement of the start states. -/

theorem stack0P_ag (y : Nat → Nat → Nat) (mask : Nat) (M : Nat → Nat) (hm : mask < 2^256) :
    SAg (sig1 y mask M) stack0P [z4c, W4 (uu y 1 0), W4 (uu y 1 4)] := by
  have blk (w : Nat) (hw : w < 67) (x : Nat) (hx : inWordT y mask w = x) : WAg (sig1 y mask M) (varW w) x := by
    subst hx
    exact varW_ag _ w _ (inWordT_lt y mask w hm) (fun i hi => sig1_block y mask M w i hw hi)
  exact ⟨⟨ofNatW_length _, (bv_ofNatW _ _ (by decide)).symm⟩, blk 65 (by decide) _ (by simp [inWordT]),
    blk 66 (by decide) _ (by simp [inWordT]), trivial⟩

theorem mem0P_ag (y : Nat → Nat → Nat) (mask : Nat) (m0 : Nat → Nat) (hm0 : ∀ a, m0 a < 256) :
    MAg (sig1 y mask (memP y m0)) mem0P (memP y m0) := by
  intro x
  have unk : (unknownByte x).length = 8 ∧ memP y m0 x = bv (sig1 y mask (memP y m0)) (unknownByte x) := by
    refine ⟨by simp [unknownByte], ?_⟩
    unfold unknownByte
    rw [bv8 _ _ (memP y m0 x) (memP_lt y m0 hm0 x)]
    intro t ht
    simp only [BE.eval]
    rw [sig1_byte _ _ _ _ _ ht]
  unfold mem0P
  split
  · rename_i hx
    simp only []
    have hj : (x - 24) / 256 < 8 := by omega
    have hc : (x - 24) % 256 / 32 < 8 := by omega
    refine ⟨by simp, ?_⟩
    generalize hJ : (x - 24) / 256 = j at *
    generalize hC : (x - 24) % 256 / 32 = c at *
    generalize hB : (x - 24) % 32 = b at *
    have hxa : x = slotAddr j c + b := by unfold slotAddr; omega
    have hw := memP_get y m0 c j hc hj
    have hb : b < 32 := by omega
    rw [hxa, byte_of_word (memP y m0) (slotAddr j c) b (fun i _ => memP_lt y m0 hm0 _) hb, ← wordAt_eq, hw]
    symm
    apply bv8 _ _ _ (Nat.mod_lt _ (by decide))
    intro t ht
    simp only [BE.eval]
    rw [show 256 * (8 * c + j) + 8 * (31 - b) + t = 256 * (8 * c + j) + (8 * (31 - b) + t) by omega,
      sig1_block _ _ _ _ _ (by omega) (by omega), inWordT_col y mask c j hc hj]
    rw [show (256 : Nat) = 2^8 from rfl, ← Nat.pow_mul, Nat.testBit_mod_two_pow, Nat.testBit_div_two_pow]
    simp only [ht, decide_true, Bool.true_and]
    rw [show t + 8 * (31 - b) = 8 * (31 - b) + t by omega]
  · exact unk

theorem postInitP_eq : postInitP = .run ⟨varW 67 :: preStkP.tail, mem0P⟩ := by
  unfold postInitP; rw [preP_eq]

theorem mem0P_vars (x : Nat) : ∀ e ∈ mem0P x, ∀ n ∈ e.vars, n < 256 * 67 ∨ 256 * 68 ≤ n := by
  intro e he n hn
  unfold mem0P unknownByte at he
  split at he
  · simp only [List.mem_map, List.mem_range] at he
    obtain ⟨t, ht, rfl⟩ := he
    simp only [BE.vars, List.mem_singleton] at hn
    left; omega
  · simp only [List.mem_map, List.mem_range] at he
    obtain ⟨t, ht, rfl⟩ := he
    simp only [BE.vars, List.mem_singleton] at hn
    right; omega

theorem chunkOKP : ∀ c, c < 8 → bytesOKP (16 * c) 16 = true
  | 0, _ => bytesOKP_0
  | 1, _ => bytesOKP_1
  | 2, _ => bytesOKP_2
  | 3, _ => bytesOKP_3
  | 4, _ => bytesOKP_4
  | 5, _ => bytesOKP_5
  | 6, _ => bytesOKP_6
  | 7, _ => bytesOKP_7
  | c + 8, h => absurd h (by omega)

theorem chunkP_facts (c : Nat) (h : bytesOKP (16 * c) 16 = true) : ∃ out, postP = .ret out ∧ out.length = 128 ∧
    ∀ d, d < 16 → (out.getD (16 * c + d) []).length = 8 ∧ ∀ t, t < 8 →
      evalTT (vars6 (2 * (16 * c + d) + t / 4)) ((out.getD (16 * c + d) []).getD t ff) = some (expTT (t % 4)) := by
  unfold bytesOKP at h
  split at h
  · rename_i out hout
    simp only [Bool.and_eq_true, beq_iff_eq, List.all_eq_true, List.mem_range] at h
    obtain ⟨hl, hall⟩ := h
    exact ⟨out, hout, hl, fun d hd => ⟨(hall d hd).1, fun t ht => (hall d hd).2 t ht⟩⟩
  · simp at h

/-- The returned bytes, from the per-byte checks. -/
theorem outP_bytes (y : Nat → Nat → Nat) (mask : Nat) (M : Nat → Nat) (x : Nat) (out : List (List BE))
    (hpost : postP = .ret out) (hl128 : out.length = 128)
    (xbit : ∀ i, i < 256 → x.testBit i = mask.testBit (piOf i)) :
    out.map (bv (sig2 y mask M x)) = (List.range 128).map fun b => w1Byte y mask b := by
  apply List.ext_getElem
  · simp [hl128]
  · intro b h1 h2
    simp only [List.getElem_map, List.getElem_range]
    have hb : b < 128 := by simpa using h2
    obtain ⟨out', hpost', -, hfacts⟩ := chunkP_facts (b / 16) (chunkOKP (b / 16) (by omega))
    have hoo : out' = out := by
      have e := hpost'.symm.trans hpost
      cases e; rfl
    subst hoo
    obtain ⟨hl8, hbits⟩ := hfacts (b % 16) (Nat.mod_lt _ (by decide))
    rw [show 16 * (b / 16) + b % 16 = b by omega] at hl8 hbits
    rw [getElem_getD out' b (by rw [hl128]; exact hb) []]
    apply Nat.eq_of_testBit_eq
    intro t
    rw [bv_testBit]
    by_cases ht : t < 8
    · have hk : 2 * b + t / 4 < 256 := by omega
      have hv6 : (vars6 (2 * b + t / 4)).length = 6 := rfl
      rw [evalTT_sound (sig2 y mask M x) _ hv6 _ _ (hbits t ht)]
      have hidx := idx_lt (sig2 y mask M x) (vars6 (2 * b + t / 4))
      rw [hv6] at hidx
      rw [expTT_bit (t % 4) (by omega) _ hidx]
      have hcell := cell_bits y mask M (2 * b + t / 4) hk (idx (sig2 y mask M x) (vars6 (2 * b + t / 4)))
        (fun u hu => by
          rw [idx_testBit _ _ u (by rw [hv6]; omega)]
          have hvu : (vars6 (2 * b + t / 4))[u]'(by rw [hv6]; omega) = cellVar (2 * b + t / 4) u := by
            match u, hu with
            | 0, _ => rfl
            | 1, _ => rfl
            | 2, _ => rfl
            | 3, _ => rfl
            | 4, _ => rfl
          rw [hvu]
          apply sig2_out
          left; unfold cellVar; have := rho_lt ((2 * b + t / 4) % 4); omega)
      have hhint : (idx (sig2 y mask M x) (vars6 (2 * b + t / 4))).testBit 5 = mask.testBit (2 * b + t / 4) := by
        rw [idx_testBit _ _ 5 (by rw [hv6]; omega)]
        show sig2 y mask M x (256 * 67 + psiOf (2 * b + t / 4)) = _
        rw [sig2_P y mask M x _ (psi_lt _ hk), xbit _ (psi_lt _ hk), pi_psi _ hk]
      rw [hcell, hhint, nib_bit y mask b t ht]
      rfl
    · rw [getD_out _ _ (by omega)]
      simp only [ff, BE.eval]
      have : w1Byte y mask b < 256 := by
        unfold w1Byte; have := nibK_lt y mask (2*b); have := nibK_lt y mask (2*b+1); omega
      exact (Nat.testBit_lt_two_pow (lt_two_pow_of _ 8 t this (by omega))).symm

set_option maxRecDepth 100000 in
/-- **The phase tail of the generic ML-DSA-65 matrix kernel**: from the state of L12c's `mtail_run` (with z4 the
    header register), it returns KS's w1 bytes of the 64 column words with the hint mask at calldata 0x4830. -/
theorem mphase_spec (y : Nat → Nat → Nat) (m0 : Nat → Nat) (hm0 : ∀ a, m0 a < 256) (cd : Nat → UInt8) :
    run cd mphase (.running ⟨[z4c, W4 (uu y 1 0), W4 (uu y 1 4)], memP y m0⟩) =
      .returned ((List.range 128).map fun b => w1Byte y (cdword cd 0x4830) b) := by
  have hmask : cdword cd 0x4830 < 2^256 := cdword_lt' cd 0x4830
  generalize hMk : cdword cd 0x4830 = mask at *
  have hmem := mem0P_ag y mask m0 hm0
  generalize memP y m0 = M at hmem ⊢
  let σ1 := sig1 y mask M
  have hcd1 : ∀ n w, cdP n = some w → WAg σ1 w (cdword cd n) := by
    intro n w h
    unfold cdP at h
    split at h
    · rename_i hn; subst hn; simp at h; subst h
      rw [show maskOff = 0x4830 from rfl, hMk]
      exact varW_ag σ1 64 mask hmask (fun i hi => by
        show sig1 y mask M (256 * 64 + i) = _
        rw [sig1_block y mask M 64 i (by decide) hi]; simp [inWordT])
    · simp at h
  have a0 : RAg σ1 (.run ⟨stack0P, mem0P⟩) (.running ⟨[z4c, W4 (uu y 1 0), W4 (uu y 1 4)], M⟩) := by
    show SAg σ1 stack0P _ ∧ MAg σ1 mem0P M
    exact ⟨stack0P_ag y mask M hmask, hmem⟩
  -- phase 1
  have r1 := arun_sound σ1 cd cdP hcd1 phPre (.run ⟨stack0P, mem0P⟩) _ a0
  obtain ⟨st, hst⟩ : ∃ st, run cd phPre (.running ⟨[z4c, W4 (uu y 1 0), W4 (uu y 1 4)], M⟩) =
      .running ⟨st, M⟩ := ⟨_, rfl⟩
  have e1 : arun cdP phPre (.run ⟨stack0P, mem0P⟩) = preP := rfl
  rw [e1, preP_eq, hst] at r1
  obtain ⟨hs1, -⟩ := r1
  have hpre := preOKP_true
  unfold preOKP at hpre
  rw [preP_eq] at hpre
  simp only [Bool.and_eq_true, beq_iff_eq, List.all_eq_true, List.mem_range] at hpre
  obtain ⟨⟨hlen, hnoP⟩, hhl, hxor⟩ := hpre
  cases hps : preStkP with
  | nil => rw [hps] at hlen; simp at hlen
  | cons h tl =>
    rw [hps] at hs1 hnoP hhl hxor
    cases st with
    | nil => exact hs1.elim
    | cons x rest =>
      obtain ⟨hx, hrest⟩ := hs1
      have xbit : ∀ i, i < 256 → x.testBit i = mask.testBit (piOf i) := by
        intro i hi
        rw [hx.2, bv_testBit]
        simp only [List.headD_cons] at hxor
        rw [xorMask_sound σ1 _ _ (hxor i hi), xorPar_pow σ1 _ (pi_lt i hi)]
        show sig1 y mask M (16384 + piOf i) = _
        rw [show 16384 + piOf i = 256 * 64 + piOf i by omega, sig1_block y mask M 64 _ (by decide) (pi_lt i hi)]
        simp [inWordT]
      have hxlt : x < 2^256 := by rw [hx.2, ← hx.1]; exact bv_lt σ1 h
      -- phase 2
      let σ2 := sig2 y mask M x
      have hcd2 : ∀ n w, cdP n = some w → WAg σ2 w (cdword cd n) := by
        intro n w hw
        have h1 := hcd1 n w hw
        unfold cdP at hw
        split at hw
        · simp at hw; subst hw
          refine ⟨h1.1, ?_⟩
          rw [h1.2]
          apply bv_congr
          intro e he v hv
          simp only [varW, List.mem_map, List.mem_range] at he
          obtain ⟨i, hi, rfl⟩ := he
          simp only [BE.vars, List.mem_singleton] at hv
          subst hv
          exact (sig2_out y mask M x _ (by omega)).symm
        · simp at hw
      have hP : WAg σ2 (varW 67) x := varW_ag σ2 67 x hxlt (fun i hi => sig2_P y mask M x i hi)
      have hT : SAg σ2 tl rest := by
        apply SAg_congr σ1 σ2 tl rest hrest
        intro w hw e he n hn
        have := hnoP w hw
        simp only [noP, List.all_eq_true, Bool.or_eq_true, decide_eq_true_eq] at this
        exact (sig2_out y mask M x n (this e he n hn)).symm
      have hM2 : MAg σ2 mem0P M := by
        intro z
        refine ⟨(hmem z).1, ?_⟩
        rw [(hmem z).2]
        exact bv_congr _ _ _ (fun e he n hn => (sig2_out y mask M x n (mem0P_vars z e he n hn)).symm)
      have a2 : RAg σ2 postInitP (.running ⟨x :: rest, M⟩) := by
        rw [postInitP_eq, hps]
        exact ⟨⟨hP, hT⟩, hM2⟩
      have r2 := arun_sound σ2 cd cdP hcd2 phPost _ _ a2
      obtain ⟨out, hpost, hl128, -⟩ := chunkP_facts 0 (chunkOKP 0 (by decide))
      have e2 : arun cdP phPost postInitP = postP := rfl
      rw [e2, hpost] at r2
      have split : mphase = phPre ++ phPost := (List.take_append_drop 51 mphase).symm
      rw [split, run_append, hst]
      revert r2
      generalize run cd phPost (.running ⟨x :: rest, M⟩) = R
      intro r2
      cases R with
      | running _ => exact r2.elim
      | failed => exact r2.elim
      | returned o =>
        simp only [RAg] at r2
        subst r2
        congr 1
        exact outP_bytes y mask M x out hpost hl128 xbit

end L12d

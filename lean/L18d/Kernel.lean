/- SPDX-License-Identifier: MIT
   L18d: the inlined ML-DSA-87 inverse kernel of DFQ87G3 / DFQ87G2 (runtime 51503 in G3, 50964 in G2: the same
   bytes, `tail/kernels.py::inverse_inline(87, ZS + row0)` with the row-0 words of the G slab layout).

   The kernel is L5d's (header `hdr87`, body `body87`, both checked against DFQ87X2 by `l5d_gen.py`) with every
   CALLDATALOAD of a row word turned into an MLOAD at the G address of that word (`rowsG`, `rowOffG` of
   L18d/Data.lean) instead of the X2 address. L5d's `inl_row87` / `inv_call87` use the X2 table only through
   `2072 ≤ rows87 zs n`; they are restated here for the G table (`inl_rowG`, `inv_callG`), the proofs are L5d's. -/
import L5d.Call87
import L18d.Data

set_option autoImplicit false
set_option linter.deprecated false

namespace L18d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Inv MLDSA.KS.L5d

/-- ZS of the G layout: the first forward output. -/
def ZSG : Nat := 3584

/-- The host address of the row-0 word of quartet n in the G layout. -/
def rowsG (n : Nat) : Nat := ZSG + rowOffG.getD n 0

def rowFG (a : Nat) : Nat := if a = 2072 then 2072 else rowsG ((a - 24) / 32)

/-- The inlined kernel of the G layout (without its JUMPDEST and return). -/
def inlG : List Op := hdr87 ++ inl rowFG body87

/-- The inverse subroutine of DFQ87G3 / DFQ87G2: JUMPDEST, the kernel, PUSH2 2104 MLOAD JUMP. -/
def invCodeG : List Nat :=
  0x5b :: ((assemble inlG).map UInt8.toNat ++ ((assemble L5d.retSeg).map UInt8.toNat ++ [0x56]))

theorem rowsG_ge (n : Nat) : 2072 ≤ rowsG n := by unfold rowsG ZSG; omega

/-! Calldata standing for the host memory (L5d's `cdOf87` for the G table). -/

def relocAG (x : Nat) : Nat := if 24 ≤ x ∧ x < 2072 then rowsG ((x - 24) / 32) + (x - 24) % 32 else x

def cdOfG (M : Nat → Nat) : Nat → UInt8 := fun x => UInt8.ofNat (M (relocAG x))

theorem cdOfG_word (M : Nat → Nat) (hM : ∀ a, M a < 256) (n : Nat) (hn : n < 64) :
    cdword (cdOfG M) (24 + 32 * n) = wordAt M (rowsG n) := by
  rw [cdword_eq, wordAt_eq]
  apply wordN_shift
  intro i hi
  simp only [cdOfG, u8, relocAG]
  rw [if_pos (by omega), show (24 + 32 * n + i - 24) / 32 = n by omega,
    show (24 + 32 * n + i - 24) % 32 = i by omega, Nat.mod_eq_of_lt (hM _)]

theorem cdOfG_mask (M : Nat → Nat) (hM : ∀ a, M a < 256) : cdword (cdOfG M) 2072 = wordAt M 2072 := by
  rw [cdword_eq, wordAt_eq]
  apply wordN_congr
  intro i hi
  simp only [cdOfG, u8, relocAG]
  rw [if_neg (by omega), Nat.mod_eq_of_lt (hM _)]

/-- The inlined 87 kernel after its header, on a row of the host memory (G table). -/
theorem inl_rowG (cd' : Nat → UInt8) (M : Nat → Nat) (hM : ∀ a, M a < 256)
    (y : Nat → Nat → Nat) (hy : ∀ n l, y n l < 8380417)
    (hrow : ∀ n, n < 64 → wordAt M (rowsG n) = pk (y n 0) (y n 1) (y n 2) (y n 3)) (S : List Nat) :
    ∃ st mem', st.length = 35 ∧ run cd' (inl rowFG body87) (.running ⟨hdrStk87 ++ S, M⟩) = .running ⟨st ++ S, mem'⟩ ∧
      Fixed M mem' ∧ (∀ a, mem' a < 256) ∧ (List.range 128).map mem' = w1Bytes y (wordAt M 2072) := by
  let cd := cdOfG M
  have hcd : CdIn cd y := ⟨hy, fun n hn => by rw [cdOfG_word M hM n hn, hrow n hn]⟩
  have hl : ∀ a ∈ loadsOf body87, wordAt M (rowFG a) = cdword cd a ∧ 2072 ≤ rowFG a := by
    intro a ha
    have h := List.all_eq_true.mp loads_body87 a ha
    unfold loadOK at h
    simp only [Bool.or_eq_true, beq_iff_eq, Bool.and_eq_true, decide_eq_true_eq] at h
    rcases h with rfl | ⟨⟨h1, h2⟩, h3⟩
    · exact ⟨(cdOfG_mask M hM).symm, by simp [rowFG]⟩
    · have hn : a = 24 + 32 * ((a - 24) / 32) := by omega
      have hr : rowFG a = rowsG ((a - 24) / 32) := by unfold rowFG; rw [if_neg (by omega)]
      refine ⟨?_, by rw [hr]; exact rowsG_ge _⟩
      rw [hr, hn, cdOfG_word M hM _ (by omega)]
      rw [show (24 + 32 * ((a - 24) / 32) - 24) / 32 = (a - 24) / 32 by omega]
  have htr := inl_run cd cd' rowFG M body87.length body87 (Nat.le_refl _) okB_body87 hl (hdrStk87 ++ S) M
    (fun _ _ => rfl)
  obtain ⟨s, hs, hw⟩ := body87_run cd y hcd M hM
  have hlen : s.stack.length = 35 := by
    rw [run_len cd body87 hdrStk87 M s hs, len_body87.2]; exact len_body87.1
  have hfix : Fixed M s.mem := okB_fixed cd M body87.length body87 (Nat.le_refl _) okB_body87 hdrStk87 M
    (fun _ _ => rfl) s.stack s.mem hs
  have hext := run_ext cd body87 hdrStk87 S M s.stack s.mem hs
  refine ⟨s.stack, s.mem, hlen, ?_, hfix, run_bytes cd body87 hdrStk87 M hM s hs, ?_⟩
  · rw [htr]; exact hext
  · unfold w1Bytes
    rw [← w1_noble y hy, List.map_map]
    apply List.map_congr_left
    intro b hb
    have hb' := hw b (List.mem_range.mp hb)
    simp only [Function.comp, u8]
    rw [hb', cdOfG_mask M hM]
    have := nibK_lt y (wordAt M 2072) (2 * b); have := nibK_lt y (wordAt M 2072) (2 * b + 1)
    unfold w1Byte
    omega

set_option maxRecDepth 100000 in
theorem inlG_plainB : (inl rowFG body87).all (fun op => plainB op && evm1B op) = true := by decide +kernel

theorem inv_callG (E : Env3) (iv : Nat) (hc : CodeAt E.toEnv.code iv invCodeG)
    (M : Nat → Nat) (hM : ∀ a, M a < 256) (y : Nat → Nat → Nat) (hy : ∀ n l, y n l < 8380417)
    (hrow : ∀ n, n < 64 → wordAt M (rowsG n) = pk (y n 0) (y n 1) (y n 2) (y n 3))
    (ret : Nat) (hret : E.toEnv.jd ret = true) (hR : wordAt M 2104 = ret) (T : List Nat) (rds m : Nat) :
    ∃ N dead m', Reach3 E (.run ⟨iv, T, M, rds⟩, m) (.run ⟨ret, dead ++ T, N, rds⟩, m') ∧ Fixed M N ∧
      (∀ a, N a < 256) ∧ readMem N 0 128 = w1Bytes y (wordAt M 2072) := by
  have hpl := inlG_plainB; have hseg := inl87_plainB.2
  obtain ⟨st, N, hl, hr, hf, hb, hw⟩ := inl_rowG E.toEnv.cd M hM y hy hrow T
  have hP : ∀ op ∈ inl (rowFG) body87, evm1B op = true := by
    intro op ho
    have := List.all_eq_true.mp hpl op ho
    simp only [Bool.and_eq_true] at this
    exact this.2
  have hP3 : ∀ op ∈ inl (rowFG) body87, Plain3 op := by
    intro op ho
    have := List.all_eq_true.mp hpl op ho
    simp only [Bool.and_eq_true] at this
    exact Or.inl ⟨plain_of op this.1, this.2⟩
  -- the code pieces
  have c0 : E.toEnv.code iv = 0x5b := by have := hc 0 (by simp [invCodeG]); simpa [invCodeG] using this
  have hc1 := Q.codeAt_tail _ _ _ _ hc
  have ch : CodeAt E.toEnv.code (iv + 1) ((assemble hdr87).map UInt8.toNat) := by
    have := Q.codeAt_left _ _ _ _ hc1
    unfold inlG at this
    rw [assemble, List.flatMap_append, List.map_append] at this
    exact Q.codeAt_left _ _ _ _ this
  have cb : CodeAt E.toEnv.code (iv + 1 + (assemble hdr87).length)
      ((assemble (inl (rowFG) body87)).map UInt8.toNat) := by
    have := Q.codeAt_left _ _ _ _ hc1
    unfold inlG at this
    rw [assemble, List.flatMap_append, List.map_append] at this
    have := Q.codeAt_right _ _ _ _ this
    rwa [List.length_map] at this
  have cr := Q.codeAt_right _ _ _ _ hc1
  rw [List.length_map] at cr
  have cr1 : CodeAt E.toEnv.code (iv + 1 + (assemble (inlG)).length) ((assemble L5d.retSeg).map UInt8.toNat) :=
    Q.codeAt_left _ _ _ _ cr
  have cr2 := Q.codeAt_right _ _ _ _ cr
  rw [List.length_map] at cr2
  have cj : E.toEnv.code (iv + 1 + (assemble (inlG)).length + (assemble L5d.retSeg).length) = 0x56 :=
    Q.codeAt_head _ _ _ _ cr2
  have hlen : (assemble (inlG)).length = (assemble hdr87).length + (assemble (inl (rowFG) body87)).length := by
    simp only [inlG, assemble, List.flatMap_append, List.length_append]
  -- the steps
  have s0 : Reach3 E (.run ⟨iv, T, M, rds⟩, m) (.run ⟨iv + 1, T, M, rds⟩, m) := reach3_step (st3_jumpdest E iv T M rds m c0)
  have s1 := reach3_seg E hdr87 (seg3OK_sound _ hseg) (iv + 1) T M rds m (hdrStk87 ++ T) M m ch (hdr87_run E T M m)
  obtain ⟨m2, hm2⟩ := run1_of_run E _ hP ⟨hdrStk87 ++ T, M⟩ ⟨st ++ T, N⟩ m hr
  have s2 := reach3_seg E _ hP3 _ (hdrStk87 ++ T) M rds m (st ++ T) N m2 cb hm2
  have hrs := L5d.retSeg_run E.toEnv.cd (st ++ T) N
  obtain ⟨m3, hm3⟩ := run1_of_run E L5d.retSeg (fun op ho => List.all_eq_true.mp L5d.retSeg_ok.2 op ho) _ _ m2 hrs
  have s3 := reach3_seg E L5d.retSeg (seg3OK_sound _ L5d.retSeg_ok.1) _ (st ++ T) N rds m2 _ N m3 cr1 hm3
  have hN : wordAt N 2104 = ret := by rw [fixed_word M N hf 2104 (by decide), hR]
  rw [hN] at s3
  have s4 := reach3_step (st3_jump E _ ret (st ++ T) N rds m3 cj hret)
  refine ⟨N, st, m3, ?_, hf, hb, ?_⟩
  · rw [hlen] at s3 s4
    rw [show iv + 1 + (assemble hdr87).length + (assemble (inl (rowFG) body87)).length =
      iv + 1 + ((assemble hdr87).length + (assemble (inl (rowFG) body87)).length) by omega] at s2
    exact reach3_trans s0 (reach3_trans s1 (reach3_trans s2 (reach3_trans s3 s4)))
  · rw [← hw]; unfold readMem; simp only [Nat.zero_add]

end L18d

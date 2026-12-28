/- SPDX-License-Identifier: MIT
   L20a: the inlined ML-DSA-44 inverse kernel of DFQ44G3 / DFQ44G2 (runtime 50444 in G3, 49891 in G2: the same
   bytes, `tail/kernels.py::inverse_inline(44, ZS + row0, pack=True)` with the row-0 words of the G slab layout,
   one key contract: the word of quartet n at 3296 + 32 n).

   The kernel is L5b's (`body44`: the 65 transform, `fin44`, the UseHint / w1 stage of slab/pack44.py) with every
   CALLDATALOAD of a row word turned into an MLOAD at the G address of that word (`rowsG44`) instead of the X2
   address (`L5b.rows44`). L5b's `inl_row44` / `inv_call44` use the X2 table only through `2072 ≤ rows44 zs n`;
   they are restated here for the G table (`inl_row44G`, `inv_call44G`), the proofs are L5b's. -/
import L5b.Call44

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L20a
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Inv MLDSA.KS.Q MLDSA.KS.L5b

/-- The host address of the row-0 word of quartet n in the G layout of ML-DSA-44 (ZS + 32 + 32 n, ZS = 3264). -/
def rowsG44 (n : Nat) : Nat := 3296 + 32 * n

def rowFG44 (a : Nat) : Nat := if a = 2072 then 2072 else rowsG44 ((a - 24) / 32)

/-- The inlined kernel of the G layout (without its JUMPDEST and return). -/
def inl44G : List Op := inl rowFG44 body44

/-- The inverse subroutine of DFQ44G3 / DFQ44G2: JUMPDEST, the kernel, SWAP16 JUMP. -/
def invCode44G : List Nat := 0x5b :: ((assemble inl44G).map UInt8.toNat ++ [0x9f, 0x56])

theorem rowsG44_ge (n : Nat) : 2072 ≤ rowsG44 n := by unfold rowsG44; omega

/-! Calldata standing for the host memory (L5b's `cdOf44` for the G table). -/

def relocAG44 (x : Nat) : Nat := if 24 ≤ x ∧ x < 2072 then rowsG44 ((x - 24) / 32) + (x - 24) % 32 else x

def cdOfG44 (M : Nat → Nat) : Nat → UInt8 := fun x => UInt8.ofNat (M (relocAG44 x))

theorem cdOfG44_word (M : Nat → Nat) (hM : ∀ a, M a < 256) (n : Nat) (hn : n < 64) :
    cdword (cdOfG44 M) (24 + 32 * n) = wordAt M (rowsG44 n) := by
  rw [cdword_eq, wordAt_eq]
  apply wordN_shift
  intro i hi
  simp only [cdOfG44, u8, relocAG44]
  rw [if_pos (by omega), show (24 + 32 * n + i - 24) / 32 = n by omega,
    show (24 + 32 * n + i - 24) % 32 = i by omega, Nat.mod_eq_of_lt (hM _)]

theorem cdOfG44_mask (M : Nat → Nat) (hM : ∀ a, M a < 256) : cdword (cdOfG44 M) 2072 = wordAt M 2072 := by
  rw [cdword_eq, wordAt_eq]
  apply wordN_congr
  intro i hi
  simp only [cdOfG44, u8, relocAG44]
  rw [if_neg (by omega), Nat.mod_eq_of_lt (hM _)]

/-- The inlined 44 kernel on a row of the host memory (G table). -/
theorem inl_row44G (cd' : Nat → UInt8) (M : Nat → Nat) (hM : ∀ a, M a < 256)
    (y : Nat → Nat → Nat) (hy : ∀ n l, y n l < 8380417)
    (hrow : ∀ n, n < 64 → wordAt M (rowsG44 n) = pk (y n 0) (y n 1) (y n 2) (y n 3)) (S : List Nat) :
    ∃ st mem', st.length = 16 ∧ run cd' inl44G (.running ⟨S, M⟩) = .running ⟨st ++ S, mem'⟩ ∧
      Fixed M mem' ∧ (∀ a, mem' a < 256) ∧ (List.range 192).map mem' = w1Bytes44 y (wordAt M 2072) := by
  let cd := cdOfG44 M
  have hcd : CdIn cd y := ⟨hy, fun n hn => by rw [cdOfG44_word M hM n hn, hrow n hn]⟩
  have hl : ∀ a ∈ loadsOf body44, wordAt M (rowFG44 a) = cdword cd a ∧ 2072 ≤ rowFG44 a := by
    intro a ha
    have h := List.all_eq_true.mp loads_body44 a ha
    unfold loadOK at h
    simp only [Bool.or_eq_true, beq_iff_eq, Bool.and_eq_true, decide_eq_true_eq] at h
    rcases h with rfl | ⟨⟨h1, h2⟩, h3⟩
    · exact ⟨(cdOfG44_mask M hM).symm, by simp [rowFG44]⟩
    · have hn : a = 24 + 32 * ((a - 24) / 32) := by omega
      have hr : rowFG44 a = rowsG44 ((a - 24) / 32) := by unfold rowFG44; rw [if_neg (by omega)]
      refine ⟨?_, by rw [hr]; exact rowsG44_ge _⟩
      rw [hr, hn, cdOfG44_word M hM _ (by omega)]
      rw [show (24 + 32 * ((a - 24) / 32) - 24) / 32 = (a - 24) / 32 by omega]
  have htr := inl_run cd cd' rowFG44 M body44.length body44 (Nat.le_refl _) okB_body44 hl S M (fun _ _ => rfl)
  obtain ⟨s, hs, hlen, hb, hw⟩ := body44_run cd y hcd M hM
  have hfix : Fixed M s.mem := okB_fixed cd M body44.length body44 (Nat.le_refl _) okB_body44 [] M
    (fun _ _ => rfl) s.stack s.mem hs
  have hext := run_ext cd body44 [] S M s.stack s.mem hs
  refine ⟨s.stack, s.mem, hlen, ?_, hfix, hb, ?_⟩
  · unfold inl44G; rw [htr]; exact hext
  · rw [hw, cdOfG44_mask M hM]

set_option maxRecDepth 100000 in
theorem inl44G_plainB : inl44G.all (fun op => plainB op && evm1B op) = true := by decide +kernel

theorem inl44G_plain : ∀ op ∈ inl44G, Plain op ∧ evm1B op = true := by
  intro op ho
  have := List.all_eq_true.mp inl44G_plainB op ho
  simp only [Bool.and_eq_true] at this
  exact ⟨plain_of op this.1, this.2⟩

/-- **The inverse subroutine of the G layout** (pc-based model): from iv with the return label on the stack, to the
    return label with Noble's w1 bytes of the row at [0, 192), the memory from 2072 on unchanged. -/
theorem inv_call44G (E : Env) (iv : Nat) (hc : CodeAt E.code iv invCode44G) (M : Nat → Nat) (hM : ∀ a, M a < 256)
    (y : Nat → Nat → Nat) (hy : ∀ n l, y n l < 8380417)
    (hrow : ∀ n, n < 64 → wordAt M (rowsG44 n) = pk (y n 0) (y n 1) (y n 2) (y n 3))
    (ret : Nat) (hret : E.jd ret = true) (T : List Nat) (rds : Nat) :
    ∃ N dead, Reach E (.run ⟨iv, ret :: T, M, rds⟩) (.run ⟨ret, dead ++ T, N, rds⟩) ∧ Fixed M N ∧
      (∀ a, N a < 256) ∧ readMem N 0 192 = w1Bytes44 y (wordAt M 2072) := by
  obtain ⟨st, N, hl, hr, hf, hb, hw⟩ := inl_row44G E.cd M hM y hy hrow (ret :: T)
  refine ⟨N, dead16 st, ?_, hf, hb, ?_⟩
  · have c0 : E.code iv = 0x5b := codeAt_head _ _ _ _ hc
    have hc1 := codeAt_tail _ _ _ _ hc
    have cb : CodeAt E.code (iv + 1) ((assemble inl44G).map UInt8.toNat) := codeAt_left _ _ _ _ hc1
    have cs := codeAt_right _ _ _ _ hc1
    rw [List.length_map] at cs
    have s1 := reach_step (st_jumpdest E iv (ret :: T) M rds c0)
    have s2 := reach_seg E inl44G inl44G_plain (iv + 1) (ret :: T) M rds (st ++ ret :: T) N cb hr
    have s3 := swap16_jump E (iv + 1 + (assemble inl44G).length) ret st T hl N rds
      (codeAt_head _ _ _ _ cs) (codeAt_head _ _ _ _ (codeAt_tail _ _ _ _ cs)) hret
    exact reach_trans s1 (reach_trans s2 s3)
  · rw [← hw]; unfold readMem; simp only [Nat.zero_add]

end L20a

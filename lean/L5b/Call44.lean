/- SPDX-License-Identifier: MIT
   The inlined ML-DSA-44 inverse as a subroutine of the DFQ44X2 host
   (pc-based model Evm2): JUMPDEST, the inlined body, SWAP16 JUMP. From the
   host memory whose row words hold the lanes y, it returns to the return
   address with Noble's w1 bytes of the row at [0, 192). -/
import L5b.Row44
import MLDSA.KS.Q.GlueBase

set_option autoImplicit false

namespace MLDSA.KS.L5b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Inv MLDSA.KS.Q

def dead16 (st : List Nat) : List Nat := st.tail ++ [st.headD 0]

theorem swap16_jump (E : Env) (pc ret : Nat) (st T : List Nat) (hl : st.length = 16) (mem : Nat → Nat)
    (rds : Nat) (h0 : E.code pc = 0x9f) (h1 : E.code (pc + 1) = 0x56) (hj : E.jd ret = true) :
    Reach E (.run ⟨pc, st ++ ret :: T, mem, rds⟩) (.run ⟨ret, dead16 st ++ T, mem, rds⟩) := by
  match st, hl with
  | [a0, a1, a2, a3, a4, a5, a6, a7, a8, a9, a10, a11, a12, a13, a14, a15], _ =>
    have e1 : step2 E (.run ⟨pc, [a0, a1, a2, a3, a4, a5, a6, a7, a8, a9, a10, a11, a12, a13, a14, a15] ++ ret :: T,
        mem, rds⟩) =
        .run ⟨pc + 1, ret :: a1 :: a2 :: a3 :: a4 :: a5 :: a6 :: a7 :: a8 :: a9 :: a10 :: a11 :: a12 :: a13 ::
          a14 :: a15 :: a0 :: T, mem, rds⟩ := by
      have := step2_evm1 E pc ([a0, a1, a2, a3, a4, a5, a6, a7, a8, a9, a10, a11, a12, a13, a14, a15] ++ ret :: T)
        mem rds (.swap 16) 0x9f h0 (by decide) rfl rfl
        ⟨ret :: a1 :: a2 :: a3 :: a4 :: a5 :: a6 :: a7 :: a8 :: a9 :: a10 :: a11 :: a12 :: a13 :: a14 :: a15 ::
          a0 :: T, mem⟩ rfl
      exact this
    have e2 := st_jump E (pc + 1) ret (a1 :: a2 :: a3 :: a4 :: a5 :: a6 :: a7 :: a8 :: a9 :: a10 :: a11 :: a12 ::
      a13 :: a14 :: a15 :: a0 :: T) mem rds h1 hj
    exact reach_trans (reach_step e1) (reach_step e2)

/-- Code of the 44 inverse subroutine in DFQ44X2 (runtime pc 13636). -/
def invCode44 (zs : Nat) : List Nat := 0x5b :: ((assemble (inl44 zs)).map UInt8.toNat ++ [0x9f, 0x56])

theorem invCode44_deployed : invCode44 3328 = 0x5b :: (inlB44 ++ [0x9f, 0x56]) := by
  unfold invCode44; rw [inl44_bytes]

set_option maxRecDepth 100000 in
theorem inl44_plainB : (inl44 3328).all (fun op => plainB op && evm1B op) = true := by decide +kernel

theorem inl44_plain : ∀ op ∈ inl44 3328, Plain op ∧ evm1B op = true := by
  intro op ho
  have := List.all_eq_true.mp inl44_plainB op ho
  simp only [Bool.and_eq_true] at this
  exact ⟨plain_of op this.1, this.2⟩

theorem inv_call44 (E : Env) (zs iv : Nat) (hz : 2040 ≤ zs) (hc : CodeAt E.code iv (invCode44 zs))
    (hp : ∀ op ∈ inl44 zs, Plain op ∧ evm1B op = true) (M : Nat → Nat) (hM : ∀ a, M a < 256)
    (y : Nat → Nat → Nat) (hy : ∀ n l, y n l < 8380417)
    (hrow : ∀ n, n < 64 → wordAt M (rows44 zs n) = pk (y n 0) (y n 1) (y n 2) (y n 3))
    (ret : Nat) (hret : E.jd ret = true) (T : List Nat) (rds : Nat) :
    ∃ N dead, Reach E (.run ⟨iv, ret :: T, M, rds⟩) (.run ⟨ret, dead ++ T, N, rds⟩) ∧ Fixed M N ∧
      (∀ a, N a < 256) ∧ readMem N 0 192 = w1Bytes44 y (wordAt M 2072) := by
  obtain ⟨st, N, hl, hr, hf, hb, hw⟩ := inl_row44 zs hz E.cd M hM y hy hrow (ret :: T)
  refine ⟨N, dead16 st, ?_, hf, hb, ?_⟩
  · have c0 : E.code iv = 0x5b := codeAt_head _ _ _ _ hc
    have hc1 := codeAt_tail _ _ _ _ hc
    have cb : CodeAt E.code (iv + 1) ((assemble (inl44 zs)).map UInt8.toNat) := codeAt_left _ _ _ _ hc1
    have cs := codeAt_right _ _ _ _ hc1
    rw [List.length_map] at cs
    have s1 := reach_step (st_jumpdest E iv (ret :: T) M rds c0)
    have s2 := reach_seg E (inl44 zs) hp (iv + 1) (ret :: T) M rds (st ++ ret :: T) N cb hr
    have s3 := swap16_jump E (iv + 1 + (assemble (inl44 zs)).length) ret st T hl N rds
      (codeAt_head _ _ _ _ cs) (codeAt_head _ _ _ _ (codeAt_tail _ _ _ _ cs)) hret
    exact reach_trans s1 (reach_trans s2 s3)
  · rw [← hw]; unfold readMem; simp only [Nat.zero_add]

end MLDSA.KS.L5b

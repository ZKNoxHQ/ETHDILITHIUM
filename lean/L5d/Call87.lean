/- SPDX-License-Identifier: MIT
   The inlined ML-DSA-87 inverse as a subroutine of the DFQ87X2 host, in the
   pc-based model with NOT (Evm3): JUMPDEST, the header, the inlined body,
   then PUSH2 2104 MLOAD JUMP. The inverse leaves 35 words on the stack, out
   of SWAP reach, so the host stores the return address at 2104, which the
   kernel never writes. From a host memory whose row words hold the lanes y,
   the subroutine jumps back to that address with Noble's w1 bytes of the row
   at [0, 128). -/
import L5d.Kernel87
import MLDSA.KS.Evm3

set_option autoImplicit false

namespace MLDSA.KS.L5d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Inv MLDSA.KS.Q

/-- A run of Evm.run is a run of the straight-line model with the memory size, on code
    without `.other` and RETURN. -/
theorem run1_of_run (E : Env3) : ∀ (P : List Op), (∀ op ∈ P, evm1B op = true) →
    ∀ (s s' : State) (m : Nat), run E.toEnv.cd P (.running s) = .running s' → ∃ m', run1 E P (.running s, m) = (.running s', m')
  | [], _, s, s', m, h => by
    simp only [run, List.foldl] at h; cases h; exact ⟨m, rfl⟩
  | op :: P, hP, s, s', m, h => by
    have hop := hP op (by simp)
    have hs1 : step1 E (.running s, m) op = (step E.toEnv.cd (.running s) op, msOp op s.stack m) := by
      cases op <;> first | rfl | (simp [evm1B] at hop)
    have e : run E.toEnv.cd (op :: P) (.running s) = run E.toEnv.cd P (step E.toEnv.cd (.running s) op) := rfl
    rw [e] at h
    cases hs : step E.toEnv.cd (.running s) op with
    | failed => rw [hs, Inv.run_failed] at h; cases h
    | returned o => rw [hs, run_returned] at h; cases h
    | running s1 =>
      rw [hs] at h
      obtain ⟨m', hm'⟩ := run1_of_run E P (fun o ho => hP o (by simp [ho])) s1 s' (msOp op s.stack m) h
      refine ⟨m', ?_⟩
      show run1 E P (step1 E (.running s, m) op) = _
      rw [hs1, hs]; exact hm'

/-- Code of the 87 inverse subroutine (runtime pc INV87 in DFQ87X2). -/
def retSeg : List Op := [.push 2 2104, .mload]

def invCode87 (zs : Nat) : List Nat :=
  0x5b :: ((assemble (inl87 zs)).map UInt8.toNat ++ ((assemble retSeg).map UInt8.toNat ++ [0x56]))

theorem invCode87_deployed : invCode87 ZS87 = 0x5b :: (inlB87 ++ [0x61, 0x08, 0x38, 0x51, 0x56]) := by
  unfold invCode87; rw [inl87_bytes]; rfl

set_option maxRecDepth 100000 in
theorem inl87_plainB : (inl (rowF87 ZS87) body87).all (fun op => plainB op && evm1B op) = true ∧
    seg3OK hdr87 = true := by decide +kernel

set_option maxRecDepth 100000 in
theorem hdr87_run (E : Env3) (S : List Nat) (M : Nat → Nat) (m : Nat) :
    run1 E hdr87 (.running ⟨S, M⟩, m) = (.running ⟨hdrStk87 ++ S, M⟩, m) := by
  rfl

theorem retSeg_run (cd : Nat → UInt8) (S : List Nat) (N : Nat → Nat) :
    run cd retSeg (.running ⟨S, N⟩) = .running ⟨wordAt N 2104 :: S, N⟩ := rfl

theorem retSeg_ok : seg3OK retSeg = true ∧ retSeg.all evm1B = true := by decide

theorem fixed_word' (m0 mem : Nat → Nat) (h : Fixed m0 mem) (a : Nat) (ha : 2072 ≤ a) : wordAt mem a = wordAt m0 a :=
  fixed_word m0 mem h a ha

theorem inv_call87 (E : Env3) (iv : Nat) (hc : CodeAt E.toEnv.code iv (invCode87 ZS87))
    (M : Nat → Nat) (hM : ∀ a, M a < 256) (y : Nat → Nat → Nat) (hy : ∀ n l, y n l < 8380417)
    (hrow : ∀ n, n < 64 → wordAt M (rows87 ZS87 n) = pk (y n 0) (y n 1) (y n 2) (y n 3))
    (ret : Nat) (hret : E.toEnv.jd ret = true) (hR : wordAt M 2104 = ret) (T : List Nat) (rds m : Nat) :
    ∃ N dead m', Reach3 E (.run ⟨iv, T, M, rds⟩, m) (.run ⟨ret, dead ++ T, N, rds⟩, m') ∧ Fixed M N ∧
      (∀ a, N a < 256) ∧ readMem N 0 128 = w1Bytes y (wordAt M 2072) := by
  obtain ⟨hpl, hseg⟩ := inl87_plainB
  obtain ⟨st, N, hl, hr, hf, hb, hw⟩ := inl_row87 ZS87 (by decide) E.toEnv.cd M hM y hy hrow T
  have hP : ∀ op ∈ inl (rowF87 ZS87) body87, evm1B op = true := by
    intro op ho
    have := List.all_eq_true.mp hpl op ho
    simp only [Bool.and_eq_true] at this
    exact this.2
  have hP3 : ∀ op ∈ inl (rowF87 ZS87) body87, Plain3 op := by
    intro op ho
    have := List.all_eq_true.mp hpl op ho
    simp only [Bool.and_eq_true] at this
    exact Or.inl ⟨plain_of op this.1, this.2⟩
  -- the code pieces
  have c0 : E.toEnv.code iv = 0x5b := by have := hc 0 (by simp [invCode87]); simpa [invCode87] using this
  have hc1 := Q.codeAt_tail _ _ _ _ hc
  have ch : CodeAt E.toEnv.code (iv + 1) ((assemble hdr87).map UInt8.toNat) := by
    have := Q.codeAt_left _ _ _ _ hc1
    unfold inl87 at this
    rw [assemble, List.flatMap_append, List.map_append] at this
    exact Q.codeAt_left _ _ _ _ this
  have cb : CodeAt E.toEnv.code (iv + 1 + (assemble hdr87).length)
      ((assemble (inl (rowF87 ZS87) body87)).map UInt8.toNat) := by
    have := Q.codeAt_left _ _ _ _ hc1
    unfold inl87 at this
    rw [assemble, List.flatMap_append, List.map_append] at this
    have := Q.codeAt_right _ _ _ _ this
    rwa [List.length_map] at this
  have cr := Q.codeAt_right _ _ _ _ hc1
  rw [List.length_map] at cr
  have cr1 : CodeAt E.toEnv.code (iv + 1 + (assemble (inl87 ZS87)).length) ((assemble retSeg).map UInt8.toNat) :=
    Q.codeAt_left _ _ _ _ cr
  have cr2 := Q.codeAt_right _ _ _ _ cr
  rw [List.length_map] at cr2
  have cj : E.toEnv.code (iv + 1 + (assemble (inl87 ZS87)).length + (assemble retSeg).length) = 0x56 :=
    Q.codeAt_head _ _ _ _ cr2
  have hlen : (assemble (inl87 ZS87)).length = (assemble hdr87).length + (assemble (inl (rowF87 ZS87) body87)).length := by
    simp only [inl87, assemble, List.flatMap_append, List.length_append]
  -- the steps
  have s0 : Reach3 E (.run ⟨iv, T, M, rds⟩, m) (.run ⟨iv + 1, T, M, rds⟩, m) := reach3_step (st3_jumpdest E iv T M rds m c0)
  have s1 := reach3_seg E hdr87 (seg3OK_sound _ hseg) (iv + 1) T M rds m (hdrStk87 ++ T) M m ch (hdr87_run E T M m)
  obtain ⟨m2, hm2⟩ := run1_of_run E _ hP ⟨hdrStk87 ++ T, M⟩ ⟨st ++ T, N⟩ m hr
  have s2 := reach3_seg E _ hP3 _ (hdrStk87 ++ T) M rds m (st ++ T) N m2 cb hm2
  have hrs := retSeg_run E.toEnv.cd (st ++ T) N
  obtain ⟨m3, hm3⟩ := run1_of_run E retSeg (fun op ho => List.all_eq_true.mp retSeg_ok.2 op ho) _ _ m2 hrs
  have s3 := reach3_seg E retSeg (seg3OK_sound _ retSeg_ok.1) _ (st ++ T) N rds m2 _ N m3 cr1 hm3
  have hN : wordAt N 2104 = ret := by rw [fixed_word M N hf 2104 (by decide), hR]
  rw [hN] at s3
  have s4 := reach3_step (st3_jump E _ ret (st ++ T) N rds m3 cj hret)
  refine ⟨N, st, m3, ?_, hf, hb, ?_⟩
  · rw [hlen] at s3 s4
    rw [show iv + 1 + (assemble hdr87).length + (assemble (inl (rowF87 ZS87) body87)).length =
      iv + 1 + ((assemble hdr87).length + (assemble (inl (rowF87 ZS87) body87)).length) by omega] at s2
    exact reach3_trans s0 (reach3_trans s1 (reach3_trans s2 (reach3_trans s3 s4)))
  · rw [← hw]; unfold readMem; simp only [Nat.zero_add]

end MLDSA.KS.L5d

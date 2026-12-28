/- SPDX-License-Identifier: MIT
   L20c: the challenge stage after the refill routine, from its return at pc 3039 to 2452 (the forward call on the
   2048 bytes of the polynomial), with the free pointer bs symbolic (L12i/Post.lean `post65` is bs = 258). -/
import L12i.Post
import L20c.Base

set_option autoImplicit false

namespace L20c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 L12 L12b L12g L12h L12i
open MLDSA.Ball (lane)
open MLDSA.KS.Host (PolyAt)
open MLDSA.KS.Q (rm_length)

section
variable {E : Env3} {hp hh fw mx : Nat} {bs : Nat}

/-- **After the refill**: from the return of the refill routine at 3039 to 2452, the forward kernel's answer on
    the challenge c (lanes at bs + 18280) written at the slot bs + 16232. -/
theorem post65P (C : VCode65 E hp hh fw mx) (hbs : bs < 3 * 2^30) (SC : SubCalls65 E hp fw mx L12f.img170)
    (R : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat) (hM : ∀ x, bs + 16232 ≤ x → M x < 256)
    (c : Nat → Nat) (hcq : ∀ k, k < 256 → c k < 8380417) (hpoly : PolyAt M (bs + 18280) (fun k => c (lane k))) :
    Run E ⟨3039, fw :: 2048 :: (bs + 16232) :: 3080 :: R, M, rds⟩ buf
      ⟨2452, 1 :: R, writeMem M (bs + 16232) (L12e.fwdOut fun k => (transformE false c).getD k 0), 3080⟩
      (L12e.fwdOut fun k => (transformE false c).getD k 0) := by
  have s := run_jumpdest E 3039 3040 rfl (fw :: 2048 :: (bs + 16232) :: 3080 :: R) M rds buf
    (C.byte 3039 91 (by decide +kernel))
  replace s := run_trans s (run_segV C 3040 s3040 3 k3040 3043 rfl _ _ _ _ _ _ (r3040 E _ _))
  replace s := run_trans s (run_jump E 3043 2443 _ _ _ _ (C.byte 3043 86 (by decide +kernel)) (C.jd 2443 (by decide)))
  replace s := run_trans s (run_jumpdest E 2443 2444 rfl _ _ _ _ (C.byte 2443 91 (by decide +kernel)))
  replace s := run_trans s (run_segV C 2444 s2444 7 k2444 2451 rfl _ _ _ _ _ _ (r2444 E _ _ _ _ _))
  rw [show wadd (bs + 16232) 0x800 = bs + 18280 by wad] at s
  have hcall := fwd_raw_call SC (readMem M (bs + 18280) 2048) (rm_length _ _ _) c hcq
    (raw_words M (bs + 18280) (fun x hx => hM x (by omega)) c hpoly)
  have s2 := run_call E 2451 2452 rfl E.toEnv.gas fw (bs + 18280) 2048 (bs + 16232) 3080 R M rds buf
    (C.byte 2451 250 (by decide +kernel)) _ hcall
  have hBl := L12e.fwdOut_length (fun k => (transformE false c).getD k 0)
  rw [hBl, List.take_of_length_le (by rw [hBl]; exact Nat.le_refl _)] at s2
  exact run_trans s s2

end

end L20c

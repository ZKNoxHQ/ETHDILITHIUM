/- SPDX-License-Identifier: MIT
   L12e: the forward kernel's NTT paths, read as the matrix kernel reads their output.

   `fwd65_raw_words` / `fwd65_resp_words`: the kernel returns 3080 bytes whose 32-byte word at 48 n + 24 o
   (n < 64, o < 2) holds, in its low 192 bits, NTT(u)(4 n + o) + NTT(u)(4 n + 2 + o) · 2^64, with NTT nist-lean's
   forward transform `transformE false` (coefficients in [0, q)): the lane layout of L12b's `MatrixIn65.zw`. -/
import L12e.Kernel
import L12e.Layout

set_option autoImplicit false

namespace L12e
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q MLDSA.KS.Fwd MLDSA.KS.Dec L12d

theorem coef_lt (u : Nat → Nat) (k : Nat) (hk : k < 256) : (transformE false u).getD k 0 < 8380417 := by
  rw [L6e.fwd_res u k hk]
  unfold KS.res
  have h0 := Int.emod_nonneg (L6e.fyr (k % 4) (k / 4) (fun l => (s6 u).getD (4 * (k / 4) + l) 0))
    (show ((q : Nat) : Int) ≠ 0 by decide)
  have h1 := Int.emod_lt_of_pos (L6e.fyr (k % 4) (k / 4) (fun l => (s6 u).getD (4 * (k / 4) + l) 0))
    (show (0 : Int) < ((q : Nat) : Int) by decide)
  have hq : ((q : Nat) : Int) = 8380417 := rfl
  omega

theorem fwdOut_length (y : Nat → Nat) : (fwdOut y).length = 3080 := by simp [fwdOut]

/-- The words of `fwdOut` of a forward transform. -/
theorem ntt_words (u : Nat → Nat) (n o : Nat) (hn : n < 64) (ho : o < 2) :
    wordN 32 (fun x => (fwdOut fun k => (transformE false u).getD k 0).getD x 0) (48 * n + 24 * o) % 2^192 =
      (transformE false u).getD (4 * n + o) 0 + (transformE false u).getD (4 * n + 2 + o) 0 * 2^64 :=
  fwdOut_word _ (fun k hk => Nat.lt_trans (coef_lt u k hk) (by decide)) n o hn ho

/-- **The generic forward kernel on a challenge**: its returned words in the matrix lane layout. -/
theorem fwd65_raw_words (E : Env3) (F : FwdCode65 E) (h644 : E.cdsize ≠ 644) (h93 : E.cdsize ≠ 93)
    (h128 : E.cdsize ≠ 128) (c : Nat → Nat) (hcq : ∀ k, k < 256 → c k < 8380417)
    (hraw : ∀ n, n < 64 → cdword E.toEnv.cd (32 * n) = Inv.pk (c (4 * n)) (c (4 * n + 1)) (c (4 * n + 2)) (c (4 * n + 3)))
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) :
    ∃ B m', Reach3 E (.run ⟨0, S, mem, rds⟩, 0) (.ret B, m') ∧ B.length = 3080 ∧
      ∀ n o, n < 64 → o < 2 → wordN 32 (fun x => B.getD x 0) (48 * n + 24 * o) % 2^192 =
        (transformE false c).getD (4 * n + o) 0 + (transformE false c).getD (4 * n + 2 + o) 0 * 2^64 := by
  obtain ⟨m', h⟩ := fwd65_raw_full E F h644 h93 h128 c hcq hraw S mem rds
  exact ⟨_, m', h, fwdOut_length _, fun n o hn ho => ntt_words c n o hn ho⟩

/-- **The generic forward kernel on one polynomial of the response**: its returned words in the matrix lane
    layout when every field is in range. -/
theorem fwd65_resp_words (E : Env3) (F : FwdCode65 E) (hsz : E.cdsize = 644) (hz : ∀ i, 644 ≤ i → E.toEnv.cd i = 0)
    (hr : ZRange E.toEnv.cd) (S : List Nat) (mem : Nat → Nat) (rds : Nat) :
    ∃ B m', Reach3 E (.run ⟨0, S, mem, rds⟩, 0) (.ret B, m') ∧ B.length = 3080 ∧
      ∀ n o, n < 64 → o < 2 → wordN 32 (fun x => B.getD x 0) (48 * n + 24 * o) % 2^192 =
        (transformE false (zcoef E.toEnv.cd)).getD (4 * n + o) 0 +
          (transformE false (zcoef E.toEnv.cd)).getD (4 * n + 2 + o) 0 * 2^64 := by
  obtain ⟨m', h⟩ := (fwd65_resp E F hsz hz S mem rds).1 hr
  exact ⟨_, m', h, fwdOut_length _, fun n o hn ho => ntt_words _ n o hn ho⟩

end L12e

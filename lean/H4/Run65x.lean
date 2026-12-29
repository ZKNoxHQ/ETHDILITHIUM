/- SPDX-License-Identifier: MIT
   helper65x.hex on w1 || hint || transcript: H65.lean on its code. -/
import H4.H65
import H4.Chk65x
set_option autoImplicit false

namespace MLDSA.KS.H4.X65x
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host

/-- The valid jump destinations that the runs use. -/
def dests : List Nat := J ++ [22830]

theorem ke_ok : segOK B J (s65e 82 (natsV K)) = true := by decide +kernel

theorem kern_ok : (N / 256 ^ (size - (22037 + 2449)) % 256 ^ 2449 == bigN (X4.kernL0 22037) && (X4.kernL0 22037).length == 2449 &&
    (X4.kernL0 22037).all (fun b => Nat.blt b 256)) = true := by decide +kernel

theorem v65 (E : Env3) (h : HCode E N size dests) : V65 E B J (natsV K) 82 22036 680 2065 3842 := by
  have hh : Has E B J := has_of E N size B J dests h (fun _ hx => List.mem_append_left _ hx) blocks_ok jumps_ok
  have ko := kern_ok
  simp only [Bool.and_eq_true, beq_iff_eq, List.all_eq_true] at ko
  obtain ⟨⟨k1, k2⟩, k3⟩ := ko
  have kc0 : CodeAt E.toEnv.code 22037 (X4.kernL0 22037) :=
    codeAt_nat _ N size 22037 _ h.code (fun b hb => Nat.blt_eq.mp (k3 b hb)) (by rw [k2]; decide) (by rw [k2]; exact k1)
  have pc : ∀ b, E.toEnv.code b = 0x5b → E.toEnv.jd b = true → PermCall E 0 800 22036 b :=
    fun b h1 h2 => perm_call E 0 800 22036 2449 b (X4.kernL0_run E 22037 (by decide) kc0 (h.jd 22830 (by decide +kernel))) (by rw [h.code _ (by decide)]; decide +kernel) (by rw [h.code _ (by decide)]; decide +kernel) h1 h2
  have p : ∀ d ∈ J, PermCall E 0 800 22036 d := fun d hd => pc d (hh.jd d hd).2 (hh.jd d hd).1
  have hb : b82 ∈ B := by simp only [B, List.mem_cons, true_or, or_true]
  exact ⟨hh, ke_ok, hb, ka_ok, kb_ok, kc_ok, p _ (by decide), p _ (by decide),
    by rw [h.code _ (by decide)]; decide +kernel⟩

end MLDSA.KS.H4.X65x

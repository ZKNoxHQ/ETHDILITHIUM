/- SPDX-License-Identifier: MIT
   helper65g.hex on w1 || hint || transcript: H65.lean on its code. -/
import H4.H65
import H4.Chk65g
set_option autoImplicit false

namespace MLDSA.KS.H4.X65g
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host

/-- The valid jump destinations that the runs use. -/
def dests : List Nat := J

theorem ke_ok : segOK B J (s65e 317 (natsV K)) = true := by decide +kernel

theorem kern_ok : (N / 256 ^ (size - (7201 + 17465)) % 256 ^ 17465 == bigN (X4.kernR0) && (X4.kernR0).length == 17465 &&
    (X4.kernR0).all (fun b => Nat.blt b 256)) = true := by decide +kernel

theorem v65 (E : Env3) (h : HCode E N size dests) : V65 E B J (natsV K) 317 7200 1593 3322 5706 := by
  have hh : Has E B J := has_of E N size B J dests h (fun _ hx => hx) blocks_ok jumps_ok
  have ko := kern_ok
  simp only [Bool.and_eq_true, beq_iff_eq, List.all_eq_true] at ko
  obtain ⟨⟨k1, k2⟩, k3⟩ := ko
  have kc0 : CodeAt E.toEnv.code 7201 (X4.kernR0) :=
    codeAt_nat _ N size 7201 _ h.code (fun b hb => Nat.blt_eq.mp (k3 b hb)) (by rw [k2]; decide) (by rw [k2]; exact k1)
  have pc : ∀ b, E.toEnv.code b = 0x5b → E.toEnv.jd b = true → PermCall E 0 800 7200 b :=
    fun b h1 h2 => perm_call E 0 800 7200 17465 b (X4.kernR0_run E 7201 kc0) (by rw [h.code _ (by decide)]; decide +kernel) (by rw [h.code _ (by decide)]; decide +kernel) h1 h2
  have p : ∀ d ∈ J, PermCall E 0 800 7200 d := fun d hd => pc d (hh.jd d hd).2 (hh.jd d hd).1
  have hb : b317 ∈ B := by simp only [B, List.mem_cons, true_or, or_true]
  exact ⟨hh, ke_ok, hb, ka_ok, kb_ok, kc_ok, p _ (by decide), p _ (by decide),
    by rw [h.code _ (by decide)]; decide +kernel⟩

end MLDSA.KS.H4.X65g

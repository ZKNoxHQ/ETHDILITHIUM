/- SPDX-License-Identifier: MIT
   helper87x.hex: H87.lean on its code. -/
import H4.H87
import H4.Chk87x
set_option autoImplicit false

namespace MLDSA.KS.H4.X87x
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host

/-- The valid jump destinations that the runs use. -/
def dests : List Nat := J ++ [17768]

theorem kern_ok : (N / 256 ^ (size - (16975 + 2469)) % 256 ^ 2469 == bigN (X4.kernL160 16975) && (X4.kernL160 16975).length == 2469 &&
    (X4.kernL160 16975).all (fun b => Nat.blt b 256)) = true := by decide +kernel

theorem v87 (E : Env3) (h : HCode E N size dests) : V87 E B J (natsV K) := by
  have hh : Has E B J := has_of E N size B J dests h (fun _ hx => List.mem_append_left _ hx) blocks_ok jumps_ok
  have ko := kern_ok
  simp only [Bool.and_eq_true, beq_iff_eq, List.all_eq_true] at ko
  obtain ⟨⟨k1, k2⟩, k3⟩ := ko
  have kc0 : CodeAt E.toEnv.code 16975 (X4.kernL160 16975) :=
    codeAt_nat _ N size 16975 _ h.code (fun b hb => Nat.blt_eq.mp (k3 b hb)) (by rw [k2]; decide) (by rw [k2]; exact k1)
  have pc : ∀ b, E.toEnv.code b = 0x5b → E.toEnv.jd b = true → PermCall E 160 960 16974 b := fun b h1 h2 =>
    perm_call E 160 960 16974 2469 b (X4.kernL160_run E 16975 (by decide) kc0 (h.jd 17768 (by decide +kernel)))
      (by rw [h.code _ (by decide)]; decide +kernel) (by rw [h.code _ (by decide)]; decide +kernel) h1 h2
  have m8 : b8 ∈ B := by simp only [B, List.mem_cons, true_or, or_true]
  have m21 : b21 ∈ B := by simp only [B, List.mem_cons, true_or, or_true]
  have mb : b3597 ∈ B := by simp only [B, List.mem_cons, true_or, or_true]
  exact {
    has := hh, b8 := m8, b21 := m21, kb0 := mb
    j1 := by decide, j2 := by decide, q1 := by decide, q2 := by decide, q3 := by decide, q4 := by decide
    kh := kh_ok, ke := ke_ok, kf := kf_ok, kg := kg_ok, ka := ka_ok, ks := ks_ok, kb := kb_ok, kc := kc_ok, kd := kd_ok
    p := fun d hd => pc d (hh.jd d hd).2 (hh.jd d hd).1
    r1 := by rw [h.code _ (by decide)]; decide +kernel
    r2 := by rw [h.code _ (by decide)]; decide +kernel
    r3 := by rw [h.code _ (by decide)]; decide +kernel }

end MLDSA.KS.H4.X87x

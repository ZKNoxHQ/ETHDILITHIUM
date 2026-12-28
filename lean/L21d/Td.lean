/- SPDX-License-Identifier: MIT
   L21d: `_tablesDot()` of the pinned runtime, from its entry 7366 to its return jump: the allocation of 0x1220
   bytes at the free memory pointer F (the free pointer becomes F + 0x1220), the length word 0x1200 at F and the
   144 words of `_TW_DOT` from F + 32; the inverse and forward pointers F + 0xb20, F + 32 on the stack. -/
import L21d.PTd
import L21d.Loop
set_option autoImplicit false

namespace L21d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 L19f

theorem round_tab : wand (wadd 0x1220 31) 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0 = 0x1220 := by
  decide

/-- **`_tablesDot()` from its entry to its return.** -/
theorem td_run (E : Env3) (C : ECode E) (ret : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (F : Nat) (hF : wordAt mem 64 = F) (h0 : 96 ≤ F) (h1 : F + 0x1220 < 2 ^ 32) (hjd : E.toEnv.jd ret = true) :
    Run E ⟨7366, ret :: S, mem, rds⟩ buf ⟨ret, (F + 0xb20) :: (F + 32) :: S, tdRun_mem E ret mem, rds⟩ buf := by
  have hb : tdRun_v1 E ret mem = 0 := by
    unfold tdRun_v1
    rw [hF, round_tab, wadd_c F 0x1220 (by omega), if_neg (by omega), if_neg (by omega)]
    rfl
  have h := tdRun E C ret S mem rds buf hb
  rw [hF, wadd_c F 0xb20 (by omega), wadd_c F 32 (by omega)] at h
  exact run_trans h (run_jump E 12758 ret _ _ rds buf (C.byte 12758 86 (by decide +kernel)) hjd)

/-- The free memory pointer after `_tablesDot`. -/
theorem td_fp (E : Env3) (ret : Nat) (mem : Nat → Nat) (F : Nat) (hF : wordAt mem 64 = F) (h0 : 96 ≤ F)
    (h1 : F + 0x1220 < 2 ^ 32) : wordAt (tdRun_mem E ret mem) 64 = F + 0x1220 := by
  rw [tdRun_rd64 E ret mem (by omega) (by omega), hF, round_tab, wadd_c F 0x1220 (by omega)]
  exact Nat.mod_eq_of_lt (by omega)

/-- **Frame of `_tablesDot`**: from byte 96 on, only the allocation [F, F + 0x1220) changes. -/
theorem td_fr (E : Env3) (ret : Nat) (mem : Nat → Nat) (F : Nat) (hF : wordAt mem 64 = F) (h0 : 96 ≤ F)
    (h1 : F + 0x1220 < 2 ^ 32) (x : Nat) (hx : x < F ∨ F + 0x1220 ≤ x) (hs : 96 ≤ x) : tdRun_mem E ret mem x = mem x := by
  subst hF
  exact tdRun_mem_fr E ret mem (by omega) (by omega) x (WOut_of _ 0x1220 _ x (by decide) hx) hs

end L21d

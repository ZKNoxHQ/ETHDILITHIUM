/- SPDX-License-Identifier: MIT
   L4e: the SHAKE256 route of the inlined helper of DFQ65G2/G3 on every input length that a 256-bit word can
   address (L2d's `Helper/U/Main4.lean`, relocated), and `ShakeImgG` (L4d) from the code.

   `helper_shake_all`: entered at 1130 with any two words on the stack, zero memory, the calldata
   `marker ++ I` (I bytes), the frame returns `shakeK I` for |I| + 168 < 2^256. Unlike L2's helper, the SHAKE route
   has no 800-byte special case (the raw permutation has its own entry at 870, L4e/Perm.lean), so 800 bytes go
   through the generic loop. `shakeImg_of_code`: `ShakeImgG F (shakeM J)` for any J (entries reduced mod 256 by
   CALLDATACOPY). -/
import L4e.ULoop
import L4e.UChecksA
import L4e.UTails
import L4e.Short
import L4e.H48
import L4e.HFirst
import L4e.ShakeM
import L4d.ShakeG

set_option autoImplicit false

namespace MLDSA.KS.Helper.G
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host MLDSA.KS.Q

/-- **The generic sponge path of the inlined helper**: a marked input of at least 136 bytes other than 832 and
    1088, with `I.length + 168 < 2^256`. -/
theorem helper_long (E : Env3) (hE : HCode E sJds) (I : List Nat) (hI : ∀ v ∈ I, v < 256)
    (hn : 136 ≤ I.length) (hb : I.length + 168 < 2 ^ 256) (h832 : I.length ≠ 832) (h1088 : I.length ≠ 1088)
    (hcd : E.toEnv.cd = cdOfL (mI I)) (hsz : E.cdsize = I.length + 32)
    (x y : Nat) (hx : x < 2 ^ 256) (hy : y < 2 ^ 256) (rds : Nat) (buf : List Nat) :
    RunEnd E ⟨1130, [x, y], fun _ => 0, rds⟩ buf (.ret (shakeK I)) :=
  helper_long_of E hE I hI hn hb h832 h1088 hcd hsz x y hx hy rds buf chkG0_ok chkFull_ok chkTail_all

/-- **The SHAKE256 route of the inlined helper on every length** (bounded by `2^256 - 168`). -/
theorem helper_shake_all (E : Env3) (hE : HCode E sJds) (I : List Nat) (hI : ∀ v ∈ I, v < 256)
    (hb : I.length + 168 < 2 ^ 256) (hcd : E.toEnv.cd = cdOfL (mI I)) (hsz : E.cdsize = I.length + 32)
    (x y : Nat) (hx : x < 2 ^ 256) (hy : y < 2 ^ 256) (rds : Nat) (buf : List Nat) :
    RunEnd E ⟨1130, [x, y], fun _ => 0, rds⟩ buf (.ret (shakeK I)) := by
  by_cases hs : I.length < 136
  · by_cases h48 : I.length = 48
    · exact helper_48 E hE I hI h48 hcd hsz x y hx hy rds buf
    · exact helper_short E hE I hI hs h48 hcd hsz x y hx hy rds buf
  · by_cases h832 : I.length = 832
    · exact helper_832 E hE I hI h832 hcd hsz x y hx hy rds buf
    · by_cases h1088 : I.length = 1088
      · exact helper_1088 E hE I hI h1088 hcd hsz x y hx hy rds buf
      · exact helper_long E hE I hI (by omega) hb h832 h1088 hcd hsz x y hx hy rds buf

theorem wordBytes_lt (v : Nat) : ∀ b ∈ wordBytes v, b < 256 := by
  intro b hb
  simp only [wordBytes, List.mem_map, List.mem_range] at hb
  obtain ⟨j, _, rfl⟩ := hb
  exact Nat.mod_lt _ (by decide)

theorem cdOfL_mI_mod (J : List Nat) : cdOfL (mI J) = cdOfL (mI (J.map (· % 256))) := by
  rw [cdOfL_mod (mI J), mI, List.map_append, MLDSA.KS.Helper.map_mod_of_bytes _ (wordBytes_lt _)]

/-- **`ShakeImgG` from the code**: a frame that holds the image [870, 18307) of DFQ65G2/G3 (`HCode`, with the
    jump destinations of the SHAKE route), whose calldata is `marker ++ J` with `J.length + 168 < 2^256`, returns
    `shakeM J` from 1130. -/
theorem shakeImg_of_code (F : Env3) (hF : HCode F sJds) (J : List Nat) (hcd : F.toEnv.cd = cdOfL (mI J))
    (hsz : F.cdsize = J.length + 32) (hb : J.length + 168 < 2 ^ 256) (hself : F.self < 2 ^ 256) :
    MLDSA.KS.L4d.ShakeImgG F (Host.M.shakeM J) := by
  intro buf
  have h := helper_shake_all F hF (J.map (· % 256)) (MLDSA.KS.Helper.map_mod_bytes J) (by rw [List.length_map]; exact hb)
    (by rw [hcd, cdOfL_mI_mod]) (by rw [hsz, List.length_map]) 0xface6504 F.self (by decide) hself 0 buf
  exact h 0

end MLDSA.KS.Helper.G

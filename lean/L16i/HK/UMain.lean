/- SPDX-License-Identifier: MIT
   L16i port (tools/l16i_hk.py) of L4e/UMain.lean to the helper of DFS44G3 at 1135 (pcs +5).
   L4e: the SHAKE256 route of the inlined helper of DFQ65G2/G3 on every input length that a 256-bit word can
   address (L2d's `Helper/U/Main4.lean`, relocated), and `ShakeImgG` (L4d) from the code.

   `helper_shake_all`: entered at 1135 with any two words on the stack, zero memory, the calldata
   `marker ++ I` (I bytes), the frame returns `shakeK I` for |I| + 168 < 2^256. Unlike L2's helper, the SHAKE route
   has no 800-byte special case (the raw permutation has its own entry at 870, L4e/Perm.lean), so 800 bytes go
   through the generic loop. `shakeImg_of_code`: `ShakeImgG F (shakeM J)` for any J (entries reduced mod 256 by
   CALLDATACOPY). -/
import L16i.HK.ULoop
import L16i.HK.UChecksA
import L16i.HK.UTails
import L16i.HK.Short
import L16i.HK.H48
import L16i.HK.HFirst
import L4e.ShakeM
import L4d.ShakeG

set_option autoImplicit false

namespace MLDSA.KS.Helper.GS
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host MLDSA.KS.Q

/-- **The generic sponge path of the inlined helper**: a marked input of at least 136 bytes other than 832 and
    1088, with `I.length + 168 < 2^256`. -/
theorem helper_long (E : Env3) (hE : HCode E sJds) (I : List Nat) (hI : ∀ v ∈ I, v < 256)
    (hn : 136 ≤ I.length) (hb : I.length + 168 < 2 ^ 256) (h832 : I.length ≠ 832) (h1088 : I.length ≠ 1088)
    (hcd : E.toEnv.cd = cdOfL (mI I)) (hsz : E.cdsize = I.length + 32)
    (x y : Nat) (hx : x < 2 ^ 256) (hy : y < 2 ^ 256) (rds : Nat) (buf : List Nat) :
    RunEnd E ⟨1135, [x, y], fun _ => 0, rds⟩ buf (.ret (shakeK I)) :=
  helper_long_of E hE I hI hn hb h832 h1088 hcd hsz x y hx hy rds buf chkG0_ok chkFull_ok chkTail_all

/-- **The SHAKE256 route of the inlined helper on every length** (bounded by `2^256 - 168`). -/
theorem helper_shake_all (E : Env3) (hE : HCode E sJds) (I : List Nat) (hI : ∀ v ∈ I, v < 256)
    (hb : I.length + 168 < 2 ^ 256) (hcd : E.toEnv.cd = cdOfL (mI I)) (hsz : E.cdsize = I.length + 32)
    (x y : Nat) (hx : x < 2 ^ 256) (hy : y < 2 ^ 256) (rds : Nat) (buf : List Nat) :
    RunEnd E ⟨1135, [x, y], fun _ => 0, rds⟩ buf (.ret (shakeK I)) := by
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

end MLDSA.KS.Helper.GS

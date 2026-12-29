/- SPDX-License-Identifier: MIT
   L22e: the inputs of `_matvecRowDotMem` on memory (`MvIn`: key words, t1 words, the lane split of z and c, the
   in-word table words) and the reads of the loop through the memory of earlier iterations. -/
import L22e.MvSlotGen
import L22e.MvAlg
import L22e.MvTab
import L21d.Mv
set_option autoImplicit false

namespace L22e
open MLDSA MLDSA.KS MLDSA.KS.Inv MLDSA.KS.Evm L21d L19f
open MLDSA.KS.Evm3 (Env3)

/-- The inputs of the loop: `A j c` is coefficient c of the key polynomial of column j (j < 4) and of t (j = 4), in
    the compact layout (32 words of eight 32-bit fields, the four columns at stride 1056 from `pa`, t from
    `t1 + 32`); `Z j c` is coefficient c of ẑ_j (j < 4) and of ĉ (j = 4) in the lane split of the forward routine
    (two words per packed word n at `pz + 4096 j + 64 n`: c(4n) | c(4n+2) << 64 and c(4n+1) | c(4n+3) << 64);
    the 48 in-word constants of `_TW_DOT` from `tq`; all coefficients canonical. -/
structure MvIn (mem : Nat → Nat) (pa t1 pz tq : Nat) (A Z : Nat → Nat → Nat) : Prop where
  key : ∀ j w, j < 4 → w < 32 → wordAt mem (pa + 1056 * j + 32 * w) =
    kw8 (A j (8 * w)) (A j (8 * w + 1)) (A j (8 * w + 2)) (A j (8 * w + 3)) (A j (8 * w + 4)) (A j (8 * w + 5))
      (A j (8 * w + 6)) (A j (8 * w + 7))
  tkey : ∀ w, w < 32 → wordAt mem (t1 + 32 + 32 * w) =
    kw8 (A 4 (8 * w)) (A 4 (8 * w + 1)) (A 4 (8 * w + 2)) (A 4 (8 * w + 3)) (A 4 (8 * w + 4)) (A 4 (8 * w + 5))
      (A 4 (8 * w + 6)) (A 4 (8 * w + 7))
  ze : ∀ j n, j < 5 → n < 64 → wordAt mem (pz + 4096 * j + 64 * n) = Z j (4 * n) + 2 ^ 64 * Z j (4 * n + 2)
  zo : ∀ j n, j < 5 → n < 64 → wordAt mem (pz + 4096 * j + 64 * n + 32) = Z j (4 * n + 1) + 2 ^ 64 * Z j (4 * n + 3)
  tab : ∀ i, i < 48 → wordAt mem (tq + 32 * i) = TW.getD (96 + i) 0
  ab : ∀ j c, j < 5 → c < 256 → A j c < q
  zb : ∀ j c, j < 5 → c < 256 → Z j c < q

/-- Reads of iteration k see the input memory outside the output words. -/
theorem rdM (E : Env3) (pa t1 pz pd tq ret : Nat) (L : MvLay pa t1 pz pd tq) (mem : Nat → Nat) (k : Nat)
    (hk : k ≤ 16) (a : Nat) (h64 : 64 ≤ a) (hout : a + 32 ≤ pd ∨ pd + 2048 ≤ a) :
    wordAt (mvMem E pa t1 pz pd tq ret mem k) a = wordAt mem a :=
  wordAt_ext _ _ a (fun x h1 h2 => mvMem_fr E pa t1 pz pd tq ret L mem k hk x (by omega) (by omega))

end L22e

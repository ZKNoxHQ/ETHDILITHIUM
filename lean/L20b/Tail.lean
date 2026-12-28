/- SPDX-License-Identifier: MIT
   L20b: **the tail of DFQ44G3 (runtime [50156, 58189)) as a hypothesis**, in the corrected form of L18f
   (`TailSpec87G3S`): the terminal is asked only on inputs whose selector is below 256.

   The tail of DFQ44G3 is proved by lot L20a (in parallel). `TailSpec44G3S` is the shape of L18f's
   `TailSpec87G3S` with the ML-DSA-44 parameters of DFQ44G3, read from the bytes of the host (L20b/HStage,
   L20b/HPaths) and of the tail (its loads and calls, see tools/l20b_gen.py's header):
   * one group of five forward blocks (z0..z3, then c) at 3264 (`L5.ForwardOutN 5`, as L5c's
     `dfq44x2_tail`), the terminal at `wordAt 2144` on 10,240 bytes (`QT44.termImage`);
   * one key contract (64 quartets, rows 2,080 bytes apart: L19e's `slabG key ++ dir 0`) at `wordAt 2336`;
   * the four hint masks at 3136 + 32 r;
   * the marked helper (`wordAt 2176`) on µ (at 2432) ‖ Noble's w1 (four rows, `nobleRow .l44`);
   * c̃ (32 bytes) at 2208; the frame returns the word at 2272 when c̃ is the first 32 bytes of that helper
     output, the word at 2304 otherwise. -/
import L20b.Decode
import L5c.Tail44
import L5.TSpec

set_option autoImplicit false
set_option relaxedAutoImplicit false

namespace L20b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q

/-- **The tail of DFQ44G3, as a hypothesis on the frame E** (L18f's `TailSpec87G3S` for the bytes [50156, 58189)
    of DFQ44G3): from 50156, with a memory whose five forward blocks at 3264 are the blocks of u, whose words at
    2144, 2176 and 2336 name the terminal (asked on inputs whose selector is below 256), the helper (on marked
    inputs) and the key contract, and whose four words at 3136 + 32 r carry the hint rows, the frame returns the
    word at 2272 when the word at 2208 is the first 32 bytes of the helper on µ (at 2432) ‖ Noble's w1, and the
    word at 2304 otherwise. -/
def TailSpec44G3S (E : Env3) (key : Key) (Hm : List Nat → List Nat) : Prop :=
  ∀ (u : Nat → Poly) (h : Rows) (M0 : Nat → Nat), (∀ a, M0 a < 256) → ∀ (S : List Nat) (rds m : Nat),
    L5.ForwardOutN 5 (cdOfL (readMem M0 3264 10240)) u →
    (∀ I, I.length = 10240 → MLDSA.KS.Dec.selector (cdOfL I) < 256 →
      E.toEnv.call (wordAt M0 2144) I = runCode QT44.termImage I) →
    ∀ (dir : Nat → List UInt8), (∀ I, E.toEnv.call (wordAt M0 2336) I = runCode (L19e.slabG key ++ dir 0) I) →
    (∀ r, r < 4 → ∀ k, k < 256 → (wordAt M0 (3136 + 32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k) →
    (∀ J, J.length + 168 < 2 ^ 256 → E.toEnv.call (wordAt M0 2176) (wordBytes MARK ++ J) =
      some (Hm (wordBytes MARK ++ J))) →
    (∀ J, (Hm (wordBytes MARK ++ J)).length = 136) → (∀ J, ∀ v ∈ Hm (wordBytes MARK ++ J), v < 256) →
    ∃ m', Reach3 E (.run ⟨50156, S, M0, rds⟩, m)
      (.ret (if readMem M0 2208 32 = (Hm (wordBytes MARK ++ (readMem M0 2432 64 ++ (List.range 4).flatMap fun r =>
              (nobleRow .l44 key (L5b.zOf44 u) (L5b.cOf44 u) h r).map UInt8.toNat))).take 32
        then readMem M0 2272 32 else readMem M0 2304 32), m')

end L20b

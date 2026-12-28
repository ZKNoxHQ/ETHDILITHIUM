/- SPDX-License-Identifier: MIT
   L18b: the tail of DFQ87G3 (runtime [50815, 56858): two terminal calls, the three key contracts, the eight rows
   through the inlined inverse kernel, the marked helper call on µ ‖ w1 and the compare), as a hypothesis.

   The bytes of this tail are not those that L5d proved for DFQ87X2 (`L5d.dfq87x2_tail`): DFQ87G3 has three key
   contracts (22, 21 and 21 quartets from quartets 0, 22 and 43, rows 736, 704 and 704 bytes apart, read from the
   arguments at 0x0e00, 0x1900 and 0x2380 of the terminal output), the row copies are inlined, the inverse kernel
   at 51503 reads its 64 row-0 words at the offsets of the G layout, and the final call of the helper carries the
   marker word (input 0x9a0, 1120 bytes). `TailSpec87G3` is `L5d.dfq87x2_tail`'s statement moved to 50815, to the
   G memory map (forward outputs at 3584, masks at 3328) and to these calls. -/
import L18b.Decode
import L5d.Tail87
import L5.TSpec

set_option autoImplicit false

namespace L18b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q

/-- The first quartet of key contract cc of DFQ87G3 (0: the root). -/
def firstG (cc : Nat) : Nat := if cc = 0 then 0 else if cc = 1 then 22 else 43

/-- The number of quartets of key contract cc of DFQ87G3. -/
def nqG (cc : Nat) : Nat := if cc = 0 then 22 else 21

/-- The code of key contract cc of DFQ87G3: L5's slab contract (`S87.slabCode`) with rows 32 nq + 32 bytes
    apart, followed by its directory bytes. -/
def slabG (key : Key) (cc : Nat) (dir : Nat → List UInt8) : List UInt8 :=
  S87.slabCode key (firstG cc) (nqG cc) (32 * nqG cc + 32) ++ dir cc

/-- **The tail of DFQ87G3, as a hypothesis on the frame E** (the statement of `L5d.dfq87x2_tail` for the bytes
    [50815, 56858) of DFQ87G3): from 50815, with a memory whose two groups of forward outputs at 3584 + 8192 g
    are the blocks of u, whose words at 2144, 2176 and 2336 + 32 cc name the terminal, the helper and the three
    key contracts, and whose eight words at 3328 + 32 r carry the hint rows, the frame returns the word at 2272
    when the two words at 2208 and 2240 are the first 64 bytes of the helper on µ (at 2496) ‖ Noble's w1, and the
    word at 2304 otherwise. -/
def TailSpec87G3 (E : Env3) (key : Key) (Hm : List Nat → List Nat) : Prop :=
  ∀ (u : Nat → Nat → Poly) (h : Rows) (M0 : Nat → Nat), (∀ a, M0 a < 256) → ∀ (S : List Nat) (rds m : Nat),
    (∀ g, g < 2 → L5.ForwardOutN 4 (cdOfL (readMem M0 (3584 + 8192 * g) 8192)) (u g)) →
    (∀ I, I.length = 8192 → E.toEnv.call (wordAt M0 2144) I = runCode QT87.termImage I) →
    ∀ (dir : Nat → List UInt8), (∀ cc, cc < 3 → ∀ I, E.toEnv.call (wordAt M0 (2336 + 32 * cc)) I =
      runCode (slabG key cc dir) I) →
    (∀ r, r < 8 → ∀ k, k < 256 → (wordAt M0 (3328 + 32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k) →
    (∀ J, J.length + 168 < 2 ^ 256 → E.toEnv.call (wordAt M0 2176) (wordBytes MARK ++ J) =
      some (Hm (wordBytes MARK ++ J))) →
    (∀ J, (Hm (wordBytes MARK ++ J)).length = 136) → (∀ J, ∀ v ∈ Hm (wordBytes MARK ++ J), v < 256) →
    ∃ m', Reach3 E (.run ⟨50815, S, M0, rds⟩, m)
      (.ret (if readMem M0 2208 32 = (Hm (wordBytes MARK ++ (readMem M0 2496 64 ++ (List.range 8).flatMap fun r =>
              (nobleRow .l87 key (L5d.zOf87 u) (L5d.cOf87 u) h r).map UInt8.toNat))).take 32 ∧
            readMem M0 2240 32 = ((Hm (wordBytes MARK ++ (readMem M0 2496 64 ++ (List.range 8).flatMap fun r =>
              (nobleRow .l87 key (L5d.zOf87 u) (L5d.cOf87 u) h r).map UInt8.toNat))).drop 32).take 32
        then readMem M0 2272 32 else readMem M0 2304 32), m')

end L18b

/- SPDX-License-Identifier: MIT
   L12f: the symbolic templates of the generic helper (f1600_170) and its kernel checks, stated as Booleans.

   The helper keeps the 25 lanes between rounds in seven stack words of four 64-bit slots, the same diagonal
   layout as L2's helper (`LAYOUT`, here with no dead slot), in the order `ORD` (bottom first: words B C G F A
   E D), every lane rotated by `rot170 k` = (24 - k) * 6 mod 64 before round k. Its scratch memory is [0, 864);
   [88, 280) and [504, 792) hold zeros during the rounds; [864, 1024) is the rate buffer of the sponge and
   [1024, 1056) the sponge's input offset, which the core must keep (lanes 60 to 63 of the valuation).

   * `roundOK170 k` (k = 1 .. 23): round k from atoms (lanes before the round) to `chiF` (L2's formulas of one
     round), with the round constant RC[k];
   * `entry170OK`: BODY (pc 18) and round 0, from the 25 lanes as clean memory words (`memClean`), around the
     two CALLDATACOPYs of zeros at [125, 139) (their effect is `zeroS`, proved in Core170);
   * `finish170OK`: from the packed state after round 23 back to clean memory words (pc 21835 to 22234);
   * `absorb170OK`: ABSORB (22300 to the jump to BODY): the 17 big-endian 8-byte chunks of the rate buffer
     (lanes 25 to 41) are byte-reversed and XORed into lanes 0 to 16;
   * `squeeze170OK`: SQUEEZE (22868 to the RETURN at 23298): lanes 0 to 16, byte-reversed, at [864, 1000). -/
import L12f.Ops170
import MLDSA.KS.Helper.S.ChainS
import MLDSA.KS.Helper.Perm

set_option autoImplicit false

namespace L12f
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Helper

/-! Templates. -/

/-- Word t of the packed state: the four lanes of `LAYOUT` t, highest slot first, every slot alive. -/
def tmplF (F : Nat → Form) (rc r t : Nat) : Word :=
  mergeS ((LAYOUT.getD t []).flatMap fun l => slotSegs F rc r l)

/-- The packed state, top of the stack first, for the order `order` (bottom first). -/
def stK (F : Nat → Form) (rc r : Nat) (order : List Nat) : List Word := order.reverse.map fun t => tmplF F rc r t

/-- The order of the seven words, bottom first: B C G F A E D. -/
def ORD : List Nat := [6, 4, 0, 5, 2, 1, 3]

/-- The common rotation of the lanes before round k. -/
def rot170 (k : Nat) : Nat := (24 - k) * 6 % 64

/-- Memory [1024, 1056): the sponge's offset word, as lanes 60 to 63 (highest first). -/
def offS : List Seg := (List.range 4).map fun i => chunkS (60 + i)

/-- Memory during the rounds: zeros at [88, 280) and [504, 792), the offset word kept, the rest unknown. -/
def memR : List Seg :=
  [(88 * 8, none), (192 * 8, c0), ((504 - 280) * 8, none), (288 * 8, c0), ((1024 - 792) * 8, none)] ++ offS

/-- Memory at BODY and after the rounds: lane l in the low 64 bits of word 32 l, the offset word kept. -/
def memClean : List Seg := ((List.range 25).flatMap laneW) ++ [((1024 - 800) * 8, none)] ++ offS

/-- Byte reversal inside a 64-bit lane, on bit indices (an involution). -/
def gRev (c : Nat) : Nat := 8 * (7 - c / 8) + c % 8

/-- ABSORB, word l: lane l XOR the byte-reversed chunk l of the rate buffer (lane 25 + l), for l < 17. -/
def absW (l : Nat) : List Seg :=
  if l < 17 then
    (192, c0) :: (List.range 64).map fun j =>
      (1, some (.lin (2 ^ (64 * l + 63) ^^^ 2 ^ (64 * (25 + l) + (gRev (63 - j) + j) % 64)) false))
  else laneW l

/-- Memory before ABSORB: the lanes, [800, 864) unknown, the rate buffer and [1000, 1024) as lanes 25 to 44,
    the offset word. -/
def memAbsIn : List Seg :=
  ((List.range 25).flatMap laneW) ++ [(64 * 8, none)] ++ ((List.range 20).map fun i => chunkS (25 + i)) ++ offS

def memAbsOut : List Seg := ((List.range 25).flatMap absW) ++ [((1024 - 800) * 8, none)] ++ offS

/-- SQUEEZE, chunk l of the output at 864 + 8 l: lane l byte-reversed. -/
def sqW (l : Nat) : List Seg := (List.range 64).map fun j => (1, some (.lin (2 ^ (64 * l + (gRev (63 - j) + j) % 64)) false))

def memSqOut : List Seg :=
  ((List.range 25).flatMap laneW) ++ [(64 * 8, none)] ++ ((List.range 17).flatMap sqW) ++ [(24 * 8, none)] ++ offS

/-- The jump destinations: BODY, SPONGE, LOOP, FULL_BLK, ABSORB, SPONGE_CONT, SQUEEZE. -/
def jds170 : List Nat := [18, 22246, 22252, 22298, 22300, 22842, 22868]

/-- n bytes of zeros at memory byte a. -/
def zeroS (ms : List Seg) (a n : Nat) : List Seg := mergeS (takeS (8 * a) ms ++ [(8 * n, c0)] ++ dropS (8 * a + 8 * n) ms)

/-! The checks. -/

/-- Run the pieces from `pc` on `s0` and compare with the expected state. -/
def stepCheck170 (C : SCtx) (ps : List Piece) (pc pc' : Nat) (s0 : SState) (es : List Word) (em : List Seg) : Bool :=
  match pRun C jds170 ps pc s0 with
  | some (q, s) => q == pc' && wordsLe s.stack es && leS 8192 s.mem em
  | none => false

theorem stepCheck170_ok (ρ : Nat → Bool) (E : Env3) (C : SCtx) (hE : HCode E jds170) (hC : CtxOK ρ E C)
    (ps : List Piece) (pc pc' : Nat) (s0 : SState) (es : List Word) (em : List Seg)
    (h : stepCheck170 C ps pc pc' s0 es em = true)
    (st : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (hs : StOK ρ st mem s0) :
    ∃ st' mem', StOK ρ st' mem' ⟨es, em⟩ ∧ Run E ⟨pc, st, mem, rds⟩ buf ⟨pc', st', mem', rds⟩ buf := by
  unfold stepCheck170 at h
  split at h
  · next q s hr =>
    simp only [Bool.and_eq_true, beq_iff_eq] at h
    obtain ⟨⟨hq, hw⟩, hm⟩ := h
    subst hq
    obtain ⟨st', mem', ⟨h1, h2⟩, hrun⟩ := pRun_ok ρ E C jds170 hE hC ps pc q s0 s st mem rds buf hs hr
    exact ⟨st', mem', ⟨wordsLe_ok ρ st' _ _ h1 hw, h2.1, leS_ok ρ _ 8192 _ _ 0 hm h2.2⟩, hrun⟩
  · cases h

def roundOK170 (k : Nat) : Bool :=
  stepCheck170 C0 (roundPieces k) (roundStart k) (roundStart (k + 1)) ⟨stK atomF 0 (rot170 k) ORD, memR⟩
    (stK chiF (RCs.getD k 0) (rot170 (k + 1)) ORD) memR

/-- BODY and round 0: [18, 125), the zero copies (applied as `zeroS`), then [139, 859). -/
def entry170OK : Bool :=
  match pRun C0 jds170 entryAPieces 18 ⟨[], memClean⟩ with
  | some (q, s) =>
    q == 125 && decide (8 * 504 + 8 * 288 ≤ wlen s.mem) &&
    stepCheck170 C0 entryBPieces 139 859 ⟨s.stack, zeroS (zeroS s.mem 88 192) 504 288⟩
      (stK chiF (RCs.getD 0 0) (rot170 1) ORD) memR
  | none => false

def finish170OK : Bool := stepCheck170 C0 finishPieces 21835 22234 ⟨stK atomF 0 (rot170 24) ORD, memR⟩ [] memClean

def absorb170OK : Bool := stepCheck170 C0 absorbPieces 22300 18 ⟨[], memAbsIn⟩ [] memAbsOut

/-- SQUEEZE: the stack holds the offset word (unknown) and ends with 864 and 136 on top. -/
def squeeze170OK : Bool :=
  match pRun C0 jds170 squeezePieces 22868 ⟨[[(256, none)]], memClean⟩ with
  | some (q, s) => q == 23298 && (s.stack.take 2).map Word.val? == [some 864, some 136] && leS 8192 s.mem memSqOut
  | none => false

end L12f

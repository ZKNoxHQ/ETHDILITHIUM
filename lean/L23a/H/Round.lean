/- SPDX-License-Identifier: MIT
   L23a port (tools/l23a_port.py) of MLDSA/KS/Helper/Round.lean to the helper V20.
   The packed state of the helper between rounds, as symbolic words, and the check of one round:
   the code of round k, run from the state whose lanes are the atoms (lane l, bit i: atom 64 l + i)
   rotated by `rotK k`, reaches the state whose lanes are the formulas `chiF` of one Keccak round
   (theta, rho, pi, chi), with the round constant on lane 0, rotated by `rotK (k + 1)`.

   Words hold four 64-bit slots, the highest first; `LAYOUT` gives the lane of each slot of the seven
   words G, E, A, D, C, F, B (slots 0 and 2 of G are dead). Below them: the return label and nine
   cached constants. Memory: bytes [48, 72) hold zero except the sentinel 0x80 at byte 64, bytes
   [320, 352) the lane mask of the 800-byte path; the rest of the first 352 bytes is unknown. -/
import L23a.H.RoundOps

set_option autoImplicit false

namespace MLDSA.KS.Helper.V
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4

def LAYOUT : List (List Nat) := [[9,6,8,5],[19,11,23,0],[15,12,24,1],[18,10,22,4],[17,14,21,3],[7,9,6,8],[16,13,20,2]]
def dead (t s : Nat) : Bool := t == 0 && (s == 0 || s == 2)

/-- A lane given by its formula at bit 0 and, for lane 0, the round constant. -/
def slotSegs (F : Nat → Form) (rc : Nat) (r l : Nat) : List Seg :=
  if l = 0 then mergeS ((List.range 64).map fun j =>
      (1, cxor (some (rotF ((63 - r) % 64) (F 0))) (some (.lin 0 (rc.testBit ((127 - j - r) % 64))))))
  else [(64, some (rotF ((63 - r) % 64) (F l)))]

def tmplW (F : Nat → Form) (rc r t : Nat) : Word :=
  mergeS (((LAYOUT.getD t []).zipIdx).flatMap fun (l, s) => if dead t s then [(64, none)] else slotSegs F rc r l)

def atomF (l : Nat) : Form := .lin (2 ^ (64 * l)) false

def kRhoN : List Nat := [0,1,62,28,27,36,44,6,55,20,3,10,43,25,39,41,45,15,21,8,18,2,61,56,14]
def piSrc : List Nat := (List.range 25).map fun j =>
  ((List.range 25).find? fun i => (i / 5) + 5 * ((2 * (i % 5) + 3 * (i / 5)) % 5) == j).getD 0
def colMask (x k : Nat) : Nat :=
  2^(64*x+k) ^^^ 2^(64*(x+5)+k) ^^^ 2^(64*(x+10)+k) ^^^ 2^(64*(x+15)+k) ^^^ 2^(64*(x+20)+k)
/-- Bit i of lane j after theta, rho and pi, as a set of atoms. -/
def bMask (j i : Nat) : Nat :=
  let src := piSrc.getD j 0
  let i' := (i + 64 - kRhoN.getD src 0) % 64
  let x := src % 5
  2^(64*src+i') ^^^ colMask ((x+4)%5) i' ^^^ colMask ((x+1)%5) ((i'+63)%64)
/-- Bit 0 of lane l after chi (without iota). -/
def chiF (l : Nat) : Form :=
  let x := l % 5; let y := l / 5
  .xor (.lin (bMask l 0) false) (.and (.lin (bMask ((x+1)%5 + 5*y) 0) true) (.lin (bMask ((x+2)%5 + 5*y) 0) false))

def W256 : Nat := 2^256 - 1
def PAIR : Nat := 1 + 2^64
def M64 : Nat := 2^64 - 1
def REP : Nat := 1 + 2^64 + 2^128 + 2^192
def K8 : Nat := 0xFF00FF00FF00FF00FF00FF00FF00FF00FF00FF00FF00FF00FF00FF00FF00FF00
def K16 : Nat := 0xFFFF0000FFFF0000FFFF0000FFFF0000FFFF0000FFFF0000FFFF0000FFFF0000
def M02 : Nat := M64 ||| (M64 <<< 128)
def cvals : List Nat := [PAIR <<< 2, M64 <<< 128, K8, REP, W256 ^^^ K16, M64 <<< 192, REP ^^^ W256, W256 ^^^ (PAIR <<< 129), M02]
def rotK (k : Nat) : Nat := if k = 0 then 32 else (32 + 10 + 64 * 4 - 6 * (k - 1)) % 64

/-- The return label of the 800-byte path. -/
def RAWRET : Nat := 12372
/-- The lane mask stored at byte 320 by the 800-byte path. -/
def MASK32 : Nat := 0xffffffff00000000ffffffff00000000ffffffff00000000ffffffff

def lowStack : List Word := constW RAWRET :: (cvals.reverse.map constW)
def memRaw : List Seg := [(384, none), (128, c0), (1, c1), (63, c0), (1728, none), (256, none)] ++ constW MASK32

def RCs : List Nat := [0x1,0x8082,0x800000000000808A,0x8000000080008000,0x808B,0x80000001,0x8000000080008081,0x8000000000008009,
0x8A,0x88,0x80008009,0x8000000A,0x8000808B,0x800000000000008B,0x8000000000008089,0x8000000000008003,
0x8000000000008002,0x8000000000000080,0x800A,0x800000008000000A,0x8000000080008081,0x8000000000008080,0x80000001,0x8000000080008008]

def stateK (F : Nat → Form) (rc r : Nat) (order : List Nat) : List Word := order.reverse.map fun t => tmplW F rc r t
def ordIn : List Nat := [0,1,2,3,4,5,6]
def ordOut (k : Nat) : List Nat := if k = 23 then [0,4,1,2,3,5,6] else ordIn

def inState (k : Nat) : SState := ⟨stateK atomF 0 (rotK k) ordIn ++ lowStack, memRaw⟩
def outStack (k : Nat) : List Word := stateK chiF (RCs.getD k 0) (rotK (k + 1)) (ordOut k) ++ lowStack

/-! The check and its soundness. -/

def wordsLe : List Word → List Word → Bool
  | [], [] => true
  | a :: as, e :: es => leS 1024 a e && wlen e == 256 && wordsLe as es
  | _, _ => false

theorem wordsLe_ok (ρ : Nat → Bool) : ∀ (xs : List Nat) (as es : List Word), WordsOK ρ xs as → wordsLe as es = true →
    WordsOK ρ xs es
  | [], [], [], _, _ => trivial
  | x :: xs, a :: as, e :: es, ⟨h1, h2⟩, h => by
    simp only [wordsLe, Bool.and_eq_true, beq_iff_eq] at h
    exact ⟨⟨h1.1, h.1.2, leS_ok ρ _ 1024 a e 0 h.1.1 h1.2.2⟩, wordsLe_ok ρ xs as es h2 h.2⟩
  | [], _ :: _, _, h, _ | _ :: _, [], _, h, _ => by simp [WordsOK] at h
  | _, [], _ :: _, _, h | _, _ :: _, [], _, h => by simp [wordsLe] at h

/-- Run the pieces from `pc` on `s0` and compare with the expected state. -/
def stepCheck (C : SCtx) (jds : List Nat) (ps : List Piece) (pc pc' : Nat) (s0 : SState) (es : List Word)
    (em : List Seg) : Bool :=
  match pRun C jds ps pc s0 with
  | some (q, s) => q == pc' && wordsLe s.stack es && leS 8192 s.mem em
  | none => false

theorem stepCheck_ok (ρ : Nat → Bool) (E : Env3) (C : SCtx) (jds : List Nat) (hE : HCode E jds) (hC : CtxOK ρ E C)
    (ps : List Piece) (pc pc' : Nat) (s0 : SState) (es : List Word) (em : List Seg)
    (h : stepCheck C jds ps pc pc' s0 es em = true)
    (st : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (hs : StOK ρ st mem s0) :
    ∃ st' mem', StOK ρ st' mem' ⟨es, em⟩ ∧ Run E ⟨pc, st, mem, rds⟩ buf ⟨pc', st', mem', rds⟩ buf := by
  unfold stepCheck at h
  split at h
  · next q s hr =>
    simp only [Bool.and_eq_true, beq_iff_eq] at h
    obtain ⟨⟨hq, hw⟩, hm⟩ := h
    subst hq
    obtain ⟨st', mem', ⟨h1, h2⟩, hrun⟩ := pRun_ok ρ E C jds hE hC ps pc q s0 s st mem rds buf hs hr
    exact ⟨st', mem', ⟨wordsLe_ok ρ st' _ _ h1 hw, h2.1, leS_ok ρ _ 8192 _ _ 0 hm h2.2⟩, hrun⟩
  · cases h

/-- The context of the rounds: no calldata is read. -/
def C0 : SCtx := ⟨fun _ => none, none⟩

theorem C0_ok (ρ : Nat → Bool) (E : Env3) : CtxOK ρ E C0 := by
  refine ⟨fun n h => ?_, fun a w h => ?_⟩ <;> simp [C0] at h

/-- The jump destinations of the 800-byte path. -/
def rawJds : List Nat := [1000, RAWRET]

def roundOK (k : Nat) : Bool :=
  stepCheck C0 rawJds (roundPieces k) (roundStart k) (roundEnd k) (inState k) (outStack k) memRaw

theorem roundOK_run (k : Nat) (hk : roundOK k = true) (ρ : Nat → Bool) (E : Env3) (hE : HCode E rawJds)
    (st : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (hs : StOK ρ st mem (inState k)) :
    ∃ st' mem', StOK ρ st' mem' ⟨outStack k, memRaw⟩ ∧
      Run E ⟨roundStart k, st, mem, rds⟩ buf ⟨roundEnd k, st', mem', rds⟩ buf :=
  stepCheck_ok ρ E C0 rawJds hE (C0_ok ρ E) _ _ _ _ _ _ hk st mem rds buf hs

end MLDSA.KS.Helper.V

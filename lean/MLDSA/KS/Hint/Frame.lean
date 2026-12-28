/- SPDX-License-Identifier: MIT
   The instructions of the hint decoder of the forward kernel and the tools
   to run them in the pc-based model.

   The decoder occupies bytes [11305, 12145) of the kernel. Its jumps push
   absolute addresses, so the instructions are functions of the place kb of
   the kernel in the runtime. `pieces kb` lists them in address order, cut
   at every jump, jump destination and return; `hint_code` checks in the
   kernel that they assemble to the bytes of both runtimes (Hint/Data).
   `pieceFrom` finds the piece that starts at an address and `piece_code`
   gives its bytes from the bytes of the whole decoder. -/
import MLDSA.KS.Hint.Rows
import MLDSA.KS.Hint.Data

namespace MLDSA.KS.Hint
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q
open MLDSA.KS.Dec (bt rejectOps)
open MLDSA.KS.Inv (eqNL eqNL_eq)

/-! Instructions. -/

/-- The order test of one word: stack 8n, acc, w, ret, K, three items, and under them 1. -/
def chkOps (kb : Nat) : List Op :=
  [.dup 3, .dup 1, .push 1 8, .shr, .dup 2, .dup 2, .sub, .dup 8, .add, .xor, .xor, .dup 6, .and, .dup 2,
   .push 2 256, .sub, .shl, .push 2 (kb + 12136)]

def headOps (kb : Nat) : List Op :=
  [.push 1 1, .push 1 87, .cdl, .push 1 208, .shr, .dup 1, .push 1 8, .shr, .dup 2, .sub, .dup 2, .push 1 31,
   .other 0x1a, .dup 2, .dup 4, .or, .push 6 0x808080808080, .and, .push 1 55, .dup 3, .other 0x11, .or, .swap 1,
   .push 1 3, .shl, .push 1 32, .cdl, .dup 2, .shl, .swap 1, .push 2 440, .sub, .push 0 0, .other 0x19, .swap 1,
   .shl, .other 0x19, .push 1 55, .cdl, .and, .or, .or, .push 2 (kb + 12136)]

def splitOps (kb : Nat) : List Op := [.dup 1, .push 6 0x202020202020, .and, .push 2 (kb + 11660)]

def fastPre (kb : Nat) : List Op :=
  [.push 1 3, .shl, .push 2 (kb + 12060), .push 1 255, .other 0x36, .other 0x19, .other 0x04]

def fastA (kb i : Nat) : List Op :=
  [.push 2 (kb + 11433 + 44 * i), .dup 5, .push 1 (26 + i), .other 0x1a, .cdl, .push 0 0, .dup 6, .push 1 (26 + i),
   .other 0x1a] ++ chkOps kb

def fastB : List Op := [.dup 6, .sub]

/-- POP, MSIZE, MSTORE: the mask of a row goes to the end of memory. -/
def storeOps : List Op := [.pop, .other 0x59, .mstore]

/-- MSIZE, PUSH0, before the RETURN of the six masks. -/
def endOps : List Op := [.other 0x59, .push 0 0]

def slowPre (kb : Nat) : List Op := [.push 2 (kb + 12063), .push 1 255, .other 0x36, .other 0x19, .other 0x04]

def slowA (kb i : Nat) : List Op :=
  [.push 2 (kb + 11683 + 18 * i), .dup 4, .push 1 (26 + i), .other 0x1a, .push 0 0, .dup 7, .push 1 (26 + i),
   .other 0x1a, .dup 6]

def chunkA (kb : Nat) : List Op := [.cdl, .swap 2] ++ chkOps kb

def chunkB (kb : Nat) : List Op := [.push 2 (kb + 12060), .sub]

/-- One block of the chain: acc |= 1 << byte k of w. -/
def blkOps (k : Nat) : List Op := [.dup 8, .dup 3, .push 1 k, .other 0x1a, .shl, .or]

def chainAll : List Op := (List.range 31).flatMap (fun k => .other 0x5b :: blkOps (k + 1))

def subT (kb : Nat) : List Op := [.push 1 32, .dup 4, .other 0x10, .push 2 (kb + 12126)]

def bigA (kb : Nat) : List Op :=
  [.dup 9, .swap 3, .swap 1, .swap 2, .dup 6, .push 2 (kb + 12088), .push 1 248, .push 0 0, .dup 7,
   .push 2 (kb + 11780)]

def bigB (kb : Nat) : List Op :=
  [.pop, .swap 1, .pop, .or, .swap 2, .push 1 30, .swap 1, .sub, .swap 1, .push 1 30, .swap 1, .sub, .dup 6,
   .push 2 (kb + 12117), .dup 3, .push 1 3, .shl, .push 0 0, .dup 6, .push 2 (kb + 11780)]

def bigC : List Op := [.pop, .swap 3, .pop, .pop, .pop, .or, .swap 2]

def smallA (kb : Nat) : List Op := [.swap 2, .push 1 3, .shl, .swap 2, .push 2 (kb + 11780)]

/-- The decoder in address order, from 11305. -/
def pieces (kb : Nat) : List (List Op) :=
  [[.other 0x5b], headOps kb, [.other 0x57], splitOps kb, [.other 0x57], fastPre kb] ++
  (List.range 6).flatMap (fun i => [fastA kb i, [.other 0x57], fastB, [.other 0x56], [.other 0x5b], storeOps]) ++
  [endOps, [.ret], [.other 0x5b], slowPre kb] ++
  (List.range 6).flatMap (fun i => [slowA kb i, [.other 0x56], [.other 0x5b], storeOps]) ++
  [endOps, [.ret], [.other 0x5b], chunkA kb, [.other 0x57], chunkB kb, [.other 0x56], chainAll,
   [.other 0x5b], [.swap 2], [.other 0x56],
   [.other 0x5b], subT kb, [.other 0x57], bigA kb, [.other 0x56], [.other 0x5b], bigB kb, [.other 0x56],
   [.other 0x5b], bigC, [.other 0x56], [.other 0x5b], smallA kb, [.other 0x56],
   [.other 0x5b], rejectOps, [.ret]]

/-- The bytes of a list of instructions. -/
def asmN (P : List Op) : List Nat := (assemble P).map UInt8.toNat

set_option maxRecDepth 1000000 in
/-- The instructions assemble to the bytes of the decoder in both runtimes. -/
theorem hint_code : eqNL (asmN (pieces 1037).flatten) hintBX = true ∧ eqNL (asmN (pieces 40162).flatten) hintBG = true ∧
    hintBX.length = 840 ∧ hintBG.length = 840 := by decide +kernel

/-! Lengths and lookup. -/

/-- Length of the encoding of an instruction. It does not depend on the value pushed. -/
def olen : Op → Nat
  | .push w _ => 1 + w
  | _ => 1

def alen : List Op → Nat
  | [] => 0
  | op :: t => olen op + alen t

theorem enc_len (op : Op) : (enc op).length = olen op := by
  cases op <;> simp [enc, olen, be_length, Nat.add_comm]

theorem asmN_cons (op : Op) (t : List Op) : asmN (op :: t) = (enc op).map UInt8.toNat ++ asmN t := by
  simp [asmN, assemble]

theorem asmN_len (P : List Op) : (asmN P).length = alen P := by
  induction P with
  | nil => rfl
  | cons op t ih => rw [asmN_cons, List.length_append, List.length_map, enc_len, ih]; rfl

theorem asmN_append (A B : List Op) : asmN (A ++ B) = asmN A ++ asmN B := by
  simp [asmN, assemble]

/-- The piece that starts at the address x, in a list of pieces that starts at a. -/
def pieceFrom : Nat → List (List Op) → Nat → Option (List Op)
  | _, [], _ => none
  | a, p :: ps, x => if x = a then some p else if a + alen p ≤ x then pieceFrom (a + alen p) ps x else none

theorem piece_code (code : Nat → Nat) (base : Nat) : ∀ (ps : List (List Op)) (a x : Nat) (P : List Op),
    pieceFrom a ps x = some P → CodeAt code (base + a) (asmN ps.flatten) → CodeAt code (base + x) (asmN P)
  | [], _, _, _, h, _ => by simp [pieceFrom] at h
  | p :: ps, a, x, P, h, hc => by
    rw [List.flatten_cons, asmN_append] at hc
    unfold pieceFrom at h
    by_cases e : x = a
    · rw [if_pos e] at h
      cases h
      subst e
      exact codeAt_left _ _ _ _ hc
    · rw [if_neg e] at h
      by_cases e2 : a + alen p ≤ x
      · rw [if_pos e2] at h
        have hr := codeAt_right _ _ _ _ hc
        rw [asmN_len, Nat.add_assoc] at hr
        exact piece_code code base ps (a + alen p) x P h hr
      · rw [if_neg e2] at h; cases h

/-- The lengths of the pieces. They do not depend on kb. -/
def lens : List Nat :=
  [1, 62, 1, 12, 1, 11, 36, 1, 2, 1, 1, 3, 36, 1, 2, 1, 1, 3, 36, 1, 2, 1, 1, 3, 36, 1, 2, 1, 1, 3, 36, 1, 2, 1, 1, 3, 36,
   1, 2, 1, 1, 3, 2, 1, 1, 8, 13, 1, 1, 3, 13, 1, 1, 3, 13, 1, 1, 3, 13, 1, 1, 3, 13, 1, 1, 3, 13, 1, 1, 3, 2, 1, 1, 25,
   1, 4, 1, 248, 1, 1, 1, 1, 7, 1, 15, 1, 1, 27, 1, 1, 7, 1, 1, 8, 1, 1, 7, 1]

def suml : List Nat → Nat
  | [] => 0
  | x :: t => x + suml t

theorem alen_suml (P : List Op) : alen P = suml (P.map olen) := by
  induction P with
  | nil => rfl
  | cons op t ih => show olen op + alen t = olen op + suml (t.map olen); rw [ih]

/-- The lengths of the instructions of every piece. -/
def shapes : List (List Nat) :=
  [[1],
   [2, 2, 1, 2, 1, 1, 2, 1, 1, 1, 1, 2, 1, 1, 1, 1, 7, 1, 2, 1, 1, 1, 1, 2, 1, 2, 1, 1, 1, 1, 3, 1, 1, 1, 1, 1, 1, 2, 1, 1, 1, 1, 3],
   [1], [1, 7, 1, 3], [1], [2, 1, 3, 2, 1, 1, 1],
   [3, 1, 2, 1, 1, 1, 1, 2, 1, 1, 1, 2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 3, 1, 1, 3], [1], [1, 1], [1], [1],
   [1, 1, 1], [3, 1, 2, 1, 1, 1, 1, 2, 1, 1, 1, 2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 3, 1, 1, 3], [1], [1, 1], [1],
   [1], [1, 1, 1], [3, 1, 2, 1, 1, 1, 1, 2, 1, 1, 1, 2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 3, 1, 1, 3], [1], [1, 1],
   [1], [1], [1, 1, 1], [3, 1, 2, 1, 1, 1, 1, 2, 1, 1, 1, 2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 3, 1, 1, 3], [1],
   [1, 1], [1], [1], [1, 1, 1], [3, 1, 2, 1, 1, 1, 1, 2, 1, 1, 1, 2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 3, 1, 1, 3],
   [1], [1, 1], [1], [1], [1, 1, 1],
   [3, 1, 2, 1, 1, 1, 1, 2, 1, 1, 1, 2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 3, 1, 1, 3], [1], [1, 1], [1], [1],
   [1, 1, 1], [1, 1], [1], [1], [3, 2, 1, 1, 1], [3, 1, 2, 1, 1, 1, 2, 1, 1], [1], [1], [1, 1, 1],
   [3, 1, 2, 1, 1, 1, 2, 1, 1], [1], [1], [1, 1, 1], [3, 1, 2, 1, 1, 1, 2, 1, 1], [1], [1], [1, 1, 1],
   [3, 1, 2, 1, 1, 1, 2, 1, 1], [1], [1], [1, 1, 1], [3, 1, 2, 1, 1, 1, 2, 1, 1], [1], [1], [1, 1, 1],
   [3, 1, 2, 1, 1, 1, 2, 1, 1], [1], [1], [1, 1, 1], [1, 1], [1], [1],
   [1, 1, 1, 1, 2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 3, 1, 1, 3], [1], [3, 1], [1],
   [1, 1, 1, 2, 1, 1, 1, 1, 1, 1, 2, 1, 1, 1, 1, 1, 1, 2, 1, 1, 1, 1, 1, 1, 2, 1, 1, 1, 1, 1, 1, 2, 1, 1, 1, 1, 1, 1, 2, 1, 1, 1, 1, 1, 1, 2, 1, 1, 1, 1, 1, 1, 2, 1, 1, 1, 1, 1, 1, 2, 1, 1, 1, 1, 1, 1, 2, 1, 1, 1, 1, 1, 1, 2, 1, 1, 1, 1, 1, 1, 2, 1, 1, 1, 1, 1, 1, 2, 1, 1, 1, 1, 1, 1, 2, 1, 1, 1, 1, 1, 1, 2, 1, 1, 1, 1, 1, 1, 2, 1, 1, 1, 1, 1, 1, 2, 1, 1, 1, 1, 1, 1, 2, 1, 1, 1, 1, 1, 1, 2, 1, 1, 1, 1, 1, 1, 2, 1, 1, 1, 1, 1, 1, 2, 1, 1, 1, 1, 1, 1, 2, 1, 1, 1, 1, 1, 1, 2, 1, 1, 1, 1, 1, 1, 2, 1, 1, 1, 1, 1, 1, 2, 1, 1, 1, 1, 1, 1, 2, 1, 1, 1, 1, 1, 1, 2, 1, 1, 1, 1, 1, 1, 2, 1, 1, 1, 1, 1, 1, 2, 1, 1, 1, 1, 1, 1, 2, 1, 1, 1, 1, 1, 1, 2, 1, 1, 1],
   [1], [1], [1], [1], [2, 1, 1, 3], [1], [1, 1, 1, 1, 1, 3, 2, 1, 1, 3], [1], [1],
   [1, 1, 1, 1, 1, 2, 1, 1, 1, 2, 1, 1, 1, 3, 1, 2, 1, 1, 1, 3], [1], [1], [1, 1, 1, 1, 1, 1, 1], [1], [1],
   [1, 2, 1, 1, 3], [1], [1], [2, 1, 1, 2, 1], [1]]

set_option maxRecDepth 100000 in
set_option maxHeartbeats 4000000 in
theorem shapes_eq (kb : Nat) : (pieces kb).map (fun p => p.map olen) = shapes := rfl

theorem lens_val : shapes.map suml = lens := by decide +kernel

theorem lens_eq (kb : Nat) : (pieces kb).map alen = lens := by
  rw [← lens_val, ← shapes_eq kb, List.map_map]
  apply List.map_congr_left
  intro p _
  exact alen_suml p

/-- Index of the piece that starts at x, from its length alone. -/
def idxFrom : Nat → List Nat → Nat → Nat → Option Nat
  | _, [], _, _ => none
  | a, l :: ls, x, i => if x = a then some i else if a + l ≤ x then idxFrom (a + l) ls x (i + 1) else none

theorem pieceFrom_idx : ∀ (ps : List (List Op)) (a x i j : Nat),
    idxFrom a (ps.map alen) x i = some j → pieceFrom a ps x = ps[j - i]? ∧ i ≤ j
  | [], _, _, _, _, h => by simp [idxFrom] at h
  | p :: ps, a, x, i, j, h => by
    rw [List.map_cons] at h
    unfold idxFrom at h
    unfold pieceFrom
    by_cases e : x = a
    · rw [if_pos e] at h
      rw [if_pos e]
      cases h
      rw [Nat.sub_self]
      exact ⟨rfl, Nat.le_refl _⟩
    · rw [if_neg e] at h
      rw [if_neg e]
      by_cases e2 : a + alen p ≤ x
      · rw [if_pos e2] at h
        rw [if_pos e2]
        obtain ⟨h1, h2⟩ := pieceFrom_idx ps (a + alen p) x (i + 1) j h
        rw [h1, show j - i = (j - (i + 1)) + 1 by omega]
        exact ⟨rfl, by omega⟩
      · rw [if_neg e2] at h; cases h

/-- Index of the piece at the address x of the kernel. -/
def jOf (x : Nat) : Nat := (idxFrom 11305 lens x 0).getD 0

/-- The piece P starts at the address x of the kernel. -/
def At (kb x : Nat) (P : List Op) : Prop :=
  (idxFrom 11305 lens x 0).isSome = true ∧ (pieces kb)[jOf x]? = some P

theorem lookup (kb x : Nat) (P : List Op) (h : At kb x P) : pieceFrom 11305 (pieces kb) x = some P := by
  obtain ⟨h1, hP⟩ := h
  obtain ⟨j, hj⟩ := Option.isSome_iff_exists.mp h1
  have e := (pieceFrom_idx (pieces kb) 11305 x 0 j (by rw [lens_eq]; exact hj)).1
  rw [Nat.sub_zero] at e
  rw [e]
  have : jOf x = j := by unfold jOf; rw [hj]; rfl
  rw [← this]
  exact hP

theorem lookup_len (kb x : Nat) (P : List Op) (h : At kb x P) : alen P = lens.getD (jOf x) 0 := by
  have e := congrArg (fun l => l[jOf x]?) (lens_eq kb)
  simp only [List.getElem?_map, h.2, Option.map_some] at e
  rw [List.getD_eq_getElem?_getD, ← e]
  rfl

/-! Instructions of straight-line segments: the two-byte pushes carry addresses that depend on kb. -/

def okB : Op → Bool
  | .push 2 _ => true
  | op => seg3OK [op]

/-- The values of the two-byte pushes. -/
def p2 (P : List Op) : List Nat := P.filterMap fun op => match op with | .push 2 v => some v | _ => none

theorem plainP (P : List Op) (L : List Nat) (hL : p2 P = L) (hok : P.all okB = true) (hlt : ∀ v ∈ L, v < 65536) :
    ∀ op ∈ P, Plain3 op := by
  intro op hop
  have h := List.all_eq_true.mp hok op hop
  unfold okB at h
  split at h
  · rename_i v
    refine Or.inl ⟨⟨by decide, ?_⟩, rfl⟩
    exact hlt v (hL ▸ List.mem_filterMap.mpr ⟨_, hop, rfl⟩)
  · exact seg3OK_sound [op] h op (List.mem_singleton.mpr rfl)

/-! The code of the decoder in a frame. -/

/-- The jump destinations of the decoder. -/
def hintDests : List Nat :=
  [11305, 11660, 11780, 12063, 12088, 12117, 12126, 12136] ++ (List.range 6).map (fun i => 11433 + 44 * i) ++
  (List.range 6).map (fun i => 11683 + 18 * i) ++ (List.range 32).map (fun n => 12060 - 8 * n)

theorem chain_dests : ∀ n, n ≤ 31 → (12060 - 8 * n) ∈ hintDests := by decide

theorem fast_dests : ∀ i, i < 6 → (11433 + 44 * i) ∈ hintDests := by decide

theorem slow_dests : ∀ i, i < 6 → (11683 + 18 * i) ∈ hintDests := by decide

/-- The destinations assumed below are JUMPDESTs of both runtimes (`hintJD`, from the artifacts). -/
theorem dests_valid : ∀ p : Nat, p ∈ hintDests → p ∈ hintJD := by decide

/-- The bytes of the decoder at kb + 11305 and its jump destinations. -/
structure HintCode (E : Env3) (kb : Nat) : Prop where
  code : CodeAt E.toEnv.code (kb + 11305) (asmN (pieces kb).flatten)
  dest : ∀ p, p ∈ hintDests → E.toEnv.jd (kb + p) = true

theorem seg (E : Env3) (kb : Nat) (H : HintCode E kb) (x : Nat) (P : List Op) (hp : At kb x P)
    (hP : ∀ op ∈ P, Plain3 op) (n : Nat) (hn : lens.getD (jOf x) 0 = n)
    (st : List Nat) (mem : Nat → Nat) (rds m : Nat) (st' : List Nat) (mem' : Nat → Nat) (m' : Nat)
    (h : run1 E P (.running ⟨st, mem⟩, m) = (.running ⟨st', mem'⟩, m')) :
    Reach3 E (.run ⟨kb + x, st, mem, rds⟩, m) (.run ⟨kb + (x + n), st', mem', rds⟩, m') := by
  have hc := piece_code E.toEnv.code kb (pieces kb) 11305 x P (lookup kb x P hp) H.code
  have r := reach3_seg E P hP (kb + x) st mem rds m st' mem' m' hc h
  have l : (assemble P).length = n := by
    rw [← hn, ← lookup_len kb x P hp, ← asmN_len]; simp [asmN]
  rw [l, Nat.add_assoc] at r
  exact r

theorem byte_at (E : Env3) (kb : Nat) (H : HintCode E kb) (x : Nat) (op : Op) (b : Nat) (hp : At kb x [op])
    (hb : asmN [op] = [b]) : E.toEnv.code (kb + x) = b := by
  have hc := piece_code E.toEnv.code kb (pieces kb) 11305 x [op] (lookup kb x [op] hp) H.code
  rw [hb] at hc
  exact Q.codeAt_head _ _ _ _ hc

/-! Runs of the pieces. -/

/-- The value tested for a word w, the constant K and the shift s. -/
def gE (K w s : Nat) : Nat := wshl (wsub 256 s) (wand K (wxor (wxor (wadd K (wsub (wshr 8 w) w)) (wshr 8 w)) w))

theorem gE_kh (w s : Nat) : gE KH w s = G w s := rfl

/-- The constant computed by PUSH1 0xff, CALLDATASIZE, NOT, DIV. -/
def kOf (E : Env3) : Nat := if 255 = 0 then 0 else (2^256 - 1 - E.cdsize) / 255

theorem kOf_eq (E : Env3) (h : E.cdsize = 93) : kOf E = KH := by
  unfold kOf; rw [h]; rfl

theorem chk_run (E : Env3) (kb s acc w r K a5 a6 a7 : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E (chkOps kb) (.running ⟨s :: acc :: w :: r :: K :: a5 :: a6 :: a7 :: T, mem⟩, m) =
      (.running ⟨(kb + 12136) :: gE K w s :: s :: acc :: w :: r :: K :: a5 :: a6 :: a7 :: T, mem⟩, m) := rfl

theorem head_run (E : Env3) (kb : Nat) (S : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E (headOps kb) (.running ⟨S, mem⟩, m) =
      (.running ⟨(kb + 12136) :: F3 E.toEnv.cd :: Dw (Cw E.toEnv.cd) :: Cw E.toEnv.cd :: 1 :: S, mem⟩, m) := rfl

theorem split_run (E : Env3) (kb D : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E (splitOps kb) (.running ⟨D :: T, mem⟩, m) =
      (.running ⟨(kb + 11660) :: wand 0x202020202020 D :: D :: T, mem⟩, m) := rfl

theorem fastPre_run (E : Env3) (kb D : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E (fastPre kb) (.running ⟨D :: T, mem⟩, m) =
      (.running ⟨kOf E :: (kb + 12060) :: wshl 3 D :: T, mem⟩, m) := rfl

theorem fastA_run (E : Env3) (kb i K ce D8 C one : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E (fastA kb i) (.running ⟨K :: ce :: D8 :: C :: one :: T, mem⟩, m) =
      (.running ⟨(kb + 12136) :: gE K (cdword E.toEnv.cd (bt (26 + i) C)) (bt (26 + i) D8) :: bt (26 + i) D8 :: 0 ::
        cdword E.toEnv.cd (bt (26 + i) C) :: (kb + 11433 + 44 * i) :: K :: ce :: D8 :: C :: one :: T, mem⟩, m) := rfl

theorem fastB_run (E : Env3) (s acc w r K ce : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E fastB (.running ⟨s :: acc :: w :: r :: K :: ce :: T, mem⟩, m) =
      (.running ⟨wsub ce s :: acc :: w :: r :: K :: ce :: T, mem⟩, m) := rfl

theorem store_run (E : Env3) (x acc : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E storeOps (.running ⟨x :: acc :: T, mem⟩, m) = (.running ⟨T, mstore mem m acc⟩, grow m m 32) := rfl

theorem end_run (E : Env3) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E endOps (.running ⟨T, mem⟩, m) = (.running ⟨0 :: m :: T, mem⟩, m) := rfl

theorem slowPre_run (E : Env3) (kb D : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E (slowPre kb) (.running ⟨D :: T, mem⟩, m) = (.running ⟨kOf E :: (kb + 12063) :: D :: T, mem⟩, m) := rfl

theorem slowA_run (E : Env3) (kb i K sb D C one : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E (slowA kb i) (.running ⟨K :: sb :: D :: C :: one :: T, mem⟩, m) =
      (.running ⟨sb :: bt (26 + i) C :: 0 :: bt (26 + i) D :: (kb + 11683 + 18 * i) :: K :: sb :: D :: C :: one :: T,
        mem⟩, m) := rfl

theorem subT_run (E : Env3) (kb c z d : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E (subT kb) (.running ⟨c :: z :: d :: T, mem⟩, m) =
      (.running ⟨(kb + 12126) :: (if d < 32 then 1 else 0) :: c :: z :: d :: T, mem⟩, m) := rfl

theorem smallA_run (E : Env3) (kb c z d : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E (smallA kb) (.running ⟨c :: z :: d :: T, mem⟩, m) =
      (.running ⟨(kb + 11780) :: c :: z :: wshl 3 d :: T, mem⟩, m) := rfl

theorem chunkA_run (E : Env3) (kb off acc s r K a5 a6 a7 : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E (chunkA kb) (.running ⟨off :: acc :: s :: r :: K :: a5 :: a6 :: a7 :: T, mem⟩, m) =
      (.running ⟨(kb + 12136) :: gE K (cdword E.toEnv.cd off) s :: s :: acc :: cdword E.toEnv.cd off :: r :: K :: a5 ::
        a6 :: a7 :: T, mem⟩, m) := rfl

theorem chunkB_run (E : Env3) (kb s : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E (chunkB kb) (.running ⟨s :: T, mem⟩, m) = (.running ⟨wsub (kb + 12060) s :: T, mem⟩, m) := rfl

theorem bigA_run (E : Env3) (kb c z d R K sb D C one : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E (bigA kb) (.running ⟨c :: z :: d :: R :: K :: sb :: D :: C :: one :: T, mem⟩, m) =
      (.running ⟨(kb + 11780) :: c :: 0 :: 248 :: (kb + 12088) :: K :: z :: d :: c :: one :: R :: K :: sb :: D :: C ::
        one :: T, mem⟩, m) := rfl

theorem bigB_run (E : Env3) (kb w1 a1 K z d c one R : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E (bigB kb) (.running ⟨w1 :: a1 :: K :: z :: d :: c :: one :: R :: K :: T, mem⟩, m) =
      (.running ⟨(kb + 11780) :: wsub c 30 :: 0 :: wshl 3 (wsub d 30) :: (kb + 12117) :: K :: wsub d 30 :: wsub c 30 ::
        wor a1 z :: one :: R :: K :: T, mem⟩, m) := rfl

theorem bigC_run (E : Env3) (w2 a2 K d30 c30 a1 one R : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E bigC (.running ⟨w2 :: a2 :: K :: d30 :: c30 :: a1 :: one :: R :: T, mem⟩, m) =
      (.running ⟨R :: one :: wor a2 a1 :: T, mem⟩, m) := rfl

theorem swap2_run (E : Env3) (a b c : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E [.swap 2] (.running ⟨a :: b :: c :: T, mem⟩, m) = (.running ⟨c :: b :: a :: T, mem⟩, m) := rfl

theorem rej_run (E : Env3) (S : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E rejectOps (.running ⟨S, mem⟩, m) = (.running ⟨0 :: 32 :: S, mstore mem 0 1⟩, grow m 0 32) := rfl

theorem blk_run (E : Env3) (k acc w r K a5 a6 a7 one : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E (blkOps k) (.running ⟨acc :: w :: r :: K :: a5 :: a6 :: a7 :: one :: T, mem⟩, m) =
      (.running ⟨wor (wshl (bt k w) one) acc :: w :: r :: K :: a5 :: a6 :: a7 :: one :: T, mem⟩, m) := rfl

theorem grow32 (m : Nat) (h : m % 32 = 0) : grow m m 32 = m + 32 := by
  unfold grow ceil32
  rw [if_neg (by decide), Nat.max_def]
  split <;> omega

/-! The chain of one-hot ORs. -/

/-- The 31 blocks of the chain, eight bytes each. -/
def chainB : List Nat := asmN chainAll

theorem chainB_len : chainB.length = 248 := by decide +kernel

set_option maxRecDepth 100000 in
theorem chain_blk : ∀ k, k < 31 → ∀ i, i < 8 →
    chainB.getD (8 * k + i) 0 = (0x5b :: asmN (blkOps (k + 1))).getD i 0 := by decide +kernel

theorem blk_plain (k : Nat) (hk : k < 256) : ∀ op ∈ blkOps k, Plain3 op := by
  intro op hop
  simp only [blkOps, List.mem_cons, List.mem_nil_iff, or_false] at hop
  rcases hop with rfl | rfl | rfl | rfl | rfl | rfl
  · exact Or.inl ⟨⟨by decide, by decide⟩, rfl⟩
  · exact Or.inl ⟨⟨by decide, by decide⟩, rfl⟩
  · exact Or.inl ⟨⟨by decide, by rw [Nat.pow_one]; exact hk⟩, rfl⟩
  · exact Or.inr ⟨0x1a, rfl, by decide⟩
  · exact Or.inl ⟨trivial, rfl⟩
  · exact Or.inl ⟨trivial, rfl⟩

/-- Entered 8n bytes before its end, the chain ORs the one-hot words of the last n bytes of w. -/
theorem chain_run (E : Env3) (cb : Nat) (hB : CodeAt E.toEnv.code cb chainB) (w r K a5 a6 a7 : Nat) (T : List Nat)
    (mem : Nat → Nat) (rds m : Nat) : ∀ (n acc : Nat), n ≤ 31 →
    Reach3 E (.run ⟨cb + (248 - 8 * n), acc :: w :: r :: K :: a5 :: a6 :: a7 :: 1 :: T, mem, rds⟩, m)
      (.run ⟨cb + 248, chainAcc w acc n :: w :: r :: K :: a5 :: a6 :: a7 :: 1 :: T, mem, rds⟩, m) := by
  intro n
  induction n with
  | zero => intro acc _; exact reach3_refl _ _
  | succ n ih =>
    intro acc hn
    have ho : 248 - 8 * (n + 1) = 8 * (30 - n) := by omega
    have hj : E.toEnv.code (cb + 8 * (30 - n)) = 0x5b := by
      have h1 := hB (8 * (30 - n)) (by rw [chainB_len]; omega)
      have h2 := chain_blk (30 - n) (by omega) 0 (by decide)
      rw [Nat.add_zero] at h2
      rw [h1, h2]; rfl
    have hc : CodeAt E.toEnv.code (cb + 8 * (30 - n) + 1) ((assemble (blkOps (30 - n + 1))).map UInt8.toNat) := by
      intro i hi
      have hi7 : i < 7 := hi
      have h1 := hB (8 * (30 - n) + (i + 1)) (by rw [chainB_len]; omega)
      have h2 := chain_blk (30 - n) (by omega) (i + 1) (by omega)
      rw [show cb + 8 * (30 - n) + 1 + i = cb + (8 * (30 - n) + (i + 1)) by omega, h1, h2]
      rfl
    rw [ho]
    have s1 := reach3_step (st3_jumpdest E (cb + 8 * (30 - n))
      (acc :: w :: r :: K :: a5 :: a6 :: a7 :: 1 :: T) mem rds m hj)
    have s2 := reach3_seg E (blkOps (30 - n + 1)) (blk_plain _ (by omega)) (cb + 8 * (30 - n) + 1) _ mem rds m _ _ m hc
      (blk_run E _ acc w r K a5 a6 a7 1 T mem m)
    have l : (assemble (blkOps (30 - n + 1))).length = 7 := rfl
    rw [l, show cb + 8 * (30 - n) + 1 + 7 = cb + (248 - 8 * n) by omega, show 30 - n + 1 = 31 - n by omega] at s2
    exact reach3_trans s1 (reach3_trans s2 (ih _ (by omega)))

theorem p_chain (kb : Nat) : At kb 11812 chainAll := ⟨by decide +kernel, rfl⟩
theorem p_cend (kb : Nat) : At kb 12060 [.other 0x5b] ∧ At kb 12061 [.swap 2] ∧ At kb 12062 [.other 0x56] :=
  ⟨⟨by decide +kernel, rfl⟩, ⟨by decide +kernel, rfl⟩, ⟨by decide +kernel, rfl⟩⟩

theorem wsub_ce (kb n : Nat) (hkb : kb + 12145 < 65536) (hn : n ≤ 31) :
    wsub (kb + 12060) (8 * n) = kb + (12060 - 8 * n) := by
  show (kb + 12060 + (2^256 - (8 * n) % 2^256)) % 2^256 = _
  omega

/-- From the jump into the chain to the return address r. -/
theorem into_chain (E : Env3) (kb : Nat) (H : HintCode E kb) (hkb : kb + 12145 < 65536) (pj : Nat)
    (hj : E.toEnv.code (kb + pj) = 0x56) (n acc w r K a5 a6 a7 : Nat) (T : List Nat) (mem : Nat → Nat) (rds m : Nat)
    (hn : n ≤ 31) (hr : E.toEnv.jd r = true) :
    Reach3 E (.run ⟨kb + pj, wsub (kb + 12060) (8 * n) :: acc :: w :: r :: K :: a5 :: a6 :: a7 :: 1 :: T, mem, rds⟩, m)
      (.run ⟨r, w :: chainAcc w acc n :: K :: a5 :: a6 :: a7 :: 1 :: T, mem, rds⟩, m) := by
  rw [wsub_ce kb n hkb hn]
  have s1 := reach3_step (st3_jump E (kb + pj) (kb + (12060 - 8 * n)) (acc :: w :: r :: K :: a5 :: a6 :: a7 :: 1 :: T)
    mem rds m hj (H.dest _ (chain_dests n hn)))
  have hB : CodeAt E.toEnv.code (kb + 11812) chainB :=
    piece_code E.toEnv.code kb (pieces kb) 11305 11812 chainAll (lookup kb _ _ (p_chain kb)) H.code
  have s2 := chain_run E (kb + 11812) hB w r K a5 a6 a7 T mem rds m n acc hn
  rw [show kb + 11812 + (248 - 8 * n) = kb + (12060 - 8 * n) by omega, show kb + 11812 + 248 = kb + 12060 by omega] at s2
  obtain ⟨c1, c2, c3⟩ := p_cend kb
  have s3 := reach3_step (st3_jumpdest E (kb + 12060) (chainAcc w acc n :: w :: r :: K :: a5 :: a6 :: a7 :: 1 :: T)
    mem rds m (byte_at E kb H 12060 _ 0x5b c1 rfl))
  have s4 := seg E kb H 12061 [.swap 2] c2 (seg3OK_sound _ (by decide)) 1 rfl _ mem rds m _ _ m
    (swap2_run E (chainAcc w acc n) w r (K :: a5 :: a6 :: a7 :: 1 :: T) mem m)
  have s5 := reach3_step (st3_jump E (kb + 12062) r (w :: chainAcc w acc n :: K :: a5 :: a6 :: a7 :: 1 :: T)
    mem rds m (byte_at E kb H 12062 _ 0x56 c3 rfl) hr)
  exact reach3_trans s1 (reach3_trans s2 (reach3_trans s3 (reach3_trans s4 s5)))

theorem p_rej (kb : Nat) : At kb 12136 [.other 0x5b] ∧ At kb 12137 rejectOps ∧ At kb 12144 [.ret] :=
  ⟨⟨by decide +kernel, rfl⟩, ⟨by decide +kernel, rfl⟩, ⟨by decide +kernel, rfl⟩⟩

/-- The rejection: the 32-byte word 1. -/
theorem reject_ret (E : Env3) (kb : Nat) (H : HintCode E kb) (st : List Nat) (mem : Nat → Nat) (rds m : Nat) :
    ∃ m', Reach3 E (.run ⟨kb + 12136, st, mem, rds⟩, m) (.ret (wordBytes 1), m') := by
  obtain ⟨c1, c2, c3⟩ := p_rej kb
  have s1 := reach3_step (st3_jumpdest E (kb + 12136) st mem rds m (byte_at E kb H 12136 _ 0x5b c1 rfl))
  have s2 := seg E kb H 12137 rejectOps c2 (seg3OK_sound _ (by decide)) 7 rfl st mem rds m _ _ _ (rej_run E st mem m)
  have s3 := reach3_step (st3_return E (kb + 12144) 0 32 st (mstore mem 0 1) rds (grow m 0 32)
    (byte_at E kb H 12144 _ 0xf3 c3 rfl))
  rw [Dec.reject_bytes] at s3
  exact ⟨_, reach3_trans s1 (reach3_trans s2 s3)⟩

end MLDSA.KS.Hint

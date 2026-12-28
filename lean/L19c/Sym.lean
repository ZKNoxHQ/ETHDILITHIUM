/- SPDX-License-Identifier: MIT
   L19c: a symbolic machine for the creation frame `xstep` (Model.lean), generic in the init code, evaluated by
   the kernel. Port of L3's MLDSA/KS/Deploy/Sym.lean (terms `E`, valuation `Val`, `ev`, the 32-byte words of a
   term), with:
   * the init code as one big-endian number `K` of `L` bytes, followed by the 32 bytes of the constructor's
     argument (`gcode`);
   * memory below `T` bytes as one number `N` (L3: 0x8000 fixed), segments of terms above it or for bytes that
     are not numbers (`ov`);
   * BYTE and MSTORE8;
   * MCOPY and CODECOPY of number regions as one `putN`;
   * KECCAK256 of a number region and EXTCODEHASH of a created account by a table `kt` of (length, bytes, hash);
     EXTCODEHASH of the argument is `hx`; KECCAK256 of other bytes stops the machine;
   * CREATE: the k-th creation must carry the init code `cr[k]` (a number region) with value 0; it pushes the term
     `var k` (the address that the world gave) and counts the creations (`md`);
   * AND with 2^160 − 1 of an address term (argument, created account) is that term; x − x and x xor x are 0,
     x = x is 1;
   * JUMPI on a term looks up in `asm` whether the term is zero.
   Soundness (`SymSound.lean`): under a valuation that satisfies these facts, a run of the machine is a run of
   `xstep`. -/
import L19c.Model
import MLDSA.KS.Deploy.Sym
set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L19c
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3
open MLDSA.KS.Deploy (E Val ev sun ev_sun sbytes32 combine isAtom isLit litv covers getB segN putN nthB be32 ofBE
  binop unop isBin isUn swapOp codeOf)

/-- n bytes of a big-endian number. -/
def bytesOf (n v : Nat) : List Nat := (List.range n).map (nthB n v)

/-- The code of the creation frame: the init code (L bytes, the number K), then the 32 bytes of the argument h. -/
def gcode (L K h : Nat) (p : Nat) : Nat :=
  if p < L then getB L K p else if p < L + 32 then h / 256 ^ (L + 31 - p) % 256 else 0

/-- The data of a run. -/
structure GP where
  L : Nat
  K : Nat
  T : Nat
  jds : List Nat
  kt : List (Nat × Nat × Nat)
  hx : Nat
  cr : List (Nat × Nat)
  asm : List (E × Bool)

/-- The code created by the k-th CREATE: the init code without its 10-byte stub. -/
def crCode (q : Nat × Nat) : Nat × Nat := (q.1 - 10, q.2 % 2 ^ (8 * (q.1 - 10)))

/-- 2^160 − 1. -/
def mask160 : Nat := 2 ^ 160 - 1

/-- The address terms: the argument and the created accounts. -/
def isAddr : E → Bool
  | .arg => true
  | .var _ => true
  | _ => false

/-- Binary operations, simplified. -/
def xbin (o : Nat) (a b : E) : E :=
  match a, b with
  | .lit x, .lit y => .lit (binop o x y)
  | _, _ =>
    if o = 0x16 ∧ b = .lit mask160 ∧ isAddr a = true then a
    else if o = 0x16 ∧ a = .lit mask160 ∧ isAddr b = true then b
    else if (o = 3 ∨ o = 0x18) ∧ a = b then .lit 0
    else if o = 0x14 ∧ a = b then .lit 1
    else .bin o a b

def xstackOp (o : Nat) (st : List E) : Option (List E) :=
  if 0x80 ≤ o ∧ o ≤ 0x8f then
    match st[o - 0x80]? with
    | some v => some (v :: st)
    | none => none
  else if 0x90 ≤ o ∧ o ≤ 0x9f then
    swapOp (o - 0x90) st
  else if o = 0x50 then
    match st with
    | _ :: t => some t
    | [] => none
  else if o = 0x5b then some st
  else if isUn o then
    match st with
    | a :: t => some (sun o a :: t)
    | [] => none
  else if isBin o then
    match st with
    | a :: b :: t => some (xbin o a b :: t)
    | _ => none
  else none

/-! Symbolic memory (L3's, with the top T as a parameter). -/

/-- Byte x of the symbolic memory. -/
def sread1 (T N : Nat) (ov : List (Nat × List E)) (x : Nat) : E :=
  match ov.find? (covers x) with
  | some s => s.2.getD (x - s.1) (.lit 0)
  | none => if x < T then .lit (getB T N x) else .lit 0

/-- No segment meets [a, a + n). -/
def clear (ov : List (Nat × List E)) (a n : Nat) : Bool :=
  ov.all fun s => decide (s.1 + s.2.length ≤ a) || decide (a + n ≤ s.1)

def sreadL (T N : Nat) (ov : List (Nat × List E)) (a n : Nat) : List E :=
  if clear ov a n && decide (a + n ≤ T) then
    let v := segN T N a n
    (List.range n).map fun i => .lit (nthB n v i)
  else (List.range n).map fun i => sread1 T N ov (a + i)

def sload (T N : Nat) (ov : List (Nat × List E)) (a : Nat) : Option E :=
  if clear ov a 32 && decide (a + 32 ≤ T) then some (.lit (segN T N a 32)) else combine (sreadL T N ov a 32)

/-- Write bytes: into N when they are numbers below 256 and no segment meets them, else as a segment. -/
def swrite (T N : Nat) (ov : List (Nat × List E)) (a : Nat) (bs : List E) : Nat × List (Nat × List E) :=
  if bs.all (fun b => isLit b && decide (litv b < 256)) && clear ov a bs.length && decide (a + bs.length ≤ T) then
    (putN T N a bs.length (ofBE (bs.map litv)), ov)
  else (N, (a, bs) :: ov)

/-- MSTORE. -/
def sstore (T N : Nat) (ov : List (Nat × List E)) (a : Nat) (v : E) : Nat × List (Nat × List E) :=
  match v with
  | .lit n => if clear ov a 32 && decide (a + 32 ≤ T) then (putN T N a 32 (n % 2 ^ 256), ov) else swrite T N ov a (sbytes32 v)
  | _ => swrite T N ov a (sbytes32 v)

/-- The code as terms. -/
def scode (L K : Nat) (p : Nat) : E :=
  if p < L then .lit (getB L K p) else if p < L + 32 then .byte (p - L) .arg else .lit 0

/-! The machine. -/

structure GS where
  pc : Nat
  st : List E
  N : Nat
  ov : List (Nat × List E)
  md : Nat
deriving DecidableEq, Repr

inductive GR where
  | run (s : GS)
  | ret (out : List E) (md : Nat)
  | rev
  | fail
deriving DecidableEq, Repr

/-- Look up the hash of a region (length, bytes). -/
def ktLookup (kt : List (Nat × Nat × Nat)) (n v : Nat) : Option Nat :=
  (kt.find? fun q => q.1 == n && q.2.1 == v).map fun q => q.2.2

/-- EXTCODEHASH of a term. -/
def xhash (P : GP) (md : Nat) : E → Option Nat
  | .arg => some P.hx
  | .var k => if k < md then
      match P.cr[k]? with
      | some q => ktLookup P.kt (crCode q).1 (crCode q).2
      | none => none
    else none
  | _ => none

/-- BYTE. -/
def sbyte (i x : E) : Option E :=
  match i, x with
  | .lit i, .lit x => some (.lit (if i < 32 then x / 256 ^ (31 - i) % 256 else 0))
  | .lit i, x => if i < 32 then some (.byte i x) else some (.lit 0)
  | _, _ => none

/-- The low byte of a term. -/
def slow (v : E) : E :=
  match v with
  | .lit n => .lit (n % 256)
  | e => .byte 31 e

def sctl (P : GP) (S : GS) (o : Nat) : GR :=
  match o, S.st with
  | 0x51, .lit a :: t =>
    match sload P.T S.N S.ov a with
    | some v => .run ⟨S.pc + 1, v :: t, S.N, S.ov, S.md⟩
    | none => .fail
  | 0x52, .lit a :: v :: t =>
    let m := sstore P.T S.N S.ov a v
    .run ⟨S.pc + 1, t, m.1, m.2, S.md⟩
  | 0x5e, .lit d :: .lit a :: .lit n :: t =>
    if clear S.ov a n && clear S.ov d n && decide (a + n ≤ P.T) && decide (d + n ≤ P.T) then
      .run ⟨S.pc + 1, t, putN P.T S.N d n (segN P.T S.N a n), S.ov, S.md⟩
    else
      let m := swrite P.T S.N S.ov d (sreadL P.T S.N S.ov a n)
      .run ⟨S.pc + 1, t, m.1, m.2, S.md⟩
  | 0x39, .lit d :: .lit a :: .lit n :: t =>
    if decide (a + n ≤ P.L) && clear S.ov d n && decide (d + n ≤ P.T) then
      .run ⟨S.pc + 1, t, putN P.T S.N d n (segN P.L P.K a n), S.ov, S.md⟩
    else
      let m := swrite P.T S.N S.ov d ((List.range n).map fun i => scode P.L P.K (a + i))
      .run ⟨S.pc + 1, t, m.1, m.2, S.md⟩
  | 0x56, .lit d :: t => if P.jds.contains d then .run ⟨d, t, S.N, S.ov, S.md⟩ else .fail
  | 0x57, .lit d :: c :: t =>
    let cv := match c with
      | .lit x => some (decide (x ≠ 0))
      | e => P.asm.lookup e
    match cv with
    | some false => .run ⟨S.pc + 1, t, S.N, S.ov, S.md⟩
    | some true => if P.jds.contains d then .run ⟨d, t, S.N, S.ov, S.md⟩ else .fail
    | none => .fail
  | 0x30, t => .run ⟨S.pc + 1, .self :: t, S.N, S.ov, S.md⟩
  | 0x34, t => .run ⟨S.pc + 1, .value :: t, S.N, S.ov, S.md⟩
  | 0x38, t => .run ⟨S.pc + 1, .lit (P.L + 32) :: t, S.N, S.ov, S.md⟩
  | 0x3f, a :: t =>
    match xhash P S.md a with
    | some h => .run ⟨S.pc + 1, .lit h :: t, S.N, S.ov, S.md⟩
    | none => .fail
  | 0x20, .lit a :: .lit n :: t =>
    if clear S.ov a n && decide (a + n ≤ P.T) then
      match ktLookup P.kt n (segN P.T S.N a n) with
      | some h => .run ⟨S.pc + 1, .lit h :: t, S.N, S.ov, S.md⟩
      | none => .fail
    else .fail
  | 0xf0, .lit 0 :: .lit a :: .lit n :: t =>
    match P.cr[S.md]? with
    | some q =>
      if q.1 == n && clear S.ov a n && decide (a + n ≤ P.T) && segN P.T S.N a n == q.2 then
        .run ⟨S.pc + 1, .var S.md :: t, S.N, S.ov, S.md + 1⟩
      else .fail
    | none => .fail
  | 0x00, _ => .ret [] S.md
  | 0xf3, .lit a :: .lit n :: _ => .ret (sreadL P.T S.N S.ov a n) S.md
  | 0xfd, .lit _ :: .lit _ :: _ => .rev
  | _, _ => .fail

def sstep (P : GP) (S : GS) : GR :=
  if S.pc < P.L then
    let o := getB P.L P.K S.pc
    if o = 0x1a then
      match S.st with
      | i :: x :: t =>
        match sbyte i x with
        | some r => .run ⟨S.pc + 1, r :: t, S.N, S.ov, S.md⟩
        | none => .fail
      | _ => .fail
    else if o = 0x53 then
      match S.st with
      | .lit a :: v :: t =>
        let m := swrite P.T S.N S.ov a [slow v]
        .run ⟨S.pc + 1, t, m.1, m.2, S.md⟩
      | _ => .fail
    else if 0x5f ≤ o ∧ o ≤ 0x7f then
      if S.pc + 1 + (o - 0x5f) ≤ P.L then
        .run ⟨S.pc + 1 + (o - 0x5f), .lit (segN P.L P.K (S.pc + 1) (o - 0x5f)) :: S.st, S.N, S.ov, S.md⟩
      else .fail
    else match xstackOp o S.st with
      | some st => .run ⟨S.pc + 1, st, S.N, S.ov, S.md⟩
      | none => sctl P S o
  else .fail

def srun (P : GP) : Nat → GR → GR
  | 0, r => r
  | n + 1, .run S => srun P n (sstep P S)
  | _ + 1, r => r

end L19c

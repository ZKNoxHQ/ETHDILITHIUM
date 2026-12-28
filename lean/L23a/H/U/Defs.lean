/- SPDX-License-Identifier: MIT
   L23a port (tools/l23a_port.py) of MLDSA/KS/Helper/U/Defs.lean to the helper V20.
   L2d: the checks of the generic absorb loop of the helper (inputs of at least 136 bytes other than 800,
   832 and 1088 bytes).

   The legs of the loop read the calldata at an offset held in memory (word 288), which the symbolic
   executor cannot follow; the calldata instructions of the loop (CALLDATASIZE, CALLDATACOPY at the
   offset) are run by hand (U/Hand.lean), and the checks of this file start after them, on calldata-free
   code (context `C0`). The block copied to memory [80, 216) is then described by atoms of a virtual
   tape: byte i of the tape is byte `off + i` of the input for i < 136, and for the full blocks bytes 136
   to 167 of the tape are the new loop offset `off + 136` (the word stored at 288). The atoms are those
   of `ρL 1600 A tape 0` (T/Rel.lean); the memory template is computed by the symbolic CALLDATACOPY of
   L2b (`storeCD`) on the virtual tape.
   - `chkG0`: pc 0 to 254 (constants), then, after the dispatch (run by hand), pc 655 to 1000: block 0
     at offset 0 (concrete, calldata context `relCtx`), label 697 (CONTINUE), word 288 = 136.
   - `chkFull`: pc 729 (FULL) to 1000 from the template of a full block, label 697; the word at 288 is
     kept (`leS` on its atoms).
   - `chkTail r`: pc 12938 (SHORT, after CALLDATASIZE SUB: r on top of the stack) to 1000 with the
     padding of an input of r bytes, label 12715 (OUTPUT); for 1 ≤ r < 104 through the test
     `CALLDATASIZE MOD 136 < 56` at 13157 (run by hand), then from 13164 when r ≥ 56. -/
import L23a.H.U.LegOps3
import L23a.H.T.Chain2
import L23a.H.S.Fresh

set_option autoImplicit false

namespace MLDSA.KS.Helper.V
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4

/-- The stack between two permutations: the seven words of the lanes, the label L, the constants. -/
def stackK (L : Nat) : List Word := finW ++ constW L :: cvals.reverse.map constW

/-- Memory [0, 544) after the rounds, [288, 544) unknown. -/
def memIn : List Seg := memLo ++ [(2048, none)]

/-- Byte a + k of the virtual tape at byte k of a word: zero inside [lo, hi), else an atom of the window. -/
def relRunZ (o w lo hi base a k : Nat) : Seg :=
  if lo ≤ a + k ∧ a + k < hi then (8, c0) else relAtom o w base a k

def relWZ (o w lo hi base a : Nat) : Word := mergeS ((List.range 32).map (relRunZ o w lo hi base a))

/-- The words of a virtual tape whose bytes [lo, hi) are zero. -/
def relCtxZ (o w lo hi base : Nat) : SCtx := ⟨fun a => some (relWZ o w lo hi base a), none⟩

/-- The tape of the loop (248 bytes): the block (136 bytes, zero from byte lo on), the new offset (32 bytes),
    memory [216, 288) (72 bytes) and memory [72, 80) (8 bytes) as they are at the end of the rounds. -/
def ctxL (lo : Nat) : SCtx := relCtxZ 1600 248 lo 136 0

/-- The memory after CALLDATACOPY(80, off, 136) and MSTORE(288, off + 136), with memory [216, 288) and
    [72, 80) as atoms. -/
def memFull : Option (List Seg) :=
  (storeCD (ctxL 136) memIn 80 0 136).bind fun m => (storeCD (ctxL 136) m 288 136 32).bind fun m =>
    (storeCD (ctxL 136) m 216 168 72).bind fun m => storeCD (ctxL 136) m 72 240 8

/-- The memory after CALLDATACOPY(80, off, 136) on the last block of r bytes. -/
def memTail (r : Nat) : Option (List Seg) :=
  (storeCD (ctxL r) memIn 80 0 136).bind fun m =>
    (storeCD (ctxL r) m 216 168 72).bind fun m => storeCD (ctxL r) m 72 240 8

/-- The cells of the word at 288. -/
def ctrCells (M : List Seg) : List Seg := takeS 256 (dropS 2304 M)

def known (w : List Seg) : Bool := w.all fun (_, c) => c.isSome

def ctx0 : SCtx := relCtx 1600 136 none 0

/-- Leg 0: pc 0 to 254, then pc 655 to 1000. -/
def chkG0 : Bool :=
  match pRunS ctx0 sJds legG0a 0 ⟨[], memZ⟩ with
  | some (pc, s) => pc == 254 &&
    match pRunS ctx0 sJds legG0b 655 s with
    | some (pc', s') => pc' == 1000 && r0Check (σB false 1600 136 false) 697 s' &&
        leS 8192 s'.mem ((2304, none) :: constW 136)
    | none => false
  | none => false

/-- A full block: pc 729 to 1000. -/
def chkFull : Bool :=
  match memFull with
  | some M =>
    known (ctrCells M) && wlen (ctrCells M) == 256 && decide (2304 ≤ wlen M) &&
    match pRunS C0 sJds legFull 729 ⟨stackK 697, M⟩ with
    | some (pc, s) => pc == 1000 && r0Check (σB true 1600 136 false) 697 s &&
        leS 8192 s.mem ((2304, none) :: ctrCells M)
    | none => false
  | none => false

/-- The end of a tail leg at pc 13157: the test of the size mod 136 against 56, then 1000. -/
def tailEnd (r : Nat) (s : SState) : Bool :=
  match s.stack with
  | a :: b :: st => a.val? == some 136 && b.val? == some 56 &&
    if r < 56 then r0Check (σB true 1600 r true) OUTPUT ⟨st, s.mem⟩
    else match pRunS C0 sJds legTailB 13164 ⟨st, s.mem⟩ with
      | some (pc, s') => pc == 1000 && r0Check (σB true 1600 r true) OUTPUT s'
      | none => false
  | _ => false

/-- The last block, of r bytes: pc 12938 to 1000. -/
def chkTail (r : Nat) : Bool :=
  match memTail r with
  | some M =>
    match pRunS C0 sJds (legTail r) 12938 ⟨constW r :: stackK 697, M⟩ with
    | some (pc, s) =>
      if pc = 1000 then r0Check (σB true 1600 r true) OUTPUT s
      else pc == 13157 && tailEnd r s
    | none => false
  | none => false

end MLDSA.KS.Helper.V

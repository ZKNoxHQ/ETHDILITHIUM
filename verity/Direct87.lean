-- SPDX-License-Identifier: MIT
-- Copyright (C) 2026 - ZKNOX
import Std

/-! A direct Lean backend for the straight-line ML-DSA-44, -65 and -87 matrix contracts.
The inputs are the canonical NTT table and the Verity phase fragment.
All slots are numbered from the bottom. Only literals can be rematerialized.
-/
namespace DirectMatrix

inductive Op where
  | add | mul | sub | mod | mulmod | band | bor | xor | bnot | shl | shr
  | calldata | load | store | ret | pop | getByte
  deriving BEq, Repr, Inhabited

def Op.byte : Op → Nat
  | .add => 1 | .mul => 2 | .sub => 3 | .mod => 6 | .mulmod => 9
  | .band => 0x16 | .bor => 0x17 | .xor => 0x18 | .bnot => 0x19
  | .shl => 0x1b | .shr => 0x1c | .calldata => 0x35 | .load => 0x51
  | .pop => 0x50 | .getByte => 0x1a
  | .store => 0x52 | .ret => 0xf3

def Op.inputs : Op → Nat
  | .pop | .bnot | .calldata | .load => 1
  | .mulmod => 3
  | _ => 2

def Op.gas : Op → Nat
  | .pop => 2 | .ret => 0 | .mul | .mod => 5 | .mulmod => 8 | _ => 3

inductive Insn where
  | push (n : Nat) (minBytes : Nat := 0)
  | dup (depth : Nat)
  | swap (depth : Nat)
  | op (op : Op)
  deriving Repr

structure Image where
  code : ByteArray := ByteArray.empty
  height : Nat := 0
  peak : Nat := 0
  gas : Nat := 0
  ended : Bool := false
  deriving Inhabited

abbrev Gen := StateT Image (Except String)

def requireOK (ok : Bool) (why : String) : Gen Unit := do
  unless ok do throw s!"pc {(← get).code.size}: {why}"

def emit (insn : Insn) : Gen Unit := do
  let s ← get
  requireOK (!s.ended) "instruction after RETURN"
  let mut h := s.height
  let mut code := s.code
  let mut gas := 3
  let mut ended := false
  match insn with
  | .push x width =>
    let n := max width (if x == 0 then 0 else (x.log2 + 8) / 8)
    requireOK (n ≤ 32) "PUSH exceeds one word"
    code := code.push (0x5f+n).toUInt8
    for i in [0:n] do code := code.push (x >>> (8*(n-1-i))).toUInt8
    if n == 0 then gas := 2
    h := h+1
  | .dup d =>
    requireOK (d > 0 && d ≤ 16 && d ≤ h) s!"unreachable DUP{d} with {h} words"
    code := code.push (0x7f+d).toUInt8
    h := h+1
  | .swap d =>
    requireOK (d > 0 && d ≤ 16 && d < h) s!"unreachable SWAP{d} with {h} words"
    code := code.push (0x8f+d).toUInt8
  | .op op =>
    requireOK (op.inputs ≤ h) s!"stack underflow on {repr op}"
    h := h - op.inputs + (if op == .pop || op == .store || op == .ret then 0 else 1)
    code := code.push op.byte.toUInt8
    gas := op.gas
    ended := op == .ret
  requireOK (h ≤ 1024) "stack overflow"
  set (⟨code, h, max s.peak h, s.gas+gas, ended⟩ : Image)

def ops (xs : List Insn) : Gen Unit := xs.forM emit
def push (v : Nat) (width : Nat := 0) : Gen Unit := emit (.push v width)
def atSlot (slot : Nat) : Gen Unit := do
  emit (.dup ((← get).height - slot))

def bindWord (v : Nat) : Gen Nat := do
  let p := (← get).height
  push v
  return p

def storeAt (off : Nat) (width : Nat := 0) : Gen Unit :=
  ops [.push off width, .op .store]
def readAt (off : Nat) : Gen Unit := ops [.push off, .op .load]

def Q := 8380417
def lanes := 1 + 2^64 + 2^128 + 2^192
def mask := 0xffffffff * (1 + 2^64)
def paired := 1 + 2^128
def bias := Q * 2^26 * paired
def offset := Q * 2^23 * paired + 2^112
def k0 := 0x44e62f00000000000000000000000000011f13
def laneMask := (2^64-1) * paired

structure DotRegs where
  shift : Nat
  dbias : Nat
  k : Nat
  q : Nat
  keep : Nat
  off : Nat
  even : Nat

def setup : Gen DotRegs := do
  return ⟨← bindWord 128, ← bindWord bias, ← bindWord k0, ← bindWord Q,
          ← bindWord laneMask, ← bindWord offset, ← bindWord mask⟩

-- For a quartet, each of the two wide products retains lanes 0 and 2.
-- The 24-byte split loads intentionally overlap in the discarded bits.
def product (r : DotRegs) (cols n j odd width : Nat) : Gen Unit := do
  let addr := cols*3080 + j*1056 + 32*(n/2) + 32 - 16*(n%2) - 4*odd
  ops [.push addr, .op .calldata]
  atSlot r.even
  ops [.op .band, .push (j*3080 + n*48 + 24*odd) width, .op .calldata, .op .mul]

-- The lane permutation is self-inverse. The new schedule uses both
-- occurrences of the sum before computing the biased difference.
def lane (i : Nat) := 2*(i%2)+i/2

theorem restoreLane (i : Nat) (h : i < 4) : lane (lane i) = i := by
  unfold lane
  omega

theorem reassociate (x y lift : BitVec 256) :
    x - (y - lift) = x + lift - y := by
  simp only [BitVec.sub_eq_add_neg, BitVec.neg_add, BitVec.neg_neg]
  ac_rfl

#print axioms restoreLane
#print axioms reassociate

def quartet (words : Array Nat) (r : DotRegs) (cols n : Nat) : Gen Unit := do
  let width := if n ≥ 2 then 2 else 0
  let p := fun i => (words[96+3*(n/4)+i]! >>> (32*(n%4))) &&& (0xffffffff*paired)
  atSlot r.q
  for odd in [1,0] do
    product r cols n (cols-1) odd width
    atSlot r.off
    emit (.op .sub)
    for j in [0:cols-1] do
      product r cols n j odd width
      emit (.op .add)
    atSlot r.keep
    emit (.op .band)
  -- Keep q, o, e on the stack. Form the sum first, use it twice,
  -- then consume the original accumulators in the biased difference.
  -- Physical order 0,2,1,3 is undone in each level's hint and packing pass.
  atSlot r.q
  ops [.dup 3, .dup 3, .op .add]
  for i in [0,2,1,3] do
    if i == 1 then
      atSlot r.dbias
      ops [.op .add, .op .sub]
    if i < 2 then
      atSlot r.q
      emit (.dup 2)
    if i == 0 then atSlot r.k else push (p (i-1)) (if n ≥ 2 then 19 else 0)
    emit (.op .mul)
    if i%2 == 1 then
      atSlot r.shift
      emit (.op .shr)
    emit (.op .mod)
    storeAt (32*n+24-8*lane i) width

structure InverseRegs where
  lift16 : Nat
  maxWord : Nat
  lift6 : Nat
  lo : Nat
  hi : Nat
  scaled : Nat

def prepare (literalMasks : Bool := false) : Gen InverseRegs := do
  let lift16 ← bindWord (16*Q*lanes)
  let m ← bindWord (if literalMasks then 2^256-1 else 0)
  if !literalMasks then emit (.op .bnot)
  let lift6 ← bindWord (6*Q*lanes)
  let lo ← bindWord (0xffffffff*lanes)
  if literalMasks then push (2^256-1-0xffffffff*lanes)
  else ops [.dup 1, .op .bnot]
  push (Q <<< 192)
  return ⟨lift16,m,lift6,lo,lo+1,lo+2⟩

def recover (r : InverseRegs) : Gen Unit := do
  atSlot r.hi
  emit (.op .band)
  atSlot r.scaled
  emit (.op .mulmod)
  atSlot r.lo
  emit (.op .band)

def coeff (k : Nat) := ((k%Q)*2^64 + Q-1)/Q + 2048

-- The two sums of products use the same pair of differences.
def fused (r : InverseRegs) (a b c depth : Nat) : Gen Unit := do
  atSlot r.maxWord
  ops [.dup depth, .push (coeff (a*c)), .op .mul,
       .dup 3, .push (coeff ((Q-b)*c)), .op .mul, .op .add]
  recover r

-- At level 65, the last octet can recycle the three top dot registers,
-- the two lifts after their final use, and the original modulus. Its
-- local copy of the modulus remains available until the final recovery.
def retainedSlot (r : InverseRegs) : Nat → Option Nat
  | 1 => some (r.lift16-2)
  | 2 => some (r.lift16-3)
  | 3 => some r.lift16
  | 5 => some r.lift6
  | 6 => some (r.lift16-1)
  | 7 => some r.maxWord
  | _ => none

-- The first, second and fourth dot registers are no longer used.
-- Column 4 reads the oldest retained input first.
def penultimateSlot (r : InverseRegs) : Nat → Option Nat
  | 0 => some (r.lift16-6)
  | 2 => some (r.lift16-4)
  | 4 => some (r.lift16-7)
  | _ => none

def octet (words : Array Nat) (regs : InverseRegs) (block : Nat)
    (retain : Bool := false) : Gen Unit := do
  let base := 24 + block*256
  let writeResult := fun i => do
    let saved := if !retain then none else if block == 0 then retainedSlot regs i
                 else if block == 1 then penultimateSlot regs i else none
    if let some slot := saved then
      requireOK (regs.lift16 ≥ 7) "seven dot slots required"
      let depth := (← get).height - slot - 1
      ops [.swap depth, .op .pop]
    else storeAt (base+32*i)
  let tw := fun i => (words[80+2*block+(if i < 3 then 0 else 1)]! >>>
                        (64*(if i < 3 then i else i-3))) &&& (2^64-1)
  let root := fun i => tw i * Q / 2^64
  for i in [0:7] do requireOK (coeff (root i) == tw i) "noncanonical inverse root"
  let start := (← get).height
  let consume := retain && block == 0
  let (r,k) ← if consume then do
      -- Place the masks and modulus in the exact order needed by
      -- the final AND, MULMOD, AND. The root sits underneath them.
      atSlot regs.maxWord
      ops [.swap 1, .push (tw 0), .swap 4, .swap 3]
      pure ({regs with lo := start-2, maxWord := start-1, scaled := start, hi := start+1},start-3)
    else do
      if block == 0 then push (tw 0)
      atSlot regs.maxWord
      if block != 0 then push (tw 0)
      pure ({regs with maxWord := start + (if block == 0 then 1 else 0)},
            start + (if block == 0 then 0 else 1))
  for j in [0:4] do
    readAt (base+64*j)
    if j%2 == 0 then
      atSlot (if j == 0 then r.lift16 else r.lift6)
      emit (.op .add)
  -- Leave x3,y3 live and form s3 only once the odd pairs are stored.
  readAt (base+224)
  for i in [0,2] do
    for j in [0:2] do
      if j == 1 then atSlot r.maxWord
      if i+j == 3 then ops [.dup 5, .dup 7, .op .sub]
      else
        readAt (base+64*(i+j)+32)
        ops [.dup (6+j), .dup 2, .op .add, .swap (6+j), .op .sub]
    fused r (root (3+i)) (root (4+i)) (root (1+i/2)) 4
    ops [.swap 3, .push (tw (3+i)), .op .mul, .swap 1, .push (tw (4+i)), .op .mul, .op .add]
    recover r
  for i in [3,1] do
    if i == 3 then emit (.swap 3)
    atSlot r.maxWord
    -- Apply 6q only to the difference. Neither sum inherits the lift.
    atSlot r.lift6
    ops [.dup 4, .op .sub, .dup 3]
    emit (.op .sub)
    atSlot k
    emit (.op .mul)
    recover r
    writeResult (i+4)
    emit (.op .add)
    writeResult i
  emit (.op .add)
  atSlot r.maxWord
  ops [.dup 4, .dup 6, .op .sub, .dup 3, .dup 5, .op .sub]
  fused r (root 1) (root 2) (root 0) 3
  writeResult 6
  ops [.push (tw 2), .op .mul, .swap 1, .push (tw 1), .op .mul, .op .add]
  recover r
  writeResult 2
  ops [.op .add, .swap 2, .op .add]
  if block == 0 then
    -- Keep both results for the terminal column pass.
    ops [.dup 2, .dup 2, .op .sub, .swap 2, .op .add]
    if consume then ops [.swap 6, .op .mul, .op .band, .op .mulmod, .op .band]
    else
      ops [.swap 3, .op .mul]
      recover r
  else
    ops [.dup 1, .dup 3, .op .add]
    writeResult 0
    ops [.op .sub, .op .mul]
    recover r
    writeResult 4
  requireOK ((← get).height == (if consume then start-1 else start + (if block == 0 then 2 else 0))) "unbalanced octet"

def phaseBias := (2^64-2^33)*lanes
def scale0 := 0xff00000200801c07
def phaseZero := 0x86635e06a0d5185080859ea9cc040ba799a9a75b4ecc021507d6dc9200000000

theorem undoScale : phaseZero*scale0 % 2^256 = phaseBias := by decide
theorem offsetExact : offset = 0x3ff000800000000100000000000000003ff000800000 := by decide

-- The two live inputs plus all thirteen constants fit within DUP15.
def terminal (c anchor : Nat) : Gen Unit := do
  let addr := fun i => 24 + 32*c + 256*i
  let reg := fun i => atSlot (anchor+i)
  let a := 0x525c176120194411
  let b := 0x1ffbffbff7fe7fb0
  let cc := 0x7fa4b82ec240328
  let d := 0x3fffff7fdff90
  let e := 0x63421cc0abf17b07
  let f := 0x3ffbff7fe7fafef0
  let shared := 0x668cf871024fb1e8
  let diag := 0x200200400c02809
  if c == 0 then
    for v in [e,b,cc,d,f,a,phaseBias,0x16d1f44f6ff35e0,phaseZero,scale0,diag-1,diag,shared] do push v
  let depth := (← get).height
  if c == 0 || c == 4 then
    atSlot (anchor-2+c/4)
    readAt (addr 1)
    ops [.dup 1, .dup 3]
  else
    readAt (addr 1)
    readAt (addr 0)
    ops [.dup 2, .dup 2]
  ops [.op .sub, .swap 2, .op .add]
  for i in [3,5,4] do readAt (addr i)
  reg 6
  readAt (addr 6)
  readAt (addr 2)
  ops [.dup 6, .dup 2, .op .sub, .swap 6, .op .add]
  readAt (addr 7)
  -- Share R = (r0+r1)*shared + phaseBias across outputs 2 and 6.
  ops [.dup 6, .dup 6, .op .add, .dup 2, .dup 5, .op .add,
       .dup 4, .dup 11, .op .sub, .dup 2, .dup 4, .op .sub, .dup 1, .dup 3, .op .add]
  reg 12
  ops [.op .mul, .dup 9, .op .add, .swap 2]
  reg 11
  ops [.op .mul, .dup 3, .op .add]
  storeAt (addr 2)
  reg 10
  ops [.op .mul, .op .add]
  storeAt (addr 6)
  -- Only the all-positive sum needs compensation for the common lifts.
  ops [.op .add, .swap 3, .op .sub, .dup 9, .dup 2, .op .add,
       .swap 9, .op .sub, .swap 7, .op .add, .dup 2, .dup 2, .op .add]
  if c == 0 then push (phaseZero - 8*22*Q*lanes) else reg 8
  emit (.op .add)
  reg 9
  emit (.op .mul)
  storeAt (addr 0)
  emit (.op .sub)
  reg 7
  ops [.op .mul, .op .add]
  storeAt (addr 4)
  -- Odd outputs use U = a*(p0+p1)+bias and V = b*(b0-b1).
  ops [.op .sub, .dup 2, .dup 2, .op .add, .swap 2, .op .sub]
  reg 1
  ops [.dup 2, .dup 5, .op .sub, .op .mul, .dup 3, .dup 6, .op .add]
  reg 5
  emit (.op .mul)
  reg 6
  ops [.op .add, .swap 4]
  reg 3
  ops [.op .mul, .dup 2, .op .add, .swap 2]
  reg 4
  ops [.op .mul, .op .add, .swap 4]
  reg 2
  ops [.op .mul, .dup 4, .op .sub, .dup 1, .dup 3, .op .add]
  storeAt (addr 1)
  emit (.op .sub)
  storeAt (addr 7)
  reg 0
  ops [.op .mul, .op .add, .dup 1, .dup 3, .op .add]
  storeAt (addr 3)
  emit (.op .sub)
  storeAt (addr 5)
  requireOK ((← get).height == depth) "unbalanced column"

def hexDigits := "0123456789abcdef".toList.toArray

def hex (code : ByteArray) : String := Id.run do
  let mut result := ""
  for b in code do
    result := (result.push hexDigits[b.toNat/16]!).push hexDigits[b.toNat%16]!
  return result

def unhex (s : String) : Except String ByteArray := do
  let mut b := ByteArray.empty
  let mut hi := none
  for c in s.toList do
    let some v := hexDigits.idxOf? c.toLower | throw "bad hex digit"
    if let some h := hi then
      b := b.push (16*h+v).toUInt8
      hi := none
    else hi := some v
  unless hi.isNone do throw "odd hex length"
  return b

def word (code : ByteArray) (pos width : Nat) : Nat := Id.run do
  let mut x := 0
  for i in [pos:pos+width] do x := 256*x + code[i]!.toNat
  return x

def readTable (source : String) : Except String (Array Nat) := do
  let [_,tail] := source.splitOn "bytes constant _TW_DOT =" | throw "missing NTT table"
  let _::s::_ := tail.splitOn "\"" | throw "missing literal"
  let b ← unhex s
  unless b.size == 144*32 do throw "wrong NTT table size"
  return (Array.range 144).map (fun i => word b (32*i) 32)

-- Decode the separately generated Verity fragment. Start with an empty
-- stack so that no value left by the inverse can be used by accident.
def link (b : ByteArray) : Gen Unit := do
  let allowed : List Op := [.add,.mul,.sub,.mod,.mulmod,.band,.bor,.xor,.bnot,
                            .shl,.shr,.calldata,.load,.store,.ret,.pop,.getByte]
  let mut pc := 0
  for _ in [0:b.size] do
    if pc == b.size then break
    let x := b[pc]!.toNat
    pc := pc+1
    if 0x5f ≤ x && x ≤ 0x7f then
      let n := x-0x5f
      requireOK (pc+n ≤ b.size) "truncated PUSH"
      push (word b pc n) n
      pc := pc+n
    else if 0x80 ≤ x && x ≤ 0x8f then emit (.dup (x-0x7f))
    else if 0x90 ≤ x && x ≤ 0x9f then emit (.swap (x-0x8f))
    else
      let some op := allowed.find? (fun o => o.byte == x) | throw s!"unsupported opcode {x}"
      emit (.op op)
  requireOK (← get).ended "missing RETURN"

-- ML-DSA-44 and ML-DSA-65 use the same seven roots per octet.
-- Level 44 keeps two octets live. Level 65 retains the last octet.
namespace Small

theorem reverseProduct (x y k : BitVec 256) : (y - x) * (-k) = (x - y) * k := by
  rw [BitVec.mul_neg, ← BitVec.neg_mul, BitVec.neg_sub, BitVec.add_comm, BitVec.sub_eq_add_neg]

#print axioms reverseProduct

structure Literal where
  slot : Nat
  value : Nat

def bindLiteral (v : Nat) : Gen Literal := do
  return ⟨← bindWord v, v⟩

-- The two live octets can bury a constant below DUP16. Recreate
-- that literal only. All references to computed values use emit.
def Literal.read (r : Literal) : Gen Unit := do
  if (← get).height > r.slot + 16 then push r.value else atSlot r.slot

def Literal.copy (r : Literal) : Gen Literal := do
  let slot := (← get).height
  r.read
  return {r with slot}

structure Regs where
  eight : Literal
  six : Literal
  twelve : Literal
  modulus : Literal
  two : Literal
  low : Literal
  scale : Literal
  high : Literal

def registers : Gen Regs := do
  let m := 2^256-1
  let lo := 0xffffffff*lanes
  return ⟨← bindLiteral (8*Q*lanes), ← bindLiteral (6*Q*lanes),
    ← bindLiteral (12*Q*lanes), ← bindLiteral m, ← bindLiteral (2*Q*lanes),
    ← bindLiteral lo, ← bindLiteral (Q <<< 192), ← bindLiteral (m-lo)⟩

def recoverWord (r : Regs) : Gen Unit := do
  r.high.read
  emit (.op .band)
  r.scale.read
  emit (.op .mulmod)
  r.low.read
  emit (.op .band)

def left (r : Regs) (base i : Nat) : Gen Unit := do
  readAt (base+64*i)
  if i == 0 && base == 24 then push (92*Q*lanes)
  else if i == 0 then r.twelve.read
  else if i == 2 then r.six.read
  else r.two.read
  emit (.op .add)

-- The cross product uses roots a*c and -b*c. The two differences
-- survive on the stack to form the ordinary product a*x + b*y.
def cross (r : Regs) (a b c depth : Nat) : Gen Unit := do
  r.modulus.read
  ops [.dup depth, .push (coeff (a*c)), .op .mul,
       .dup 3, .push (coeff ((Q-b)*c)), .op .mul, .op .add]
  recoverWord r

def storedOctet (regs : Regs) (base : Nat) (tw : Nat → Nat) : Gen Unit := do
  let root := fun i => tw i * Q / 2^64
  let start := (← get).height
  let r := {regs with modulus := ← regs.modulus.copy}
  let k ← bindWord (tw 0)
  for i in [0,2] do
    left r base i
    left r base (i+1)
    for j in [0:2] do
      if j == 1 then r.modulus.read
      readAt (base+64*(i+j)+32)
      ops [.dup (3+j), .dup 2, .op .add, .swap (3+j), .op .sub]
    cross r (root (3+i)) (root (4+i)) (root (1+i/2)) 4
    ops [.swap 3, .push (tw (3+i)), .op .mul, .swap 1, .push (tw (4+i)), .op .mul, .op .add]
    recoverWord r
    if i == 0 then
      r.eight.read
      emit (.op .add)
  -- From [s0,s1,3,1,s2,s3,7,5] the two swaps expose 7,3.
  -- Storing the difference and then the sum frees the top two slots.
  for i in [3,1] do
    if i == 3 then ops [.swap 3, .swap 5] else emit (.swap 2)
    r.modulus.read
    emit (.dup 3)
    if i == 3 then
      r.two.read
      ops [.dup 4, .op .add]
    else emit (.dup 3)
    emit (.op .sub)
    atSlot k
    emit (.op .mul)
    recoverWord r
    storeAt (base+32*(i+4))
    emit (.op .add)
    storeAt (base+32*i)
  r.modulus.read
  ops [.dup 4, .dup 6, .op .sub, .dup 3, .dup 5, .op .sub]
  cross r (root 1) (root 2) (root 0) 3
  storeAt (base+192)
  ops [.push (tw 2), .op .mul, .swap 1, .push (tw 1), .op .mul, .op .add]
  recoverWord r
  storeAt (base+64)
  ops [.op .add, .swap 2, .op .add, .dup 1, .dup 3, .op .add]
  storeAt base
  ops [.op .sub, .op .mul]
  recoverWord r
  storeAt (base+128)
  requireOK ((← get).height == start) "unbalanced stored octet"

-- Duplicate both operands after reserving the modulus. The optional
-- lift is applied to their left operand before the signed subtraction.
def difference (r : Regs) (k dx : Nat) (dy : Nat := 2) (lift : Bool := false) : Gen Unit := do
  r.modulus.read
  ops [.dup dy, .dup dx]
  if lift then
    r.two.read
    emit (.op .add)
  ops [.op .sub, .push k, .op .mul]
  recoverWord r

def sumPair (depth : Nat) : Gen Unit := ops [.swap depth, .op .add]

def butterfly (r : Regs) (k depth : Nat) (nextLift : Nat := 0) (lift : Bool := false) :
    Gen Unit := do
  difference r k (depth+2) 2 lift
  if nextLift != 0 then
    if nextLift == 2 then r.two.read
    else if nextLift == 6 then r.six.read
    else push (nextLift*Q*lanes)
    emit (.op .add)
  sumPair depth

def liveOctet (regs : Regs) (base : Nat) (tw : Nat → Nat) : Gen Unit := do
  let start := (← get).height
  let last := base == 24
  let extra := if last then 80 else 0
  left regs base 0
  readAt (base+32)
  butterfly regs (tw 3) 2 (6+extra)
  left regs base 1
  readAt (base+96)
  difference regs (tw 4) 4
  butterfly regs (tw 1) 5 extra
  sumPair 2
  butterfly regs (tw 1) 3 extra
  left regs base 2
  readAt (base+160)
  butterfly regs (tw 5) 2 2
  left regs base 3
  -- In the last octet, restore the four constants in their order of
  -- consumption by the final AND, MULMOD, AND sequence.
  let r ← if last then do
      let low ← regs.low.copy
      let modulus ← regs.modulus.copy
      let scale ← regs.scale.copy
      let high ← regs.high.copy
      pure {regs with low, modulus, scale, high}
    else pure regs
  readAt (base+224)
  if last then r.modulus.read
  difference r (tw 6) (if last then 9 else 4) (if last then 3 else 2)
  difference r (tw 2) (if last then 12 else 7)
  if last then
    -- Negate both the difference and its factor to access the deeper
    -- input with DUP16. The product is unchanged modulo 2^256.
    difference r (2^256 - tw 0) 3 16
    sumPair 15
  else butterfly r (tw 0) 10 0 true
  sumPair (if last then 10 else 5)
  if last then
    ops [.dup 1, .dup 13, .op .add, .swap 12, .op .sub, .push (tw 0), .op .mul]
    recoverWord r
  else butterfly r (tw 0) 7
  sumPair (if last then 6 else 2)
  difference r (tw 2) (if last then 9 else 5)
  butterfly r (tw 0) (if last then 12 else 8) 0 (!last)
  sumPair (if last then 7 else 3)
  if last then
    ops [.dup 1, .dup 10, .op .add, .swap 9, .op .sub, .push (tw 0),
         .op .mul, .op .band, .op .mulmod, .op .band]
  else butterfly r (tw 0) 5
  requireOK ((← get).height == start+8) "live octet must leave eight words"

-- At level 44 the live blocks arrive in orders 7..0 and 7,6,1,0,3,2,5,4.
-- Level 65 uses the signed octets and spends more bytes on literal
-- coefficients to avoid loading a second constant table on the stack.
def column (c : Nat) (signed : Option InverseRegs := none) : Gen Unit := do
  let addr := fun i => 24 + 32*c + 256*i
  let start := (← get).height
  let a := 0x525c176120194411
  let b := 0x1ffbffbff7fe7fb0
  let cc := 0x7fa4b82ec240328
  let d := 0x3fffff7fdff90
  let e := 0x63421cc0abf17b07
  let f := 0x3ffbff7fe7fafef0
  let shared := 0x668cf871024fb1e8
  let diag := 0x200200400c02809
  let extra := if signed.isNone && c == 6 then 7 else 0
  if let some r := signed then
    if let some slot := retainedSlot r c then
      requireOK ((← get).height == slot+1) "column order differs from stack order"
    if c == 2 then
      requireOK (penultimateSlot r c == some (start-2)) "missing adjacent input"
      ops [.dup 2, .dup 2]
    else
      if let some slot := penultimateSlot r c then atSlot slot
      else readAt (addr 1)
      ops [.dup 1, .dup 3]
  else
    if c ≥ 4 then ops [.push (80*Q*lanes), .op .add]
    if c == 4 then ops [.swap 1, .swap 12]
    if c == 3 then emit (.swap 9)
    if c == 1 then emit (.swap 5)
    -- Column 6 delays the exchange with column 7 until p0 is consumed.
    if c ≥ 5 then ops [.dup (2+extra), .dup 2] else ops [.dup 1, .dup 3]
  ops [.op .sub, .swap (2+extra), .op .add]
  for i in [3,5,4] do readAt (addr i)
  push phaseBias
  readAt (addr 6)
  readAt (addr 2)
  ops [.dup 6, .dup 2, .op .sub, .swap 6, .op .add]
  readAt (addr 7)
  -- Outputs 2 and 6 share the scaled sum of the two differences.
  ops [.dup 6, .dup 6, .op .add, .dup 2, .dup 5, .op .add,
       .dup 4, .dup 11, .op .sub, .dup 2, .dup 4, .op .sub, .dup 1, .dup 3, .op .add,
       .push shared, .op .mul, .dup 9, .op .add, .swap 2,
       .push diag, .op .mul, .dup 3, .op .add]
  storeAt (addr 2)
  ops [.push (diag-1), .op .mul, .op .add]
  storeAt (addr 6)
  -- Only output 0 retains all common lifts. Move its phase correction
  -- through scale0 using undoScale, once for the full packed word.
  let common := if c == 0 then 22 else if signed.isNone && c == 1 then 8 else 0
  let adjust := ((if signed.isNone then 80 else 0) + 8*common)*Q*lanes
  requireOK (adjust ≤ phaseZero) "phase correction underflow"
  ops [.op .add, .swap 3, .op .sub, .dup (9+extra), .dup 2, .op .add,
       .swap (9+extra), .op .sub, .swap 7, .op .add, .dup 2, .dup 2, .op .add,
       .push (phaseZero-adjust), .op .add, .push scale0, .op .mul]
  storeAt (addr 0)
  ops [.op .sub, .push 0x16d1f44f6ff35e0, .op .mul, .op .add]
  storeAt (addr 4)
  -- Odd products share U = a*(p0+p1)+phaseBias and V = b*(b0-b1).
  ops [.op .sub, .dup 2, .dup 2, .op .add, .swap 2, .op .sub,
       .dup 1, .dup 4, .op .sub, .push b, .op .mul, .dup 3, .dup (6+extra), .op .add,
       .push a, .op .mul, .push phaseBias, .op .add, .swap 4,
       .push d, .op .mul, .dup 2, .op .add, .swap 2, .push f, .op .mul, .op .add, .swap 4]
  if extra != 0 then emit (.swap 11)
  ops [.push cc, .op .mul, .dup 4, .op .sub, .dup 1, .dup 3, .op .add]
  storeAt (addr 1)
  emit (.op .sub)
  storeAt (addr 7)
  ops [.push e, .op .mul, .op .add, .dup 1, .dup 3, .op .add]
  storeAt (addr 3)
  emit (.op .sub)
  storeAt (addr 5)
  let spent := if signed.isNone || c == 2 then 2 else 1
  requireOK ((← get).height+spent == start) "unbalanced literal column"

end Small

def inverseSmall (words : Array Nat) (signed : Bool := false) : Gen Nat := do
  requireOK (words.size ≥ 96) "truncated inverse table"
  if signed then
    let regs ← prepare true
    let hdr ← get
    for i in [0:8] do
      octet words regs (7-i) true
      if i < 6 then requireOK ((← get).code.size == hdr.code.size+327*(i+1)) "inverse template stride"
    for c in [4,0,5,7,3,6,1,2] do Small.column c (some regs)
    requireOK ((← get).height+10 == hdr.height) "unbalanced signed inverse"
    return hdr.code.size
  let regs ← Small.registers
  let hdr ← get
  for i in [0:8] do
    let block := 7-i
    let base := 24 + 256*block
    let tw := fun j => (words[80+2*block+(if j < 3 then 0 else 1)]! >>>
                        (64*(if j < 3 then j else j-3))) &&& (2^64-1)
    for j in [0:7] do
      requireOK (coeff (tw j * Q / 2^64) == tw j) "noncanonical inverse root"
    if block ≥ 2 then
      Small.storedOctet regs base tw
      requireOK ((← get).code.size == hdr.code.size+334*(i+1)) "inverse template stride"
    else Small.liveOctet regs base tw
  for c in [4,3,1,6,0,2,5,7] do Small.column c
  requireOK ((← get).height == hdr.height) "unbalanced inverse"
  return hdr.code.size


-- Each pair of phase words contributes eight six-bit values to six bytes.
-- The two quartets occupy bit positions 32 and 8 in each 64-bit lane.
-- Assign logical coefficient i to physical slot perm(i % 4) so the hint
-- and packing masks undo the dot product permutation without any swaps.
def cell44 (perm : Nat → Nat) (i : Nat) :=
  32 + 64 * perm (i % 4) - 24 * (i / 4)

def target44 (i j : Nat) :=
  let bit := 6*i+j
  248 - 8*(bit/8) + bit%8

structure Pack44 where
  flags : Nat := 0
  spread : Nat := 0
  outer : Nat := 0
  outerK : Nat := 0
  middle : Nat := 0
  middleK : Nat := 0
  wrap : Nat := 0
  deriving Inhabited

def pack44 (perm : Nat → Nat) : Pack44 := Id.run do
  let mut p : Pack44 := {}
  for i in [0:8] do
    let pos := cell44 perm i
    p := { p with flags := p.flags ||| (1 <<< pos), spread := p.spread ||| (1 <<< (pos-i)) }
    for j in [0:6] do
      let src := pos+1+j
      let dst := target44 i j
      let bit := 1 <<< src
      let k := 1 <<< (dst-src)
      if (6*i+j)/8%3 == 1 then
        p := { p with middle := p.middle ||| bit, middleK := p.middleK ||| k }
      else
        p := { p with outer := p.outer ||| bit, outerK := p.outerK ||| k }
      -- A set bit 7 in v+40 marks v=88, corrected by XOR with 44.
      if (44 : Nat).testBit j then
        p := { p with wrap := p.wrap ||| (1 <<< (dst-(pos+7))) }
  return p

def tail44With (perm : Nat → Nat) : Gen Unit := do
  let p := pack44 perm
  let lo32 ← bindWord (0xffffffff*lanes)
  let hi7 ← bindWord (127*lanes <<< 32)
  let lo7 ← bindWord (127*lanes <<< 8)
  let outer ← bindWord p.outer
  let outerK ← bindWord p.outerK
  let middle ← bindWord p.middle
  let middleK ← bindWord p.middleK
  let wrap ← bindWord p.wrap
  let bit7 ← bindWord (128*p.flags)
  let plus40 ← bindWord (40*p.flags)
  let flags ← bindWord p.flags
  let spread ← bindWord p.spread
  let hint := (← get).height
  ops [.push (5*3080), .op .calldata]
  for i in [0:32] do
    let last := i == 31
    if !last then atSlot hint
    ops [.push (31-i), .op .getByte]
    if !last then atSlot spread
    emit (.op .mul)
    atSlot flags
    emit (.op .band)
    for j in [0:2] do
      -- A four-byte displacement puts the high halves in the low mask.
      readAt (20+64*i+32*j)
      atSlot lo32
      ops [.op .band, .push 88, .op .mul]
      if j == 1 then ops [.push 24, .op .shr]
      atSlot (if j == 1 then lo7 else hi7)
      emit (.op .band)
    ops [.op .add, .op .xor]
    if !last then atSlot flags
    emit (.op .add)
    if !last then
      emit (.dup 1)
      atSlot plus40
      emit (.op .add)
      atSlot bit7
      emit (.op .band)
      atSlot wrap
      emit (.op .mul)
    for j in [0:2] do
      if last then emit (.dup (1+j))
      else if j == 0 then emit (.dup 2)
      else emit (.swap 2)
      atSlot (if j == 0 then outer else middle)
      emit (.op .band)
      atSlot (if j == 0 then outerK else middleK)
      emit (.op .mul)
    emit (.op .xor)
    if last then
      -- Replace middleK by the packed bytes and consume the final
      -- three correction constants directly from the stack.
      ops [.swap 5, .op .pop, .op .add, .op .band, .op .mul]
    emit (.op .xor)
    storeAt (6*i)
    requireOK ((← get).height == (if last then middleK else hint+1)) "unbalanced phase44"
  ops [.push 192, .push 0, .op .ret]

def tail44 : Gen Unit := tail44With lane


inductive Level where
  | ml44 | ml65 | ml87
  deriving BEq

def Level.number : Level → Nat
  | .ml44 => 44 | .ml65 => 65 | .ml87 => 87

def Level.columns : Level → Nat
  | .ml44 => 5 | .ml65 => 6 | .ml87 => 8

def generate (level : Level) (words : Array Nat) (phase : ByteArray) : Gen (Nat × Nat) := do
  let r ← setup
  let hdr ← get
  for i in [0:64] do
    quartet words r level.columns (63-i)
    let s ← get
    requireOK (s.height == hdr.height) "unbalanced product"
    if i < 62 then requireOK (s.code.size == hdr.code.size+(107+24*level.columns)*(i+1)) "template stride"
  let inverse ← if level == .ml87 then do
      let regs ← prepare
      let start := (← get).code.size
      for i in [0:8] do octet words regs (7-i)
      let anchor := (← get).height
      for c in [0,3,2,4,1,5,6,7] do terminal c anchor
      pure start
    else inverseSmall words (level == .ml65)
  let split := (← get).code.size
  match (link phase).run {} with
  | .error e => throw e
  | .ok _ => pure ()
  link phase
  requireOK ((← get).code.size ≤ 24576) "EIP-170 limit"
  return (inverse,split)

#print axioms undoScale

-- Reject stack and immediate errors before writing any artifact.
def rejected (program : Gen Unit) : Bool :=
  match program.run {} with
  | .error _ => true
  | .ok _ => false

#guard rejected (push (2^256))
#guard rejected (push 0 33)
#guard rejected (ops [.push 1, .op .mul])
#guard rejected (ops [.push 1, .swap 1])
#guard rejected (ops [.dup 0])
#guard rejected (ops (List.replicate 17 (.push 0) ++ [.dup 17]))
#guard rejected (ops (List.replicate 18 (.push 0) ++ [.swap 17]))
#guard rejected (ops (List.replicate 1025 (.push 0)))
#guard rejected (link ⟨#[0x60]⟩)
#guard rejected (link ⟨#[0x5f,0x5f,0xf3,0x5f]⟩)
#guard rejected (link ⟨#[0x5f,0x5f,0x55]⟩)
#guard !(rejected (link ⟨#[0x5f,0x5f,0xf3]⟩))

end DirectMatrix
open DirectMatrix

def main (args : List String) : IO Unit := do
  let [root,dir] := args | throw (IO.userError "usage: lean --run Direct87.lean ROOT GENERATED_DIR")
  let src ← IO.FS.readFile (root ++ "/src/ZKNOX_NTT_dilithium_dot.sol")
  let words ← IO.ofExcept (readTable src)
  let phase44 ← IO.ofExcept (tail44.run {})
  let mut artifacts := #[]
  for l in [Level.ml44, .ml65, .ml87] do
    let tail ← if l == .ml44 then pure phase44.2.code else do
      let file := if l == .ml87 then "phase87.hex" else "phase.hex"
      let suffix ← IO.FS.readFile (dir ++ "/" ++ file)
      IO.ofExcept (unhex suffix.trimAscii.toString)
    let ((inv,split),s) ← IO.ofExcept ((generate l words tail).run {})
    let stem := dir ++ s!"/matrix{l.number}"
    artifacts := artifacts.push (stem ++ ".hex", hex s.code ++ "\n")
    artifacts := artifacts.push (stem ++ ".map", s!"{inv} {split}\n")
    IO.println s!"Direct{l.number}: {s.code.size} bytes, peak {s.peak} words, {s.gas} gas excluding memory"
  for (path, body) in artifacts do IO.FS.writeFile path body

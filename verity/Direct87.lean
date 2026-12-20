-- SPDX-License-Identifier: MIT
-- Copyright (C) 2026 - ZKNOX
import Std

/-! A direct Lean backend for the straight-line ML-DSA-87 matrix contract.
The inputs are the canonical NTT table and the Verity phase fragment.
All slots are numbered from the bottom. Only literals can be rematerialized.
-/
namespace Direct87

inductive Op where
  | add | mul | sub | mod | mulmod | band | bor | xor | bnot | shl | shr
  | calldata | load | store | ret
  deriving BEq, Repr, Inhabited

def Op.byte : Op → Nat
  | .add => 1 | .mul => 2 | .sub => 3 | .mod => 6 | .mulmod => 9
  | .band => 0x16 | .bor => 0x17 | .xor => 0x18 | .bnot => 0x19
  | .shl => 0x1b | .shr => 0x1c | .calldata => 0x35 | .load => 0x51
  | .store => 0x52 | .ret => 0xf3

def Op.inputs : Op → Nat
  | .bnot | .calldata | .load => 1
  | .mulmod => 3
  | _ => 2

def Op.gas : Op → Nat
  | .ret => 0 | .mul | .mod => 5 | .mulmod => 8 | _ => 3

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
    h := h - op.inputs + (if op == .store || op == .ret then 0 else 1)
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
def product (r : DotRegs) (n j odd width : Nat) : Gen Unit := do
  let addr := 8*3080 + j*1056 + 32*(n/2) + 32 - 16*(n%2) - 4*odd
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

def quartet (words : Array Nat) (r : DotRegs) (n : Nat) : Gen Unit := do
  let width := if n ≥ 2 then 2 else 0
  let p := fun i => (words[96+3*(n/4)+i]! >>> (32*(n%4))) &&& (0xffffffff*paired)
  atSlot r.q
  for odd in [1,0] do
    product r n 7 odd width
    atSlot r.off
    emit (.op .sub)
    for j in [0:7] do
      product r n j odd width
      emit (.op .add)
    atSlot r.keep
    emit (.op .band)
  -- Keep q, o, e on the stack. Form the sum first, use it twice,
  -- then consume the original accumulators in the biased difference.
  -- Physical order 0,2,1,3 is undone by Phase87's transpose and pack.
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

def prepare : Gen InverseRegs := do
  let lift16 ← bindWord (16*Q*lanes)
  let m ← bindWord 0
  emit (.op .bnot)
  let lift6 ← bindWord (6*Q*lanes)
  let lo ← bindWord (0xffffffff*lanes)
  ops [.dup 1, .op .bnot]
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

def octet (words : Array Nat) (regs : InverseRegs) (block : Nat) : Gen Unit := do
  let base := 24 + block*256
  let tw := fun i => (words[80+2*block+(if i < 3 then 0 else 1)]! >>>
                        (64*(if i < 3 then i else i-3))) &&& (2^64-1)
  let root := fun i => tw i * Q / 2^64
  for i in [0:7] do requireOK (coeff (root i) == tw i) "noncanonical inverse root"
  let start := (← get).height
  if block == 0 then push (tw 0)
  atSlot regs.maxWord
  if block != 0 then push (tw 0)
  let r := {regs with maxWord := start + (if block == 0 then 1 else 0)}
  let k := start + (if block == 0 then 0 else 1)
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
    if i == 0 then
      atSlot r.lift6
      emit (.op .add)
  for i in [3,1] do
    if i == 3 then emit (.swap 3)
    atSlot r.maxWord
    if i == 3 then
      -- x - (y - lift) saves a live stack word at DUP16.
      atSlot r.lift6
      ops [.dup 4, .op .sub, .dup 3]
    else ops [.dup 3, .dup 3]
    emit (.op .sub)
    atSlot k
    emit (.op .mul)
    recover r
    storeAt (base+32*(i+4))
    emit (.op .add)
    storeAt (base+32*i)
  emit (.op .add)
  atSlot r.maxWord
  ops [.dup 4, .dup 6, .op .sub, .dup 3, .dup 5, .op .sub]
  fused r (root 1) (root 2) (root 0) 3
  storeAt (base+192)
  ops [.push (tw 2), .op .mul, .swap 1, .push (tw 1), .op .mul, .op .add]
  recover r
  storeAt (base+64)
  ops [.op .add, .swap 2, .op .add]
  if block == 0 then
    -- Keep both results for the terminal column pass.
    ops [.dup 2, .dup 2, .op .sub, .swap 2, .op .add, .swap 3, .op .mul]
    recover r
  else
    ops [.dup 1, .dup 3, .op .add]
    storeAt base
    ops [.op .sub, .op .mul]
    recover r
    storeAt (base+128)
  requireOK ((← get).height == start + (if block == 0 then 2 else 0)) "unbalanced octet"

def phaseBias := (2^64-2^33)*lanes
def scale0 := 0xff00000200801c07
def phaseZero := 0x86635e06a0d5185080859ea9cc040ba799a9a75b4ecc021507d6dc9200000000

theorem undoScale : phaseZero*scale0 % 2^256 = phaseBias := by decide
theorem offsetExact : offset = 0x3ff000800000000100000000000000003ff000800000 := by decide

-- Constant registers are allocated lazily for the two deepest values.
-- The live inputs from the last octet can then still be reached by DUP.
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
    for v in [e,b,cc,d,f,a,phaseBias,0x16d1f44f6ff35e0,phaseZero,scale0,diag-1] do push v
  if c == 3 then push diag
  if c == 2 then push shared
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
  if depth ≤ anchor+12 then push shared else reg 12
  ops [.op .mul, .dup 9, .op .add, .swap 2]
  if depth ≤ anchor+11 then push diag else reg 11
  ops [.op .mul, .dup 3, .op .add]
  storeAt (addr 2)
  reg 10
  ops [.op .mul, .op .add]
  storeAt (addr 6)
  -- Only the all-positive sum needs compensation for the common lifts.
  ops [.op .add, .swap 3, .op .sub, .dup 9, .dup 2, .op .add,
       .swap 9, .op .sub, .swap 7, .op .add, .dup 2, .dup 2, .op .add]
  if c < 2 then push (phaseZero - 8*(if c == 0 then 22 else 6)*Q*lanes) else reg 8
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
                            .shl,.shr,.calldata,.load,.store,.ret]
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

def generate (words : Array Nat) (phase : ByteArray) : Gen (Nat × Nat) := do
  let r ← setup
  let hdr ← get
  for i in [0:64] do
    quartet words r (63-i)
    let s ← get
    requireOK (s.height == hdr.height) "unbalanced product"
    if i < 62 then requireOK (s.code.size == hdr.code.size+299*(i+1)) "template stride"
  let regs ← prepare
  let inverse := (← get).code.size
  for i in [0:8] do octet words regs (7-i)
  let anchor := (← get).height
  for c in [0,3,2,4,1,5,6,7] do terminal c anchor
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

end Direct87
open Direct87

def main (args : List String) : IO Unit := do
  let [root,dir] := args | throw (IO.userError "usage: lean --run Direct87.lean ROOT GENERATED_DIR")
  let src ← IO.FS.readFile (root ++ "/src/ZKNOX_NTT_dilithium_dot.sol")
  let suffix ← IO.FS.readFile (dir ++ "/phase87.hex")
  let words ← IO.ofExcept (readTable src)
  let tail ← IO.ofExcept (unhex suffix.trimAscii.toString)
  let ((inv,split),s) ← IO.ofExcept ((generate words tail).run {})
  IO.FS.writeFile (dir ++ "/matrix87.hex") (hex s.code ++ "\n")
  IO.FS.writeFile (dir ++ "/matrix87.map") s!"{inv} {split}\n"
  IO.println s!"Direct87: {s.code.size} bytes, peak {s.peak} words, {s.gas} gas excluding memory"

/- SPDX-License-Identifier: MIT
   A symbolic machine for the creation frame of DFQ65X2, evaluated by the kernel.

   Its values are terms `E` over the unknowns of the frame: the constructor argument (`arg`), ADDRESS
   (`self`), CALLVALUE (`value`), the address made by CREATE (`var`), EXTCODEHASH (`xh`), KECCAK256 of known
   bytes (`kl`). Arithmetic on two numbers is computed, otherwise it builds a term. Memory is a number N
   (TOP bytes, big-endian; see Bytes.lean) under a list of segments of terms (`ov`, newest first) for the
   bytes that are not numbers. JUMPI on a term looks the term up in a list of assumptions `asm`
   (term, value); CREATE stops the machine.

   `ssim_step`: under a valuation V of the unknowns that satisfies the assumptions, a step of the symbolic
   machine is a step of the frame model `FI` with code `initCode V.helper`. -/
import MLDSA.KS.Deploy.Init

set_option linter.deprecated false

namespace MLDSA.KS.Deploy
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3

abbrev TOP : Nat := 0x8000

inductive E where
  | lit (n : Nat)
  | arg
  | self
  | value
  | var (i : Nat)
  | byte (k : Nat) (e : E)
  | bin (o : Nat) (a b : E)
  | un (o : Nat) (a : E)
  | xh (e : E)
  | kl (bs : List Nat)
deriving DecidableEq, Repr

/-- The unknowns. -/
structure Val where
  C : Ctx
  helper : Nat
  md : List (Nat × List Nat)
  vars : Nat → Nat

def ev (V : Val) : E → Nat
  | .lit n => n
  | .arg => V.helper
  | .self => V.C.self
  | .value => V.C.value
  | .var i => V.vars i
  | .byte k e => ev V e / 256 ^ (31 - k) % 256
  | .bin o a b => binop o (ev V a) (ev V b)
  | .un o a => unop o (ev V a)
  | .xh e => hashOf V.C V.md (ev V e % 2 ^ 160)
  | .kl bs => V.C.kec bs

def sbin (o : Nat) (a b : E) : E :=
  match a, b with
  | .lit x, .lit y => .lit (binop o x y)
  | _, _ => .bin o a b

def sun (o : Nat) (a : E) : E :=
  match a with
  | .lit x => .lit (unop o x)
  | _ => .un o a

theorem ev_sbin (V : Val) (o : Nat) (a b : E) : ev V (sbin o a b) = binop o (ev V a) (ev V b) := by
  unfold sbin; split <;> rfl

theorem ev_sun (V : Val) (o : Nat) (a : E) : ev V (sun o a) = unop o (ev V a) := by
  unfold sun; split <;> rfl

def sstackOp (o : Nat) (st : List E) : Option (List E) :=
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
    | a :: b :: t => some (sbin o a b :: t)
    | _ => none
  else none

theorem sstackOp_ok (V : Val) (o : Nat) (st st' : List E) (h : sstackOp o st = some st') :
    stackOp o (st.map (ev V)) = some (st'.map (ev V)) := by
  unfold sstackOp at h
  unfold stackOp
  by_cases h1 : 0x80 ≤ o ∧ o ≤ 0x8f
  · rw [if_pos h1] at h ⊢
    rw [List.getElem?_map]
    cases hv : st[o - 0x80]? with
    | none => rw [hv] at h; cases h
    | some v => rw [hv] at h; cases h; rfl
  rw [if_neg h1] at h ⊢
  by_cases h2 : 0x90 ≤ o ∧ o ≤ 0x9f
  · rw [if_pos h2] at h ⊢
    rw [swapOp_map, h]; rfl
  rw [if_neg h2] at h ⊢
  by_cases h3 : o = 0x50
  · rw [if_pos h3] at h ⊢
    cases st with
    | nil => cases h
    | cons a t => cases h; rfl
  rw [if_neg h3] at h ⊢
  by_cases h4 : o = 0x5b
  · rw [if_pos h4] at h ⊢; cases h; rfl
  rw [if_neg h4] at h ⊢
  by_cases h5 : isUn o = true
  · rw [if_pos h5] at h ⊢
    cases st with
    | nil => cases h
    | cons a t => cases h; simp [ev_sun]
  rw [if_neg h5] at h ⊢
  by_cases h6 : isBin o = true
  · rw [if_pos h6] at h ⊢
    match st, h with
    | a :: b :: t, h => cases h; simp [ev_sbin]
  rw [if_neg h6] at h
  cases h

/-! Symbolic memory. -/

def isLit : E → Bool
  | .lit _ => true
  | _ => false

def litv : E → Nat
  | .lit n => n
  | _ => 0

/-- The segment that holds byte x, if any. -/
def covers (x : Nat) (s : Nat × List E) : Bool := decide (s.1 ≤ x) && decide (x < s.1 + s.2.length)

/-- Byte x of the symbolic memory. -/
def sread1 (N : Nat) (ov : List (Nat × List E)) (x : Nat) : E :=
  match ov.find? (covers x) with
  | some s => s.2.getD (x - s.1) (.lit 0)
  | none => if x < TOP then .lit (getB TOP N x) else .lit 0

/-- No segment meets [a, a + n). -/
def clear (ov : List (Nat × List E)) (a n : Nat) : Bool :=
  ov.all fun s => decide (s.1 + s.2.length ≤ a) || decide (a + n ≤ s.1)

def sreadL (N : Nat) (ov : List (Nat × List E)) (a n : Nat) : List E :=
  if clear ov a n && decide (a + n ≤ TOP) then
    let v := segN TOP N a n
    (List.range n).map fun i => .lit (nthB n v i)
  else (List.range n).map fun i => sread1 N ov (a + i)

/-- The 32 bytes of a word. -/
def sbytes32 (v : E) : List E :=
  match v with
  | .lit n => (List.range 32).map fun k => .lit (n / 256 ^ (31 - k) % 256)
  | e => (List.range 32).map fun k => .byte k e

/-- Atoms: the unknowns whose values are words. -/
def isAtom : E → Bool
  | .arg => true
  | .self => true
  | .value => true
  | .var _ => true
  | .xh _ => true
  | .kl _ => true
  | _ => false

/-- A word from 32 bytes: numbers, or the 32 bytes of one atom. -/
def combine (bs : List E) : Option E :=
  if bs.all isLit then some (.lit (ofBE (bs.map litv)))
  else match bs with
    | .byte 0 e :: _ => if isAtom e && bs == sbytes32 e then some e else none
    | _ => none

def sload (N : Nat) (ov : List (Nat × List E)) (a : Nat) : Option E :=
  if clear ov a 32 && decide (a + 32 ≤ TOP) then some (.lit (segN TOP N a 32)) else combine (sreadL N ov a 32)

/-- Write bytes: into N when they are numbers below 256 and no segment meets them, else as a segment. -/
def swrite (N : Nat) (ov : List (Nat × List E)) (a : Nat) (bs : List E) : Nat × List (Nat × List E) :=
  if bs.all (fun b => isLit b && decide (litv b < 256)) && clear ov a bs.length && decide (a + bs.length ≤ TOP) then
    (putN TOP N a bs.length (ofBE (bs.map litv)), ov)
  else (N, (a, bs) :: ov)

/-- MSTORE. -/
def sstore (N : Nat) (ov : List (Nat × List E)) (a : Nat) (v : E) : Nat × List (Nat × List E) :=
  match v with
  | .lit n => if clear ov a 32 && decide (a + 32 ≤ TOP) then (putN TOP N a 32 (n % 2 ^ 256), ov) else swrite N ov a (sbytes32 v)
  | _ => swrite N ov a (sbytes32 v)

/-- The code of the frame: the init code, then the 32 bytes of the argument. -/
def scode (p : Nat) : E :=
  if p < initLen then .lit (initByte p) else if p < initLen + 32 then .byte (p - initLen) .arg else .lit 0

/-! The machine. -/

structure SS where
  pc : Nat
  st : List E
  N : Nat
  ov : List (Nat × List E)
deriving DecidableEq, Repr

inductive SR where
  | run (s : SS)
  | ret (out : List E)
  | rev
  | fail
deriving DecidableEq, Repr

def sctl (asm : List (E × Nat)) (S : SS) (o : Nat) : SR :=
  match o, S.st with
  | 0x51, .lit a :: t =>
    match sload S.N S.ov a with
    | some v => .run ⟨S.pc + 1, v :: t, S.N, S.ov⟩
    | none => .fail
  | 0x52, .lit a :: v :: t =>
    let m := sstore S.N S.ov a v
    .run ⟨S.pc + 1, t, m.1, m.2⟩
  | 0x5e, .lit d :: .lit a :: .lit n :: t =>
    let m := swrite S.N S.ov d (sreadL S.N S.ov a n)
    .run ⟨S.pc + 1, t, m.1, m.2⟩
  | 0x39, .lit d :: .lit a :: .lit n :: t =>
    if a = 6548 ∧ n = 24438 ∧ clear S.ov d n = true ∧ d + n ≤ TOP then
      .run ⟨S.pc + 1, t, putN TOP S.N d n rtNat, S.ov⟩
    else
      let m := swrite S.N S.ov d ((List.range n).map fun i => scode (a + i))
      .run ⟨S.pc + 1, t, m.1, m.2⟩
  | 0x56, .lit d :: t => if ctorJD.contains d then .run ⟨d, t, S.N, S.ov⟩ else .fail
  | 0x57, .lit d :: c :: t =>
    let cv := match c with
      | .lit x => some x
      | e => asm.lookup e
    match cv with
    | some 0 => .run ⟨S.pc + 1, t, S.N, S.ov⟩
    | some _ => if ctorJD.contains d then .run ⟨d, t, S.N, S.ov⟩ else .fail
    | none => .fail
  | 0x30, t => .run ⟨S.pc + 1, .self :: t, S.N, S.ov⟩
  | 0x34, t => .run ⟨S.pc + 1, .value :: t, S.N, S.ov⟩
  | 0x38, t => .run ⟨S.pc + 1, .lit (initLen + 32) :: t, S.N, S.ov⟩
  | 0x3f, a :: t => .run ⟨S.pc + 1, .xh a :: t, S.N, S.ov⟩
  | 0x20, .lit a :: .lit n :: t =>
    let bs := sreadL S.N S.ov a n
    if bs.all isLit then .run ⟨S.pc + 1, .kl (bs.map litv) :: t, S.N, S.ov⟩ else .fail
  | 0xf3, .lit a :: .lit n :: _ => .ret (sreadL S.N S.ov a n)
  | 0xfd, .lit _ :: .lit _ :: _ => .rev
  | _, _ => .fail

def sstep (asm : List (E × Nat)) (S : SS) : SR :=
  if S.pc < initLen then
    let o := initByte S.pc
    if 0x5f ≤ o ∧ o ≤ 0x7f then
      if S.pc + 1 + (o - 0x5f) ≤ initLen then
        .run ⟨S.pc + 1 + (o - 0x5f), .lit (wordN (o - 0x5f) initK (S.pc + 1)) :: S.st, S.N, S.ov⟩
      else .fail
    else match sstackOp o S.st with
      | some st => .run ⟨S.pc + 1, st, S.N, S.ov⟩
      | none => sctl asm S o
  else .fail

def srun (asm : List (E × Nat)) : Nat → SR → SR
  | 0, r => r
  | n + 1, .run S => srun asm n (sstep asm S)
  | _ + 1, r => r

/-! Soundness. -/

/-- A run of the frame and of the symbolic machine agree under V. -/
structure SRel (V : Val) (s : St (Nat → Nat)) (S : SS) : Prop where
  pc : s.pc = S.pc
  stack : s.stack = S.st.map (ev V)
  made : s.made = V.md
  mem : ∀ x, s.mem x = ev V (sread1 S.N S.ov x)

/-- The valuation: the frame runs the init code with argument V.helper; the unknowns are words. -/
structure VOK (V : Val) : Prop where
  code : V.C.code = initCode V.helper
  size : V.C.size = initLen + 32
  helper : V.helper < 2 ^ 256
  self : V.C.self < 2 ^ 256
  value : V.C.value < 2 ^ 256
  vars : ∀ i, V.vars i < 2 ^ 256
  codehash : ∀ a, V.C.codehash a < 2 ^ 256
  kec : ∀ l, V.C.kec l < 2 ^ 256

theorem atom_lt (V : Val) (hV : VOK V) (e : E) (h : isAtom e = true) : ev V e < 2 ^ 256 := by
  cases e with
  | arg => exact hV.helper
  | self => exact hV.self
  | value => exact hV.value
  | var i => exact hV.vars i
  | xh e =>
    show hashOf _ _ _ < _
    unfold hashOf
    split
    · exact hV.kec _
    · exact hV.codehash _
  | kl bs => exact hV.kec bs
  | _ => simp [isAtom] at h

theorem bytes_ofBE (n v : Nat) : ofBE ((List.range n).map (nthB n v)) = v % 2 ^ (8 * n) := by
  induction n generalizing v with
  | zero => simp [ofBE, Nat.mod_one]
  | succ n ih =>
    rw [List.range_succ_eq_map, List.map_cons, List.map_map]
    have e : (nthB (n + 1) v ∘ Nat.succ) = nthB n v := by
      funext i; simp only [Function.comp, nthB]; congr 3; omega
    rw [e, ofBE_cons, List.length_map, List.length_range, ih]
    unfold nthB
    rw [show n + 1 - 1 - 0 = n by omega, show 256 ^ n = 2 ^ (8 * n) by rw [Nat.pow_mul]; try rfl,
      show 8 * (n + 1) = 8 * n + 8 by omega, Nat.pow_add, Nat.mod_mul, show (2 : Nat) ^ 8 = 256 from rfl]
    rw [Nat.mul_comm]
    omega

theorem be32_eq (v : Nat) : be32 v = (List.range 32).map (nthB 32 (v % 2 ^ 256)) := by
  unfold be32
  apply List.map_congr_left
  intro i hi
  rw [nthB_word v i (List.mem_range.mp hi)]

theorem find_clear (ov : List (Nat × List E)) (a n x : Nat) (h : clear ov a n = true) (hx : a ≤ x ∧ x < a + n) :
    ov.find? (covers x) = none := by
  rw [List.find?_eq_none]
  intro s hs
  have := List.all_eq_true.mp h s hs
  simp only [Bool.or_eq_true, decide_eq_true_eq] at this
  simp only [covers, Bool.and_eq_true, decide_eq_true_eq, not_and]
  omega

theorem sread1_fast (N : Nat) (ov : List (Nat × List E)) (a n x : Nat) (h : clear ov a n = true)
    (hx : a ≤ x ∧ x < a + n) (ht : a + n ≤ TOP) : sread1 N ov x = .lit (getB TOP N x) := by
  unfold sread1
  rw [find_clear ov a n x h hx, if_pos (by omega)]

theorem sreadL_ok (V : Val) (m : Nat → Nat) (N : Nat) (ov : List (Nat × List E))
    (hm : ∀ x, m x = ev V (sread1 N ov x)) (a n : Nat) :
    readMem m a n = (sreadL N ov a n).map (ev V) := by
  unfold sreadL readMem
  split
  · next h =>
    simp only [Bool.and_eq_true, decide_eq_true_eq] at h
    rw [List.map_map]
    apply List.map_congr_left
    intro i hi
    have hi := List.mem_range.mp hi
    rw [hm, sread1_fast N ov a n (a + i) h.1 (by omega) h.2]
    simp only [Function.comp, ev]
    rw [segN_byte TOP N a n i hi h.2]
  · rw [List.map_map]
    apply List.map_congr_left
    intro i _
    exact hm _

theorem ev_sbytes32 (V : Val) (v : E) : (sbytes32 v).map (ev V) = be32 (ev V v) := by
  unfold sbytes32 be32
  split <;> simp [List.map_map, Function.comp, ev]

theorem sload_ok (V : Val) (hV : VOK V) (m : Nat → Nat) (N : Nat) (ov : List (Nat × List E))
    (hm : ∀ x, m x = ev V (sread1 N ov x)) (a : Nat) (v : E) (h : sload N ov a = some v) :
    ofBE (readMem m a 32) = ev V v := by
  rw [sreadL_ok V m N ov hm]
  unfold sload at h
  split at h
  · next hc =>
    cases h
    simp only [Bool.and_eq_true, decide_eq_true_eq] at hc
    unfold sreadL
    rw [if_pos (by simp [hc.1, hc.2])]
    rw [List.map_map]
    have : (ev V ∘ fun i => E.lit (nthB 32 (segN TOP N a 32) i)) = nthB 32 (segN TOP N a 32) := rfl
    rw [this, bytes_ofBE]
    unfold segN
    exact Nat.mod_mod_of_dvd _ (Nat.dvd_refl _)
  · unfold combine at h
    split at h
    · next hl =>
      cases h
      show _ = ofBE _
      congr 1
      apply List.map_congr_left
      intro b hb
      have := List.all_eq_true.mp hl b hb
      cases b <;> simp_all [isLit, litv, ev]
    · split at h
      · next e _ =>
        split at h
        · next hc =>
          cases h
          simp only [Bool.and_eq_true, beq_iff_eq] at hc
          rw [hc.2, ev_sbytes32, be32_eq, bytes_ofBE, Nat.mod_mod_of_dvd _ (Nat.dvd_refl _)]
          exact Nat.mod_eq_of_lt (atom_lt V hV v hc.1)
        · cases h
      · cases h

theorem swrite_ok (V : Val) (m : Nat → Nat) (N : Nat) (ov : List (Nat × List E))
    (hm : ∀ x, m x = ev V (sread1 N ov x)) (a : Nat) (bs : List E) :
    ∀ x, writeMem m a (bs.map (ev V)) x = ev V (sread1 (swrite N ov a bs).1 (swrite N ov a bs).2 x) := by
  intro x
  unfold swrite
  split
  · next h =>
    simp only [Bool.and_eq_true, decide_eq_true_eq, List.all_eq_true] at h
    obtain ⟨⟨hl, hc⟩, ht⟩ := h
    have hlits : ∀ b ∈ bs.map litv, b < 256 := by
      intro b hb
      obtain ⟨e, he, rfl⟩ := List.mem_map.mp hb
      exact (hl e he).2
    have hev : bs.map (ev V) = bs.map litv := by
      apply List.map_congr_left
      intro e he
      have := (hl e he).1
      cases e <;> simp_all [isLit, litv, ev]
    unfold writeMem
    rw [hev, List.length_map]
    by_cases hx : a ≤ x ∧ x < a + bs.length
    · rw [if_pos hx]
      simp only
      rw [sread1_fast _ ov a bs.length x hc hx ht]
      simp only [ev]
      have hlen : (bs.map litv).length = bs.length := List.length_map ..
      have hv : ofBE (bs.map litv) < 2 ^ (8 * bs.length) := by rw [← hlen]; exact ofBE_lt _ hlits
      rw [putN_byte TOP N a bs.length (ofBE (bs.map litv)) x hv ht (by omega), if_pos hx]
      have := nthB_ofBE _ hlits (x - a) (by rw [hlen]; omega)
      rw [hlen] at this
      rw [this]
    · rw [if_neg hx, hm]
      simp only
      unfold sread1
      split
      · rfl
      · by_cases hT : x < TOP
        · rw [if_pos hT, if_pos hT]
          simp only [ev]
          have hv : ofBE (bs.map litv) < 2 ^ (8 * bs.length) := by
            have := ofBE_lt _ hlits; rwa [List.length_map] at this
          rw [putN_byte TOP N a bs.length (ofBE (bs.map litv)) x hv ht hT, if_neg hx]
        · rw [if_neg hT, if_neg hT]
  · unfold sread1 writeMem
    simp only [List.find?_cons, covers, List.length_map]
    by_cases hx : a ≤ x ∧ x < a + bs.length
    · rw [if_pos hx]
      simp only [show decide (a ≤ x) = true from decide_eq_true hx.1, show decide (x < a + bs.length) = true from
        decide_eq_true hx.2, Bool.and_self]
      rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getD_eq_getElem?_getD]
      cases bs[x - a]? <;> rfl
    · rw [if_neg hx, hm]
      have : (decide (a ≤ x) && decide (x < a + bs.length)) = false := by
        simp only [Bool.and_eq_false_iff, decide_eq_false_iff_not]; omega
      rw [this]
      rfl

end MLDSA.KS.Deploy

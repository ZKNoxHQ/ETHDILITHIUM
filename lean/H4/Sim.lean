/- SPDX-License-Identifier: MIT
   Two codes in step: the check.

   A run of the old verifier code (frame E0) is followed by a run of the new code (frame E). Both start
   from a pair of states described by a `Cut`: two positions, two stacks made of slots, one memory. The
   check runs both codes from a cut to the next cuts: a pure instruction gives the same variable on both
   sides when it has the same arguments, an instruction with an effect has to be the same on both sides
   with the same arguments. Every path between two cuts is a `Cut` that satisfies `segOK`, a computation
   that the kernel does.

   The memories may differ in one area (`W` bytes from `D`): a store there that only one code has is listed
   in `sk0` or `sk1`, and from then on both codes may only read the memory at known addresses, outside
   that area or at a word of it that is known. `prot` are areas that the old code must not write.
   The return data may differ at the start (`rq = false`); a call makes them equal. -/
import H4.SimM
set_option autoImplicit false

namespace MLDSA.KS.H4.Sim
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4

/-- A pure instruction that the old code has done since the last effect. -/
structure Q where
  o : Nat
  a : List Sl
  id : Nat

/-- None: the two memories are the same. Some l: they are the same outside the area, and l are known words of
    the memory of the new code. -/
abbrev Xs := Option (List (Nat × Sl))

/-- A pair of states. `x`: what is known of the area where the memories may differ; `ce`: known words of the
    memory of the old code; `nv`: bound of the variables; `rq`: the return data are the same; `ex`: the
    check does not go on from here. -/
structure Cut where
  p0 : Nat
  p1 : Nat
  s0 : List Sl
  s1 : List Sl
  x : Xs := none
  ce : List (Nat × Nat) := []
  nv : Nat
  rq : Bool := true
  ex : Bool := false

structure Gl where
  I0 : Img
  I1 : Img
  stops : List (Nat × Nat)
  D : Nat := 0
  W : Nat := 0
  sk0 : List Nat := []
  sk1 : List Nat := []
  prot : List (Nat × Nat) := []
  L : Option Nat := none
  nf : Nat := 0
  noRet : Bool := false
  Cs : List Cut

structure Cf where
  p0 : Nat
  s0 : List Sl
  p1 : Nat
  s1 : List Sl
  nv : Nat
  q : List Q
  qa : List Q
  x : Xs
  ce : List (Nat × Nat)
  rq : Bool

/-- The phases: the old code moves (`f`: its first step of the segment), the new code moves up to the
    effect o, the new code moves up to the position t. -/
inductive Ph where
  | a (f : Bool)
  | b (f : Bool) (o : Nat)
  | s (t : Nat)

def disj (a n b m : Nat) : Bool := Nat.ble (a + n) b || Nat.ble (b + m) a

def rdOK (D W : Nat) (x : Xs) (a n : Sl) : Bool :=
  match x with
  | none => true
  | some _ => match a, n with
    | .c a, .c n => disj a n D W
    | _, _ => false

def cell : List (Nat × Nat) → Nat → Option Nat
  | [], _ => none
  | e :: l, a => bif Nat.beq e.1 a then some e.2 else cell l a

def look : List (Nat × Sl) → Nat → Option Sl
  | [], _ => none
  | e :: l, a => bif Nat.beq e.1 a then some e.2 else look l a

def fold (ce : List (Nat × Nat)) (o : Nat) : List Sl → Option Nat
  | [.c a] => bif Nat.beq o 0x51 then cell ce a else bif Nat.beq o 0x19 then some (2^256 - 1 - a)
      else bif Nat.beq o 0x15 then some (bif Nat.beq a 0 then 1 else 0) else none
  | [.c a, .c b] => bif Nat.beq o 0x01 then some (wadd a b) else bif Nat.beq o 0x03 then some (wsub a b)
      else bif Nat.beq o 0x1b then some (wshl a b) else none
  | _ => none

/-- MLOAD reads a word that is the same in the two memories, RETURNDATASIZE a value that is the same. -/
def pureOK (D W : Nat) (x : Xs) (rq : Bool) (o : Nat) (a : List Sl) : Bool :=
  (rq || !Nat.beq o 0x3d) && (!Nat.beq o 0x51 || match a with
    | [a] => rdOK D W x a (.c 32)
    | _ => false)

/-- The value of a pure instruction of the old code: refused, a constant, or anything. -/
def pur0 (D W : Nat) (x : Xs) (ce : List (Nat × Nat)) (rq : Bool) (o : Nat) (a : List Sl) : Option (Option Nat) :=
  bif pureOK D W x rq o a then some (fold ce o a) else
    match a with
    | [.c d] => bif Nat.beq o 0x51 then (cell ce d).map some else none
    | _ => none

/-- The same for the new code: a word of the area is read in the list of its known words. -/
def pur1 (D W : Nat) (x : Xs) (ce : List (Nat × Nat)) (rq : Bool) (o : Nat) (a : List Sl) : Option (Option Nat) :=
  bif pureOK D W x rq o a then some (fold ce o a) else
    match x, a with
    | some l, [.c d] => bif Nat.beq o 0x51 then
        match look l d with
        | some (.c k) => bif Nat.blt k (2^256) then some (some k) else none
        | _ => none
      else none
    | _, _ => none

def fnd : List Q → Nat → List Sl → Option Nat
  | [], _, _ => none
  | e :: l, o, a => bif Nat.beq e.o o && slsEq e.a a then some e.id else fnd l o a

def fC {β : Type} : List (Nat × Nat) → (List (Nat × Nat) → β) → β
  | [], k => k []
  | (a, b) :: l, k => fC l fun l => k ((a, b) :: l)

theorem fC_eq {β : Type} (l : List (Nat × Nat)) : ∀ k : List (Nat × Nat) → β, fC l k = k l := by
  induction l with
  | nil => intro k; rfl
  | cons a l ih => intro k; simp only [fC, ih]

def tkE : Nat → List Sl → List Sl → Option (List Sl × List Sl × List Sl)
  | 0, s, t => some ([], s, t)
  | n + 1, a :: s, b :: t => bif Sl.eq a b then
      match tkE n s t with
      | some (l, s, t) => some (a :: l, s, t)
      | none => none
    else none
  | _, _, _ => none

def wkind (o : Nat) : Nat :=
  bif Nat.beq o 0x52 then 2 else bif Nat.beq o 0x53 then 2 else bif Nat.beq o 0x5e then 3
  else bif Nat.beq o 0x37 then 3 else bif Nat.beq o 0x3e then 3 else bif Nat.beq o 0x3c then 4 else 0

/-- Destination and length of a writing instruction. -/
def wdl (o : Nat) : List Sl → Sl × Sl
  | [d, _] => (d, .c (bif Nat.beq o 0x53 then 1 else 32))
  | [d, _, n] => (d, n)
  | [_, d, _, n] => (d, n)
  | _ => (.c 0, .c 0)

def fX (l : List (Nat × Sl)) (d n : Nat) : List (Nat × Sl) := l.filter fun e => disj d n e.1 32

/-- A write on both sides: the words that are still known. -/
def wrOK (prot : List (Nat × Nat)) (x : Xs) (ce : List (Nat × Nat)) (d n : Sl) : Option (List (Nat × Nat) × Xs) :=
  match d, n with
  | .c d, .c n => bif prot.all (fun p => disj d n p.1 p.2) then
      some (ce.filter (fun e => disj d n e.1 32), match x with | none => none | some l => some (fX l d n)) else none
  | _, _ => bif x.isNone && prot.isEmpty then some ([], none) else none

def bld : List Sl → List Sl → List Sl → List Sl
  | .v n :: l, a :: m, σ => bif Nat.beq n σ.length then bld l m (σ ++ [a]) else bld l m σ
  | _ :: l, _ :: m, σ => bld l m σ
  | _, _, σ => σ

def Sl.sub (σ : List Sl) : Sl → Sl
  | .v n => σ.getD n (.c 0)
  | .c k => .c k

/-- The current values of the words that the cut knows. -/
def curX (c x : Xs) : List Sl :=
  match c, x with
  | some l, some m => l.map fun e => (look m e.1).getD (.c 0)
  | _, _ => []

def xEq (σ : List Sl) (c x : Xs) : Bool :=
  match c, x with
  | none, none => true
  | some l, none => l.isEmpty
  | some l, some m => l.all fun e => m.any fun e' => Nat.beq e.1 e'.1 && Sl.eq (e.2.sub σ) e'.2
  | none, some _ => false

def fix (nf : Nat) : List Sl := (List.range nf).map .v

def mt (nf : Nat) (c : Cut) (s0 s1 : List Sl) (x : Xs) (ce : List (Nat × Nat)) (rq : Bool) : Bool :=
  fS (bld ((c.x.getD []).map (·.2)) (curX c.x x) (bld c.s1 s1 (bld c.s0 s0 (fix nf)))) fun σ =>
  (List.range nf).all (fun i => Sl.eq (σ.getD i (.c 0)) (.v i)) && slsEq (c.s0.map (Sl.sub σ)) s0 && slsEq (c.s1.map (Sl.sub σ)) s1 && xEq σ c.x x && (!c.rq || rq) &&
    c.ce.all fun e => ce.any fun e' => Nat.beq e.1 e'.1 && Nat.beq e.2 e'.2

def cutM (nf : Nat) (Cs : List Cut) (p0 p1 : Nat) (s0 s1 : List Sl) (x : Xs) (ce : List (Nat × Nat)) (rq : Bool) : Bool :=
  Cs.any fun c => Nat.beq c.p0 p0 && Nat.beq c.p1 p1 && mt nf c s0 s1 x ce rq

def stopT : List (Nat × Nat) → Nat → Option Nat := cell

def bad (o : Nat) : Bool := Nat.beq o 0xfe || Nat.beq o 0x3b || Nat.beq o 0

def okL (L : Option Nat) (n : Sl) : Bool := match L with
  | none => true
  | some l => match n with
    | .c n => !Nat.beq n l
    | _ => false

/-- The effect o on both sides, from the positions p0 and p1. `K`: the rest of the check. -/
def sync (G : Gl) (K : Cf → Bool) (o : Nat) (p0 : Nat) (s0 : List Sl) (p1 : Nat) (s1 : List Sl) (nv : Nat)
    (x : Xs) (ce : List (Nat × Nat)) (rq : Bool) : Bool :=
  bif Nat.beq o 0x57 then
    match s0, s1 with
    | .c d0 :: k0 :: s0, .c d1 :: k1 :: s1 =>
      Sl.eq k0 k1 && G.I1.jd d1 && G.I0.jd d0 && (fN (p0 + 1) fun a => fN (p1 + 1) fun b => cutM G.nf G.Cs a b s0 s1 x ce rq) &&
        cutM G.nf G.Cs d0 d1 s0 s1 x ce rq
    | _, _ => false
  else bif Nat.beq o 0xfa then
    match tkE 6 s0 s1 with
    | some ([_, _, ao, an, ro, rn], s0, s1) =>
      rdOK G.D G.W x ao an && okL G.L an &&
        match wrOK G.prot x ce ro rn with
        | some (ce, x) => fC ce fun ce => fN (p0 + 1) fun p0 => fN (p1 + 1) fun p1 => fN (nv + 1) fun nv' =>
            K ⟨p0, .v nv :: s0, p1, .v nv :: s1, nv', [], [], x, ce, true⟩
        | none => false
    | _ => false
  else bif Nat.beq o 0xf3 || Nat.beq o 0xfd then
    match tkE 2 s0 s1 with
    | some ([a, n], _, _) => rdOK G.D G.W x a n && !(G.noRet && Nat.beq o 0xf3)
    | _ => false
  else bif Nat.blt 0 (wkind o) then
    match tkE (wkind o) s0 s1 with
    | some (l, s0, s1) =>
      (!Nat.beq o 0x5e || match l with | [_, s, n] => rdOK G.D G.W x s n | _ => false) && (!Nat.beq o 0x3e || rq) &&
        match wrOK G.prot x ce (wdl o l).1 (wdl o l).2 with
        | some (ce, x) => fC ce fun ce => fN (p0 + 1) fun p0 => fN (p1 + 1) fun p1 =>
            K ⟨p0, s0, p1, s1, nv, [], [], x, ce, rq⟩
        | none => false
    | none => false
  else false

/-- The word at a is inside the area. -/
def inA (G : Gl) (a : Nat) : Bool := Nat.ble G.D a && Nat.ble (a + 32) (G.D + G.W)

/-- The known words of the old memory, when the memories start to differ. -/
def cX (l : List (Nat × Nat)) : List (Nat × Sl) := (l.filter fun e => Nat.blt e.2 (2^256)).map fun e => (e.1, .c e.2)

/-- The words of the old memory that are known after the store of v at d. -/
def ce0 (ce : List (Nat × Nat)) (d : Nat) (v : Sl) : List (Nat × Nat) :=
  match v with
  | .c k => bif Nat.blt k (2^256) then (d, k) :: ce.filter (fun e => disj d 32 e.1 32)
      else ce.filter fun e => disj d 32 e.1 32
  | _ => ce.filter fun e => disj d 32 e.1 32

/-- A store in the area that only the old code has. -/
def skip0 (G : Gl) (K : Cf → Bool) (o p0 : Nat) (s0 : List Sl) (p1 : Nat) (s1 : List Sl) (nv : Nat)
    (qa : List Q) (x : Xs) (ce : List (Nat × Nat)) (rq : Bool) : Bool :=
  match s0 with
  | .c d :: v :: s0 => Nat.beq o 0x52 && inA G d && G.prot.all (fun p => disj d 32 p.1 p.2) &&
      fC (ce0 ce d v) fun ce' => fN (p0 + 1) fun p0 =>
          K ⟨p0, s0, p1, s1, nv, [], qa.filter (fun e => !Nat.beq e.o 0x51), some (x.getD (cX ce)), ce', rq⟩
  | _ => false

def atT : Ph → Nat → Bool
  | .s t, p => Nat.beq p t
  | _, _ => false

/-- One move of the new code. `R`: the rest of the check in the same phase, `K`: after an effect. -/
def newS (G : Gl) (R K : Cf → Bool) (ph : Ph) (p0 : Nat) (s0 : List Sl) (p1 : Nat) (s1 : List Sl) (nv : Nat)
    (q qa : List Q) (x : Xs) (ce : List (Nat × Nat)) (rq : Bool) : Bool :=
  bif atT ph p1 then cutM G.nf G.Cs p0 p1 s0 s1 x ce rq else
  match mv1 G.I1 p1 s1 with
  | .go p s => R ⟨p0, s0, p, s, nv, q, qa, x, ce, rq⟩
  | .pu o a s => fN (p1 + 1) fun p1 =>
    match pur1 G.D G.W x ce rq o a with
    | none => false
    | some (some n) => fN n fun n => R ⟨p0, s0, p1, .c n :: s, nv, q, qa, x, ce, rq⟩
    | some none =>
      match q with
      | e :: q' => bif Nat.beq e.o o && slsEq e.a a then R ⟨p0, s0, p1, .v e.id :: s, nv, q', qa, x, ce, rq⟩
        else match fnd qa o a with
          | some i => R ⟨p0, s0, p1, .v i :: s, nv, e :: q', qa, x, ce, rq⟩
          | none => fN (nv + 1) fun nv' => R ⟨p0, s0, p1, .v nv :: s, nv', e :: q', qa, x, ce, rq⟩
      | [] => match fnd qa o a with
          | some i => R ⟨p0, s0, p1, .v i :: s, nv, [], qa, x, ce, rq⟩
          | none => fN (nv + 1) fun nv' => R ⟨p0, s0, p1, .v nv :: s, nv', [], qa, x, ce, rq⟩
  | .ef o1 => bif G.sk1.any (Nat.beq p1) then
      match s1 with
      | .c d :: w :: s1 => Nat.beq o1 0x52 && inA G d &&
          fN (p1 + 1) fun p1 => R ⟨p0, s0, p1, s1, nv, q, qa, some ((d, w) :: fX (x.getD (cX ce)) d 32), ce, rq⟩
      | _ => false
    else match ph with
      | .b _ o => Nat.beq o o1 && sync G K o p0 s0 p1 s1 nv x ce rq
      | _ => false
  | .no => false

def run (G : Gl) : Nat → Ph → Cf → Bool
  | 0, _, _ => false
  | k + 1, .a f, ⟨p0, s0, p1, s1, nv, q, qa, x, ce, rq⟩ =>
    match (bif f then none else stopT G.stops p0) with
    | some t => run G k (.s t) ⟨p0, s0, p1, s1, nv, qa.reverse, qa, x, ce, rq⟩
    | none =>
      match mv1 G.I0 p0 s0 with
      | .go p s => run G k (.a false) ⟨p, s, p1, s1, nv, q, qa, x, ce, rq⟩
      | .pu o a s => fN (p0 + 1) fun p0 =>
        match pur0 G.D G.W x ce rq o a with
        | none => false
        | some (some n) => fN n fun n => run G k (.a false) ⟨p0, .c n :: s, p1, s1, nv, q, qa, x, ce, rq⟩
        | some none => fN (nv + 1) fun nv' => run G k (.a false) ⟨p0, .v nv :: s, p1, s1, nv', q, ⟨o, a, nv⟩ :: qa, x, ce, rq⟩
      | .ef o => bif G.sk0.any (Nat.beq p0) then skip0 G (run G k (.a false)) o p0 s0 p1 s1 nv qa x ce rq
        else bad o || run G k (.b f o) ⟨p0, s0, p1, s1, nv, qa.reverse, qa, x, ce, rq⟩
      | .no => false
  | k + 1, ph, ⟨p0, s0, p1, s1, nv, q, qa, x, ce, rq⟩ =>
    newS G (run G k ph) (run G k (.a false)) ph p0 s0 p1 s1 nv q qa x ce rq

def bdB (nv : Nat) : Sl → Bool
  | .v n => Nat.blt n nv
  | .c _ => true

/-- Every path from the cut ends at a cut, at the end of the frame, or where the old code fails. -/
def segOK (G : Gl) (fuel : Nat) (c : Cut) : Bool :=
  c.ex || (Nat.ble G.nf c.nv && c.s0.all (bdB c.nv) && c.s1.all (bdB c.nv) && (c.x.getD []).all (fun e => bdB c.nv e.2) &&
    run G fuel (.a true) ⟨c.p0, c.s0, c.p1, c.s1, c.nv, [], [], c.x, c.ce, c.rq⟩)

end MLDSA.KS.H4.Sim

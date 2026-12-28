/- SPDX-License-Identifier: MIT
   The terminal of the slab layouts (slab/generated/terminal.hex, slab
   1.3.0). Five moduli q·2^H stay at the bottom of the stack. Quartet n
   loads the challenge word and the five response words (the last four two
   bytes late), and for each of its four outputs stores five lanes
   MULMOD(K, word, q·2^H) at 0, 8, 14, 20 and 26 bytes of the Z word, then
   the challenge lane MULMOD(c, K, q·2^196) >> 196. A record has 207 bytes:

     +0   Z word of 4n+1     +32  Z word of 4n+3
     +64  Z word of 4n       +96  Z word of 4n+2
     +143 challenge pair c[4n]   + 2^120 c[4n+2]
     +175 challenge pair c[4n+1] + 2^120 c[4n+3]

   Every store writes 32 bytes: the bytes behind a lane are overwritten by
   the stores that follow (Q/TermSpec.lean reads the records back). -/
import MLDSA.KS.TermSpec
import MLDSA.KS.Q.TermData
import MLDSA.KS.Q.Read

namespace MLDSA.KS.QTerm
open MLDSA MLDSA.KS MLDSA.KS.Evm
open MLDSA.KS.Term (root sigma bound inOff tv inWord plainB plain_of)

def recA (n : Nat) : Nat := 207*n
def zOff : Nat → Nat
  | 0 => 64 | 1 => 0 | 2 => 96 | _ => 32
def cOff : Nat → Nat
  | 0 => 143 | 1 => 175 | 2 => 128 | _ => 160
def zA (n idx : Nat) : Nat := recA n + zOff idx

/-- The moduli q·2^H of the five lanes: H = 196, 211, 210, 209, 208. -/
def md : Nat → Nat
  | 0 => 8380417 * 2^196 | 1 => 8380417 * 2^211 | 2 => 8380417 * 2^210 | 3 => 8380417 * 2^209
  | _ => 8380417 * 2^208

/-- One of the first three outputs: the multiplier is pushed, the words are copied. -/
def opsA (k rb zo co : Nat) : List Op :=
  [.dup 9, .push 28 k,
   .dup 11, .dup 4, .dup 3, .mulmod, .push 2 (rb + zo), .mstore,
   .dup 12, .dup 5, .dup 3, .mulmod, .push 2 (rb + (zo + 8)), .mstore,
   .dup 13, .dup 6, .dup 3, .mulmod, .push 2 (rb + (zo + 14)), .mstore,
   .dup 14, .dup 7, .dup 3, .mulmod, .push 2 (rb + (zo + 20)), .mstore,
   .dup 15, .dup 8, .dup 3, .mulmod, .push 2 (rb + (zo + 26)), .mstore,
   .dup 8, .mulmod, .push 1 196, .shr, .push 2 (rb + co), .mstore]

/-- The last output consumes the words, the multiplier and the modulus copy. -/
def opsB (rb zo co : Nat) : List Op :=
  [.dup 9, .swap 1, .dup 8, .mulmod, .push 2 (rb + zo), .mstore,
   .dup 9, .swap 1, .dup 7, .mulmod, .push 2 (rb + (zo + 8)), .mstore,
   .dup 9, .swap 1, .dup 6, .mulmod, .push 2 (rb + (zo + 14)), .mstore,
   .dup 9, .swap 1, .dup 5, .mulmod, .push 2 (rb + (zo + 20)), .mstore,
   .dup 9, .swap 1, .dup 4, .mulmod, .push 2 (rb + (zo + 26)), .mstore,
   .mulmod, .push 1 196, .shr, .push 2 (rb + co), .mstore]

/-- K idx is the pushed multiplier of output idx. -/
def quartetOps (n : Nat) (K : Nat → Nat) : List Op :=
  [.dup 1, .push 28 (K 2), .push 2 (inOff n 5), .cdl, .push 2 (inOff n 4 + 2), .cdl,
   .push 2 (inOff n 3 + 2), .cdl, .push 2 (inOff n 2 + 2), .cdl, .push 2 (inOff n 1 + 2), .cdl,
   .push 2 (inOff n 0), .cdl] ++
  opsA (K 1) (recA n) (zOff 1) (cOff 1) ++ opsA (K 3) (recA n) (zOff 3) (cOff 3) ++
  opsA (K 0) (recA n) (zOff 0) (cOff 0) ++ opsB (recA n) (zOff 2) (cOff 2)

def prefixOps : List Op :=
  [.push 29 (md 4), .push 29 (md 3), .push 30 (md 2), .push 30 (md 1), .push 28 (md 0)]

def footerOps : List Op := [.push 2 13248, .push 1 0, .ret]

def kT (n idx : Nat) : Nat := (kTab.getD n []).getD idx 0

/-- The pushed multipliers: K shifted by four bits. -/
def kP (n : Nat) : Nat → Nat := fun idx => 16 * kT n idx

def termProg : List Op :=
  prefixOps ++ ((List.range 64).flatMap fun n => quartetOps n (kP n)) ++ footerOps

/-- Words loaded by quartet n: response j, two bytes late for j ≥ 1. -/
def ldW (cd : Nat → UInt8) (n : Nat) : Nat → Nat
  | 0 => cdword cd (inOff n 0)
  | 1 => cdword cd (inOff n 1 + 2)
  | 2 => cdword cd (inOff n 2 + 2)
  | 3 => cdword cd (inOff n 3 + 2)
  | _ => cdword cd (inOff n 4 + 2)

/-- The six stores of one output, at offsets inside the record. -/
def grp (idx k : Nat) (w : Nat → Nat) (c : Nat) (m : Nat → Nat) : List (Nat × Nat) :=
  [(zOff idx, wmulmod k (w 0) (m 0)), (zOff idx + 8, wmulmod k (w 1) (m 1)),
   (zOff idx + 14, wmulmod k (w 2) (m 2)), (zOff idx + 20, wmulmod k (w 3) (m 3)),
   (zOff idx + 26, wmulmod k (w 4) (m 4)), (cOff idx, wshr 196 (wmulmod c k (m 0)))]

/-- The 24 stores of a quartet, in program order. -/
def relStores (K : Nat → Nat) (w : Nat → Nat) (c : Nat) (m : Nat → Nat) : List (Nat × Nat) :=
  grp 1 (K 1) w c m ++ (grp 3 (K 3) w c m ++ (grp 0 (K 0) w c m ++ grp 2 (K 2) w c m))

def stores (cd : Nat → UInt8) (n : Nat) (K : Nat → Nat) (m : Nat → Nat) : List (Nat × Nat) :=
  (relStores K (ldW cd n) (cdword cd (inOff n 5)) m).map fun p => (recA n + p.1, p.2)

set_option maxRecDepth 100000 in
theorem quartet_run (cd : Nat → UInt8) (n : Nat) (K : Nat → Nat) (m : Nat → Nat) (S : List Nat)
    (mem : Nat → Nat) :
    run cd (quartetOps n K) (.running ⟨m 0 :: m 1 :: m 2 :: m 3 :: m 4 :: S, mem⟩) =
      .running ⟨m 0 :: m 1 :: m 2 :: m 3 :: m 4 :: S, mstoreAll mem (stores cd n K m)⟩ := rfl

def allStores (cd : Nat → UInt8) (ns : List Nat) : List (Nat × Nat) :=
  ns.flatMap fun n => stores cd n (kP n) md

def termMem (cd : Nat → UInt8) : Nat → Nat := mstoreAll (fun _ => 0) (allStores cd (List.range 64))

theorem quartets_run (cd : Nat → UInt8) (ns : List Nat) (S : List Nat) (m : Nat → Nat) :
    run cd (ns.flatMap fun n => quartetOps n (kP n))
        (.running ⟨md 0 :: md 1 :: md 2 :: md 3 :: md 4 :: S, m⟩) =
      .running ⟨md 0 :: md 1 :: md 2 :: md 3 :: md 4 :: S, mstoreAll m (allStores cd ns)⟩ := by
  induction ns generalizing m with
  | nil => rfl
  | cons n ns ih =>
    rw [List.flatMap_cons, run_append, quartet_run, ih]
    simp only [allStores, List.flatMap_cons, mstoreAll_append]

/-- The 13,248 returned bytes: memory [0, 13248). -/
def termOut (cd : Nat → UInt8) : List Nat := (List.range 13248).map fun i => termMem cd (0 + i)

set_option maxRecDepth 100000 in
theorem term_run (cd : Nat → UInt8) :
    run cd termProg (.running ⟨[], fun _ => 0⟩) = .returned (termOut cd) := by
  unfold termProg
  rw [run_append, run_append]
  have hp : run cd prefixOps (.running ⟨[], fun _ => 0⟩) =
      .running ⟨md 0 :: md 1 :: md 2 :: md 3 :: md 4 :: [], fun _ => 0⟩ := rfl
  rw [hp, quartets_run]
  rfl

def qOK : Bool := (List.range 64).all fun n => (quartetOps n (kP n)).all plainB

set_option maxRecDepth 100000 in
theorem qOK_true : qOK = true := by decide +kernel

theorem term_plain : ∀ op ∈ termProg, Plain op := by
  intro op hop
  apply plain_of
  simp only [termProg, List.mem_append, List.mem_flatMap, List.mem_range] at hop
  rcases hop with (h | ⟨n, hn, h⟩) | h
  · simp only [prefixOps, List.mem_cons, List.mem_nil_iff, or_false] at h
    rcases h with rfl | rfl | rfl | rfl | rfl <;> decide
  · exact List.all_eq_true.mp (List.all_eq_true.mp qOK_true n (List.mem_range.mpr hn)) op h
  · simp only [footerOps, List.mem_cons, List.mem_nil_iff, or_false] at h
    rcases h with rfl | rfl | rfl <;> decide

def termImage : List UInt8 := assemble termProg

theorem term_exec (cd : Nat → UInt8) : exec termImage cd = .returned (termOut cd) := by
  have := exec_assemble termProg [] cd (termOut cd) term_plain (term_run cd)
  rwa [List.append_nil] at this

def tOK : Bool := (List.range 64).all fun n =>
  (assemble (quartetOps n (kP n))).map UInt8.toNat == blockB.getD n []

set_option maxRecDepth 100000 in
theorem tOK_true : tOK = true := by decide +kernel

theorem quartet_template (n : Nat) (hn : n < 64) :
    (assemble (quartetOps n (kP n))).map UInt8.toNat = blockB.getD n [] := by
  have h := List.all_eq_true.mp tOK_true n (List.mem_range.mpr hn)
  simpa using h

def templateB : List Nat := prefixB ++ ((List.range 64).flatMap fun n => blockB.getD n []) ++ footerB

/-- The Lean program assembles to slab/generated/terminal.hex (checked
    against the file by tools/ks_qterm_gen.py). -/
theorem template_eq : termImage.map UInt8.toNat = templateB := by
  unfold termImage termProg templateB assemble
  rw [List.flatMap_append, List.flatMap_append, List.map_append, List.map_append]
  have hf : (footerOps.flatMap enc).map UInt8.toNat = footerB := by decide +kernel
  have hpre : (prefixOps.flatMap enc).map UInt8.toNat = prefixB := by decide +kernel
  have hm : ((List.flatMap (fun n => quartetOps n (kP n)) (List.range 64)).flatMap
      enc).map UInt8.toNat = (List.range 64).flatMap fun n => blockB.getD n [] := by
    rw [List.flatMap_assoc, List.map_flatMap]
    have gen (ns : List Nat) (h : ∀ n ∈ ns, n < 64) :
        ns.flatMap (fun n => ((quartetOps n (kP n)).flatMap enc).map UInt8.toNat) =
        ns.flatMap (fun n => blockB.getD n []) := by
      induction ns with
      | nil => rfl
      | cons n ns ih =>
        simp only [List.flatMap_cons]
        have := quartet_template n (h n (by simp))
        unfold assemble at this
        rw [this, ih (fun k hk => h k (by simp [hk]))]
    exact gen _ (fun n hn => by simpa using hn)
  rw [hf, hpre, hm]

end MLDSA.KS.QTerm

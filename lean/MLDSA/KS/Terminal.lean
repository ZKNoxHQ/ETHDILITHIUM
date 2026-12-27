/- SPDX-License-Identifier: MIT
   The terminal kernel of DFX ML-DSA-65: the last two forward layers of the
   five responses and the challenge, the Kronecker packing of the responses
   and the split layout of the challenge read by the row contracts. -/
import MLDSA.KS.Mem
import MLDSA.KS.TermData
import MLDSA.KS.Forward

namespace MLDSA.KS.Term
open MLDSA MLDSA.KS MLDSA.KS.Evm

def root (n idx : Nat) : Nat := (rootTab.getD n []).getD idx 0
def sigma (n : Nat) : Nat := sigmaTab.getD n 0
def bound (n : Nat) : Nat := boundTab.getD n 0

def zAddr (n idx : Nat) : Nat := 3088 + 32*(4*n + idx)
def inOff (n j : Nat) : Nat := 2048*j + 32*n

def opsA (r za ca : Nat) : List Op :=
  [.dup 2, .push 27 r,
   .dup 4, .dup 10, .dup 3, .mul, .mod, .push 1 207, .shl,
   .dup 5, .dup 10, .dup 4, .mul, .mod, .push 1 158, .shl, .or,
   .dup 5, .dup 9, .dup 4, .mul, .mod, .push 1 109, .shl, .or,
   .dup 5, .dup 8, .dup 4, .mul, .mod, .push 1 60, .shl, .or,
   .dup 5, .dup 7, .dup 4, .mul, .mod, .push 1 11, .shl, .or,
   .push 2 za, .mstore, .dup 3, .mul, .mod, .push 2 ca, .mstore]

def opsB (r za ca : Nat) : List Op :=
  [.push 27 r,
   .dup 3, .dup 9, .dup 3, .mul, .mod, .push 1 207, .shl,
   .dup 4, .dup 9, .dup 4, .mul, .mod, .push 1 158, .shl, .or,
   .dup 4, .dup 8, .dup 4, .mul, .mod, .push 1 109, .shl, .or,
   .dup 4, .dup 7, .dup 4, .mul, .mod, .push 1 60, .shl, .or,
   .dup 4, .dup 6, .dup 4, .mul, .mod, .push 1 11, .shl, .or,
   .push 2 za, .mstore, .mul, .mod, .push 2 ca, .mstore]

def quartetOps (n xq : Nat) (R : Nat → Nat) : List Op :=
  [.push 2 (inOff n 0), .cdl, .push 2 (inOff n 1), .cdl, .push 2 (inOff n 2), .cdl,
   .push 2 (inOff n 3), .cdl, .push 2 (inOff n 4), .cdl, .push 3 xq,
   .push 2 (inOff n 5), .cdl] ++
  opsA (R 1) (zAddr n 1) (48*n + 32) ++ opsA (R 3) (zAddr n 3) (48*n + 24) ++
  opsA (R 0) (zAddr n 0) (48*n + 8) ++ opsB (R 2) (zAddr n 2) (48*n)

def footerOps : List Op := [.push 2 11272, .push 1 8, .ret]

def termProg : List Op :=
  ((List.range 64).reverse.flatMap fun n => quartetOps n q (root n)) ++ footerOps

/-! Semantics with an abstract modulus register. -/

def tv (xq r w : Nat) : Nat := wmod (wmul r w) xq

def zv (xq r : Nat) (W : Nat → Nat) : Nat :=
  wor (wshl 11 (tv xq r (W 4))) (wor (wshl 60 (tv xq r (W 3))) (wor (wshl 109 (tv xq r (W 2)))
    (wor (wshl 158 (tv xq r (W 1))) (wshl 207 (tv xq r (W 0))))))

def inWord (cd : Nat → UInt8) (n j : Nat) : Nat := cdword cd (inOff n j)

/-- The eight stores of quartet n, in program order. -/
def stores (cd : Nat → UInt8) (xq : Nat) (R : Nat → Nat) (n : Nat) : List (Nat × Nat) :=
  let W := inWord cd n
  let Wc := W 5
  [(zAddr n 1, zv xq (R 1) W), (48*n + 32, wmod (wmul Wc (R 1)) xq),
   (zAddr n 3, zv xq (R 3) W), (48*n + 24, wmod (wmul Wc (R 3)) xq),
   (zAddr n 0, zv xq (R 0) W), (48*n + 8, wmod (wmul Wc (R 0)) xq),
   (zAddr n 2, zv xq (R 2) W), (48*n, wmod (wmul (R 2) Wc) xq)]

set_option maxRecDepth 100000 in
theorem quartet_run (cd : Nat → UInt8) (n xq : Nat) (R : Nat → Nat) (S : List Nat) (m : Nat → Nat) :
    run cd (quartetOps n xq R) (.running ⟨S, m⟩) =
      .running ⟨inWord cd n 4 :: inWord cd n 3 :: inWord cd n 2 :: inWord cd n 1 :: inWord cd n 0 :: S,
        mstoreAll m (stores cd xq R n)⟩ := rfl

def allStores (cd : Nat → UInt8) (ns : List Nat) : List (Nat × Nat) :=
  ns.flatMap fun n => stores cd q (root n) n

def termMem (cd : Nat → UInt8) : Nat → Nat := mstoreAll (fun _ => 0) (allStores cd (List.range 64).reverse)

theorem quartets_run (cd : Nat → UInt8) (ns : List Nat) (S : List Nat) (m : Nat → Nat) :
    ∃ S', run cd (ns.flatMap fun n => quartetOps n q (root n)) (.running ⟨S, m⟩) =
      .running ⟨S', mstoreAll m (allStores cd ns)⟩ := by
  induction ns generalizing S m with
  | nil => exact ⟨S, rfl⟩
  | cons n ns ih =>
    rw [List.flatMap_cons, run_append, quartet_run]
    obtain ⟨S', h⟩ := ih (inWord cd n 4 :: inWord cd n 3 :: inWord cd n 2 :: inWord cd n 1 ::
      inWord cd n 0 :: S) (mstoreAll m (stores cd q (root n) n))
    refine ⟨S', ?_⟩
    rw [h]; simp only [allStores, List.flatMap_cons, mstoreAll_append]

def termOut (cd : Nat → UInt8) : List Nat := (List.range 11272).map fun i => termMem cd (8 + i)

set_option maxRecDepth 100000 in
theorem term_run (cd : Nat → UInt8) :
    run cd termProg (.running ⟨[], fun _ => 0⟩) = .returned (termOut cd) := by
  unfold termProg
  rw [run_append]
  obtain ⟨S', h⟩ := quartets_run cd (List.range 64).reverse [] (fun _ => 0)
  rw [h]; rfl

/-! Plain immediates and the committed image. -/

def plainB : Op → Bool
  | .push w v => decide (w ≤ 32) && decide (v < 256 ^ w)
  | .dup k => decide (1 ≤ k) && decide (k ≤ 16)
  | .swap k => decide (1 ≤ k) && decide (k ≤ 16)
  | .other _ => false
  | _ => true

theorem plain_of (op : Op) (h : plainB op = true) : Plain op := by
  cases op <;> simp_all [plainB, Plain]

set_option maxRecDepth 100000 in
theorem quartets_plainB : ∀ n, n < 64 → (quartetOps n q (root n)).all plainB = true := by
  decide +kernel

theorem term_plain : ∀ op ∈ termProg, Plain op := by
  intro op hop
  apply plain_of
  simp only [termProg, List.mem_append, List.mem_flatMap, List.mem_reverse, List.mem_range] at hop
  rcases hop with ⟨n, hn, h⟩ | h
  · exact List.all_eq_true.mp (quartets_plainB n hn) op h
  · simp only [footerOps, List.mem_cons, List.mem_nil_iff, or_false] at h
    rcases h with rfl | rfl | rfl <;> decide

def termImage : List UInt8 := assemble termProg

theorem term_exec (cd : Nat → UInt8) : exec termImage cd = .returned (termOut cd) := by
  have := exec_assemble termProg [] cd (termOut cd) term_plain (term_run cd)
  rwa [List.append_nil] at this

set_option maxRecDepth 100000 in
theorem quartet_template : ∀ n, n < 64 →
    (assemble (quartetOps n q (root n))).map UInt8.toNat = blockB.getD n [] := by
  decide +kernel

def templateB : List Nat := ((List.range 64).reverse.flatMap fun n => blockB.getD n []) ++ footerB

/-- The Lean program assembles to the deployed terminal image, the
    preimage of K_JOIN_HASH (checked by tools/ks_term_gen.py). -/
theorem template_eq : termImage.map UInt8.toNat = templateB := by
  unfold termImage termProg templateB assemble
  rw [List.flatMap_append, List.map_append]
  have hf : (footerOps.flatMap enc).map UInt8.toNat = footerB := by decide +kernel
  have hm : ((List.flatMap (fun n => quartetOps n q (root n)) (List.range 64).reverse).flatMap
      enc).map UInt8.toNat = (List.range 64).reverse.flatMap fun n => blockB.getD n [] := by
    rw [List.flatMap_assoc, List.map_flatMap]
    have gen (ns : List Nat) (h : ∀ n ∈ ns, n < 64) :
        ns.flatMap (fun n => ((quartetOps n q (root n)).flatMap enc).map UInt8.toNat) =
        ns.flatMap (fun n => blockB.getD n []) := by
      induction ns with
      | nil => rfl
      | cons n ns ih =>
        simp only [List.flatMap_cons]
        have := quartet_template n (h n (by simp))
        unfold assemble at this
        rw [this, ih (fun k hk => h k (by simp [hk]))]
    exact gen _ (fun n hn => by simpa using hn)
  rw [hf, hm]

end MLDSA.KS.Term

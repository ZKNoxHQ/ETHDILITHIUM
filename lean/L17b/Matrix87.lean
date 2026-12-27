/- SPDX-License-Identifier: MIT
   L17b: the matrix kernel of the generic ML-DSA-87 verifier (the Verity image matrix87.hex, the kernel the
   constructor creates at nonce 1) as a program, and its 64 dot-product groups (port of L12/Matrix65.lean to eight
   columns: seven response products and the challenge product).
   * `matrix87_exec_eq`: `exec` of the kernel is the run of `matrixProg87` (no jump: the straight-line model).
   * `grp87_run`: one group, for every n and calldata: the four words it stores, as explicit EVM-word terms of the
     calldata (the even and odd accumulators `acc87`, combined with K0 and the twiddles, reduced mod q).
   * `matrix87_groups`: the kernel is its tail `mtail87` run from the registers and the memory of the 64 groups. -/
import L17b.MatrixTpl87
import MLDSA.KS.Inv.Plain
set_option autoImplicit false

namespace L17b
open MLDSA.KS MLDSA.KS.Evm

/-- `Inv.plainB`, also accepting the decodable one-byte opcodes `.other b` (the tail has two NOT, 0x19). -/
def plainB87 : Op → Bool
  | .other b => decide (b < 256) && !(decide (0x5f ≤ b) && decide (b ≤ 0x7f)) && decide (decodeByte b = .other b)
  | op => Inv.plainB op

theorem plain87_of (op : Op) (h : plainB87 op = true) : Plain op := by
  cases op with
  | other b =>
    simp only [plainB87, Bool.and_eq_true, decide_eq_true_eq, Bool.not_eq_true', Bool.and_eq_false_iff,
      decide_eq_false_iff_not] at h
    obtain ⟨⟨h1, h2⟩, h3⟩ := h
    exact ⟨h1, fun ⟨a, b⟩ => by rcases h2 with h2 | h2 <;> omega, h3⟩
  | _ => exact Inv.plain_of _ h

theorem matrixProg87_plain : ∀ op ∈ matrixProg87, Plain op := by
  have h : matrixProg87.all plainB87 = true := by decide +kernel
  intro op hop
  exact plain87_of op (List.all_eq_true.mp h op hop)

/-- **`exec` of the kernel is exactly the run of its program.** -/
theorem matrix87_exec_eq (cd : Nat → UInt8) :
    exec matrix87Code cd = run cd matrixProg87 (.running ⟨[], fun _ => 0⟩) := by
  unfold exec
  rw [matrix87_template]
  obtain ⟨g, hg⟩ := decode_append matrixProg87 [] (assemble matrixProg87).length matrixProg87_plain
    (assemble_length matrixProg87)
  rw [List.append_nil] at hg
  rw [hg]
  cases g <;> rfl

/-! ### One group -/

/-- The product of column j: the response word times the key word under the mask `dme`. -/
def prd87 (cd : Nat → UInt8) (dme n j o : Nat) : Nat :=
  wmul (cdword cd (zaddr87 n j o)) (wand dme (cdword cd (kaddr87 n j o)))

/-- The accumulator (o = 1: odd, 0: even): `doff` minus the challenge product (column 7, the t1 row) plus the
    seven response products, masked by `dln`. -/
def acc87 (cd : Nat → UInt8) (dme doff dln n o : Nat) : Nat :=
  wand dln (wadd (prd87 cd dme n 6 o) (wadd (prd87 cd dme n 5 o) (wadd (prd87 cd dme n 4 o)
    (wadd (prd87 cd dme n 3 o) (wadd (prd87 cd dme n 2 o) (wadd (prd87 cd dme n 1 o)
    (wadd (prd87 cd dme n 0 o) (wsub doff (prd87 cd dme n 7 o)))))))))

set_option maxRecDepth 200000 in
/-- **The run of group n** from the registers DME, DOFFE, DLN02, q, K0, DBIAS, shift128 (top first): the four
    words at 32n+24, 32n+16, 32n+8 and 32n. -/
theorem grp87_run (cd : Nat → UInt8) (n t0 t1 t2 : Nat) (dme doff dln q k0 bias sh : Nat) (S : List Nat)
    (mem : Nat → Nat) :
    run cd (grp87 n t0 t1 t2) (.running ⟨dme :: doff :: dln :: q :: k0 :: bias :: sh :: S, mem⟩) =
      .running ⟨dme :: doff :: dln :: q :: k0 :: bias :: sh :: S,
        mstore (mstore (mstore (mstore mem (32 * n + 24)
          (wmod (wmul k0 (wadd (acc87 cd dme doff dln n 0) (acc87 cd dme doff dln n 1))) q))
          (32 * n + 16) (wmod (wmul t0 (wadd (acc87 cd dme doff dln n 0) (acc87 cd dme doff dln n 1))) q))
          (32 * n + 8) (wmod (wshr sh (wmul t1 (wsub (wadd bias (acc87 cd dme doff dln n 0)) (acc87 cd dme doff dln n 1)))) q))
          (32 * n) (wmod (wshr sh (wmul t2 (wsub (wadd bias (acc87 cd dme doff dln n 0)) (acc87 cd dme doff dln n 1)))) q)⟩ := rfl

/-! ### The 64 groups -/

/-- The memory after group n (registers as in `grp87_run`, twiddles of `twTab87`). -/
def gW87 (cd : Nat → UInt8) (dme doff dln q k0 bias sh n : Nat) (mem : Nat → Nat) : Nat → Nat :=
  let t := twTab87.getD n (0, 0, 0)
  mstore (mstore (mstore (mstore mem (32 * n + 24)
    (wmod (wmul k0 (wadd (acc87 cd dme doff dln n 0) (acc87 cd dme doff dln n 1))) q))
    (32 * n + 16) (wmod (wmul t.1 (wadd (acc87 cd dme doff dln n 0) (acc87 cd dme doff dln n 1))) q))
    (32 * n + 8) (wmod (wshr sh (wmul t.2.1 (wsub (wadd bias (acc87 cd dme doff dln n 0)) (acc87 cd dme doff dln n 1)))) q))
    (32 * n) (wmod (wshr sh (wmul t.2.2 (wsub (wadd bias (acc87 cd dme doff dln n 0)) (acc87 cd dme doff dln n 1)))) q)

theorem groups87_run_list (cd : Nat → UInt8) (dme doff dln q k0 bias sh : Nat) (S : List Nat) :
    ∀ (L : List Nat) (mem : Nat → Nat),
    run cd (L.flatMap grpN87) (.running ⟨dme :: doff :: dln :: q :: k0 :: bias :: sh :: S, mem⟩) =
      .running ⟨dme :: doff :: dln :: q :: k0 :: bias :: sh :: S,
        L.foldl (fun m n => gW87 cd dme doff dln q k0 bias sh n m) mem⟩ := by
  intro L
  induction L with
  | nil => intro mem; rfl
  | cons n L ih =>
    intro mem
    rw [List.flatMap_cons, run_append]
    rw [show grpN87 n = grp87 n (twTab87.getD n (0, 0, 0)).1 (twTab87.getD n (0, 0, 0)).2.1
      (twTab87.getD n (0, 0, 0)).2.2 from rfl, grp87_run, ih]
    rfl

/-- The registers of the kernel (shift128, DBIAS, K0, q, DLN02, DOFFE, DME; DME on top): the same as ML-DSA-65's. -/
def regs87 : List Nat := [0xffffffff00000000ffffffff, 0x3ff000800000000100000000000000003ff000800000,
  0xffffffffffffffff0000000000000000ffffffffffffffff, 8380417,
  0x44e62f00000000000000000000000000011f13, 0x1ff800400000000000000000000000001ff8004000000, 128]

theorem mhdr87_run (cd : Nat → UInt8) : run cd mhdr87 (.running ⟨[], fun _ => 0⟩) = .running ⟨regs87, fun _ => 0⟩ :=
  rfl

/-- The memory after the 64 groups. -/
def groupsMem87 (cd : Nat → UInt8) : Nat → Nat :=
  (List.range 64).reverse.foldl (fun m n => gW87 cd 0xffffffff00000000ffffffff
    0x3ff000800000000100000000000000003ff000800000 0xffffffffffffffff0000000000000000ffffffffffffffff 8380417
    0x44e62f00000000000000000000000000011f13 0x1ff800400000000000000000000000001ff8004000000 128 n m) (fun _ => 0)

/-- **The kernel is its tail run from the memory of the 64 groups**: for every calldata, `exec` of the deployed
    ML-DSA-87 matrix kernel equals the run of its inverse part (`mtail87`) from the registers and `groupsMem87`. -/
theorem matrix87_groups (cd : Nat → UInt8) :
    exec matrix87Code cd = run cd mtail87 (.running ⟨regs87, groupsMem87 cd⟩) := by
  rw [matrix87_exec_eq]
  unfold matrixProg87
  rw [run_append, run_append, mhdr87_run]
  unfold groups87 regs87
  rw [groups87_run_list cd _ _ _ _ _ _ _ [] ((List.range 64).reverse) (fun _ => 0)]
  rfl

end L17b

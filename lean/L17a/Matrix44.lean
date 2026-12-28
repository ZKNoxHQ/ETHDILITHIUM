/- SPDX-License-Identifier: MIT
   L17a: the matrix kernel of the generic ML-DSA-44 verifier (the Verity image matrix44.hex) as a program, and its
   64 dot-product groups (the ML-DSA-44 instance of L12/Matrix65.lean).
   * `matrix44_template` (MatrixTpl44): the deployed bytes are the assembly of `matrixProg` = the seven registers
     (the same as ML-DSA-65's), the 64 instances n = 63 … 0 of one group template `grp` (four response columns and
     the challenge column j = 4, twiddles `twTab` = L12's), and the tail.
   * `matrix44_decode`: the bytes decode to `matrixProg` (its tail uses BYTE, outside the straight-line model).
   * `grp_run`: one group, for every n and calldata: the four words it stores (accumulators `acc` of four
     products and the challenge product, combined with K0 and the twiddles, reduced mod q).
   * `matrix44_groups`: the registers and the groups leave the registers and `groupsMem`. -/
import L17a.MatrixTpl44
import MLDSA.KS.Inv.Plain
import L12.Matrix65
set_option autoImplicit false

namespace L17a
open MLDSA.KS MLDSA.KS.Evm
open L12 (dln02)

/-- `Plain` as a Bool, with the opcodes outside the straight-line model (here BYTE, 0x1a, in the phase tail). -/
def plainB' : Op → Bool
  | .push w v => decide (w ≤ 32) && decide (v < 256 ^ w)
  | .dup k => decide (1 ≤ k) && decide (k ≤ 16)
  | .swap k => decide (1 ≤ k) && decide (k ≤ 16)
  | .other b => decide (b < 256) && !(decide (0x5f ≤ b) && decide (b ≤ 0x7f)) && decide (decodeByte b = .other b)
  | _ => true

theorem plain_of' (op : Op) (h : plainB' op = true) : Plain op := by
  cases op <;> simp_all [plainB', Plain]
  omega

theorem matrixProg_plain : ∀ op ∈ matrixProg, Plain op := by
  have h : matrixProg.all plainB' = true := by decide +kernel
  intro op hop
  exact plain_of' op (List.all_eq_true.mp h op hop)

/-- **The decoded kernel is its program** (the bytes decode to `matrixProg`). -/
theorem matrix44_decode : decode matrix44Code.length matrix44Code = matrixProg := by
  rw [matrix44_template]
  obtain ⟨g, hg⟩ := decode_append matrixProg [] (assemble matrixProg).length matrixProg_plain
    (assemble_length matrixProg)
  rw [List.append_nil] at hg
  rw [hg]
  cases g <;> rfl

/-! ### One group -/

/-- The product of column j: the response word times the key word under the mask `dme`. -/
def prd (cd : Nat → UInt8) (dme n j o : Nat) : Nat := wmul (cdword cd (zaddr n j o)) (wand dme (cdword cd (kaddr n j o)))

/-- The accumulator (o = 1: odd, 0: even): `doff` minus the challenge product plus the four response products,
    masked by `dln`. -/
def acc (cd : Nat → UInt8) (dme doff dln n o : Nat) : Nat :=
  wand dln (wadd (prd cd dme n 3 o) (wadd (prd cd dme n 2 o) (wadd (prd cd dme n 1 o)
    (wadd (prd cd dme n 0 o) (wsub doff (prd cd dme n 4 o))))))

set_option maxRecDepth 200000 in
/-- **The run of group n** from the registers DME, DOFFE, DLN02, q, K0, DBIAS, shift128 (top first): the four
    words at 32n+24, 32n+16, 32n+8 and 32n. -/
theorem grp_run (cd : Nat → UInt8) (n t0 t1 t2 : Nat) (dme doff dln q k0 bias sh : Nat) (S : List Nat)
    (mem : Nat → Nat) :
    run cd (grp n t0 t1 t2) (.running ⟨dme :: doff :: dln :: q :: k0 :: bias :: sh :: S, mem⟩) =
      .running ⟨dme :: doff :: dln :: q :: k0 :: bias :: sh :: S,
        mstore (mstore (mstore (mstore mem (32 * n + 24)
          (wmod (wmul k0 (wadd (acc cd dme doff dln n 0) (acc cd dme doff dln n 1))) q))
          (32 * n + 16) (wmod (wmul t0 (wadd (acc cd dme doff dln n 0) (acc cd dme doff dln n 1))) q))
          (32 * n + 8) (wmod (wshr sh (wmul t1 (wsub (wadd bias (acc cd dme doff dln n 0)) (acc cd dme doff dln n 1)))) q))
          (32 * n) (wmod (wshr sh (wmul t2 (wsub (wadd bias (acc cd dme doff dln n 0)) (acc cd dme doff dln n 1)))) q)⟩ := rfl

/-! ### The 64 groups -/

/-- The memory after group n (registers as in `grp_run`, twiddles of `twTab`). -/
def gW (cd : Nat → UInt8) (dme doff dln q k0 bias sh n : Nat) (mem : Nat → Nat) : Nat → Nat :=
  let t := twTab.getD n (0, 0, 0)
  mstore (mstore (mstore (mstore mem (32 * n + 24)
    (wmod (wmul k0 (wadd (acc cd dme doff dln n 0) (acc cd dme doff dln n 1))) q))
    (32 * n + 16) (wmod (wmul t.1 (wadd (acc cd dme doff dln n 0) (acc cd dme doff dln n 1))) q))
    (32 * n + 8) (wmod (wshr sh (wmul t.2.1 (wsub (wadd bias (acc cd dme doff dln n 0)) (acc cd dme doff dln n 1)))) q))
    (32 * n) (wmod (wshr sh (wmul t.2.2 (wsub (wadd bias (acc cd dme doff dln n 0)) (acc cd dme doff dln n 1)))) q)

theorem groups_run_list (cd : Nat → UInt8) (dme doff dln q k0 bias sh : Nat) (S : List Nat) :
    ∀ (L : List Nat) (mem : Nat → Nat),
    run cd (L.flatMap grpN) (.running ⟨dme :: doff :: dln :: q :: k0 :: bias :: sh :: S, mem⟩) =
      .running ⟨dme :: doff :: dln :: q :: k0 :: bias :: sh :: S,
        L.foldl (fun m n => gW cd dme doff dln q k0 bias sh n m) mem⟩ := by
  intro L
  induction L with
  | nil => intro mem; rfl
  | cons n L ih =>
    intro mem
    rw [List.flatMap_cons, run_append]
    rw [show grpN n = grp n (twTab.getD n (0, 0, 0)).1 (twTab.getD n (0, 0, 0)).2.1 (twTab.getD n (0, 0, 0)).2.2
      from rfl, grp_run, ih]
    rfl

/-- The registers of the kernel (shift128, DBIAS, K0, q, DLN02, DOFFE, DME; DME on top). -/
def regs : List Nat := [0xffffffff00000000ffffffff, 0x3ff000800000000100000000000000003ff000800000, dln02, 8380417,
  0x44e62f00000000000000000000000000011f13, 0x1ff800400000000000000000000000001ff8004000000, 128]

theorem mhdr_run (cd : Nat → UInt8) : run cd mhdr (.running ⟨[], fun _ => 0⟩) = .running ⟨regs, fun _ => 0⟩ := rfl

/-- The memory after the 64 groups. -/
def groupsMem (cd : Nat → UInt8) : Nat → Nat :=
  (List.range 64).reverse.foldl (fun m n => gW cd 0xffffffff00000000ffffffff 0x3ff000800000000100000000000000003ff000800000
    dln02 8380417 0x44e62f00000000000000000000000000011f13 0x1ff800400000000000000000000000001ff8004000000 128 n m)
    (fun _ => 0)

/-- **The kernel up to its tail**: the registers and the 64 groups leave `regs` and `groupsMem cd`. -/
theorem matrix44_groups (cd : Nat → UInt8) :
    run cd (mhdr ++ groups) (.running ⟨[], fun _ => 0⟩) = .running ⟨regs, groupsMem cd⟩ := by
  rw [run_append, mhdr_run]
  unfold groups regs
  rw [groups_run_list cd _ _ _ _ _ _ _ [] ((List.range 64).reverse) (fun _ => 0)]
  rfl

/-- The twiddle table and the registers are those of the ML-DSA-65 kernel. -/
theorem twTab_eq : twTab = L12.twTab := by decide +kernel

theorem mhdr_eq : mhdr = L12.mhdr := by decide +kernel

end L17a

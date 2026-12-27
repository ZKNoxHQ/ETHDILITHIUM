/- SPDX-License-Identifier: MIT
   L12: the matrix kernel of the generic ML-DSA-65 verifier (the Verity image matrix65.hex) as a program, and its
   64 dot-product groups.
   * `matrix65_template`: the deployed bytes are the assembly of `matrixProg` = the seven registers, the 64
     instances n = 63 … 0 of one group template `grp` (with the twiddles read from the image), and the tail.
   * `matrix65_exec`: `exec` of the kernel is the run of `matrixProg` (no jump: the straight-line model).
   * `grp_run`: one group, for every n and calldata: the four words it stores, as explicit EVM-word terms of the
     calldata (the even and odd accumulators `acc`, combined with K0 and the twiddles, reduced mod q).
   * `acc_dot`: an accumulator is the Verity model `MLDSA65.Compact.masked (MLDSA65.Compact.dot …)`
     (MLDSAVerity/Compact65.lean), and `acc_low192` (from the Verity lemma `dot_eq`): it depends only on the
     low 192 bits of the six response words, so the overlapping unaligned loads of the generator are harmless. -/
import L12.MatrixTpl65
import MLDSA.KS.Inv.Plain
import Compact65
set_option autoImplicit false

namespace L12
open MLDSA.KS MLDSA.KS.Evm

theorem matrixProg_plain : ∀ op ∈ matrixProg, Plain op := by
  have h : matrixProg.all Inv.plainB = true := by decide +kernel
  intro op hop
  exact Inv.plain_of op (List.all_eq_true.mp h op hop)

/-- **`exec` of the kernel is the run of its program** (whenever that run returns). -/
theorem matrix65_exec (cd : Nat → UInt8) (out : List Nat)
    (h : run cd matrixProg (.running ⟨[], fun _ => 0⟩) = .returned out) : exec matrix65Code cd = .returned out := by
  rw [matrix65_template, ← List.append_nil (assemble matrixProg)]
  exact exec_assemble matrixProg [] cd out matrixProg_plain h

/-- **`exec` of the kernel is exactly the run of its program.** -/
theorem matrix65_exec_eq (cd : Nat → UInt8) :
    exec matrix65Code cd = run cd matrixProg (.running ⟨[], fun _ => 0⟩) := by
  unfold exec
  rw [matrix65_template]
  obtain ⟨g, hg⟩ := decode_append matrixProg [] (assemble matrixProg).length matrixProg_plain
    (assemble_length matrixProg)
  rw [List.append_nil] at hg
  rw [hg]
  cases g <;> rfl

/-! ### One group -/

/-- The product of column j: the response word times the key word under the mask `dme`. -/
def prd (cd : Nat → UInt8) (dme n j o : Nat) : Nat := wmul (cdword cd (zaddr n j o)) (wand dme (cdword cd (kaddr n j o)))

/-- The accumulator (o = 1: odd, 0: even): `doff` minus the challenge product plus the five response products,
    masked by `dln`. -/
def acc (cd : Nat → UInt8) (dme doff dln n o : Nat) : Nat :=
  wand dln (wadd (prd cd dme n 4 o) (wadd (prd cd dme n 3 o) (wadd (prd cd dme n 2 o) (wadd (prd cd dme n 1 o)
    (wadd (prd cd dme n 0 o) (wsub doff (prd cd dme n 5 o)))))))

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

/-! ### The accumulators and the Verity model -/

/-- The mask DLN02 (lanes 0 and 2), the mask of `MLDSA65.Compact.masked`. -/
def dln02 : Nat := 0xffffffffffffffff0000000000000000ffffffffffffffff

abbrev B256 := BitVec 256

theorem bv_mod (a : Nat) : BitVec.ofNat 256 (a % W) = BitVec.ofNat 256 a := by
  apply BitVec.eq_of_toNat_eq; simp [W]

theorem bv_add (a b : Nat) : BitVec.ofNat 256 (wadd a b) = BitVec.ofNat 256 a + BitVec.ofNat 256 b := by
  unfold wadd; rw [bv_mod, BitVec.ofNat_add]

theorem bv_mul (a b : Nat) : BitVec.ofNat 256 (wmul a b) = BitVec.ofNat 256 a * BitVec.ofNat 256 b := by
  unfold wmul; rw [bv_mod, BitVec.ofNat_mul]

theorem bv_and (a b : Nat) : BitVec.ofNat 256 (wand a b) = BitVec.ofNat 256 a &&& BitVec.ofNat 256 b := by
  unfold wand; exact BitVec.ofNat_and

theorem bv_sub (a b : Nat) : BitVec.ofNat 256 (wsub a b) = BitVec.ofNat 256 a - BitVec.ofNat 256 b := by
  apply BitVec.eq_of_toNat_eq
  simp only [wsub, W, BitVec.toNat_ofNat, BitVec.toNat_sub]
  have := Nat.mod_lt b (show 0 < 2^256 by decide)
  omega

/-- **An accumulator of the bytecode is the Verity model** `masked (dot …)` of MLDSAVerity/Compact65.lean, with
    the key words under DME as `k` and the response words as `x`. -/
theorem acc_dot (cd : Nat → UInt8) (dme doff n o : Nat) :
    BitVec.ofNat 256 (acc cd dme doff dln02 n o) =
      MLDSA65.Compact.masked (MLDSA65.Compact.dot (BitVec.ofNat 256 doff)
        (fun j => BitVec.ofNat 256 (wand dme (cdword cd (kaddr n j o))))
        (fun j => BitVec.ofNat 256 (cdword cd (zaddr n j o)))) := by
  simp only [acc, prd, bv_and, bv_add, bv_mul, bv_sub, MLDSA65.Compact.masked, MLDSA65.Compact.dot, dln02]
  rw [BitVec.and_comm]
  congr 1
  simp only [BitVec.sub_eq_add_neg]
  ac_rfl

theorem bv_inj (a b : Nat) (ha : a < 2^256) (hb : b < 2^256) (h : BitVec.ofNat 256 a = BitVec.ofNat 256 b) : a = b := by
  have := congrArg BitVec.toNat h
  simp only [BitVec.toNat_ofNat] at this
  rwa [Nat.mod_eq_of_lt ha, Nat.mod_eq_of_lt hb] at this

theorem acc_lt (cd : Nat → UInt8) (dme doff n o : Nat) : acc cd dme doff dln02 n o < 2^256 := by
  unfold acc wand
  exact Nat.lt_of_le_of_lt Nat.and_le_left (by decide)

/-- **Only the low 192 bits of the response words count** (Verity's `dot_eq`): two calldatas with the same key
    words and the same response words modulo 2^192 give the same accumulator. This is the property that lets the
    generator load each response pair 24 bytes apart, overlapping the previous one. -/
theorem acc_low192 (cd cd' : Nat → UInt8) (dme doff n o : Nat)
    (hk : ∀ j, j < 6 → cdword cd (kaddr n j o) = cdword cd' (kaddr n j o))
    (hz : ∀ j, j < 6 → cdword cd (zaddr n j o) % 2^192 = cdword cd' (zaddr n j o) % 2^192) :
    acc cd dme doff dln02 n o = acc cd' dme doff dln02 n o := by
  apply bv_inj _ _ (acc_lt _ _ _ _ _) (acc_lt _ _ _ _ _)
  rw [acc_dot, acc_dot]
  have hk' : ∀ j, j < 6 → BitVec.ofNat 256 (wand dme (cdword cd (kaddr n j o))) =
      BitVec.ofNat 256 (wand dme (cdword cd' (kaddr n j o))) := fun j hj => by rw [hk j hj]
  have e1 : MLDSA65.Compact.dot (BitVec.ofNat 256 doff) (fun j => BitVec.ofNat 256 (wand dme (cdword cd (kaddr n j o))))
      (fun j => BitVec.ofNat 256 (cdword cd (zaddr n j o))) =
      MLDSA65.Compact.dot (BitVec.ofNat 256 doff) (fun j => BitVec.ofNat 256 (wand dme (cdword cd' (kaddr n j o))))
      (fun j => BitVec.ofNat 256 (cdword cd (zaddr n j o))) := by
    unfold MLDSA65.Compact.dot
    simp only [hk' 0 (by decide), hk' 1 (by decide), hk' 2 (by decide), hk' 3 (by decide), hk' 4 (by decide),
      hk' 5 (by decide)]
  rw [e1]
  apply MLDSA65.Compact.dot_eq
  intro i hi
  apply BitVec.eq_of_toNat_eq
  simp only [MLDSA65.Compact.low, BitVec.toNat_setWidth, BitVec.toNat_ofNat]
  rw [Nat.mod_mod_of_dvd _ (by decide), Nat.mod_mod_of_dvd _ (by decide)]
  exact hz i hi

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

/-- **The kernel is its tail run from the memory of the 64 groups**: for every calldata, `exec` of the deployed
    matrix kernel equals the run of the inverse octets and columns (`mtail`) from the registers and `groupsMem`. -/
theorem matrix65_groups (cd : Nat → UInt8) :
    exec matrix65Code cd = run cd mtail (.running ⟨regs, groupsMem cd⟩) := by
  rw [matrix65_exec_eq]
  unfold matrixProg
  rw [run_append, run_append, mhdr_run]
  unfold groups regs
  rw [groups_run_list cd _ _ _ _ _ _ _ [] ((List.range 64).reverse) (fun _ => 0)]
  rfl

end L12

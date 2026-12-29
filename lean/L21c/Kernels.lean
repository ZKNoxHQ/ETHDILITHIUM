/- SPDX-License-Identifier: MIT
   L21c: the interface between the accept path of ZKNOX_ethdilithium (this lot) and its solc loop kernels
   (lot L21d): `KernelSpecs E`, the pre/post conditions on memory of the four internal routines that
   `dilithiumCore2DotPacked` (src/ZKNOX_dilithium_core_dot.sol) calls, at the call sites of the pinned runtime
   (tests/eth/ZKNOX_ethdilithium.bin-runtime, L19f).

   Calling convention (via-IR internal functions, read from the bytecode and checked on traces,
   tools/l21c_kernels.py): the caller pushes the return pc, then the arguments (first argument on top), and
   JUMPs to the entry; the routine pops its arguments and the return pc and JUMPs back with its results on top.

   | routine                     | entry | return pc    | stack at entry (top first)               | at return     |
   |-----------------------------|-------|--------------|------------------------------------------|---------------|
   | `_tablesDot()`              | 7366  | 3996         | ret                                      | ti, tb        |
   | `nttFwMontPackedDotTb(a,tb,dst)` | 12759 | 4407 (z_j), 4058 (c) | a, tb, dst, ret              | (nothing)     |
   | `_matvecRowDotMem(aRow,zs,t1,acc,td)` | 16678 | 4215 | aRow, zs, t1, acc, td, ret                 | (nothing)     |
   | `nttInvPhaseTailTb(row,ti)` | 21641 | 4225         | row, ti, ret                             | (nothing)     |

   With `F` the free memory pointer when `_tablesDot` runs, the tables are at [F, F + 0x1220):
   tb = F + 32, ti = F + 0xb20, and the matvec gets td = ti + 256.

   Data layouts (Solidity-level objects, all `uint256[] memory`: a length word, then the words):
   * `Packed mem p f`: a packed polynomial (64 words, coefficient 4w + l in the 64-bit lane l of word w); the
     response rows z_j (lanes q + γ1 − field, in (0, 2q)) and the challenge c (canonical lanes) are of this form;
   * `KeyPoly mem p a`: a key polynomial in the compact form of the key blob (32 words, coefficient 8w + j in the
     32-bit lane j of word w, `L19f.EthMLDSA.compact`), as `readPubKeyPacked` leaves it;
   * `KeyRow mem p key i`: `pk.aHat[i]`, an array of 4 pointers to the key polynomials Â[i][j];
   * the output of the inverse transform: lane l of word w holds the *phase* of coefficient r = 4w + l of
     NTT⁻¹, ⌊r·2^64/q⌋ + e with −2^30 ≤ e ≤ 2^30 + 1 (`PhaseLane`; the error interval of `MLDSA.PhaseError`),
     which `writePhaseHint44` turns into the w1 bytes.

   The intermediate forms (the tables, the lane split written by the forward transform, the accumulator written
   by the matvec and read by the inverse transform) are internal to the kernels: `KernelSpecs` quantifies them
   existentially (`Tab`, `Split`, `Acc`), with only a locality property (they depend on their own memory
   region). What the kernels compute is stated with the functions of the specification that
   `L19f.EthMLDSA.contractCore` uses (`MLDSA.wN`): `transformN false` (NTT of z_j and c), `matrixInput`/`dotNoble`
   (row i of Â·ẑ − ĉ·t̂), `transformN true` and `invScaled` (NTT⁻¹ and the scaling by 256⁻¹).

   Frames: each routine changes memory only in its output region, the scratch words [0, 64) and (for
   `_tablesDot`) the free memory pointer; the forward transform also overwrites its input array (it is used as
   scratch, `zp` is dead afterwards). All addresses are below 2^32 (the frame's memory is far below that). -/
import L19f.Base
import L19f.Key
import MLDSA.Verify
set_option autoImplicit false

namespace L21c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 L19f L19f.EthMLDSA

/-! ## Layouts -/

/-- Lane `l` (64 bits) of a word. -/
def lane (w l : Nat) : Nat := w / 2 ^ (64 * l) % 2 ^ 64

/-- A packed polynomial at `p`: length 64, coefficient `k` in lane `k % 4` of word `k / 4`. -/
def Packed (mem : Nat → Nat) (p : Nat) (f : Nat → Nat) : Prop :=
  wordAt mem p = 64 ∧ ∀ k, k < 256 → lane (wordAt mem (p + 32 + 32 * (k / 4))) (k % 4) = f k

/-- A key polynomial at `p` in the compact form of the key blob: length 32, then the 32 words of `compact a`. -/
def KeyPoly (mem : Nat → Nat) (p : Nat) (a : Array Nat) : Prop :=
  wordAt mem p = 32 ∧ ∀ w, w < 32 → wordAt mem (p + 32 + 32 * w) = (compact a).getD w 0

/-- `pk.aHat[i]` at `p`: four pointers to the key polynomials Â[i][j]. -/
def KeyRow (mem : Nat → Nat) (p : Nat) (key : Key) (i : Nat) : Prop :=
  wordAt mem p = 4 ∧ ∀ j, j < 4 → KeyPoly mem (wordAt mem (p + 32 + 32 * j)) ((key.a.getD i #[]).getD j #[])

/-- The phase of `r` with the error interval of `MLDSA.PhaseError`. -/
def PhaseLane (x r : Nat) : Prop :=
  ∃ e : Int, -1073741824 ≤ e ∧ e ≤ 1073741825 ∧ (x : Int) = ((r * 2 ^ 64 / q : Nat) + e) % (2 ^ 64 : Int)

/-- The memory `mem'` equals `mem` outside the regions `rs` ([a, b) each) and below `lo`. -/
def Frame (lo : Nat) (rs : List (Nat × Nat)) (mem mem' : Nat → Nat) : Prop :=
  ∀ x, lo ≤ x → (∀ r ∈ rs, x < r.1 ∨ r.2 ≤ x) → mem' x = mem x

/-- `mem` and `mem'` agree on [a, b). -/
def Agree (a b : Nat) (mem mem' : Nat → Nat) : Prop := ∀ x, a ≤ x → x < b → mem' x = mem x

/-- [a, a + n) and [b, b + m) are disjoint. -/
def Disj (a n b m : Nat) : Prop := a + n ≤ b ∨ b + m ≤ a

/-- Size of the tables of `_tablesDot`. -/
def tabSize : Nat := 0x1220

/-! ## The kernel specifications, for given internal representations -/

/-- The four kernels, for internal representations `Tab` (the tables at base F), `Split` (the lane split of an
    NTT-domain polynomial, 4096 bytes at `d`) and `Acc` (the accumulator of a row, an array at `p`). -/
structure KernelSpecsWith (E : Env3) (Tab : (Nat → Nat) → Nat → Prop)
    (Split : (Nat → Nat) → Nat → Array Nat → Prop) (Acc : (Nat → Nat) → Nat → Poly → Prop) : Prop where
  /-- The representations depend only on their own memory region. -/
  tab_local : ∀ mem mem' F, Tab mem F → Agree F (F + tabSize) mem mem' → Tab mem' F
  split_local : ∀ mem mem' d v, Split mem d v → Agree d (d + 4096) mem mem' → Split mem' d v
  acc_local : ∀ mem mem' p v, Acc mem p v → Agree p (p + 2080) mem mem' → Acc mem' p v
  /-- `_tablesDot()`: allocates and fills the tables at the free memory pointer. -/
  tables : ∀ (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (F : Nat),
    wordAt mem 64 = F → F + tabSize < 2 ^ 32 →
    ∃ mem', Run E ⟨7366, 3996 :: S, mem, rds⟩ buf ⟨3996, (F + 0xb20) :: (F + 32) :: S, mem', rds⟩ buf ∧
      Tab mem' F ∧ wordAt mem' 64 = F + tabSize ∧ Frame 96 [(F, F + tabSize)] mem mem'
  /-- `nttFwMontPackedDotTb(a, tb, dst)`: the lane split of NTT(a mod q) at dst (a has lanes below 2q). -/
  ntt : ∀ (ret : Nat), (ret = 4407 ∨ ret = 4058) →
    ∀ (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (F a dst : Nat) (f : Nat → Nat),
    Tab mem F → Packed mem a f → (∀ k, k < 256 → f k < 2 * q) →
    96 ≤ a → 96 ≤ dst → a + 2080 < 2 ^ 32 → dst + 4096 < 2 ^ 32 → F + tabSize < 2 ^ 32 →
    Disj a 2080 dst 4096 → Disj a 2080 F tabSize → Disj dst 4096 F tabSize →
    ∃ mem', Run E ⟨12759, a :: (F + 32) :: dst :: ret :: S, mem, rds⟩ buf ⟨ret, S, mem', rds⟩ buf ∧
      Split mem' dst (transformN false (fun k => f k % q)) ∧ Frame 64 [(a + 32, a + 2080), (dst, dst + 4096)] mem mem'
  /-- `_matvecRowDotMem(aRow, zs, t1, acc, td)`: row i of Â·ẑ − ĉ·t̂ (before NTT⁻¹), as `Acc` at acc. -/
  matvec : ∀ (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (F aRow zs t1 acc : Nat)
    (key : Key) (i : Nat) (z : Vec) (cHat : Array Nat),
    Tab mem F → (∀ j, j < 4 → Split mem (zs + 4096 * j) (z.getD j #[])) → Split mem (zs + 0x4000) cHat →
    KeyRow mem aRow key i → KeyPoly mem t1 (key.t.getD i #[]) →
    (∀ j k, j < 4 → k < 256 → ((key.a.getD i #[]).getD j #[]).getD k 0 < q) → (∀ k, k < 256 → (key.t.getD i #[]).getD k 0 < q) →
    wordAt mem acc = 64 → 96 ≤ acc → acc + 2080 < 2 ^ 32 → zs + 0x5000 < 2 ^ 32 → F + tabSize < 2 ^ 32 →
    Disj acc 2080 zs 0x5000 → Disj acc 2080 F tabSize →
    (∀ j, j < 4 → Disj acc 2080 (wordAt mem (aRow + 32 + 32 * j)) 1056) → Disj acc 2080 aRow 160 → Disj acc 2080 t1 1056 →
    ∃ mem', Run E ⟨16678, aRow :: zs :: t1 :: acc :: (F + 0xb20 + 256) :: 4215 :: S, mem, rds⟩ buf ⟨4215, S, mem', rds⟩ buf ∧
      Acc mem' acc (fun k => dotNoble (matrixInput .l44 key z i k) (cHat.getD k 0) ((key.t.getD i #[]).getD k 0)) ∧
      Frame 64 [(acc + 32, acc + 2080)] mem mem'
  /-- `nttInvPhaseTailTb(row, ti)`: the phases of NTT⁻¹(v)·256⁻¹ in the lanes of row. -/
  invTail : ∀ (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (F row : Nat) (v : Poly),
    Tab mem F → Acc mem row v → wordAt mem row = 64 →
    96 ≤ row → row + 2080 < 2 ^ 32 → F + tabSize < 2 ^ 32 → Disj row 2080 F tabSize →
    ∃ mem', Run E ⟨21641, row :: (F + 0xb20) :: 4225 :: S, mem, rds⟩ buf ⟨4225, S, mem', rds⟩ buf ∧
      (∀ k, k < 256 → PhaseLane (lane (wordAt mem' (row + 32 + 32 * (k / 4))) (k % 4)) (invScaled (transformN true v) k)) ∧
      Frame 64 [(row + 32, row + 2080)] mem mem'

/-- **The kernel obligations of lot L21d**: some internal representations satisfy the four specifications. -/
def KernelSpecs (E : Env3) : Prop :=
  ∃ Tab Split Acc, KernelSpecsWith E Tab Split Acc

end L21c

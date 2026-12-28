/- SPDX-License-Identifier: MIT
   L21d: L21c's kernel interface (`L21c/Kernels.lean`, commit 940ddd5 of w28-L21c), copied verbatim into the
   namespace `L21d.K` with two hypotheses added, both needed (see REPORT):
   * `tables`: `96 ≤ F` (for F < 96 the stores of the tables at [F, F + tabSize) overlap the free memory
     pointer word [64, 96) and the frame below 96 is not L21c's `Frame 96`);
   * `matvec`: `MvExtra mem aRow zs t1` (contiguous key polynomials of the row, pointer bounds).
   Everything else (the layouts, `Frame`, `Agree`, `Disj`, the fields and their conclusions) is L21c's text. -/
import L19f.Base
import L19f.Key
import MLDSA.Verify
set_option autoImplicit false

namespace L21d.K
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

/-- **Added by L21d** (not in L21c's interface): what `_matvecRowDotMem` needs beyond L21c's hypotheses.
    The four key polynomials of the row are contiguous, with the stride 1056 of the key blob (otherwise the
    routine takes its copy branch, which writes scratch at the free memory pointer, outside L21c's frame), and
    the pointers are below 2^32 with the words [0, 64) out of the way. -/
structure MvExtra (mem : Nat → Nat) (aRow zs t1 : Nat) : Prop where
  row_lt : aRow + 160 < 2 ^ 32
  p_lo : 32 ≤ wordAt mem (aRow + 32)
  p_lt : wordAt mem (aRow + 32) + 4256 < 2 ^ 32
  contig : ∀ j, j < 4 → wordAt mem (aRow + 32 + 32 * j) = wordAt mem (aRow + 32) + 1056 * j
  zs_lo : 64 ≤ zs
  t1_lo : 64 ≤ t1
  t1_lt : t1 + 1056 < 2 ^ 32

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
    wordAt mem 64 = F → 96 ≤ F → F + tabSize < 2 ^ 32 →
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
    MvExtra mem aRow zs t1 →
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

end L21d.K

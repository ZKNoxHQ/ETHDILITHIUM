/- SPDX-License-Identifier: MIT
   L22c: statements of the glue of `dilithiumCore2DotPacked` (ZKNOX_ethdilithium, pc 3984 → 2887).

   * `KS2 E Tab Split Acc Ex`: the kernel interface of L21c (`L21c.KernelSpecsWith`) with `96 ≤ F` in `tables`
     and an extra hypothesis `Ex mem aRow zs t1` in `matvec`. Both L21c's interface (`Ex` = True) and L21d's
     (`Ex` = `L21d.K.MvExtra`) give it (`ks2_of_l21c`, `ks2_of_l21d`): the glue is proved once, against `KS2`.
   * `WpRun E`: the specification of `writePhaseHint44` (entry 21654, return 4241) — the 192 bytes of row i of
     w1 from the phases and the hint mask (`rowBytes`), and the frame — proved from the bytecode in L22c/Wp.lean.
   * `Core2Lo mem pk`: the key pointers of `PubKey memory` lie above the scratch words (≥ 96), and
     `KeyContig mem pk`: the four polynomials of each row of Â are contiguous (stride 1056, the key blob layout
     that `readPubKeyPacked` leaves). L21c's `Core2In` states neither; both hold on the verify path (the key is
     the blob copied by EXTCODECOPY above 0x80, zero-copy) and are needed: below 64 the scratch stores of the
     kernels overwrite the key, and without contiguity `_matvecRowDotMem` takes its copy branch (L21d).
   * `Core2RunE X` / `Core2RunEC X`: L21c's `Core2Run` with the hypotheses `Core2Lo`, c below q (true of every
     output of `sampleNoble`, `sample_lt44`) and, for the L21d interface, `KeyContig`. -/
import L21c.Accept
import L21d.Kernels
set_option autoImplicit false

namespace L22c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 L19f L19f.EthMLDSA L20f L21c

/-- L21c's kernel interface with `96 ≤ F` for the tables and an extra hypothesis `Ex` for the matvec. -/
structure KS2 (E : Env3) (Tab : (Nat → Nat) → Nat → Prop)
    (Split : (Nat → Nat) → Nat → Array Nat → Prop) (Acc : (Nat → Nat) → Nat → Poly → Prop)
    (Ex : (Nat → Nat) → Nat → Nat → Nat → Prop) : Prop where
  tab_local : ∀ mem mem' F, Tab mem F → Agree F (F + tabSize) mem mem' → Tab mem' F
  split_local : ∀ mem mem' d v, Split mem d v → Agree d (d + 4096) mem mem' → Split mem' d v
  acc_local : ∀ mem mem' p v, Acc mem p v → Agree p (p + 2080) mem mem' → Acc mem' p v
  tables : ∀ (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (F : Nat),
    wordAt mem 64 = F → 96 ≤ F → F + tabSize < 2 ^ 32 →
    ∃ mem', Run E ⟨7366, 3996 :: S, mem, rds⟩ buf ⟨3996, (F + 0xb20) :: (F + 32) :: S, mem', rds⟩ buf ∧
      Tab mem' F ∧ wordAt mem' 64 = F + tabSize ∧ Frame 96 [(F, F + tabSize)] mem mem'
  ntt : ∀ (ret : Nat), (ret = 4407 ∨ ret = 4058) →
    ∀ (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (F a dst : Nat) (f : Nat → Nat),
    Tab mem F → Packed mem a f → (∀ k, k < 256 → f k < 2 * q) →
    96 ≤ a → 96 ≤ dst → a + 2080 < 2 ^ 32 → dst + 4096 < 2 ^ 32 → F + tabSize < 2 ^ 32 →
    Disj a 2080 dst 4096 → Disj a 2080 F tabSize → Disj dst 4096 F tabSize →
    ∃ mem', Run E ⟨12759, a :: (F + 32) :: dst :: ret :: S, mem, rds⟩ buf ⟨ret, S, mem', rds⟩ buf ∧
      Split mem' dst (transformN false (fun k => f k % q)) ∧ Frame 64 [(a + 32, a + 2080), (dst, dst + 4096)] mem mem'
  matvec : ∀ (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (F aRow zs t1 acc : Nat)
    (key : Key) (i : Nat) (z : Vec) (cHat : Array Nat),
    Tab mem F → (∀ j, j < 4 → Split mem (zs + 4096 * j) (z.getD j #[])) → Split mem (zs + 0x4000) cHat →
    KeyRow mem aRow key i → KeyPoly mem t1 (key.t.getD i #[]) →
    (∀ j k, j < 4 → k < 256 → ((key.a.getD i #[]).getD j #[]).getD k 0 < q) → (∀ k, k < 256 → (key.t.getD i #[]).getD k 0 < q) →
    wordAt mem acc = 64 → 96 ≤ acc → acc + 2080 < 2 ^ 32 → zs + 0x5000 < 2 ^ 32 → F + tabSize < 2 ^ 32 →
    Disj acc 2080 zs 0x5000 → Disj acc 2080 F tabSize →
    (∀ j, j < 4 → Disj acc 2080 (wordAt mem (aRow + 32 + 32 * j)) 1056) → Disj acc 2080 aRow 160 → Disj acc 2080 t1 1056 →
    Ex mem aRow zs t1 →
    ∃ mem', Run E ⟨16678, aRow :: zs :: t1 :: acc :: (F + 0xb20 + 256) :: 4215 :: S, mem, rds⟩ buf ⟨4215, S, mem', rds⟩ buf ∧
      Acc mem' acc (fun k => dotNoble (matrixInput .l44 key z i k) (cHat.getD k 0) ((key.t.getD i #[]).getD k 0)) ∧
      Frame 64 [(acc + 32, acc + 2080)] mem mem'
  invTail : ∀ (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (F row : Nat) (v : Poly),
    Tab mem F → Acc mem row v → wordAt mem row = 64 →
    96 ≤ row → row + 2080 < 2 ^ 32 → F + tabSize < 2 ^ 32 → Disj row 2080 F tabSize →
    ∃ mem', Run E ⟨21641, row :: (F + 0xb20) :: 4225 :: S, mem, rds⟩ buf ⟨4225, S, mem', rds⟩ buf ∧
      (∀ k, k < 256 → PhaseLane (lane (wordAt mem' (row + 32 + 32 * (k / 4))) (k % 4)) (invScaled (transformN true v) k)) ∧
      Frame 64 [(row + 32, row + 2080)] mem mem'

/-- L21c's interface gives `KS2` with no extra hypothesis. -/
theorem ks2_of_l21c (E : Env3) (Tab : (Nat → Nat) → Nat → Prop) (Split : (Nat → Nat) → Nat → Array Nat → Prop)
    (Acc : (Nat → Nat) → Nat → Poly → Prop) (K : KernelSpecsWith E Tab Split Acc) :
    KS2 E Tab Split Acc (fun _ _ _ _ => True) where
  tab_local := K.tab_local
  split_local := K.split_local
  acc_local := K.acc_local
  tables := fun S mem rds buf F h1 _ h3 => K.tables S mem rds buf F h1 h3
  ntt := K.ntt
  matvec := fun S mem rds buf F aRow zs t1 acc key i z cHat h1 h2 h3 h4 h5 h6 h7 h8 h9 h10 h11 h12 h13 h14 h15 h16
    h17 _ => K.matvec S mem rds buf F aRow zs t1 acc key i z cHat h1 h2 h3 h4 h5 h6 h7 h8 h9 h10 h11 h12 h13 h14 h15
      h16 h17
  invTail := K.invTail

/-- L21d's interface (L21c's with `96 ≤ F` and `MvExtra`) gives `KS2` with `Ex = MvExtra`. -/
theorem ks2_of_l21d (E : Env3) (Tab : (Nat → Nat) → Nat → Prop) (Split : (Nat → Nat) → Nat → Array Nat → Prop)
    (Acc : (Nat → Nat) → Nat → Poly → Prop) (K : L21d.K.KernelSpecsWith E Tab Split Acc) :
    KS2 E Tab Split Acc L21d.K.MvExtra where
  tab_local := K.tab_local
  split_local := K.split_local
  acc_local := K.acc_local
  tables := K.tables
  ntt := K.ntt
  matvec := K.matvec
  invTail := K.invTail

/-- The 192 bytes of row i of w1: the 6-bit UseHint values of the 256 coefficients, packed little-endian. -/
def rowBytes (r : Nat → Nat) (bits : Nat → Bool) : List Nat :=
  (emitLE 192 (packN 6 ((List.range 256).map fun k => hintNoble .l44 (r k) (bits k)))).map UInt8.toNat

/-- **`writePhaseHint44(hm, row, out, i)`** (entry 21654, return 4241): from the phases of r (`PhaseLane`, r < q)
    in the lanes of row and the hint bits of `hm`, the 192 bytes of row i of w1 at out + 32 + 192 i; memory
    changes only on [out + 32 + 192 i, out + 32 + 192 i + 218) (the last overlapping store writes 26 zero bytes
    past the row). -/
def WpRun (E : Env3) : Prop :=
  ∀ (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (hmw row out i : Nat) (r : Nat → Nat),
    wordAt mem row = 64 →
    (∀ k, k < 256 → r k < q ∧ PhaseLane (lane (wordAt mem (row + 32 + 32 * (k / 4))) (k % 4)) (r k)) →
    64 ≤ row → row + 2080 < 2 ^ 32 → i < 4 → out + 32 + 192 * i + 224 < 2 ^ 32 →
    Disj (out + 32 + 192 * i) 224 (row + 32) 2048 →
    ∃ mem', Run E ⟨21654, hmw :: row :: out :: i :: 4241 :: S, mem, rds⟩ buf ⟨4241, S, mem', rds⟩ buf ∧
      readMem mem' (out + 32 + 192 * i) 192 = rowBytes r (fun k => hmw.testBit k) ∧
      Frame 0 [(out + 32 + 192 * i, out + 32 + 192 * i + 218)] mem mem'

/-- The key pointers of `PubKey memory` lie above the scratch words. -/
structure Core2Lo (mem : Nat → Nat) (pk : Nat) : Prop where
  a0 : 96 ≤ wordAt mem pk
  a1 : ∀ i, i < 4 → 96 ≤ wordAt mem (wordAt mem pk + 32 + 32 * i)
  a2 : ∀ i j, i < 4 → j < 4 → 96 ≤ wordAt mem (wordAt mem (wordAt mem pk + 32 + 32 * i) + 32 + 32 * j)
  t0 : 96 ≤ wordAt mem (pk + 64)
  t1 : ∀ i, i < 4 → 96 ≤ wordAt mem (wordAt mem (pk + 64) + 32 + 32 * i)

/-- The four key polynomials of each row of Â are contiguous (stride 1056, the key blob layout). -/
def KeyContig (mem : Nat → Nat) (pk : Nat) : Prop :=
  ∀ i j, i < 4 → j < 4 → wordAt mem (wordAt mem (wordAt mem pk + 32 + 32 * i) + 32 + 32 * j) =
    wordAt mem (wordAt mem (wordAt mem pk + 32 + 32 * i) + 32) + 1056 * j

/-- L21c's `Core2Run` under `Core2Lo` and c below q. -/
def Core2RunE (X : Env6) : Prop :=
  ∀ (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (F pk mP L zp cp hm so sel : Nat) (key : Key)
    (mPr : Bytes) (x : Nat) (h : Rows) (c : Poly),
    Core2In mem F pk mP L zp cp hm key mPr x h c → Core2Lo mem pk → (∀ k, k < 256 → c k < q) →
    ∃ mem' F' wP, Run6 X ⟨3984, core2Stack pk zp cp hm mP so sel S, mem, rds⟩ buf
      ⟨2887, finStack wP pk mP so sel S, mem', rds⟩ buf ∧
      FinState mem' F' pk (wordAt mem (pk + 32)) mP L wP key.tr mPr (wN .l44 key x h c)

/-- L21c's `Core2Run` under `Core2Lo`, `KeyContig` and c below q (for L21d's interface). -/
def Core2RunEC (X : Env6) : Prop :=
  ∀ (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (F pk mP L zp cp hm so sel : Nat) (key : Key)
    (mPr : Bytes) (x : Nat) (h : Rows) (c : Poly),
    Core2In mem F pk mP L zp cp hm key mPr x h c → Core2Lo mem pk → KeyContig mem pk → (∀ k, k < 256 → c k < q) →
    ∃ mem' F' wP, Run6 X ⟨3984, core2Stack pk zp cp hm mP so sel S, mem, rds⟩ buf
      ⟨2887, finStack wP pk mP so sel S, mem', rds⟩ buf ∧
      FinState mem' F' pk (wordAt mem (pk + 32)) mP L wP key.tr mPr (wN .l44 key x h c)

end L22c

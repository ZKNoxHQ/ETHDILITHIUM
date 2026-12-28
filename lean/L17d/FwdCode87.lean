/- SPDX-License-Identifier: MIT
   L17d: frames of the generic ML-DSA-87 forward kernel (tests/generic/forward87.hex, L17d/FwdImage87).

   * `FwdCode87 E`: the frame runs the pinned kernel (its bytes from 0, its JUMPDESTs are jump destinations), as
     L12d's `FwdCode65`. Non-vacuity: `fwdCode87_nonvacuous`.
   * `fwd87Slice pc bs`: the kernel's bytes from pc are bs (one pass, for `decide`); `FwdCode87.at`/`.byte` turn it
     into `CodeAt`.

   Byte map of the 87 kernel (23618 bytes; checked in the kernel where used):
   [0, 9)        dispatch: CALLDATASIZE 644 XOR, JUMPI to the route at 19125 (as forward65);
   [9, 3816)     the ML-DSA-87 response decoder of DFQ87X2 (L5g `dec87Ops`, β = 120), then PUSH2 19116 JUMPI;
   [3820, 19116) the NTT body, byte for byte forward65's (L12e `bodyOps65`), RETURN(8, 3080) at 19115;
   19116         the rejection (the word 1);
   19125         the route: size 115 → hints (20625), size 128 → draw (19153), else CALLDATACOPY(32, 0, 2048) and
                 the challenge lift (20285);
   [19153, 20285) the 128-byte draw mode (Verity draw87.hex), falling into the lift;
   [20285, 20625) the challenge lift, byte for byte forward65's (KS forward.hex [10965, 11366)), JUMP 3820;
   [20625, 23618) the hint decoder: levels/hint4487.py `hint_code(20625, 87)` (L5i's decoder at another place). -/
import L17d.FwdImage87
import MLDSA.KS.Evm3
set_option autoImplicit false

namespace L17d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3

/-- **A frame of the generic ML-DSA-87 forward kernel**: its code from 0 and its jump destinations. -/
structure FwdCode87 (E : Env3) : Prop where
  code : CodeAt E.toEnv.code 0 fwd87Code
  jd : ∀ p, p ∈ fwd87JD → E.toEnv.jd p = true

/-- The bytes `bs` are the kernel from `pc` on (one pass over the list). -/
def fwd87Slice : Nat → List Nat → Bool
  | _, [] => true
  | pc, b :: bs => decide (pc < fwd87Len) && fwd87Byte pc == b && fwd87Slice (pc + 1) bs

theorem fwd87Code_getD (i : Nat) (hi : i < fwd87Len) : fwd87Code.getD i 0 = fwd87Byte i := by
  unfold fwd87Code
  rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hi]
  rfl

theorem fwd87Slice_get : ∀ (bs : List Nat) (pc : Nat), fwd87Slice pc bs = true → ∀ i, i < bs.length →
    pc + i < fwd87Len ∧ fwd87Byte (pc + i) = bs.getD i 0
  | [], _, _, i, hi => absurd hi (by simp)
  | b :: bs, pc, h, i, hi => by
    simp only [fwd87Slice, Bool.and_eq_true, decide_eq_true_eq, beq_iff_eq] at h
    obtain ⟨⟨h1, h2⟩, h3⟩ := h
    cases i with
    | zero => exact ⟨by omega, by simpa using h2⟩
    | succ i =>
      have := fwd87Slice_get bs (pc + 1) h3 i (by simp at hi; omega)
      rw [show pc + (i + 1) = pc + 1 + i by omega]
      exact ⟨this.1, by rw [this.2]; simp⟩

theorem FwdCode87.at {E : Env3} (F : FwdCode87 E) (pc : Nat) (bs : List Nat) (h : fwd87Slice pc bs = true) :
    CodeAt E.toEnv.code pc bs := by
  intro i hi
  obtain ⟨hlt, hb⟩ := fwd87Slice_get bs pc h i hi
  have := F.code (pc + i) (by unfold fwd87Code; simp; omega)
  rw [Nat.zero_add] at this
  rw [this, fwd87Code_getD _ hlt, hb]

theorem FwdCode87.byte {E : Env3} (F : FwdCode87 E) (pc o : Nat) (h : fwd87Slice pc [o] = true) :
    E.toEnv.code pc = o := by
  have := F.at pc [o] h 0 (by simp)
  simpa using this

/-- A frame running the kernel on calldata cd, its jump destinations exactly the JUMPDESTs. -/
def fwdW87 (cd : Nat → UInt8) (n : Nat) : Env3 :=
  { toEnv := ⟨fun p => fwd87Code.getD p 0, fun p => decide (p ∈ fwd87JD), cd, 0, fun _ _ => none⟩,
    cdsize := n, self := 0 }

/-- **`FwdCode87` is satisfiable**, for every calldata and size. -/
theorem fwdCode87_nonvacuous (cd : Nat → UInt8) (n : Nat) : FwdCode87 (fwdW87 cd n) :=
  ⟨fun i _ => by simp [fwdW87], fun p hp => by simp [fwdW87, hp]⟩

end L17d

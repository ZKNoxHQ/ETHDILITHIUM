/- SPDX-License-Identifier: MIT
   L20c: the memory of the context entry of the generic ML-DSA-65 verifier at pc 2417 (after `decode`, the five
   forward calls on z and the helper call on c~), with the free pointer P = 226 + |ctx| + |m|.

   `memZ5`: L19b's `memZ4` with the five answers Z0..Z4 at P + 832 + 3080 j. `mem2417`: with the free pointer
   P + 25664 at 64, the slot length 48 at P + 16232 and the helper's answer at P + 18080.
   Facts: bytes outside [96, P + 16232) (`mem2417_bytes`), the words of the challenge stage, the hint and z
   answers (`RowsAt`), the transcript length at 128 and the bytes 0 ‖ |ctx| ‖ ctx ‖ m at 224. -/
import L20c.TailMu
import L19b.Early65
import L12h.Accept

set_option autoImplicit false

namespace L20c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Wire L12 L12b L12g
open L19b L19b.C65 L12h

/-! ### Bytes on a set of addresses -/

def BytesOn (p : Nat → Prop) (M : Nat → Nat) : Prop := ∀ a, p a → M a < 256

theorem bo_wm {p : Nat → Prop} {M : Nat → Nat} (h : BytesOn p M) (b : Nat) (L : List Nat) (hL : ∀ v ∈ L, v < 256) :
    BytesOn p (writeMem M b L) := by
  intro a ha
  by_cases hin : b ≤ a ∧ a < b + L.length
  · rw [MLDSA.KS.Q.wm_in _ _ _ _ hin.1 hin.2]; exact L12h.getD_lt256 L hL _
  · rw [MLDSA.KS.Q.wm_out _ _ _ _ (by omega)]; exact h a ha

theorem bo_wmo {p : Nat → Prop} {M : Nat → Nat} (h : BytesOn p M) (b : Nat) (L : List Nat)
    (hd : ∀ a, p a → a < b ∨ b + L.length ≤ a) : BytesOn p (writeMem M b L) := by
  intro a ha
  rw [MLDSA.KS.Q.wm_out _ _ _ _ (hd a ha)]; exact h a ha

theorem bo_ms {p : Nat → Prop} {M : Nat → Nat} (h : BytesOn p M) (b v : Nat) : BytesOn p (mstore M b v) := by
  intro a ha
  unfold mstore
  split
  · exact Nat.mod_lt _ (by decide)
  · exact h a ha

theorem cdB_lt (cd : Nat → UInt8) (a n : Nat) : ∀ v ∈ cdB cd a n, v < 256 := by
  intro v hv
  simp only [cdB, List.mem_map] at hv
  obtain ⟨_, _, rfl⟩ := hv
  exact UInt8.toNat_lt _

theorem take_lt (L : List Nat) (n : Nat) (h : ∀ v ∈ L, v < 256) : ∀ v ∈ L.take n, v < 256 :=
  fun v hv => h v (List.mem_of_mem_take hv)

theorem memT4_bytes (cd : Nat → UInt8) (dC dM cl ml sg : Nat) : BytesOn (fun _ => True) (memT4 cd dC dM cl ml sg) := by
  unfold memT4
  refine bo_wm (bo_ms (bo_ms (bo_wm (bo_wm (bo_ms (bo_ms (fun _ _ => by decide) _ _) _ _) _ _ (cdB_lt _ _ _)) _ _
    (cdB_lt _ _ _)) _ _) _ _) _ _ ?_
  intro v hv
  simp only [hintIn, List.mem_map] at hv
  obtain ⟨_, _, rfl⟩ := hv
  exact UInt8.toNat_lt _

/-! ### The memory at pc 2417 -/

/-- `memZ4` with the five forward answers on z. -/
def memZ5 (cd : Nat → UInt8) (dC dM cl ml sg : Nat) (Bh Z0 Z1 Z2 Z3 Z4 : List Nat) : Nat → Nat :=
  writeMem (writeMem (writeMem (writeMem (writeMem (memZ4 cd dC dM cl ml sg Bh) (226 + cl + ml + 832) (Z0.take 3080))
    (226 + cl + ml + 832 + 3080 * 1) (Z1.take 3080)) (226 + cl + ml + 832 + 3080 * 2) (Z2.take 3080))
    (226 + cl + ml + 832 + 3080 * 3) (Z3.take 3080)) (226 + cl + ml + 832 + 3080 * 4) (Z4.take 3080)

/-- The memory at pc 2417. -/
def mem2417 (cd : Nat → UInt8) (dC dM cl ml sg : Nat) (Bh Z0 Z1 Z2 Z3 Z4 out : List Nat) : Nat → Nat :=
  writeMem (mstore (mstore (memZ5 cd dC dM cl ml sg Bh Z0 Z1 Z2 Z3 Z4) 64 (226 + cl + ml + 25664))
    (226 + cl + ml + 16232) 48) (226 + cl + ml + 18080) (out.take 136)

section
variable (cd : Nat → UInt8) (dC dM cl ml sg : Nat) (Bh Z0 Z1 Z2 Z3 Z4 out : List Nat)

theorem tl3080 (Z : List Nat) : (Z.take 3080).length ≤ 3080 := List.length_take_le _ _

theorem memZ5_out (a : Nat) (h : a < 226 + cl + ml + 832 ∨ 226 + cl + ml + 16232 ≤ a) :
    memZ5 cd dC dM cl ml sg Bh Z0 Z1 Z2 Z3 Z4 a = memZ4 cd dC dM cl ml sg Bh a := by
  have := tl3080 Z0; have := tl3080 Z1; have := tl3080 Z2; have := tl3080 Z3; have := tl3080 Z4
  unfold memZ5
  rw [MLDSA.KS.Q.wm_out _ _ _ _ (by omega), MLDSA.KS.Q.wm_out _ _ _ _ (by omega), MLDSA.KS.Q.wm_out _ _ _ _ (by omega),
    MLDSA.KS.Q.wm_out _ _ _ _ (by omega), MLDSA.KS.Q.wm_out _ _ _ _ (by omega)]

theorem mem2417_mid (a : Nat) (h1 : 96 ≤ a) (h2 : a < 226 + cl + ml + 16232) :
    mem2417 cd dC dM cl ml sg Bh Z0 Z1 Z2 Z3 Z4 out a = memZ5 cd dC dM cl ml sg Bh Z0 Z1 Z2 Z3 Z4 a := by
  unfold mem2417
  rw [MLDSA.KS.Q.wm_out _ _ _ _ (Or.inl (by omega)), MLDSA.KS.Rec.mstore_out _ _ _ _ (Or.inl h2),
    MLDSA.KS.Rec.mstore_out _ _ _ _ (Or.inr (by omega))]

theorem memZ4_T (a : Nat) (h : a < 226 + cl + ml + 640) : memZ4 cd dC dM cl ml sg Bh a = memT4 cd dC dM cl ml sg a := by
  unfold memZ4
  rw [MLDSA.KS.Q.wm_out _ _ _ _ (Or.inl (by omega)), MLDSA.KS.Q.wm_out _ _ _ _ (Or.inl h)]

theorem mem2417_bytes (hout : ∀ v ∈ out, v < 256) :
    BytesOn (fun a => a < 96 ∨ 226 + cl + ml + 16232 ≤ a) (mem2417 cd dC dM cl ml sg Bh Z0 Z1 Z2 Z3 Z4 out) := by
  have h4 : BytesOn (fun a => a < 96 ∨ 226 + cl + ml + 16232 ≤ a) (memZ4 cd dC dM cl ml sg Bh) := by
    unfold memZ4
    refine bo_wm (bo_wmo (fun a _ => memT4_bytes cd dC dM cl ml sg a trivial) _ _ ?_) _ _ (cdB_lt _ _ _)
    intro a ha; have := List.length_take_le 192 Bh; omega
  have h5 : BytesOn (fun a => a < 96 ∨ 226 + cl + ml + 16232 ≤ a) (memZ5 cd dC dM cl ml sg Bh Z0 Z1 Z2 Z3 Z4) := by
    intro a ha
    rw [memZ5_out _ _ _ _ _ _ _ _ _ _ _ _ a (by omega)]
    exact h4 a ha
  unfold mem2417
  exact bo_wm (bo_ms (bo_ms h5 _ _) _ _) _ _ (take_lt _ _ hout)

theorem mem2417_64 (hb : cl + ml < 2^32) :
    wordAt (mem2417 cd dC dM cl ml sg Bh Z0 Z1 Z2 Z3 Z4 out) 64 = 226 + cl + ml + 25664 := by
  unfold mem2417
  rw [wordAt_eq]
  have e : wordN 32 (writeMem (mstore (mstore (memZ5 cd dC dM cl ml sg Bh Z0 Z1 Z2 Z3 Z4) 64 (226 + cl + ml + 25664))
      (226 + cl + ml + 16232) 48) (226 + cl + ml + 18080) (out.take 136)) 64 =
      wordN 32 (mstore (memZ5 cd dC dM cl ml sg Bh Z0 Z1 Z2 Z3 Z4) 64 (226 + cl + ml + 25664)) 64 := by
    apply L12h.wordN_congr'
    intro t ht
    rw [MLDSA.KS.Q.wm_out _ _ _ _ (Or.inl (by omega)), MLDSA.KS.Rec.mstore_out _ _ _ _ (Or.inl (by omega))]
  rw [e, ← wordAt_eq, rd_same]
  exact Nat.mod_eq_of_lt (by omega)

theorem mem2417_48 : wordAt (mem2417 cd dC dM cl ml sg Bh Z0 Z1 Z2 Z3 Z4 out) (226 + cl + ml + 16232) = 48 := by
  unfold mem2417
  rw [wordAt_eq]
  have e : wordN 32 (writeMem (mstore (mstore (memZ5 cd dC dM cl ml sg Bh Z0 Z1 Z2 Z3 Z4) 64 (226 + cl + ml + 25664))
      (226 + cl + ml + 16232) 48) (226 + cl + ml + 18080) (out.take 136)) (226 + cl + ml + 16232) =
      wordN 32 (mstore (mstore (memZ5 cd dC dM cl ml sg Bh Z0 Z1 Z2 Z3 Z4) 64 (226 + cl + ml + 25664))
      (226 + cl + ml + 16232) 48) (226 + cl + ml + 16232) := by
    apply wordN_congr'
    intro t ht
    rw [MLDSA.KS.Q.wm_out _ _ _ _ (Or.inl (by omega))]
  rw [e, ← wordAt_eq, rd_same]

theorem mem2417_ct : readMem (mem2417 cd dC dM cl ml sg Bh Z0 Z1 Z2 Z3 Z4 out) (226 + cl + ml + 16264) 48 =
    cdB cd sg 48 := by
  unfold readMem cdB
  apply List.map_congr_left
  intro t ht
  rw [List.mem_range] at ht
  unfold mem2417
  rw [MLDSA.KS.Q.wm_out _ _ _ _ (Or.inl (by omega)), MLDSA.KS.Rec.mstore_out _ _ _ _ (Or.inr (by omega)),
    MLDSA.KS.Rec.mstore_out _ _ _ _ (Or.inr (by omega)), memZ5_out _ _ _ _ _ _ _ _ _ _ _ _ _ (Or.inr (by omega))]
  unfold memZ4
  rw [MLDSA.KS.Q.wm_in _ _ _ _ (by omega) (by simp [cdB]; omega)]
  simp only [cdB]
  rw [show 226 + cl + ml + 16264 + t - (226 + cl + ml + 16264) = t by omega,
    MLDSA.KS.Host.getD_range_map 3248 _ t (by omega)]

theorem mem2417_str (hl : out.length = 136) (j : Nat) (hj : j < 136) :
    mem2417 cd dC dM cl ml sg Bh Z0 Z1 Z2 Z3 Z4 out (226 + cl + ml + 18080 + j) = out.getD j 0 := by
  unfold mem2417
  rw [writeMem_in _ _ _ _ (by rw [List.length_take]; omega), MLDSA.KS.Host.getD_take' _ _ _ _ hj]

theorem memZ5_hint (hBl : Bh.length = 192) (x : Nat) (hx : x < 192) :
    memZ5 cd dC dM cl ml sg Bh Z0 Z1 Z2 Z3 Z4 (226 + cl + ml + 640 + x) = Bh.getD x 0 := by
  rw [memZ5_out _ _ _ _ _ _ _ _ _ _ _ _ _ (Or.inl (by omega))]
  unfold memZ4
  rw [MLDSA.KS.Q.wm_out _ _ _ _ (Or.inl (by omega)), writeMem_in _ _ _ _ (by rw [List.length_take]; omega),
    MLDSA.KS.Host.getD_take' _ _ _ _ hx]

theorem memZ5_z (h0 : Z0.length = 3080) (h1 : Z1.length = 3080) (h2 : Z2.length = 3080) (h3 : Z3.length = 3080)
    (h4 : Z4.length = 3080) (j x : Nat) (hj : j < 5) (hx : x < 3080) :
    memZ5 cd dC dM cl ml sg Bh Z0 Z1 Z2 Z3 Z4 (226 + cl + ml + 832 + 3080 * j + x) = (zf Z0 Z1 Z2 Z3 Z4 j).getD x 0 := by
  have t : ∀ L : List Nat, L.length = 3080 → (L.take 3080).length = 3080 := fun L h => by rw [List.length_take]; omega
  unfold memZ5
  match j, hj with
  | 0, _ =>
    rw [MLDSA.KS.Q.wm_out _ _ _ _ (Or.inl (by omega)), MLDSA.KS.Q.wm_out _ _ _ _ (Or.inl (by omega)),
      MLDSA.KS.Q.wm_out _ _ _ _ (Or.inl (by omega)), MLDSA.KS.Q.wm_out _ _ _ _ (Or.inl (by omega)),
      show 226 + cl + ml + 832 + 3080 * 0 + x = 226 + cl + ml + 832 + x by omega,
      writeMem_in _ _ _ _ (by rw [t _ h0]; exact hx), MLDSA.KS.Host.getD_take' _ _ _ _ hx]; rfl
  | 1, _ =>
    rw [MLDSA.KS.Q.wm_out _ _ _ _ (Or.inl (by omega)), MLDSA.KS.Q.wm_out _ _ _ _ (Or.inl (by omega)),
      MLDSA.KS.Q.wm_out _ _ _ _ (Or.inl (by omega)),
      writeMem_in _ _ _ _ (by rw [t _ h1]; exact hx), MLDSA.KS.Host.getD_take' _ _ _ _ hx]; rfl
  | 2, _ =>
    rw [MLDSA.KS.Q.wm_out _ _ _ _ (Or.inl (by omega)), MLDSA.KS.Q.wm_out _ _ _ _ (Or.inl (by omega)),
      writeMem_in _ _ _ _ (by rw [t _ h2]; exact hx), MLDSA.KS.Host.getD_take' _ _ _ _ hx]; rfl
  | 3, _ =>
    rw [MLDSA.KS.Q.wm_out _ _ _ _ (Or.inl (by omega)),
      writeMem_in _ _ _ _ (by rw [t _ h3]; exact hx), MLDSA.KS.Host.getD_take' _ _ _ _ hx]; rfl
  | 4, _ =>
    rw [writeMem_in _ _ _ _ (by rw [t _ h4]; exact hx), MLDSA.KS.Host.getD_take' _ _ _ _ hx]; rfl

theorem memT4_128 (hb : cl + ml < 2^32) : wordAt (memT4 cd dC dM cl ml sg) 128 = 66 + cl + ml := by
  unfold memT4
  rw [wordAt_eq]
  have e : wordN 32 (writeMem (mstore (mstore (writeMem (writeMem (mstore M0 224 (wshl 240 cl)) 226 (cdB cd dC cl))
      (226 + cl) (cdB cd dM ml)) 128 (66 + (cl + ml))) 64 (226 + cl + ml)) (226 + cl + ml + 640) (hintIn cd sg)) 128 =
      wordN 32 (mstore (writeMem (writeMem (mstore M0 224 (wshl 240 cl)) 226 (cdB cd dC cl))
      (226 + cl) (cdB cd dM ml)) 128 (66 + (cl + ml))) 128 := by
    apply wordN_congr'
    intro t ht
    rw [MLDSA.KS.Q.wm_out _ _ _ _ (Or.inl (by omega)), MLDSA.KS.Rec.mstore_out _ _ _ _ (Or.inr (by omega))]
  rw [e, ← wordAt_eq, rd_same, Nat.mod_eq_of_lt (by omega)]
  omega

theorem memT4_224 (ctx msg : Bytes) (hcl : cl = ctx.length) (hml : ml = msg.length) (hc : cl ≤ 255)
    (hctx : ∀ i, i < cl → (cd (dC + i)).toNat = (ctx.getD i 0).toNat)
    (hmsg : ∀ i, i < ml → (cd (dM + i)).toNat = (msg.getD i 0).toNat) (j : Nat) (hj : j < 2 + cl + ml) :
    memT4 cd dC dM cl ml sg (224 + j) % 256 = ((([0, UInt8.ofNat ctx.length] ++ ctx) ++ msg).getD j 0).toNat := by
  unfold memT4
  rw [MLDSA.KS.Q.wm_out _ _ _ _ (Or.inl (by omega)), MLDSA.KS.Rec.mstore_out _ _ _ _ (Or.inr (by omega)),
    MLDSA.KS.Rec.mstore_out _ _ _ _ (Or.inr (by omega))]
  subst hcl hml
  by_cases h2 : j < 2
  · rw [MLDSA.KS.Q.wm_out _ _ _ _ (Or.inl (by omega)), MLDSA.KS.Q.wm_out _ _ _ _ (Or.inl (by omega))]
    unfold mstore
    rw [if_pos ⟨by omega, by omega⟩]
    unfold wshl
    rw [if_pos (by decide)]
    match j, h2 with
    | 0, _ =>
      show _ = ((UInt8.ofNat 0 :: UInt8.ofNat ctx.length :: (ctx ++ msg)).getD 0 0).toNat
      simp only [List.getD_cons_zero]
      show (ctx.length * 2 ^ 240 % MLDSA.KS.W / 256 ^ (224 + 31 - (224 + 0)) % 256) % 256 = 0
      unfold MLDSA.KS.W
      omega
    | 1, _ =>
      show _ = ((UInt8.ofNat 0 :: UInt8.ofNat ctx.length :: (ctx ++ msg)).getD 1 0).toNat
      simp only [List.getD_cons_succ, List.getD_cons_zero]
      show (ctx.length * 2 ^ 240 % MLDSA.KS.W / 256 ^ (224 + 31 - (224 + 1)) % 256) % 256 = (UInt8.ofNat ctx.length).toNat
      rw [toNat_ofNat_mod]
      unfold MLDSA.KS.W
      omega
  · have hg : ((([0, UInt8.ofNat ctx.length] ++ ctx) ++ msg).getD j 0) = (ctx ++ msg).getD (j - 2) 0 := by
      obtain ⟨k, rfl⟩ : ∃ k, j = k + 2 := ⟨j - 2, by omega⟩
      simp only [List.cons_append, List.nil_append, List.getD_cons_succ]
      rfl
    rw [hg]
    by_cases h3 : j - 2 < ctx.length
    · rw [MLDSA.KS.Q.wm_out _ _ _ _ (Or.inl (by omega)), MLDSA.KS.Q.wm_in _ _ _ _ (by omega) (by simp [cdB]; omega)]
      simp only [cdB]
      rw [MLDSA.KS.Host.getD_range_map _ _ _ (by omega), show 224 + j - 226 = j - 2 by omega, hctx _ h3,
        Nat.mod_eq_of_lt (UInt8.toNat_lt _), List.getD_eq_getElem?_getD (l := ctx ++ msg),
        List.getElem?_append_left h3, ← List.getD_eq_getElem?_getD]
    · rw [MLDSA.KS.Q.wm_in _ _ _ _ (by omega) (by simp [cdB]; omega)]
      simp only [cdB]
      rw [MLDSA.KS.Host.getD_range_map _ _ _ (by omega), show 224 + j - (226 + ctx.length) = j - 2 - ctx.length by omega,
        hmsg _ (by omega), Nat.mod_eq_of_lt (UInt8.toNat_lt _), List.getD_eq_getElem?_getD (l := ctx ++ msg),
        List.getElem?_append_right (by omega), ← List.getD_eq_getElem?_getD]

end

end L20c

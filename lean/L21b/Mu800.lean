/- SPDX-License-Identifier: MIT
   L21b: **the 800-byte transcript path of the context entry of the generic ML-DSA-44 verifier** (L20d's open
   obligation `L20d.Mu800`, pc 2216 -> 2419 through `_shake256Prefix64Compact`), for every immutables hp hh fw mx:
   tr copied at 160 and the state taken at the free pointer st and cleared (`m8a`), four full blocks
   (`blocks_run`), the fifth full block and the padded rest built at st + 800 (`block_pad`), the padded block, the
   squeeze of μ into q and q + 32 and the helper on μ ‖ w1 (`block_last`). The permutation is the helper on 800
   bytes (`Helper170Ans.perm`); the cells of the memory are bytes only on the transcript and the state (L20e's
   clamp `In8`), the rows of w1 at q + 64 are words (only their low bytes are hashed). -/
import L21b.SBlock
import L20d.Accept

set_option autoImplicit false
set_option maxHeartbeats 2000000

namespace L21b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Host L17a
open L17e (SubCalls44 helper_shake)
open L20e.S (B8 In8)

/-- `absorbM` peeled from the end. -/
theorem absorbM_last (P : (Nat → Nat) → Nat → Nat) : ∀ (n : Nat) (S : Nat → Nat) (M : Nat → Nat) (ptr : Nat),
    absorbM P (n + 1) S M ptr = P (xorBlock (absorbM P n S M ptr) (readMem M (ptr + 136 * n) 136)) := by
  intro n
  induction n with
  | zero => intro S M ptr; rfl
  | succ n ih =>
    intro S M ptr
    show absorbM P (n + 1) (P (xorBlock S (readMem M ptr 136))) M (ptr + 136) = _
    rw [ih]
    rw [show ptr + 136 + 136 * n = ptr + 136 * (n + 1) by omega]
    rfl

theorem e_wadd_tr : wadd 128 32 = 160 := by decide
theorem e_wadd_cd : wadd 164 0x52a0 = 21316 := by decide
theorem e_wadd_160 : wadd 32 128 = 160 := by decide

set_option maxRecDepth 200000 in
/-- **`L20d.Mu800`**: the 800-byte transcript path, for all immutables. -/
theorem mu800_44 (hp hh fw mx : Nat) : L20d.Mu800 hp hh fw mx := by
  intro F C SC cdz q sg sel S M4 o3 Tr hTl htl hw hTr htr W hWl hW hq1 hq2
  have HA := L17e.helper170Ans_img SC
  rw [hTl] at htl hw
  subst htl
  let TRB : List Nat := (List.range 64).map fun i => (F.toEnv.cd (21316 + i)).toNat
  have hTRB : TRB.length = 64 := by simp [TRB]
  obtain ⟨st, hstv⟩ : ∃ st, st = wordAt M4 64 := ⟨_, rfl⟩
  have hst1 : 160 + 800 + 832 ≤ st := by omega
  have hst2 : st + 2^20 < 2^32 := by omega
  generalize hMt : writeMem M4 160 TRB = Mt
  have hfMt : ∀ x, x < 160 ∨ 224 ≤ x → Mt x = M4 x := by
    intro x h1
    rw [← hMt, writeMem_out _ _ _ _ (by rw [hTRB]; omega)]
  have hwt : wordAt Mt 128 = 800 := by
    rw [← hw]; exact Rec.wordAt_congr _ _ _ (fun j hj => hfMt _ (by omega))
  have hft : wordAt Mt 64 = st := by
    rw [hstv]; exact Rec.wordAt_congr _ _ _ (fun j hj => hfMt _ (by omega))
  -- tr at the transcript, the state at the free pointer, the loop head on the first block
  have r0 := L20d.T.m8a F hp hh fw mx C 1 1 hp (160 + 800) sg sel S M4 192 o3 (by decide)
    (by rw [e_wadd_tr, e_wadd_cd]; show wsub (wordAt (writeMem M4 160 TRB) 128) 800 = 0; rw [hMt, hwt]; decide)
    (by
      rw [e_wadd_tr, e_wadd_cd]
      show wor (if wadd 800 (wordAt (writeMem M4 160 TRB) 64) < wordAt (writeMem M4 160 TRB) 64 then 1 else 0)
        (if 0xffffffffffffffff < wadd 800 (wordAt (writeMem M4 160 TRB) 64) then 1 else 0) = 0
      rw [hMt, hft, Rec.wadd_small 800 st (by omega), if_neg (by omega), if_neg (by omega)]
      decide)
    (by
      rw [e_wadd_tr, e_wadd_cd]
      show (if wordAt (writeMem (mstore (writeMem M4 160 TRB) 64 (wadd 800 (wordAt (writeMem M4 160 TRB) 64)))
        (wordAt (writeMem M4 160 TRB) 64) ((List.range 800).map fun i => (F.toEnv.cd (F.cdsize + i)).toNat)) 128 < 136
        then 1 else 0) = 0
      rw [hMt, hft, Rec.wadd_small 800 st (by omega)]
      have : wordAt (writeMem (mstore Mt 64 (800 + st)) st
          ((List.range 800).map fun i => (F.toEnv.cd (F.cdsize + i)).toNat)) 128 = 800 := by
        rw [← hwt]
        exact Rec.wordAt_congr _ _ _ (fun j hj => by
          rw [wm_out_map _ _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega)])
      rw [this]
      decide)
  rw [e_wadd_tr, e_wadd_cd, e_wadd_160] at r0
  change Run F ⟨2216, _, M4, 192⟩ o3 ⟨4473, _, writeMem (mstore (writeMem M4 160 TRB) 64
    (wadd 800 (wordAt (writeMem M4 160 TRB) 64))) (wordAt (writeMem M4 160 TRB) 64)
    ((List.range 800).map fun i => (F.toEnv.cd (F.cdsize + i)).toNat), 192⟩ o3 at r0
  rw [hMt, hft, Rec.wadd_small 800 st (by omega)] at r0
  generalize hM0 : writeMem (mstore Mt 64 (800 + st)) st ((List.range 800).map fun i => (F.toEnv.cd (F.cdsize + i)).toNat)
    = M0 at r0
  have hf0 : ∀ x, (x < 64 ∨ 96 ≤ x) → (x < st ∨ st + 800 ≤ x) → M0 x = Mt x := by
    intro x h1 h2
    rw [← hM0, wm_out_map _ _ _ _ _ h2, Rec.mstore_out _ _ _ _ (by omega)]
  have hw0 : wordAt M0 128 = 800 := by
    rw [← hwt]; exact Rec.wordAt_congr _ _ _ (fun j hj => hf0 _ (by omega) (by omega))
  rw [hw0, Rec.wadd_small 160 0 (by decide), Nat.add_zero, if_neg (by decide)] at r0
  have hTRb : ∀ x, 160 ≤ x → x < 224 → Mt x = (Tr.getD (x - 160) 0).toNat := by
    intro x h1 h2
    rw [← hMt, wm_in _ _ _ _ h1 (by rw [hTRB]; omega)]
    simp only [TRB]
    rw [getD_range_map 64 _ _ (by omega), htr _ (by omega)]
  have hB0 : B8 st (st + 800) M0 := by
    intro x hx
    rcases hx with ⟨h1, h2⟩ | ⟨h1, h2⟩
    · rw [hf0 x (by omega) (by omega)]
      by_cases h3 : x < 224
      · rw [hTRb x h1 h3]; exact UInt8.toNat_lt _
      · rw [hfMt x (Or.inr (by omega)), show x = 160 + (x - 160) by omega, hTr _ (by omega) (by omega)]
        exact UInt8.toNat_lt _
    · rw [← hM0, wm_in_map _ _ _ _ _ h1 (by omega)]
      exact UInt8.toNat_lt _
  have hSt0 : StAt M0 st (fun _ => 0) := by
    intro i hi
    apply Rec.wordAt_bytes _ _ _ (Nat.two_pow_pos _)
    intro j hj
    rw [← hM0, wm_in_map _ _ _ _ _ (by omega) (by omega), cdz _ (by omega), bt_zero]
    rfl
  have hfp0 : wordAt M0 64 = st + 800 := by
    rw [show st + 800 = 800 + st by omega]
    apply Rec.wordAt_bytes _ _ _ (by omega)
    intro j hj
    rw [← hM0, wm_out_map _ _ _ _ _ (by omega), Rec.mstore_in _ _ _ _ hj]
  -- four full blocks
  obtain ⟨M5, rds5, buf5, r5, hSt5, hM5, hf5⟩ := blocks_run C keccakF HA.perm (fun S _ i => keccakF_lt S i)
    st (160 + 800) sg sel S (by omega) (by omega) 4 160 800 M0 192 o3 (fun _ => 0) hB0 hSt0
    (fun _ => Nat.two_pow_pos _) (by decide) (by decide) (by decide) (by decide)
  have hS5 := L20e.S.absorbM_lt8 keccakF (fun S _ i => keccakF_lt S i) st 4 (fun _ => 0) M0 160 hB0 (by decide)
    (by decide) (fun _ => Nat.two_pow_pos _)
  have hfp5 : wordAt M5 64 = st + 800 := by
    rw [← hfp0]; exact Rec.wordAt_congr _ _ _ (fun j hj => hf5 _ (by omega))
  -- the fifth full block and the padded rest
  obtain ⟨M6, r6, hSt6, hM6, hpad6, hf6⟩ := block_pad C keccakF HA.perm (fun S _ i => keccakF_lt S i) cdz st
    (160 + 136 * 4) (800 - 136 * 4) (160 + 800) sg sel S M5 rds5 buf5 _ hM5 hSt5 hS5 (by omega) (by omega) hfp5
    (by decide) (by decide) (by decide) (by decide)
  -- the transcript and μ
  have hb0 : ∀ v ∈ readMem M0 160 800, v < 256 := by
    intro v hv
    simp only [readMem, List.mem_map, List.mem_range] at hv
    obtain ⟨j, hj, rfl⟩ := hv
    exact hB0 _ (Or.inl ⟨by omega, by omega⟩)
  have eTx : readMem M0 160 800 = Tr.map UInt8.toNat := by
    rw [rm_ext M0 Mt 160 160 800 (fun j hj => hf0 _ (by omega) (by omega)), ← hMt, ← hTl]
    exact L20d.mu_inS Tr TRB hTRB (fun i hi => by simp only [TRB]; rw [getD_range_map 64 _ i hi]; exact htr i hi)
      M4 (by omega) hTr
  have e5 : readMem M5 (160 + 136 * 4) 136 = readMem M0 (160 + 136 * 4) 136 :=
    rm_ext _ _ _ _ _ (fun j hj => hf5 _ (by omega))
  have e6 : readMem M5 (160 + 136 * 4 + 136) (800 - 136 * 4 - 136) = readMem M0 (160 + 136 * 5) 120 :=
    rm_ext _ _ _ _ _ (fun j hj => hf5 _ (by omega))
  rw [e5, ← absorbM_last keccakF 4 (fun _ => 0) M0 160] at hSt6 r6
  rw [e6] at hpad6
  generalize hS' : keccakF (xorBlock (absorbM keccakF 5 (fun _ => 0) M0 160) (readMem M6 (st + 800) 136)) = S'
  have hsq : squeeze S' 64 = (shake256 Tr 64).map UInt8.toNat := by
    rw [shake256_shakeP _ _ (by decide), ← eTx, ← hS', hpad6]
    unfold shakeP absorb
    rw [rm_length, show (800 : Nat) / 136 = 5 from rfl]
    have e := absorbN_mem keccakF 5 (fun _ => 0) M0 160 120
    rw [show 136 * 5 + 120 = 800 from rfl] at e
    rw [e]
  have hS6 : ∀ i, absorbM keccakF 5 (fun _ => 0) M0 160 i < 2^64 :=
    L20e.S.absorbM_lt8 keccakF (fun S _ i => keccakF_lt S i) st 5 (fun _ => 0) M0 160 hB0 (by decide)
      (by decide) (fun _ => Nat.two_pow_pos _)
  -- the padded block, μ at q and the helper on μ ‖ w1
  let mu := shake256 Tr 64
  let T := shake256 (mu ++ W) 136
  have hml : mu.length = 64 := shake256_length _ _
  have hcall : ∀ N : Nat → Nat, readMem N (160 + 800) 64 = squeeze S' 64 →
      (∀ x, (x < 160 + 800 ∨ 160 + 800 + 64 ≤ x) → (x < st ∨ st + 800 ≤ x) → N x = M6 x) →
      F.toEnv.call hp (readMem N (160 + 800) 832) = some (T.map UInt8.toNat) := by
    intro N hN hfrN
    rw [hsq] at hN
    have hfi := L20d.fin_inG (160 + 800) N mu W hml hWl
      (fun j hj => by
        have := (rm_eq_iff _ _ _ _ (by rw [List.length_map]; exact hml)).mp hN j hj
        rw [this, L12h.getD_map_toNat])
      (fun x hx => by
        rw [hfrN _ (Or.inr (by omega)) (Or.inl (by omega)), hf6 _ (Or.inl (by omega)), hf5 _ (Or.inl (by omega)),
          hf0 _ (Or.inr (by omega)) (Or.inl (by omega)), hfMt _ (Or.inr (by omega))]
        exact hW x hx)
    rw [helper_shake SC L12h.helperSpec170_img _ (by rw [L12h.rm_length']; decide)
      (by rw [L12h.rm_length']; decide), hfi, shakeK_shake256]
  obtain ⟨N, r7, -, -⟩ := block_last C keccakF HA.perm (fun S _ i => keccakF_lt S i) st (800 - 136 * 4 - 136)
    (160 + 800) sg sel S M6 800 _ (absorbM keccakF 5 (fun _ => 0) M0 160) hM6 hSt6 hS6 (by omega) (by omega)
    (by decide) (T.map UInt8.toNat) (by rw [hS']; exact hcall)
  rw [List.length_map, shake256_length] at r7
  exact ⟨N, run_trans r0 (run_trans r5 (run_trans r6 r7))⟩

end L21b

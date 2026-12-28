/- SPDX-License-Identifier: MIT
   L20d: the frame of the context entry of the generic ML-DSA-44 verifier from pc 0 to pc 1969 on accepted hints
   and an in-range response, with the free pointer P = 226 + |ctx| + |m| symbolic (L19b's `to_hint4`,
   `hint_to_z14`, `z_step4_*` and the generated `cDec`), and the facts on its memory used by the challenge stage
   (`chal44s`) and the tail. The slot of the challenge stage is P + 13152. -/
import L20d.Chal
import L20d.TailM
import L19b.Paths44
import L19b.Decode44
set_option autoImplicit false

namespace L20d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q
open MLDSA.KS.L5e (ZRange44)
open MLDSA.KS.Host (SigAt shakeK shakeK_lt shakeK_length)
open L12g (FwdOut65 M0 Helper170Ans)
open L12i (wm_hi mstore_lt_hi)
open L17a (Frame44 VCode44)
open L17e (SubCalls44 hintIn44 polyIn44 hintIn44_len fwd_hints_some fwd_dec_good M0_byte mstore_byte)
open L19b (verifyCtxInput)
open L19b.C44 (dS dC dM cdB memT4 memZ4 memZ4_read zread4_keep to_hint4 hint_to_z14 z_step4_1 z_step4_2 z_step4_3
  hint_idx4 hint_cnt4 good_iff4 sigAt_vc cDec)
open L20d.J (wa)

/-- The memory after the four forward calls on the response polynomials. -/
def memF (cd : Nat → UInt8) (dC dM cl ml sg : Nat) (Bh Z0 Z1 Z2 Z3 : List Nat) : Nat → Nat :=
  writeMem (writeMem (writeMem (writeMem (memZ4 cd dC dM cl ml sg Bh) ((226 + cl + ml) + 832) (Z0.take 3080))
    ((226 + cl + ml) + 832 + 3080 * 1) (Z1.take 3080)) ((226 + cl + ml) + 832 + 3080 * 2) (Z2.take 3080))
    ((226 + cl + ml) + 832 + 3080 * 3) (Z3.take 3080)

/-- The memory at pc 1969 (slot sl = P + 13152, the free pointer at sl + 8384, the helper's answer at sl + 1848). -/
def memC4 (cd : Nat → UInt8) (dC dM cl ml sg : Nat) (Bh Z0 Z1 Z2 Z3 : List Nat) : Nat → Nat :=
  writeMem (mstore (mstore (memF cd dC dM cl ml sg Bh Z0 Z1 Z2 Z3) 64 ((226 + cl + ml) + 13152 + 8384))
    ((226 + cl + ml) + 13152) 32) ((226 + cl + ml) + 13152 + 1848) ((shakeK (cdB cd sg 32)).take 136)

section
variable (cd : Nat → UInt8) (dC dM cl ml sg : Nat) (Bh Z0 Z1 Z2 Z3 : List Nat)

theorem memC4_hi (hcl : 226 + cl ≤ 226 + cl + ml) :
    ∀ a, (226 + cl + ml) + 13152 ≤ a → memC4 cd dC dM cl ml sg Bh Z0 Z1 Z2 Z3 a < 256 := by
  have hb : ∀ (l : List Nat), (∀ v ∈ l, v < 256) → ∀ v ∈ l.take 136, v < 256 :=
    fun l h v hv => h v (List.mem_of_mem_take hv)
  have hcdB : ∀ a n, ∀ v ∈ cdB cd a n, v < 256 := fun a n v hv => by
    unfold cdB at hv; obtain ⟨i, _, rfl⟩ := List.mem_map.mp hv; exact UInt8.toNat_lt _
  have t0 := List.length_take_le 3080 Z0
  have t1 := List.length_take_le 3080 Z1
  have t2 := List.length_take_le 3080 Z2
  have t3 := List.length_take_le 3080 Z3
  have tb := List.length_take_le 128 Bh
  have hT : ∀ x, (226 + cl + ml) + 13152 ≤ x → memT4 cd dC dM cl ml sg x < 256 := by
    unfold memT4
    refine wm_hi _ _ _ _ ?_ (Or.inl (by rw [hintIn44_len]; omega))
    refine mstore_lt_hi _ _ _ _ (mstore_lt_hi _ _ _ _ ?_)
    refine wm_hi _ _ _ _ (wm_hi _ _ _ _ (mstore_lt_hi _ _ _ _ (fun x _ => M0_byte x)) (Or.inr (hcdB _ _)))
      (Or.inr (hcdB _ _))
  have hZ : ∀ x, (226 + cl + ml) + 13152 ≤ x → memZ4 cd dC dM cl ml sg Bh x < 256 := by
    unfold memZ4
    exact wm_hi _ _ _ _ (wm_hi _ _ _ _ hT (Or.inl (by omega))) (Or.inr (hcdB _ _))
  have hF : ∀ x, (226 + cl + ml) + 13152 ≤ x → memF cd dC dM cl ml sg Bh Z0 Z1 Z2 Z3 x < 256 := by
    unfold memF
    refine wm_hi _ _ _ _ (wm_hi _ _ _ _ (wm_hi _ _ _ _ (wm_hi _ _ _ _ hZ ?_) ?_) ?_) ?_ <;> exact Or.inl (by omega)
  unfold memC4
  exact wm_hi _ _ _ _ (mstore_lt_hi _ _ _ _ (mstore_lt_hi _ _ _ _ hF)) (Or.inr (hb _ (shakeK_lt _)))

theorem memC4_lo (a : Nat) (h : a < 96) : memC4 cd dC dM cl ml sg Bh Z0 Z1 Z2 Z3 a < 256 := by
  unfold memC4
  rw [writeMem_out _ _ _ _ (Or.inl (by omega))]
  apply mstore_byte
  apply mstore_byte
  unfold memF memZ4 memT4
  rw [writeMem_out _ _ _ _ (Or.inl (by omega)), writeMem_out _ _ _ _ (Or.inl (by omega)),
    writeMem_out _ _ _ _ (Or.inl (by omega)), writeMem_out _ _ _ _ (Or.inl (by omega)),
    writeMem_out _ _ _ _ (Or.inl (by omega)), writeMem_out _ _ _ _ (Or.inl (by omega)),
    writeMem_out _ _ _ _ (Or.inl (by omega))]
  apply mstore_byte
  apply mstore_byte
  rw [writeMem_out _ _ _ _ (Or.inl (by omega)), writeMem_out _ _ _ _ (Or.inl (by omega))]
  apply mstore_byte
  exact M0_byte a

theorem memC4_str (j : Nat) (hj : j < 136) :
    memC4 cd dC dM cl ml sg Bh Z0 Z1 Z2 Z3 (((226 + cl + ml) + 13152 + 1848) + j) = (shakeK (cdB cd sg 32)).getD j 0 := by
  unfold memC4
  rw [writeMem_in _ _ _ _ (by rw [List.length_take, shakeK_length]; omega), MLDSA.KS.Host.getD_take' _ _ _ _ hj]

theorem memC4_f64 (hP : 226 + cl + ml < 2^32) :
    wordAt (memC4 cd dC dM cl ml sg Bh Z0 Z1 Z2 Z3) 64 = (226 + cl + ml) + 13152 + 8384 := by
  rw [Rec.wordAt_congr _ (mstore (memF cd dC dM cl ml sg Bh Z0 Z1 Z2 Z3) 64 ((226 + cl + ml) + 13152 + 8384)) 64
    (fun j hj => by
      unfold memC4
      rw [writeMem_out _ _ _ _ (Or.inl (by omega)), Rec.mstore_out _ _ _ _ (Or.inl (by omega))])]
  exact Rec.wordAt_mstore _ _ _ (by omega)

theorem memC4_f32 :
    wordAt (memC4 cd dC dM cl ml sg Bh Z0 Z1 Z2 Z3) ((226 + cl + ml) + 13152) = 32 := by
  rw [Rec.wordAt_congr _ (mstore (mstore (memF cd dC dM cl ml sg Bh Z0 Z1 Z2 Z3) 64 ((226 + cl + ml) + 13152 + 8384))
    ((226 + cl + ml) + 13152) 32) _ (fun j hj => by
      unfold memC4
      rw [writeMem_out _ _ _ _ (Or.inl (by omega))])]
  exact Rec.wordAt_mstore _ _ _ (by decide)

theorem memC4_ct (hZ0 : Z0.length = 3080) (hZ1 : Z1.length = 3080) (hZ2 : Z2.length = 3080) (hZ3 : Z3.length = 3080) :
    readMem (memC4 cd dC dM cl ml sg Bh Z0 Z1 Z2 Z3) ((226 + cl + ml) + 13152 + 32) 32 = cdB cd sg 32 := by
  apply (rm_eq_iff _ _ _ _ (by simp [cdB])).mpr
  intro j hj
  unfold memC4 memF memZ4
  rw [writeMem_out _ _ _ _ (Or.inl (by omega)), Rec.mstore_out _ _ _ _ (Or.inr (by omega)),
    Rec.mstore_out _ _ _ _ (Or.inr (by omega)),
    writeMem_out _ _ _ _ (Or.inr (by rw [List.length_take]; omega)),
    writeMem_out _ _ _ _ (Or.inr (by rw [List.length_take]; omega)),
    writeMem_out _ _ _ _ (Or.inr (by rw [List.length_take]; omega)),
    writeMem_out _ _ _ _ (Or.inr (by rw [List.length_take]; omega)),
    show (226 + cl + ml) + 13152 + 32 + j = (226 + cl + ml + 13184) + j by omega,
    writeMem_in _ _ _ _ (by simp [cdB]; omega)]
  simp only [cdB]
  rw [MLDSA.KS.Host.getD_range_map 2336 _ j (by omega), MLDSA.KS.Host.getD_range_map 32 _ j hj]

end

/-- **From pc 0 to pc 1969** on accepted hints and an in-range response (the context entry, P symbolic). -/
theorem frame_ctx (F : Env3) (hp hh fw mx : Nat) (hc : List UInt8) (B : List UInt8) (msg ctx : List Nat) (sig : Bytes)
    (Fr : Frame44 F hp hh fw mx (verifyCtxInput (B.map UInt8.toNat) msg (sig.map UInt8.toNat) ctx))
    (SC : SubCalls44 F hp fw mx hc) (HA : Helper170Ans F.toEnv.call hp)
    (hB : B.length = 21216) (hm : msg.length < 2^31) (hcl : ctx.length ≤ 255) (hs : sig.length = 2420)
    (hsh : shape .l44 B = true)
    (hR : Rows) (hn : hintsNoble .l44 (indices .l44 sig) (counts .l44 sig) = some hR)
    (hg : goodN .l44 (fields .l44 sig) = true) :
    ∃ Bh Z0 Z1 Z2 Z3 : List Nat, Bh.length = 128 ∧
      (∀ r, r < 4 → ∀ k, (wordN 32 (fun x => Bh.getD x 0) (32 * r)).testBit k = (hR[r]?.getD (fun _ => false)) k) ∧
      L20d.ZOkS F.toEnv.cd (dS (B.map UInt8.toNat) msg) 0 Z0 ∧ L20d.ZOkS F.toEnv.cd (dS (B.map UInt8.toNat) msg) 1 Z1 ∧
      L20d.ZOkS F.toEnv.cd (dS (B.map UInt8.toNat) msg) 2 Z2 ∧ L20d.ZOkS F.toEnv.cd (dS (B.map UInt8.toNat) msg) 3 Z3 ∧
      Run F ⟨0, [], fun _ => 0, 0⟩ []
        ⟨1969, 1 :: ((226 + ctx.length + msg.length) + 13152 + 1848) :: fw :: 128 :: ((226 + ctx.length + msg.length) + 13152)
          :: 0 :: ((226 + ctx.length + msg.length) + 832) :: ((226 + ctx.length + msg.length) + 704) :: 164 :: hp ::
          (226 + ctx.length + msg.length) :: dS (B.map UInt8.toNat) msg :: 573 :: 128 :: 0x67874cf :: [],
          memC4 F.toEnv.cd (dC (B.map UInt8.toNat) msg (sig.map UInt8.toNat)) (dM (B.map UInt8.toNat)) ctx.length
            msg.length (dS (B.map UInt8.toNat) msg) Bh Z0 Z1 Z2 Z3, 136⟩
        (shakeK (cdB F.toEnv.cd (dS (B.map UInt8.toNat) msg) 32)) := by
  have hsl : (sig.map UInt8.toNat).length = 2420 := by rw [List.length_map, hs]
  have SA : SigAt F.toEnv.cd (dS (B.map UInt8.toNat) msg) sig := by rw [Fr.cd]; exact sigAt_vc _ msg sig ctx
  have C := Fr.code
  have hP : 226 + ctx.length + msg.length < 2^32 := by omega
  rw [← hint_idx4 _ _ sig hs SA, ← hint_cnt4 _ _ sig hs SA] at hn
  have hz := (good_iff4 _ _ sig hs SA).mp hg
  obtain ⟨Bh, hcB, hBl, hBr⟩ := fwd_hints_some SC _ (hintIn44_len _ _) hR hn
  have pl : ∀ j, (polyIn44 F.toEnv.cd (dS (B.map UInt8.toNat) msg) j).length = 582 := fun j => by simp [polyIn44]
  obtain ⟨Z0, hc0, hO0⟩ := fwd_dec_good SC _ (pl 0) (hz 0 (by decide))
  obtain ⟨Z1, hc1, hO1⟩ := fwd_dec_good SC _ (pl 1) (hz 1 (by decide))
  obtain ⟨Z2, hc2, hO2⟩ := fwd_dec_good SC _ (pl 2) (hz 2 (by decide))
  obtain ⟨Z3, hc3, hO3⟩ := fwd_dec_good SC _ (pl 3) (hz 3 (by decide))
  refine ⟨Bh, Z0, Z1, Z2, Z3, hBl, hBr, hO0, hO1, hO2, hO3, ?_⟩
  have r0 := to_hint4 F hp hh fw mx B msg _ ctx Fr hB (by omega) hcl hsl hsh Bh hcB
  have zread := memZ4_read F.toEnv.cd (dC (B.map UInt8.toNat) msg (sig.map UInt8.toNat))
    (dM (B.map UInt8.toNat)) ctx.length msg.length (dS (B.map UInt8.toNat) msg) Bh
  have r1 := run_trans r0 (hint_to_z14 F hp hh fw mx C _ rfl _ _ _ _ _ (by omega) Bh _ hBl hc0)
  have zr1 := zread4_keep _ _ _ _ zread (226 + ctx.length + msg.length + 832) (by omega) Z0
  have r2 := run_trans r1 (z_step4_1 F hp hh fw mx C _ _ (by omega) _ zr1 Z0 _ hO0.1 hc1)
  have zr2 := zread4_keep _ _ _ _ zr1 (226 + ctx.length + msg.length + 832 + 3080 * 1) (by omega) Z1
  have r3 := run_trans r2 (z_step4_2 F hp hh fw mx C _ _ (by omega) _ zr2 Z1 _ hO1.1 hc2)
  have zr3 := zread4_keep _ _ _ _ zr2 (226 + ctx.length + msg.length + 832 + 3080 * 2) (by omega) Z2
  have r4 := run_trans r3 (z_step4_3 F hp hh fw mx C _ _ (by omega) _ zr3 Z2 _ hO2.1 hc3)
  -- the challenge setup (cDec)
  have ctb : ∀ v ∈ cdB F.toEnv.cd (dS (B.map UInt8.toNat) msg) 32, v < 256 := fun v hv => by
    unfold cdB at hv; obtain ⟨i, _, rfl⟩ := List.mem_map.mp hv; exact UInt8.toNat_lt _
  have hT := HA.shake (cdB F.toEnv.cd (dS (B.map UInt8.toNat) msg) 32) ctb (by simp [cdB]) (by simp [cdB])
  have k1 : wadd ((226 + ctx.length + msg.length) + 832) 0x3020 = (226 + ctx.length + msg.length) + 13152 :=
    wa (by omega) (by omega)
  have k2 : wadd ((226 + ctx.length + msg.length) + 13152) 0x738 = (226 + ctx.length + msg.length) + 13152 + 1848 :=
    wa (by omega) (by omega)
  have k3 : wadd ((226 + ctx.length + msg.length) + 832) 0x50e0 = (226 + ctx.length + msg.length) + 13152 + 8384 :=
    wa (by omega) (by omega)
  have hct := memC4_ct F.toEnv.cd (dC (B.map UInt8.toNat) msg (sig.map UInt8.toNat)) (dM (B.map UInt8.toNat))
    ctx.length msg.length (dS (B.map UInt8.toNat) msg) Bh Z0 Z1 Z2 Z3 hO0.1 hO1.1 hO2.1 hO3.1
  have r5 := cDec F hp hh fw mx C ((226 + ctx.length + msg.length) + 832) fw ((226 + ctx.length + msg.length) + 832)
    ((226 + ctx.length + msg.length) + 704) 164 hp (226 + ctx.length + msg.length) (dS (B.map UInt8.toNat) msg) 128
    0x67874cf (shakeK (cdB F.toEnv.cd (dS (B.map UInt8.toNat) msg) 32)) []
    (memF F.toEnv.cd (dC (B.map UInt8.toNat) msg (sig.map UInt8.toNat)) (dM (B.map UInt8.toNat)) ctx.length
      msg.length (dS (B.map UInt8.toNat) msg) Bh Z0 Z1 Z2 Z3) Z3.length Z3
    (by rw [hO3.1]; decide) (by rw [k1, if_neg (by omega)])
    (by
      have e2 := rm_ext (mstore (mstore (memF F.toEnv.cd (dC (B.map UInt8.toNat) msg (sig.map UInt8.toNat))
        (dM (B.map UInt8.toNat)) ctx.length msg.length (dS (B.map UInt8.toNat) msg) Bh Z0 Z1 Z2 Z3) 64
        ((226 + ctx.length + msg.length) + 13152 + 8384)) ((226 + ctx.length + msg.length) + 13152) 32)
        (memC4 F.toEnv.cd (dC (B.map UInt8.toNat) msg (sig.map UInt8.toNat))
        (dM (B.map UInt8.toNat)) ctx.length msg.length (dS (B.map UInt8.toNat) msg) Bh Z0 Z1 Z2 Z3)
        ((226 + ctx.length + msg.length) + 13152 + 32) ((226 + ctx.length + msg.length) + 13152 + 32) 32
        (fun j hj => by unfold memC4; rw [writeMem_out _ _ _ _ (Or.inl (by omega))])
      rw [k1, k3, show wadd ((226 + ctx.length + msg.length) + 13152) 32 = (226 + ctx.length + msg.length) + 13152 + 32
        from wa (by omega) (by omega), e2, hct]
      exact hT)
  rw [k1, k2, k3, shakeK_length] at r5
  exact run_trans r4 r5

end L20d

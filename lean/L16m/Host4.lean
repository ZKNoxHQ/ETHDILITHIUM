/- SPDX-License-Identifier: MIT
   L16m: the host of the context entry of DFS44G3 / DFS44G3C from the hint decoder (48511) to the challenge stage
   (48910) for a transcript whose length is not 800, and the host memory there as an `HMem` (L16m/TailG.lean).

   * `decode_reject4`: a rejected hint section returns the word 0 (`verdictC false`).
   * `decode_accept4`: an accepted one reaches 48701 with L16d's `dd` memory (generic in the memory before it).
   * `muIn_gen`: the input of the helper call for µ, for any transcript length `tl`.
   * `mu_run4` / `mu_bad4`: the call for µ (length ≠ 800), and the revert on a root contract of another size.
   * `hmem_mmu`: L16d's `mmu (dd D B)` memory is an `HMem` for any memory `D` that is zero on the slot area and
     holds the two reply words.
   * `muIn4_eq` / `hostMem4` / `hmem4`: with `D = e4` the input is marker ‖ tr ‖ 0 ‖ |ctx| ‖ ctx ‖ msg and the
     memory is an `HMem` with µ of the base model with context `ctx` and the reply words 1 / 0. -/
import L16m.Entry4
import L16m.TailG
import L16i.HostM

set_option autoImplicit false

namespace L16m
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q
open MLDSA.KS.Host (SigAt xofOf rm_of_getD wordBytes_getD wordBytes_length getD_map_toNat getD_append_l
  getD_append_r toNat_ofNat map_toNat_ofNat take_lt wm_in_rm wm_in_map)
open MLDSA.KS.H44 (kHint44)
open MLDSA.KS.L5e (idxOf44 cntOf44)
open L16d.H (HCode HintCall MARK hOf mmu mv0 muIn dd dh cdc)
open L16i (HelperCallM)

/-- A rejected hint section: the word 0. -/
theorem decode_reject4 (E : Env3) (impl helper fw ksz kof : Nat) (C : HCode E impl helper fw ksz kof) (sg : Nat)
    (hsg : sg < 2^64) (HC : HintCall E fw sg) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hn : hintsNoble .l44 (idxOf44 (cdOfL (kHint44 E.toEnv.cd sg))) (cntOf44 (cdOfL (kHint44 E.toEnv.cd sg))) = none) :
    RunEnd E ⟨48511, sg :: fw :: 0xbe3d :: sg :: helper :: 482 :: S, mem, rds⟩ buf (.ret (wordBytes 0)) := by
  have r := L16d.H.q4Reject E impl helper fw ksz kof C sg fw sg helper S mem rds buf (wordBytes 1)
    (by show E.toEnv.call fw (readMem (dh E sg mem) 0xc40 116) = _; rw [L16d.H.inH E sg hsg mem]; exact HC.bad hn)
    (by decide) (by decide) (by decide) (MLDSA.KS.Host.marker _)
  rw [MLDSA.KS.Host.rm_mstore] at r
  exact r

/-- An accepted hint section: the run reaches 48701 with the hint words, z and c̃ in place. -/
theorem decode_accept4 (E : Env3) (impl helper fw ksz kof : Nat) (C : HCode E impl helper fw ksz kof) (sg : Nat)
    (hsg : sg < 2^64) (HC : HintCall E fw sg) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hr : Rows)
    (hn : hintsNoble .l44 (idxOf44 (cdOfL (kHint44 E.toEnv.cd sg))) (cntOf44 (cdOfL (kHint44 E.toEnv.cd sg))) = some hr) :
    ∃ B, B.length = 128 ∧ (∀ v ∈ B, v < 256) ∧
      (∀ r, r < 4 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (hr[r]?.getD (fun _ => false)) k) ∧
      Run E ⟨48511, sg :: fw :: 0xbe3d :: sg :: helper :: 482 :: S, mem, rds⟩ buf
        ⟨48701, 0x2cc0 :: sg :: helper :: 482 :: S, dd E sg mem B, 128⟩ B := by
  obtain ⟨B, cB, lB, bB, hB⟩ := HC.ok hr hn
  refine ⟨B, lB, bB, hB, ?_⟩
  have r := L16d.H.qDecode E impl helper fw ksz kof C sg fw sg helper 482 S mem rds buf B
    (by show E.toEnv.call fw (readMem (dh E sg mem) 0xc40 116) = _; rw [L16d.H.inH E sg hsg mem]; exact cB)
    (by rw [lB]; decide)
  rw [lB] at r
  exact r

/-- The input of the helper call for µ, for a transcript of length `tl`: the marker word, then the `tl` bytes
    from 0x3560 (tr, then the rest of the transcript). -/
theorem muIn_gen (E : Env3) (kof : Nat) (mem : Nat → Nat) (tl : Nat) (htl : wordAt mem 0x3540 = tl)
    (hb : tl + 32 < 2^256) :
    muIn E kof mem = wordBytes MARK ++ readMem (mstore (mv0 E kof mem) 0x3540 MARK) 0x3560 tl := by
  unfold muIn
  rw [L16d.H.mv0_len, htl, show wadd tl 32 = 32 + tl by rw [Rec.wadd_small _ _ hb]; omega]
  exact L16i.rm_mark _ 0x3540 tl

/-- From the end of the hint stage to the challenge stage, for a transcript whose length is not 800. -/
theorem mu_run4 (E : Env3) (xs : Nat → Nat) (impl helper fw ksz kof : Nat) (C : HCode E impl helper fw ksz kof)
    (Hm : List Nat → List Nat) (HC : HelperCallM E helper Hm) (sg y2 : Nat) (S : List Nat) (mem : Nat → Nat)
    (rds : Nat) (buf : List Nat) (hsz : xs (E.sload 0) = ksz) (tl : Nat) (htl : wordAt mem 0x3540 = tl)
    (hb : tl + 200 < 2^256) (h800 : tl ≠ 800) :
    Run5 E xs ⟨48701, 0x2cc0 :: sg :: helper :: y2 :: S, mem, rds⟩ buf
      ⟨48910, 0x2cc0 :: helper :: sg :: S, mmu E kof mem (Hm (muIn E kof mem)), 136⟩ (Hm (muIn E kof mem)) := by
  have he := muIn_gen E kof mem tl htl (by omega)
  have hcall : E.toEnv.call helper (muIn E kof mem) = some (Hm (muIn E kof mem)) := by
    rw [he]; exact HC.call _ (by rw [rm_length]; omega)
  have hlen : (Hm (muIn E kof mem)).length = 136 := by rw [he]; exact HC.len _
  have r1 := run5_of_run E xs (L16d.H.qMu0 E impl helper fw ksz kof C sg helper y2 S mem rds buf)
  have r2 := run5_extsize E xs 48716 48717 rfl (E.sload 0)
    (ksz :: E.sload 0 :: sg :: helper :: 0x2cc0 :: S) mem rds buf
    (byteAt E 48715 L16d.H.hH C.h 1 0x3b 48716 ⟨by decide, by decide⟩ rfl)
  have r3 := L16d.H.qMu1 E impl helper fw ksz kof C (xs (E.sload 0)) ksz (E.sload 0) sg helper S mem rds buf
    (Hm (muIn E kof mem)) (by rw [hsz]; exact L16d.H.wsub_self ksz (by have := C.kszLt; omega))
    (by
      show wsub (wordAt (mv0 E kof mem) 0x3540) 800 ≠ 0
      rw [L16d.H.mv0_len, htl]; exact L16d.H.wsub_ne' _ _ (by omega) (by decide) h800)
    hcall (by rw [hlen]; decide)
  rw [hlen] at r3
  exact run5_trans r1 (run5_trans r2 (run5_of_run E xs r3))

/-- A root key contract whose code size is not `ksz`: the call reverts. -/
theorem mu_bad4 (E : Env3) (xs : Nat → Nat) (impl helper fw ksz kof : Nat) (C : HCode E impl helper fw ksz kof)
    (sg y2 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hsz : xs (E.sload 0) ≠ ksz) (hx : xs (E.sload 0) < 2^256) :
    ∃ b, RunEnd5 E xs ⟨48701, 0x2cc0 :: sg :: helper :: y2 :: S, mem, rds⟩ buf (.rev b) := by
  have r1 := run5_of_run E xs (L16d.H.qMu0 E impl helper fw ksz kof C sg helper y2 S mem rds buf)
  have r2 := run5_extsize E xs 48716 48717 rfl (E.sload 0)
    (ksz :: E.sload 0 :: sg :: helper :: 0x2cc0 :: S) mem rds buf
    (byteAt E 48715 L16d.H.hH C.h 1 0x3b 48716 ⟨by decide, by decide⟩ rfl)
  have r3 := L16d.H.qMuBad E impl helper fw ksz kof C (xs (E.sload 0)) ksz (E.sload 0) sg helper S mem rds buf
    (L16d.H.wsub_ne' _ _ hx (by have := C.kszLt; omega) hsz)
  exact ⟨_, run5_end r1 (run5_end r2 (end5_of_end E xs (by intro h; cases h) r3))⟩

section
attribute [local irreducible] mstore writeMem readMem

theorem wadd32' (sg : Nat) (hsg : sg < 2 ^ 64) : wadd sg 32 = sg + 32 := by
  unfold wadd W; exact Nat.mod_eq_of_lt (by omega)

/-- **L16d's host memory at the challenge stage is an `HMem`** for any memory `D` before the hint decoder that is
    zero on [96, 2048) outside the reply words and holds the reply words `okw` / `failw`, and any 136-byte answer
    `out` for µ. -/
theorem hmem_mmu (E : Env3) (kof : Nat) (sg : Nat) (hsg : sg < 2 ^ 64) (B : List Nat) (hBl : B.length = 128)
    (hBb : ∀ v ∈ B, v < 256) (D : Nat → Nat) (hDb : ∀ a, D a < 256)
    (hD0 : ∀ a, 96 ≤ a → a < 2048 → (a < 2272 ∨ 2336 ≤ a) → D a = 0) (okw failw : Nat)
    (hok : readMem D 2272 32 = wordBytes okw) (hfail : readMem D 2304 32 = wordBytes failw)
    (out : List Nat) (hol : out.length = 136) (hob : ∀ v ∈ out, v < 256)
    (hxb : ∀ i, E.extcode (E.sload 0) i < 256) (hroot : E.sload 0 < 2 ^ 256) :
    HMem E sg B okw failw (out.take 64) (mmu E kof (dd E sg D B) out) where
  bytes := L16d.H.mmu_bytes E kof _ (L16d.H.dd_bytes E sg D hDb B hBb) out hob hxb
  zero := fun a h1 h2 => by
    simp only [mmu, mv0, dd, dh, cdc]
    memr
    exact hD0 a h1 h2 (Or.inl (by omega))
  z := fun i hi => by
    simp only [mmu, mv0, dd, dh, cdc, wadd32' sg hsg]
    memr
  hB := fun t ht => by
    simp only [mmu, mv0, dd, dh, cdc]
    memr
  mu := by
    apply rm_of_getD _ _ _ _ (by rw [List.length_take, hol]; rfl)
    intro t ht
    rw [MLDSA.KS.Host.getD_take' _ _ _ _ ht]
    simp only [mmu]
    memr
  ct := fun t ht => by
    simp only [mmu, mv0, dd, dh, cdc]
    memr
  ok := by
    rw [← hok]
    apply rm_ext
    intro j hj
    simp only [mmu, mv0, dd, dh, cdc]
    memr
  fail := by
    rw [← hfail]
    apply rm_ext
    intro j hj
    simp only [mmu, mv0, dd, dh, cdc]
    memr
  root := by
    apply Rec.wordAt_bytes _ _ _ hroot
    intro j hj
    simp only [mmu, mv0]
    memr

end

/-- The host memory of the context entry at the challenge stage (transcript length ≠ 800). -/
abbrev hostMem4 (E : Env3) (kof : Nat) (Hm : List Nat → List Nat) (sg : Nat) (B : List Nat) (cl ml cx mx : Nat) :
    Nat → Nat :=
  mmu E kof (dd E sg (e4 E (fun _ => 0) cl ml cx mx) B) (Hm (muIn E kof (dd E sg (e4 E (fun _ => 0) cl ml cx mx) B)))

/-- The transcript at 0x3560 after the copy of tr: tr ‖ 0 ‖ |ctx| ‖ ctx ‖ msg. -/
theorem transcript4 (E : Env3) (kof : Nat) (sg : Nat) (B : List Nat) (key : Key) (msg ctx : Bytes) (cx mx : Nat)
    (hcl : ctx.length ≤ 255) (hml : msg.length < 2 ^ 64) (hc : SigAt E.toEnv.cd cx ctx) (hm : SigAt E.toEnv.cd mx msg)
    (htr : key.tr.length = 64)
    (hx : ∀ i, i < 64 → E.extcode (E.sload 0) (kof + i) = (key.tr.getD i 0).toNat) :
    readMem (mstore (mv0 E kof (dd E sg (e4 E (fun _ => 0) ctx.length msg.length cx mx) B)) 0x3540 MARK) 0x3560
      (66 + ctx.length + msg.length) = (msgN key.tr ctx msg).map UInt8.toNat := by
  obtain ⟨-, -, et, -, -, -⟩ := e4_read E (fun _ => 0) (fun _ => Nat.zero_lt_succ _) ctx.length msg.length cx mx hcl hml
  generalize e4 E (fun _ => 0) ctx.length msg.length cx mx = D at et
  apply rm_of_getD _ _ _ _ (by simp [msgN, htr]; omega)
  intro i hi
  rw [getD_map_toNat, Rec.mstore_out _ _ _ _ (Or.inr (by omega))]
  unfold msgN
  by_cases h : i < 64
  · rw [getD_append_l _ _ _ _ (by rw [htr]; exact h)]
    simp only [mv0]
    rw [wm_in_rm _ _ _ _ _ _ (by omega) (by omega), show 0x940 + (0x3560 + i - 0x3560) = 0x940 + i by omega,
      wm_in_map _ _ _ _ _ (by omega) (by omega), Nat.add_sub_cancel_left, hx _ h]
  · obtain ⟨k, rfl⟩ : ∃ k, i = 64 + k := ⟨i - 64, by omega⟩
    rw [getD_append_r _ _ _ _ (by rw [htr]; omega), htr, show 64 + k - 64 = k by omega]
    have e : mv0 E kof (dd E sg D B) (0x3560 + (64 + k)) = D (0x35a0 + k) := by
      simp only [mv0, dd, dh, cdc]
      rw [show 0x3560 + (64 + k) = 0x35a0 + k by omega]
      memr
    rw [e, et _ (by omega)]
    match k with
    | 0 => rfl
    | 1 =>
      show ctx.length = (UInt8.ofNat ctx.length).toNat
      rw [toNat_ofNat _ (by omega)]
    | k + 2 =>
      rw [if_neg (by omega), if_neg (by omega)]
      show _ = ((ctx ++ msg).getD k 0).toNat
      by_cases hk : k < ctx.length
      · rw [if_pos (by omega), getD_append_l _ _ _ _ hk, show k + 2 - 2 = k by omega, hc _ hk]
      · rw [if_neg (by omega), getD_append_r _ _ _ _ (by omega),
          show k + 2 - 2 - ctx.length = k - ctx.length by omega, hm _ (by omega)]

/-- **The input of the helper call for µ in the context entry**: marker ‖ tr ‖ 0 ‖ |ctx| ‖ ctx ‖ msg. -/
theorem muIn4_eq (E : Env3) (kof : Nat) (sg : Nat) (B : List Nat) (key : Key) (msg ctx : Bytes) (cx mx : Nat)
    (hcl : ctx.length ≤ 255) (hml : msg.length < 2 ^ 64) (hc : SigAt E.toEnv.cd cx ctx) (hm : SigAt E.toEnv.cd mx msg)
    (htr : key.tr.length = 64)
    (hx : ∀ i, i < 64 → E.extcode (E.sload 0) (kof + i) = (key.tr.getD i 0).toNat) :
    muIn E kof (dd E sg (e4 E (fun _ => 0) ctx.length msg.length cx mx) B) =
      wordBytes MARK ++ (msgN key.tr ctx msg).map UInt8.toNat := by
  obtain ⟨-, el, -, -, -, -⟩ := e4_read E (fun _ => 0) (fun _ => Nat.zero_lt_succ _) ctx.length msg.length cx mx hcl hml
  have hl : wordAt (dd E sg (e4 E (fun _ => 0) ctx.length msg.length cx mx) B) 0x3540 = 66 + ctx.length + msg.length := by
    rw [← el]
    generalize e4 E (fun _ => 0) ctx.length msg.length cx mx = D
    exact Rec.wordAt_congr _ _ _ (fun j hj => by simp only [dd, dh, cdc]; memr)
  rw [muIn_gen E kof _ _ hl (by omega), transcript4 E kof sg B key msg ctx cx mx hcl hml hc hm htr hx]

/-- **The host memory of the context entry is an `HMem`** with µ of the base model with context `ctx` and the
    reply words 1 / 0. -/
theorem hmem4 (E : Env3) (kof : Nat) (Hm : List Nat → List Nat) (helper : Nat) (HM : HelperCallM E helper Hm)
    (key : Key) (sg : Nat) (hsg : sg < 2 ^ 64) (B : List Nat) (hBl : B.length = 128) (hBb : ∀ v ∈ B, v < 256)
    (msg ctx : Bytes) (cx mx : Nat)
    (hcl : ctx.length ≤ 255) (hml : msg.length < 2 ^ 64) (hc : SigAt E.toEnv.cd cx ctx) (hm : SigAt E.toEnv.cd mx msg)
    (htr : key.tr.length = 64)
    (hx : ∀ i, i < 64 → E.extcode (E.sload 0) (kof + i) = (key.tr.getD i 0).toNat)
    (hxb : ∀ i, E.extcode (E.sload 0) i < 256) (hroot : E.sload 0 < 2 ^ 256) :
    HMem E sg B 1 0 (muOf Hm key ctx msg) (hostMem4 E kof Hm sg B ctx.length msg.length cx mx) := by
  obtain ⟨eb, -, -, eok, efail, efr⟩ := e4_read E (fun _ => 0) (fun _ => Nat.zero_lt_succ _) ctx.length msg.length cx
    mx hcl hml
  have hin := muIn4_eq E kof sg B key msg ctx cx mx hcl hml hc hm htr hx
  have hmu : (Hm (muIn E kof (dd E sg (e4 E (fun _ => 0) ctx.length msg.length cx mx) B))).take 64 =
      muOf Hm key ctx msg := by
    show _ = (((Hm (wordBytes MARK ++ (msgN key.tr ctx msg).map UInt8.toNat)).take 64).map UInt8.ofNat).map UInt8.toNat
    rw [map_toNat_ofNat _ (take_lt _ _ (HM.bytes _)), hin]
  rw [← hmu]
  exact hmem_mmu E kof sg hsg B hBl hBb _ eb (fun a h1 h2 h3 => efr a h1 (by omega) h3) 1 0 eok efail _
    (by rw [hin]; exact HM.len _) (by rw [hin]; exact HM.bytes _) hxb hroot

end L16m

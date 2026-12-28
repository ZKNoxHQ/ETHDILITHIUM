/- SPDX-License-Identifier: MIT
   L19c: frames of L15's world that run a deployed generic verifier, its kernels and its helper.

   * the runtime `immOut len N ws vals` (the image N of len bytes with the immutables `vals` written in the
     32-byte windows `ws`): its bytes outside the windows (`rt_off`), its PUSH32 of an immutable (`rt_codeAt`,
     from the check `immOK`), its JUMPDESTs (`rt_jd`, L3c's `chainG` refusing to walk into a window), no
     EXTCODESIZE at any instruction start (`rt_noExt`, L15's `wcheck`);
   * `call_end`: a call of L15's ideal world to an account whose code has no EXTCODESIZE at an instruction start
     answers the end of the callee's frame (Evm4), whatever the end (RETURN gives its bytes, any other end none);
   * `sub_ret`, `sub_kframe`: the sub-call of a frame of the world to a is answered by a's frame (L12g's `RetAns`,
     `KFrame`);
   * `jdScanB`: the scans `jdScan*` of L12d/L17c/L17d over a kernel image, for any byte function, and
     `jdScanB_sound`: every element listed is a jump destination (`isJD`) of a code with those bytes. -/
import L19c.Gen
import L15.Calls
import L15.NoExt
import L3c.Gen
import L12g.Sub
set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L19c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q
open MLDSA.KS.Deploy (getB isJD walk opLen)
open L15 (Ext World codesOf codeFn frame callI xsW Start)

/-! ### The runtime with immutables -/

/-- The window starts. -/
def wps (ws : List (Nat × Nat)) : List Nat := ws.map Prod.fst

theorem winOf_none (ws : List (Nat × Nat)) (p : Nat) (h : L3c.inP (wps ws) p = false) : winOf ws p = none := by
  unfold winOf
  rw [List.find?_eq_none]
  intro w hw
  have := List.any_eq_false.mp h w.1 (List.mem_map_of_mem hw)
  simpa [inWin, L3c.inW] using this

theorem rt_off (len N : Nat) (ws : List (Nat × Nat)) (vals : List Nat) (p : Nat) (h : L3c.inP (wps ws) p = false) :
    (immOut len N ws vals).getD p 0 = L3c.imgB len N p := by
  by_cases hp : p < len
  · rw [immOut_getD _ _ _ _ _ hp, winOf_none ws p h, L3c.imgB, if_pos hp]
  · rw [immOut_getD_past _ _ _ _ _ (by omega), L3c.imgB, if_neg hp]

/-- The check of an immutable: the PUSH32 opcode at q - 1, then the 32 bytes of window (q, i). -/
def immOK (len N : Nat) (ws : List (Nat × Nat)) (q i : Nat) : Bool :=
  decide (1 ≤ q) && decide (q + 32 ≤ len) && !L3c.inP (wps ws) (q - 1) && L3c.imgB len N (q - 1) == 0x7f &&
    (List.range 32).all (fun k => winOf ws (q + k) == some (q, i))

theorem rt_codeAt (len N : Nat) (ws : List (Nat × Nat)) (vals : List Nat) (code : Nat → Nat)
    (hc : ∀ p, code p = (immOut len N ws vals).getD p 0) (q i : Nat) (h : immOK len N ws q i = true) :
    CodeAt code (q - 1) ((assemble [Op.push 32 (vals.getD i 0)]).map UInt8.toNat) := by
  simp only [immOK, Bool.and_eq_true, decide_eq_true_eq, beq_iff_eq, Bool.not_eq_true', List.all_eq_true,
    List.mem_range] at h
  obtain ⟨⟨⟨⟨h1, hT⟩, hnp⟩, h7⟩, hk⟩ := h
  have hasm : (assemble [Op.push 32 (vals.getD i 0)]).map UInt8.toNat =
      0x7f :: (be 32 (vals.getD i 0)).map UInt8.toNat := by
    simp only [assemble, List.flatMap_cons, List.flatMap_nil, List.append_nil, enc, List.map_cons, u8]
  rw [hasm]
  intro j hj
  cases j with
  | zero => rw [List.getD_cons_zero, Nat.add_zero, hc, rt_off _ _ _ _ _ hnp, h7]
  | succ k =>
    have hk32 : k < 32 := by simp only [List.length_cons, List.length_map, Evm.be_length] at hj; omega
    rw [List.getD_cons_succ, L3c.be_getD' 32 _ k hk32, hc, show q - 1 + (k + 1) = q + k by omega,
      immOut_getD _ _ _ _ _ (by omega), hk k hk32]
    simp only
    congr 3
    omega

theorem rt_jd (len N : Nat) (ws : List (Nat × Nat)) (vals : List Nat) (code : Nat → Nat)
    (hc : ∀ p, code p = (immOut len N ws vals).getD p 0) (ds : List Nat)
    (hch : L3c.chainG len N (wps ws) 0 ds = true) : ∀ d ∈ ds, isJD code d = true :=
  L3c.chainG_sound len N (wps ws) code (fun p hp => by rw [hc, rt_off _ _ _ _ _ hp]) ds 0 rfl hch

/-- The check of the starts: no window, no EXTCODESIZE. -/
def startsOK (len N : Nat) (ws : List (Nat × Nat)) : Bool :=
  L15.wcheck (L3c.imgB len N) len (fun p => !L3c.inP (wps ws) p && L3c.imgB len N p != 0x3b) len 0 &&
    ws.all (fun w => decide (w.1 + 32 ≤ len))

theorem rt_noExt (len N : Nat) (ws : List (Nat × Nat)) (vals : List Nat) (code : Nat → Nat)
    (hc : ∀ p, code p = (immOut len N ws vals).getD p 0) (h : startsOK len N ws = true) :
    ∀ p, Start code p → code p ≠ 0x3b := by
  simp only [startsOK, Bool.and_eq_true, List.all_eq_true, decide_eq_true_eq] at h
  obtain ⟨hck, hws⟩ := h
  refine L15.noExt_of_check code (L3c.imgB len N) len (L3c.inP (wps ws)) hck
    (fun p hp => by rw [hc, rt_off _ _ _ _ _ hp]) (fun p hp => ?_) (fun p hp => by
      unfold L3c.imgB; rw [if_neg (by omega)])
  unfold L3c.inP wps
  rw [List.any_eq_false]
  intro q hq
  obtain ⟨w, hw, rfl⟩ := List.mem_map.1 hq
  have := hws w hw
  simp only [L3c.inW, Bool.and_eq_true, decide_eq_true_eq, not_and, Nat.not_lt]
  omega

/-! ### Calls in the world -/

/-- The frame of a call answers its end. -/
theorem call_end (X : Ext) (w : World) (k v : Nat) (I : List Nat)
    (h3b : ∀ p, Start (codeFn (w v).code) p → codeFn (w v).code p ≠ 0x3b) :
    ∀ r m' bb, Halted r → Reach4 (frame X w (callI X w k) v I 0) L12.start0 ((r, m'), bb) →
      callI X w (k + 1) v I = L12.resOut r := by
  intro r m' bb hr h
  cases r with
  | ret B => exact L15.callI_of_reach4 X w k v I B m' bb h
  | run s => exact absurd hr id
  | _ =>
    show L15.retOf _ _ = none
    unfold L15.retOf
    rw [dif_neg]
    rintro ⟨B, m, b, h5, -⟩
    have hJ : L15.JdStart (frame X w (callI X w k) v I 0) := fun d hd => L15.isJD_start _ d hd
    have h4 := L15.reach4_of_reach5 _ _ hJ h3b _ h5
    have := reach4_end_unique _ _ _ _ _ _ _ _ h h4 hr trivial
    cases this

/-- The callee's frame answers a sub-call. -/
theorem sub_ret (X : Ext) (w : World) (k v : Nat) (I : List Nat) (a : Nat) (J : List Nat) :
    L12g.RetAns (frame X w (callI X w (k + 1)) v I 0) a J (frame X w (callI X w k) a J 0) :=
  fun B m bb h => L15.callI_of_reach4 X w k a J B m bb h

theorem sub_kframe (X : Ext) (w : World) (Q : Nat → List Nat → Option (List Nat)) (a : Nat) (J : List Nat) :
    L12g.KFrame (frame X w Q a J 0) J := ⟨rfl, rfl⟩

theorem frame_code (X : Ext) (w : World) (Q : Nat → List Nat → Option (List Nat)) (a : Nat) (J : List Nat)
    (v : Nat) (p : Nat) : (frame X w Q a J v).toEnv.code p = (codesOf w a).getD p 0 :=
  L15.codeFn_eq _ p

theorem frame_hash (X : Ext) (w : World) (Q : Nat → List Nat → Option (List Nat)) (a : Nat) (J : List Nat)
    (v b : Nat) (hb : (w b).code ≠ []) : (frame X w Q a J v).codehash b = X.kec (codesOf w b) := by
  show L15.hashW X w b = _
  unfold L15.hashW
  rw [if_neg hb]

theorem helper_runs (X : Ext) (w : World) (Q : Nat → List Nat → Option (List Nat)) (a : Nat) (J : List Nat)
    (hc : List UInt8) (h : (w a).code = hc) : L12g.RunsC (frame X w Q a J 0) hc :=
  ⟨fun p => by show ((w a).code.getD p 0).toNat = _; rw [h], fun _ h => h⟩

/-! ### JUMPDEST scans of a kernel -/

/-- L12d's `jdScanF` over any byte function. -/
def jdScanB (byte : Nat → Nat) : Nat → Nat → List Nat → Bool
  | _, _, [] => true
  | 0, _, _ :: _ => false
  | f + 1, pc, d :: ds =>
    if d < pc then false
    else
      let o := byte pc
      let next := pc + (if 0x60 ≤ o ∧ o ≤ 0x7f then o - 0x5f + 1 else 1)
      if pc = d then o == 0x5b && jdScanB byte f next ds else jdScanB byte f next (d :: ds)

theorem walk_step (code : Nat → Nat) (f pc : Nat) (h : walk code f 0 pc = true) :
    ∃ g, walk code g 0 (pc + opLen (code pc)) = true := by
  have h1 : walk code 2 pc (pc + opLen (code pc)) = true := by
    have := L15.opLen_pos (code pc)
    simp only [walk, if_neg (show pc ≠ pc + opLen (code pc) by omega), if_neg (show ¬ pc + opLen (code pc) < pc by omega)]
    simp
  exact ⟨_, MLDSA.KS.Deploy.walk_trans code _ _ _ _ _ h h1⟩

theorem jdScanB_sound (byte code : Nat → Nat) (hc : ∀ p, code p = byte p) :
    ∀ f pc ds, jdScanB byte f pc ds = true → (∃ g, walk code g 0 pc = true) → ∀ d ∈ ds, isJD code d = true := by
  intro f
  induction f with
  | zero =>
    intro pc ds h _ d hd
    cases ds with
    | nil => cases hd
    | cons _ _ => simp [jdScanB] at h
  | succ f ih =>
    intro pc ds h hw d hd
    cases ds with
    | nil => cases hd
    | cons e ds =>
      obtain ⟨g, hg⟩ := hw
      have hop : (if 0x60 ≤ byte pc ∧ byte pc ≤ 0x7f then byte pc - 0x5f + 1 else 1) = opLen (code pc) := by
        rw [hc]; rfl
      have hn := walk_step code g pc hg
      simp only [jdScanB] at h
      split at h
      · cases h
      · rw [hop] at h
        split at h
        · rename_i hpe
          simp only [Bool.and_eq_true, beq_iff_eq] at h
          rcases List.mem_cons.1 hd with rfl | hd'
          · unfold isJD
            have w := MLDSA.KS.Deploy.walk_fuel code g 0 d (hpe ▸ hg)
            rw [Nat.sub_zero] at w
            rw [w, hc, ← hpe, h.1]
            rfl
          · exact ih _ ds h.2 hn d hd'
        · exact ih _ (e :: ds) h hn d hd

end L19c

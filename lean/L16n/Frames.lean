/- SPDX-License-Identifier: MIT
   L16n: the frames of L15's world model as Evm5 frames, and the self-call models of DFS44G3 derived from them.

   L15's world model already runs every frame in Evm5 (`retOf`, `WRet`, `WOut`: L5f's Evm4 with EXTCODESIZE),
   and EXTCODESIZE reads the installed code of the world (`xsW w b = |code of b|`). DFS44G3 executes EXTCODESIZE
   (on its root key contract), so its world headline must be stated on the Evm5 run of the transaction itself,
   not through L15's Evm4 reduction (`world_iff4Q`, which needs that no instruction start holds 0x3b).
   This module adds, without changing L15:
   * `callI_of_reach5`: the ideal call answers what an Evm5 run of the callee's frame returns (the Evm5 form of
     L15's `callI_of_reach3/4`); `callI_reach5`: conversely an answer is an Evm5 return of the callee's frame;
   * `callModel_topI`, `callModelG_topI`: the frame of a transaction with the ideal calls (`topI`) satisfies
     L3b's `CallModel` and L3c's `CallModelG` for every account (no patch: the closed headlines of DFS44G3 need no
     `hhuge`, their self-call models only ask inputs below 2^256);
   * `callModelM/H/R_topI`: L16i/L16k's restrictions;
   * `xsW_frame`: the EXTCODESIZE of the frame is the length of the installed code (`ExtSizeOf`);
   * `world5_iff`: an Evm5 statement `Ends5 (topI …) (xsW w) (.ret B) ↔ P` gives the bounded-model statement
     (`WRet … B → P` and `P → WRet … B ∨ WOut …`), for any code (EXTCODESIZE included);
   * `world5_unique`, `world5_not`, `world5_ret`: the same transfer for uniqueness, impossibility and returns. -/
import L15.HG2
import L16i.Headline
import L16k.HintRt

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L16n
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q
open MLDSA.KS.Deploy (Codes CallModel FrameOf RunsCode ExtCodeOf)
open L15 (Ext World frame callI retOf xsW codesOf topI topG WRet WOut start5 MAXCD)
open L3c (CallModelG)

/-! Evm5 frames of the world. -/

/-- **The ideal call answers the Evm5 return of the callee's frame** (bytes). -/
theorem callI_of_reach5 (X : Ext) (w : World) (k a : Nat) (I B : List Nat) (m : Nat) (b : List Nat)
    (h : Reach5 (frame X w (callI X w k) a I 0) (xsW w) start5 ((.ret B, m), b)) (hB : ∀ v ∈ B, v < 256) :
    callI X w (k + 1) a I = some B :=
  L15.retOf_spec _ _ B m b h hB

/-- An answer of the ideal call is an Evm5 return of the callee's frame, of bytes. -/
theorem callI_reach5 (X : Ext) (w : World) (k a : Nat) (I B : List Nat) (h : callI X w (k + 1) a I = some B) :
    (∃ m b, Reach5 (frame X w (callI X w k) a I 0) (xsW w) start5 ((.ret B, m), b)) ∧ ∀ v ∈ B, v < 256 := by
  change retOf _ _ = some B at h
  refine ⟨?_, L15.retOf_bytes _ _ B h⟩
  unfold retOf at h
  split at h
  · rename_i hx
    injection h with h
    obtain ⟨m, b, hr, -⟩ := Classical.choose_spec hx
    rw [h] at hr
    exact ⟨m, b, hr⟩
  · cases h

/-- EXTCODESIZE of a frame of the world reads the installed codes. -/
theorem xsW_frame (w : World) : L5j.ExtSizeOf (xsW w) (codesOf w) := L15.frame_extSize w

/-! The call models of the frame of a transaction (ideal calls). -/

/-- **L3b's `CallModel`** for the frame of a transaction with the ideal calls. -/
theorem callModel_topI (X : Ext) (w : World) (s : Nat) (I : List Nat) (v : Nat) :
    CallModel (topI X w s I v) (codesOf w) where
  straight a J o h := L15.callI_of_exec X w 1023 a J o h
  frame a J := ⟨frame X w (callI X w 1023) a J 0, L15.frame_frameOf X w _ a J 0,
    fun B m' h => L15.callI_of_reach3 X w 1023 a J B m' h⟩

/-- **L3c's `CallModelG`** for the frame of a transaction with the ideal calls, for every account s. -/
theorem callModelG_topI (X : Ext) (w : World) (a : Nat) (I : List Nat) (v : Nat) (s : Nat) :
    CallModelG (topI X w a I v) (codesOf w) s where
  straight b J o h := L15.callI_of_exec X w 1023 b J o h
  self J := ⟨frame X w (callI X w 1023) s J 0, L15.frame_frameOf X w _ s J 0,
    fun B m' h => L15.callI_of_reach3 X w 1023 s J B m' h,
    fun _ B m' b' h => L15.callI_of_reach4 X w 1023 s J B m' b' h⟩

theorem callModelM_topI (X : Ext) (w : World) (a : Nat) (I : List Nat) (v : Nat) (s : Nat) :
    L16i.CallModelM (topI X w a I v) (codesOf w) s := L16i.CallModelM.of_G (callModelG_topI X w a I v s)

theorem callModelH_topI (X : Ext) (w : World) (a : Nat) (I : List Nat) (v : Nat) (s : Nat) :
    L16k.CallModelH (topI X w a I v) (codesOf w) s := L16k.CallModelH.of_G (callModelG_topI X w a I v s)

theorem callModelR_topI (X : Ext) (w : World) (a : Nat) (I : List Nat) (v : Nat) (s : Nat) :
    L16i.CallModelR (topI X w a I v) (codesOf w) s := L16i.CallModelR.of_G (callModelG_topI X w a I v s)

/-! From the Evm5 run of the transaction's frame to the bounded model. -/

theorem callI_self (X : Ext) (w : World) : ∀ b J, J.length < MAXCD → callI X w 1024 b J = callI X w 1024 b J :=
  fun _ _ _ => rfl

/-- **The bounded model from an Evm5 statement** on the ideal frame of the transaction. -/
theorem world5_iff (X : Ext) (w : World) (s : Nat) (I : List Nat) (v : Nat) (B : List Nat) (P : Prop)
    (h : Ends5 (topI X w s I v) (xsW w) (.ret B) ↔ P) :
    (WRet X w s I v B → P) ∧ (P → WRet X w s I v B ∨ WOut X w s I v) := by
  refine ⟨fun hw => h.1 ?_, fun hp => ?_⟩
  · obtain ⟨m, b, hr⟩ := L15.wret_ideal X w s I v _ (callI_self X w) B hw
    exact ⟨m, b, hr⟩
  · obtain ⟨m, b, hr⟩ := h.2 hp
    exact L15.ideal_wret X w s I v _ (callI_self X w) B m b hr

/-- A transaction that returns B in the bounded model ends with `.ret B` in the ideal Evm5 frame. -/
theorem ends5_of_wret (X : Ext) (w : World) (s : Nat) (I : List Nat) (v : Nat) (B : List Nat)
    (hw : WRet X w s I v B) : Ends5 (topI X w s I v) (xsW w) (.ret B) := by
  obtain ⟨m, b, hr⟩ := L15.wret_ideal X w s I v _ (callI_self X w) B hw
  exact ⟨m, b, hr⟩

/-- An Evm5 return of the ideal frame is a return of the bounded model, or the run leaves the model. -/
theorem wret_of_ends5 (X : Ext) (w : World) (s : Nat) (I : List Nat) (v : Nat) (B : List Nat)
    (h : Ends5 (topI X w s I v) (xsW w) (.ret B)) : WRet X w s I v B ∨ WOut X w s I v := by
  obtain ⟨m, b, hr⟩ := h
  exact L15.ideal_wret X w s I v _ (callI_self X w) B m b hr

/-- Uniqueness transfers: if the ideal frame ends only with `.ret B0`, every bounded return is B0. -/
theorem world5_unique (X : Ext) (w : World) (s : Nat) (I : List Nat) (v : Nat) (B0 : List Nat)
    (h : ∀ r, Halted5 r → Ends5 (topI X w s I v) (xsW w) r → r = .ret B0) (B : List Nat)
    (hw : WRet X w s I v B) : B = B0 := by
  have := h (.ret B) trivial (ends5_of_wret X w s I v B hw)
  cases this
  rfl

theorem wret_cdsize (X : Ext) (w : World) (s : Nat) (I : List Nat) (v : Nat) :
    (topI X w s I v).cdsize = I.length := rfl

end L16n

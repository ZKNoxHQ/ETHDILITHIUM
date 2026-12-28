/- SPDX-License-Identifier: MIT
   L16n: the deployment of DFS44G3 / DFS44G3C and the root key contract in L15's world model.

   * `worldS`, `worldC`: a creation transaction with the artifact's init code (`L16d.S/C.initCode`), whose code is
     kept afterwards, gives L3c's `CtorCtxG`, `Returns`, `Installed` and the installed runtime (L15's `worldG` with
     L16d's `deployS/C_returns`).
   * `KeyCodeOK key kc`: the bytes kc, at the start of a frame's code (anything may follow), return the 8,192
     junction words of the key contract of `key` (the property of L16h's `keyCall_of`). Discharged for the inline
     and compact templates of every key whose constants fit a PUSH28 (`keyCodeOK_inline/compact`) and for the
     ACVP key contracts of both forms without side condition (`keyCodeOK_acvp/acvpC`).
   * `KeyRegW w s key kc ksz`: the **key registration** in the world: slot 0 of s holds an address below 2^256
     whose installed code is kc followed by tr (64 bytes), with `KeyCodeOK key kc` and |kc| = ksz.
   * `keyEnv_world`: L16k's `KeyEnv` of the transaction's frame from `KeyRegW` (EXTCODESIZE and EXTCODECOPY read
     the world, the key contract's call runs its code). -/
import L16n.Frames
import L16k.Final

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L16n
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q MLDSA.KS.Deep
open MLDSA.KS.Deploy (Codes CallModel FrameOf RunsCode ExtCodeOf codeOf Ctx Returns Installed)
open L15 (Ext World frame callI xsW codesOf topI topG Deployed CodeKept DeployG worldG)
open L3c (rtO CtorCtxG)

/-! The deployment. -/

theorem TOP_pos : 0 < L16d.TOP := by unfold L16d.TOP; decide

/-- **DFS44G3 created in the world.** -/
theorem worldS (X : Ext) (w0 : World) (creator : Nat) (init : List Nat) (hinit : codeOf init = L16d.S.initCode)
    (s : Nat) (w1 : World) (hd : Deployed X w0 creator init 0 s w1) (w2 : World) (hk : CodeKept w1 w2) :
    DeployG X w0 s init w2 L16d.S.initCode L16d.TOP L16d.S.N L16d.ps :=
  worldG X w0 creator init _ _ _ _ hinit (fun C D out made h => L16d.deployS_returns C D out made h) TOP_pos
    s w1 hd w2 hk

/-- **DFS44G3C created in the world.** -/
theorem worldC (X : Ext) (w0 : World) (creator : Nat) (init : List Nat) (hinit : codeOf init = L16d.C.initCode)
    (s : Nat) (w1 : World) (hd : Deployed X w0 creator init 0 s w1) (w2 : World) (hk : CodeKept w1 w2) :
    DeployG X w0 s init w2 L16d.C.initCode L16d.TOP L16d.C.N L16d.ps :=
  worldG X w0 creator init _ _ _ _ hinit (fun C D out made h => L16d.deployC_returns C D out made h) TOP_pos
    s w1 hd w2 hk

/-! Key contracts. -/

/-- The bytes kc, at the start of the code of any frame, return the junction words of the key contract of `key`. -/
def KeyCodeOK (key : Key) (kc : List Nat) : Prop :=
  ∀ (F : Env3) (rest : List Nat), RunsCode F (kc ++ rest) → ∃ (out : List Nat) (msz' : Nat),
    Reach3 F (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret out, msz') ∧ out.length = 8192 ∧
    ∀ i idx, i < 4 → idx < 64 → wordAt (fun x => out.getD x 0) (2048 * i + 32 * idx) =
      L16a.slabOut (L16c.Ecall F.toEnv.cd) (L16h.keyC key) i idx

/-- The inline key contract of `key` (L16c's template). -/
def inlineCode (key : Key) : List Nat := asmD (L16c.slabProg.map (L16c.TI.inst (L16h.keyC key)))

/-- The compact key contract of `key` (L16f's template). -/
def compactCode (key : Key) : List Nat := asmD (L16f.slabCProg.map (L16c.TI.inst (L16h.keyC key)))

theorem inlineCode_length (key : Key) : (inlineCode key).length = 53046 := by
  unfold inlineCode
  rw [L16f.asmD_len, ← L16f.asmD_len L16c.acvpC, L16c.acvp_code, L16c.acvp_len]

theorem compactCode_length (key : Key) : (compactCode key).length = 47659 := by
  unfold compactCode
  rw [L16f.asmD_len, ← L16f.asmD_len L16c.acvpC, L16f.acvpC_code, L16f.acvpC_len]

theorem keyCodeOK_inline (key : Key) (hC : ∀ n i j, L16h.keyC key n i j < 256 ^ 28) :
    KeyCodeOK key (inlineCode key) := fun F _ RC =>
  L16c.slab_exec F (L16h.keyC key) hC (L16h.codeAt_pre F _ _ _ RC.code rfl) (fun _ => 0) 0 0

theorem keyCodeOK_compact (key : Key) (hC : ∀ n i j, L16h.keyC key n i j < 256 ^ 28) :
    KeyCodeOK key (compactCode key) := fun F _ RC =>
  L16f.slabC_exec_jd F (L16h.keyC key) hC (L16h.codeAt_pre F _ _ _ RC.code rfl) RC.jd (fun _ => 0) 0 0

theorem keyCodeOK_acvp : KeyCodeOK L5j.K.keyLit L16c.acvpCode := fun F _ RC => by
  have := L16c.acvp_exec F (L16h.codeAt_pre F _ _ _ RC.code rfl) (fun _ => 0) 0 0
  rw [L16f.keyNtt_eq] at this
  exact this

theorem keyCodeOK_acvpC : KeyCodeOK L5j.K.keyLit L16f.acvpCodeC := fun F _ RC =>
  L16f.acvpC_exec F (L16h.codeAt_pre F _ _ _ RC.code rfl) RC.jd (fun _ => 0) 0 0

/-- **The key registration in the world**: slot 0 of s holds the address of the root key contract, whose installed
    code is kc (a key contract of `key`, ksz bytes) followed by tr. -/
structure KeyRegW (w : World) (s : Nat) (key : Key) (kc : List Nat) (ksz : Nat) : Prop where
  rootLt : (w s).stor 0 < 2 ^ 256
  code : codesOf w ((w s).stor 0) = kc ++ key.tr.map UInt8.toNat
  len : kc.length = ksz
  trLen : key.tr.length = 64
  run : KeyCodeOK key kc

theorem codesOf_bytes (w : World) (a : Nat) : ∀ v ∈ codesOf w a, v < 256 := by
  intro v hv
  obtain ⟨u, -, rfl⟩ := List.mem_map.mp hv
  exact UInt8.toNat_lt u

/-- **`KeyEnv` of the transaction's frame from the key registration.** -/
theorem keyEnv_world (X : Ext) (w : World) (s : Nat) (I : List Nat) (v : Nat) (key : Key) (kc : List Nat)
    (ksz : Nat) (K : KeyRegW w s key kc ksz) : L16k.KeyEnv (topI X w s I v) (xsW w) key (ksz + 64) ksz := by
  have KC : L16h.KeyCall (topI X w s I v) ((w s).stor 0) key :=
    L16h.keyCall_of _ (codesOf w) (callModel_topI X w s I v) _ K.rootLt key fun F RC =>
      K.run F _ (by rw [← K.code]; exact RC)
  have := L16k.keyEnv_of (topI X w s I v) (codesOf w) (xsW w) key kc (L15.frame_extCode X w _ s I v)
    (xsW_frame w) K.code (fun x hx => codesOf_bytes w _ x (by rw [K.code]; exact List.mem_append_left _ hx))
    K.trLen KC
  rw [K.len] at this
  exact this

end L16n

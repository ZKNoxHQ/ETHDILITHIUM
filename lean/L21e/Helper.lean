/- SPDX-License-Identifier: MIT
   L21e: **the SHAKE helper of the wire front end, from the bytes installed at its address.**

   The front end `ZKNOX_mldsa_wire` calls, for a level L, the immutable `helperL`, which its constructor reads as
   `IZKNOXMLDSAHost(verifierL).f1600Helper()`: the helper of the generic verifier of level L. For the generic verifiers
   `ZKNOX_dilithium{,65,87}` that helper is `f1600_170.hex` (`L12f.img170`, test/mldsa_wire.t.sol and L19c), whose
   800-byte route is the raw Keccak-f[1600] (L12f `helper170_raw`, through L12h `helperSpec170_img`).

   L6c..L19a assumed `hperm` (the call of the front end to `wand hL mask` answers `encState (keccakF T)`). Here:

   * `FrontHelper E h hc`: every call of the frame E to h (input below 2^32 bytes) has a callee frame that runs the
     code `hc` with the EVM's JUMPDEST analysis on that input, and a RETURN of that frame is the answer. This is the
     helper clause of L12g's/L17e's `SubCalls`, now for the front end's own frame;
   * `hperm_of_frontHelper`: `FrontHelper E h L12f.img170` and `h < 2^160` give `hperm` for h;
   * `hperm_of_world`: in L15's world, with `(w h).code = img170`, the ideal call oracle gives `hperm` (L12f
     `helper170_world`);
   * `frontHelper_nonvacuous`: a frame satisfying `FrontHelper … img170`. -/
import L12h.Discharge
import L12g.Witness
import L12f.World170
import MLDSA.KS.Wire.VBase

set_option autoImplicit false
set_option relaxedAutoImplicit false

namespace L21e
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire
open L12g (KFrame RunsC RetAns)

/-- **The front end's SHAKE helper runs its installed code**: every call of E to h on an input below 2^32 bytes has
    a callee frame running `hc` (EVM JUMPDESTs) on that input, whose RETURN is the answer. -/
structure FrontHelper (E : Env3) (h : Nat) (hc : List UInt8) : Prop where
  run : ∀ I : List Nat, I.length < 2^32 → ∃ G : Env3, RunsC G hc ∧ KFrame G I ∧ RetAns E h I G

/-- The hypothesis `hperm` of L6c..L19a, at the address h. -/
def HPerm (E : Env3) (h : Nat) : Prop :=
  ∀ T, (∀ i, T i < 2^64) → E.toEnv.call ((wand h 0xffffffffffffffffffffffffffffffffffffffff) % 2^256)
    (MLDSA.KS.Host.encState T) = some (MLDSA.KS.Host.encState (MLDSA.KS.Host.keccakF T))

/-- **`hperm` from the helper bytes**: if the front end's helper at h runs `f1600_170.hex`, its 800-byte calls answer
    Keccak-f[1600]. -/
theorem hperm_of_frontHelper (E : Env3) (h : Nat) (hh : h < 2^160) (H : FrontHelper E h L12f.img170) :
    HPerm E h := by
  intro T hT
  rw [wand160 h hh, Nat.mod_eq_of_lt (by omega)]
  have hl : (MLDSA.KS.Host.encState T).length = 800 := MLDSA.KS.Host.encState_length T
  obtain ⟨G, RC, K, R⟩ := H.run _ (by rw [hl]; decide)
  obtain ⟨m, bb, hr⟩ := L12h.helperSpec170_img.perm G T RC K hT
  exact R _ m bb hr

/-- **`hperm` in L15's world**: if the account h holds `f1600_170.hex`, the ideal call oracle with k + 1 frames left
    answers Keccak-f[1600] on 800-byte encoded states. -/
theorem hperm_of_world (E : Env3) (X : L15.Ext) (w : L15.World) (h k : Nat) (hh : h < 2^160)
    (hH : (w h).code = L12f.img170) (hE : E.toEnv.call = L15.callI X w (k + 1)) : HPerm E h := by
  intro T hT
  rw [wand160 h hh, Nat.mod_eq_of_lt (by omega), hE]
  exact (L12f.helper170_world X w h k hH).perm T hT

/-! ### Non-vacuity -/

/-- A frame whose only callee is the helper image at h. -/
noncomputable def helperEnv (h : Nat) : Env3 :=
  { toEnv := ⟨fun _ => 0, fun _ => false, fun _ => 0, 0,
      fun a I => if a = h then L12g.ansOf (L12g.helpW L12f.img170 I) else none⟩,
    cdsize := 0, self := 0 }

theorem frontHelper_helpW (E : Env3) (h : Nat) (hc : List UInt8)
    (hE : ∀ I, E.toEnv.call h I = L12g.ansOf (L12g.helpW hc I)) : FrontHelper E h hc :=
  ⟨fun I _ => ⟨L12g.helpW hc I, ⟨fun _ => rfl, fun _ _ => rfl⟩, ⟨rfl, rfl⟩,
    fun B m bb hr => (hE I).trans (L12g.ansOf_ret _ B m bb hr)⟩⟩

/-- **`FrontHelper … img170` is satisfiable** (and so `HPerm`, by `hperm_of_frontHelper`). -/
theorem frontHelper_nonvacuous (h : Nat) : FrontHelper (helperEnv h) h L12f.img170 :=
  frontHelper_helpW _ h _ (fun I => by show (if h = h then _ else _) = _; rw [if_pos rfl])

theorem hperm_nonvacuous : HPerm (helperEnv 1) 1 :=
  hperm_of_frontHelper _ 1 (by decide) (frontHelper_nonvacuous 1)

end L21e

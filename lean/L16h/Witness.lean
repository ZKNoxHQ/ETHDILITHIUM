/- SPDX-License-Identifier: MIT
   L16h: non-vacuity of `KeyCall` and `TailEnv`. A frame whose call of address 2 answers the bytes of the junction
   words `slabOut` of its input (a key contract by its specification), whose call of address 1 is the helper,
   whose root (SLOAD 0) is 2 and whose code at 2 holds tr from offset 0, satisfies `TailEnv` for every key with a
   64-byte tr and every helper of 136 bytes; `tailEnv_fires` gives such a key and helper. (The deployed key
   contracts discharge `KeyCall` in `keyCall_inline` / `keyCall_compact` / `keyCall_acvp` / `keyCall_acvpC`.) -/
import L16h.Main

set_option autoImplicit false

namespace L16h
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3
open MLDSA.KS.Dec (bt)
open L16d.H (HelperCall)

/-- The 8192 bytes of the junction words of the input I for the key `key`. -/
def keyOut (key : Key) (I : List Nat) : List Nat :=
  (List.range 8192).map fun x => bt (x % 32)
    (L16a.slabOut (fun j n => wordAt (fun y => I.getD y 0) (2048 * j + 32 * n)) (keyC key) (x / 2048) ((x % 2048) / 32))

theorem keyOut_spec (key : Key) (I : List Nat) (i idx : Nat) (hi : i < 4) (hidx : idx < 64) :
    wordAt (fun x => (keyOut key I).getD x 0) (2048 * i + 32 * idx) =
      L16a.slabOut (fun j n => wordAt (fun y => I.getD y 0) (2048 * j + 32 * n)) (keyC key) i idx := by
  refine Rec.wordAt_bytes _ _ _ ?_ (fun j hj => ?_)
  · exact phaseU_lt _
  · unfold keyOut
    rw [Host.getD_range_map _ _ _ (by omega), show (2048 * i + 32 * idx + j) % 32 = j by omega,
      show (2048 * i + 32 * idx + j) / 2048 = i by omega, show (2048 * i + 32 * idx + j) % 2048 / 32 = idx by omega]

theorem keyOut_bytes (key : Key) (I : List Nat) : ∀ v ∈ keyOut key I, v < 256 := by
  intro v hv
  unfold keyOut at hv
  simp only [List.mem_map, List.mem_range] at hv
  obtain ⟨x, -, rfl⟩ := hv
  unfold bt
  split
  · exact Nat.mod_lt _ (by decide)
  · decide

/-- The witness frame. -/
def envT (key : Key) (Hm : List Nat → List Nat) : Env3 :=
  ⟨⟨fun _ => 0, fun _ => true, fun _ => 0, 0, fun a I => if a = 1 then some (Hm I) else some (keyOut key I)⟩,
    0, 0, 0, fun _ => 2, fun _ => 0, fun _ i => (key.tr.getD i 0).toNat⟩

theorem keyCall_nonvacuous (key : Key) (Hm : List Nat → List Nat) : KeyCall (envT key Hm) 2 key where
  lt := by decide
  call := fun I _ _ => ⟨keyOut key I, rfl,
    by unfold keyOut; simp, keyOut_bytes key I, fun i idx hi hidx => keyOut_spec key I i idx hi hidx⟩

/-- **`TailEnv` is satisfiable**: for every key with a 64-byte tr and every helper answering 136 bytes. -/
theorem tailEnv_nonvacuous (key : Key) (htr : key.tr.length = 64) (Hm : List Nat → List Nat)
    (hl : ∀ I, (Hm I).length = 136) (hb : ∀ I, ∀ v ∈ Hm I, v < 256) : TailEnv (envT key Hm) 1 0 Hm key where
  helperCall := ⟨fun I => rfl, hl, hb⟩
  keyCall := keyCall_nonvacuous key Hm
  trLen := htr
  dirTr := fun i _ => by show (key.tr.getD (0 + i) 0).toNat = _; rw [Nat.zero_add]

/-- A key and a helper for which the witness applies. -/
theorem tailEnv_fires : ∃ (key : Key) (Hm : List Nat → List Nat) (E : Env3), TailEnv E 1 0 Hm key :=
  ⟨⟨#[], #[], List.replicate 64 0⟩, fun _ => List.replicate 136 0, _,
    tailEnv_nonvacuous _ (by simp) _ (fun _ => by simp) (fun _ v hv => by
      rw [List.eq_of_mem_replicate hv]; decide)⟩

end L16h

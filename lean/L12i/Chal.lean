/- SPDX-License-Identifier: MIT
   L12i: the refill case of the challenge stage (`ChalRefill65`) from the run of the refill routine
   `_refillBall` alone (`RefillRun65`, pc 4151 -> 3039): `stage_pre65` (2417 -> 4151), the routine, `post65`
   (3039 -> 2452). -/
import L12i.Compose
import L12i.Pre
import L12i.Post

set_option autoImplicit false

namespace L12i
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Wire L12 L12b L12g L12h
open MLDSA.KS.Dec (accepted)
open MLDSA.Ball (lane)
open MLDSA.KS.Host (PolyAt blocks absorb keccakF shakeK)

/-- **The refill routine `_refillBall` of the generic runtime** (pc 4151, return address 3039): in a frame running
    the generic runtime with the call model `SubCalls65` and calldata zero past its end, from a memory holding
    the length 48 at 16490 and c~ = ct at 16522 (free pointer 25922), when nist-lean's sampler draws c from the
    first block of SHAKE256(ct) and m further blocks, the routine returns to 3039 with the 256 lanes of 8 bytes
    of c at 18538 (coefficient k in lane k xor 3), bytes from 16490 on, and the memory [96, 16490) unchanged. -/
def RefillRun65 (hp hh fw mx : Nat) : Prop :=
  ∀ (E : Env3), VCode65 E hp hh fw mx → SubCalls65 E hp fw mx L12f.img170 →
  (∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) →
  ∀ (R : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat) (ct : List Nat) (m : Nat) (c : Nat → Nat),
    (∀ x, (x < 96 ∨ 16490 ≤ x) → M x < 256) → wordAt M 64 = 25922 → wordAt M 16490 = 48 →
    readMem M 16522 48 = ct →
    sampleNoble .l65 (Rec.sgnOf (shakeK ct)) ((shakeK ct).drop 8 ++ blocks keccakF m (absorb keccakF ct)) = some c →
    ∃ (M' : Nat → Nat) (rds' : Nat) (buf' : List Nat),
      Run E ⟨4151, 16490 :: hp :: 18506 :: 0xbdf :: R, M, rds⟩ buf ⟨3039, R, M', rds'⟩ buf' ∧
      (∀ x, 16490 ≤ x → M' x < 256) ∧ PolyAt M' 18538 (fun k => c (lane k)) ∧
      ∀ x, 96 ≤ x → x < 16490 → M' x = M x

theorem mstore_byte (M : Nat → Nat) (c v a : Nat) (h : M a < 256) : mstore M c v a < 256 := by
  unfold mstore
  split
  · exact Nat.mod_lt _ (by decide)
  · exact h

theorem memC_lo (cd : Nat → UInt8) (Bh Z0 Z1 Z2 Z3 Z4 : List Nat) (a : Nat) (h : a < 96) :
    memC cd Bh Z0 Z1 Z2 Z3 Z4 a < 256 := by
  unfold memC
  rw [writeMem_out _ _ _ _ (Or.inl (by omega))]
  apply mstore_byte
  apply mstore_byte
  rw [memD_lo _ _ _ _ _ _ _ _ (by omega), memZ_T _ _ _ (by omega)]
  unfold memT
  rw [writeMem_out _ _ _ _ (Or.inl (by omega))]
  apply mstore_byte; apply mstore_byte; apply mstore_byte; apply mstore_byte; apply mstore_byte
  decide

theorem memC_facts (cd : Nat → UInt8) (Bh Z0 Z1 Z2 Z3 Z4 : List Nat) :
    wordAt (memC cd Bh Z0 Z1 Z2 Z3 Z4) 64 = 25922 ∧ wordAt (memC cd Bh Z0 Z1 Z2 Z3 Z4) 16490 = 48 ∧
      readMem (memC cd Bh Z0 Z1 Z2 Z3 Z4) 16522 48 = ctIn cd := by
  have e : ∀ a, a < 18338 → memC cd Bh Z0 Z1 Z2 Z3 Z4 a =
      mstore (mstore (memD cd Bh Z0 Z1 Z2 Z3 Z4) 64 (wadd 1090 0x6100)) 16490 48 a := by
    intro a ha
    unfold memC
    rw [writeMem_out _ _ _ _ (Or.inl ha)]
    rfl
  refine ⟨?_, ?_, ?_⟩
  · rw [Rec.wordAt_congr _ (mstore (memD cd Bh Z0 Z1 Z2 Z3 Z4) 64 25922) 64 (fun j hj => by
      rw [e _ (by omega), Rec.mstore_out _ _ _ _ (Or.inl (by omega))]; rfl)]
    exact Rec.wordAt_mstore _ _ _ (by decide)
  · rw [Rec.wordAt_congr _ (mstore (mstore (memD cd Bh Z0 Z1 Z2 Z3 Z4) 64 (wadd 1090 0x6100)) 16490 48) 16490
      (fun j hj => e _ (by omega))]
    exact Rec.wordAt_mstore _ _ _ (by decide)
  · rw [rm_ext _ (mstore (mstore (memD cd Bh Z0 Z1 Z2 Z3 Z4) 64 (wadd 1090 0x6100)) 16490 48) 16522 16522 48
      (fun j hj => e _ (by omega)), memD_ct]
    rfl

/-- **The refill case of the challenge stage from the refill routine.** -/
theorem chalRefill65_of (hp hh fw mx : Nat) (RR : RefillRun65 hp hh fw mx) : ChalRefill65 hp hh fw mx := by
  intro F I Fr SC hno Bh Z0 Z1 Z2 Z3 Z4 y c hc
  have hl := MLDSA.KS.Host.shakeK_length (ctIn F.toEnv.cd)
  have cdz : ∀ i, F.cdsize ≤ i → F.toEnv.cd i = 0 := by
    intro i hi
    rw [Fr.cd]
    show UInt8.ofNat (I.getD i 0) = 0
    rw [List.getD_eq_getElem?_getD, List.getElem?_eq_none (by rw [← Fr.size]; exact hi)]
    rfl
  obtain ⟨M1, hlow1, hb1, s1⟩ := stage_pre65 Fr.code cdz 1090 898 132 hp
    [258, 38276, 783, 128, 0xfdb52ce7, 0x24ad318] (memC F.toEnv.cd Bh Z0 Z1 Z2 Z3 Z4) (shakeK (ctIn F.toEnv.cd)) hl
    (memC_hi _ _ _ _ _ _ _) (memC_str _ _ _ _ _ _ _) hno
  obtain ⟨f64, f48, fct⟩ := memC_facts F.toEnv.cd Bh Z0 Z1 Z2 Z3 Z4
  obtain ⟨n, -, hs⟩ := tape_link F.toEnv.cd y c hc
  obtain ⟨M2, rds2, buf2, s2, hb2, hpoly, hlow2⟩ := RR F Fr.code SC cdz (fw :: 0x800 :: 16490 :: 0xc08 :: R65 hp) M1 136
    (shakeK (ctIn F.toEnv.cd)) (ctIn F.toEnv.cd) n c
    (fun x hx => by
      rcases hx with hx | hx
      · rw [hlow1 x (by omega)]; exact memC_lo _ _ _ _ _ _ _ x hx
      · exact hb1 x hx)
    (by rw [Rec.wordAt_congr _ _ 64 (fun j hj => hlow1 _ (by omega))]; exact f64)
    (by rw [Rec.wordAt_congr _ _ 16490 (fun j hj => hlow1 _ (by omega))]; exact f48)
    (by rw [rm_ext _ (memC F.toEnv.cd Bh Z0 Z1 Z2 Z3 Z4) 16522 16522 48 (fun j hj => hlow1 _ (by omega))]; exact fct)
    hs
  have s3 := post65 Fr.code SC (R65 hp) M2 rds2 buf2 hb2 c (fun k _ => sample_lt65 _ _ c hs k) hpoly
  refine ⟨writeMem M2 16490 (L12e.fwdOut fun k => (transformE false c).getD k 0),
    L12e.fwdOut fun k => (transformE false c).getD k 0, ?_, fwdOut65_ntt c, ?_, ?_⟩
  · rw [stC_eq, hl]
    exact run_trans s1 (run_trans s2 s3)
  · intro x hx
    have hBl := L12e.fwdOut_length (fun k => (transformE false c).getD k 0)
    rw [wm_in _ _ _ _ (by omega) (by rw [hBl]; omega), show 16490 + x - 16490 = x by omega]
  · intro a h1 h2
    rw [wm_out _ _ _ _ (Or.inl h2), hlow2 a h1 h2, hlow1 a (by omega)]

/-- **`ChalStage65` from the refill routine alone.** -/
theorem chalStage65_rf (hp hh fw mx : Nat) (RR : RefillRun65 hp hh fw mx) : ChalStage65 hp hh fw mx :=
  chalStage65_of hp hh fw mx (chalRefill65_of hp hh fw mx RR)

/-- **`VerifierCallV` for ML-DSA-65** from the bytecode model and the run of the refill routine. -/
theorem verifierCallV_RR (E : Env3) (v hp hh fw mx : Nat) (M : VerifierModel65S E v hp hh fw mx L12f.img170)
    (RR : RefillRun65 hp hh fw mx) (x y : Nat) (err : PhaseError) (a b : Nat) : VerifierCallV E v .l65 x y err a b :=
  verifierCallV_stage E v hp hh fw mx M (chalStage65_rf hp hh fw mx RR) x y err a b

theorem wire_frontend65_nistRR (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (hp hh fw mx : Nat) (M : VerifierModel65S X.E v65 hp hh fw mx L12f.img170)
    (RR : RefillRun65 hp hh fw mx) (hk256 : ∀ l, X.keccak l < 2^256)
    (pk : Bytes) (key : Key) (hpk : pk.length = Level.l65.pkBytes) (hk : expandFront .l65 (fips x y) pk = some key)
    (digest : Digest) (sig : Bytes) (D : VerifyCall X.E (Wire.encode .l65 (fips x y) pk key explicitPlan) digest sig)
    (hs : sig.length < 2^32) (hv : v65 ≠ 0)
    (hdef : (verifyNoble .l65 (fips x y) pk digest.val sig []).isSome = true) :
    RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat)))) ↔
      FIPS204.Verify .l65 (FIPS204.shake x y) pk digest.val sig [] = some true :=
  wire_frontend65_nistC X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b hp hh fw mx M
    (chalStage65_rf hp hh fw mx RR) hk256 pk key hpk hk digest sig D hs hv hdef

theorem wire_frontend65_soundRR (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (hp hh fw mx : Nat) (M : VerifierModel65S X.E v65 hp hh fw mx L12f.img170)
    (RR : RefillRun65 hp hh fw mx) (hk256 : ∀ l, X.keccak l < 2^256)
    (wire : Bytes) (digest : Digest) (sig : Bytes)
    (D : VerifyCall X.E wire digest sig) (hlen : wire.length = 26565)
    (hhead : wire.take 5 = Wire.headerBytes .l65 false 0x3fffffff)
    (hs : sig.length < 2^32) (hv : v65 ≠ 0)
    (p : Level) (pk : Bytes) (key : Key) (hpk : pk.length = p.pkBytes) (hk : expandFront p (fips x y) pk = some key)
    (hdef : (walletCall .l65 (fips x y) (serialize key) digest sig err a b).isSome = true)
    (hacc : RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat))))) :
    FIPS204.Verify p (FIPS204.shake x y) pk digest.val sig [] = some true ∨
      ∃ B : List Nat, B ≠ (serialize key).map UInt8.toNat ∧ X.keccak B = X.keccak ((serialize key).map UInt8.toNat) :=
  wire_frontend65_soundC X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b hp hh fw mx M
    (chalStage65_rf hp hh fw mx RR) hk256 wire digest sig D hlen hhead hs hv p pk key hpk hk hdef hacc

end L12i

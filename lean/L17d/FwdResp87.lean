/- SPDX-License-Identifier: MIT
   L17d: the generic ML-DSA-87 forward kernel on one polynomial of the response, from byte 0 to RETURN.

   * `fwd87_dec` (port of L12d `fwd65_dec` with L5g's ML-DSA-87 decoder): on 644 bytes (four bytes, then 256
     fields of 20 bits), the kernel runs the size test, the 87 decoder `dec87Ops` (bytes [9, 3816), β = 120,
     checked in the kernel against the image) and a JUMPI to the rejection 19116; under `ZRange87` it reaches the
     NTT body (3820) with KS's body hypotheses, otherwise it returns the word 1.
   * `fwd87_body`: the NTT body [3820, 19116) is forward65's (L12e `bodyOps65`, `opsAt87` checks its bytes in the 87
     image): from KS's body hypotheses it returns `fwdOut` of nist-lean's forward NTT.
   * **`fwd87_resp`**, `fwd87_resp_noble` (FIPS 204 decoding `zNoble .l87`), `fwd87_resp_words`.
   * **`FwdSpec87`** (the shape of L12g's `FwdSpec65`, for `FwdCode87`) and **`fwdSpec87 : FwdSpec87`** (the shape of
     L12h's `fwdSpec65`). -/
import L17d.FwdCode87
import L5g.Resp87
import L5g.Link87
import L12e.Kernel
import L12h.Discharge
set_option autoImplicit false

namespace L17d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q MLDSA.KS.Dec MLDSA.KS.Fwd
open MLDSA.KS.L5g (dec87Ops dec87B dec87_code dec87_run decStk87 accE87 flag_zero87 ZRange87)
open MLDSA.KS.Inv (eqNL eqNL_eq)

set_option maxRecDepth 1000000 in
theorem dec87_bytes : fwd87Slice 0 ((assemble (entryOps 9123)).map UInt8.toNat) = true ∧ fwd87Slice 8 [0x57] = true ∧
    fwd87Slice 9 dec87B = true ∧ fwd87Slice 3816 ((assemble [Op.push 2 19116]).map UInt8.toNat) = true ∧
    fwd87Slice 3819 [0x57] = true ∧ fwd87Slice 3820 [0x5b] = true ∧ 3820 ∈ fwd87JD ∧
    fwd87Slice 19116 [0x5b] = true ∧ 19116 ∈ fwd87JD ∧ fwd87Slice 19117 ((assemble rejectOps).map UInt8.toNat) = true ∧
    fwd87Slice 19124 [0xf3] = true := by decide +kernel

/-- **The generic ML-DSA-87 forward kernel on one polynomial of the response, up to its NTT body.** -/
theorem fwd87_dec (E : Env3) (F : FwdCode87 E) (hsz : E.cdsize = 644) (hz : ∀ i, 644 ≤ i → E.toEnv.cd i = 0)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) :
    (ZRange87 E.toEnv.cd →
      Reach3 E (.run ⟨0, S, mem, rds⟩, 0) (.run ⟨3820, decStk87 S, mstoreAll mem (decStores E.toEnv.cd), rds⟩, 2080) ∧
      (∀ n, n < 64 → wordAt (mstoreAll mem (decStores E.toEnv.cd)) (32 * (n + 1)) = inWordOf (vOf E.toEnv.cd) n) ∧
      (∀ n, n < 64 → ∀ i, i < 4 → loRow.getD (n / 8) 0 ≤ vOf E.toEnv.cd n i ∧ vOf E.toEnv.cd n i ≤ hiRow.getD (n / 8) 0) ∧
      (∀ n, n < 64 → ∀ i, i < 4 → vOf E.toEnv.cd n i % 8380417 = (zcoef E.toEnv.cd (4 * n + i) : Int) % 8380417)) ∧
    (¬ ZRange87 E.toEnv.cd → ∃ m', Reach3 E (.run ⟨0, S, mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  obtain ⟨b1, b2, b3, b4, b5, b6, b7, b8, b9, b10, b11⟩ := dec87_bytes
  obtain ⟨hcode, hplain, hlen⟩ := dec87_code
  have hasm := eqNL_eq _ _ hcode
  have s1 := reach3_seg E (entryOps 9123) (entry_plain 9123 (by omega)) 0 S mem rds 0 _ _ 0 (F.at _ _ b1)
    (entry_run E 9123 S mem)
  rw [show (assemble (entryOps 9123)).length = 8 from rfl, hsz, show wxor 644 644 = 0 from by decide] at s1
  have s2 := reach3_step (st3_jumpi_no E (0 + 8) (9123 + 10002) S mem rds 0 (F.byte _ _ b2))
  have s3 := reach3_seg E dec87Ops (seg3OK_sound dec87Ops hplain) (0 + 8 + 1) S mem rds 0 _ _ 2080
    (by rw [hasm]; exact F.at _ _ b3) (dec87_run E S mem)
  rw [asm_length _ _ hasm, hlen, show 0 + 8 + 1 + 3807 = 3816 by omega] at s3
  have s4 := reach3_seg E [Op.push 2 19116] (push_plain _ (by omega)) 3816
    (wand MASKF (accE87 E.toEnv.cd) :: decStk87 S) (mstoreAll mem (decStores E.toEnv.cd)) rds 2080 _ _ 2080
    (F.at _ _ b4) (push_run E _ _ _ 2080)
  rw [show (assemble [Op.push 2 19116]).length = 3 from rfl, show 3816 + 3 = 3819 by omega] at s4
  have pre := reach3_trans s1 (reach3_trans s2 (reach3_trans s3 s4))
  have hflag := flag_zero87 E.toEnv.cd hz
  constructor
  · intro hrange
    have s5 := reach3_step (st3_jumpi_no E 3819 19116 (decStk87 S)
      (mstoreAll mem (decStores E.toEnv.cd)) rds 2080 (F.byte _ _ b5))
    rw [show wand MASKF (accE87 E.toEnv.cd) = 0 from hflag.mpr hrange] at pre
    exact ⟨reach3_trans pre s5,
      fun n hn => by rw [dec_read _ _ n hn (by rw [sval_eq _ hz n hn]; exact wsub_lt _ _), store_in _ hz n hn],
      fun n hn i _ => vOf_bounds _ n hn i, fun n _ i _ => vOf_cong _ n i⟩
  · intro hrange
    have hne : wand MASKF (accE87 E.toEnv.cd) ≠ 0 := fun h => hrange (hflag.mp h)
    have s5 := reach3_step (st3_jumpi_yes E 3819 19116 _ (decStk87 S)
      (mstoreAll mem (decStores E.toEnv.cd)) rds 2080 (F.byte _ _ b5) hne (F.jd _ b9))
    have s6 := reach3_step (st3_jumpdest E 19116 (decStk87 S) (mstoreAll mem (decStores E.toEnv.cd)) rds 2080
      (F.byte _ _ b8))
    have s7 := reach3_seg E rejectOps (seg3OK_sound rejectOps (by decide)) (19116 + 1) (decStk87 S)
      (mstoreAll mem (decStores E.toEnv.cd)) rds 2080 _ _ 2080 (F.at _ _ b10) (reject_run E _ _ 2080 rfl)
    rw [show (assemble rejectOps).length = 7 from rfl, show 19116 + 1 + 7 = 19124 by omega] at s7
    have s8 := reach3_step (st3_return E 19124 0 32 (decStk87 S)
      (mstore (mstoreAll mem (decStores E.toEnv.cd)) 0 1) rds 2080 (F.byte _ _ b11))
    rw [reject_bytes] at s8
    exact ⟨_, reach3_trans pre (reach3_trans s5 (reach3_trans s6 (reach3_trans s7 s8)))⟩

/-! ### The NTT body (forward65's bytes) -/

/-- The instructions P are encoded in the 87 kernel from pc on (one instruction at a time); the end pc. -/
def opsAt87 (pc : Nat) : List Op → Option Nat
  | [] => some pc
  | op :: P => if fwd87Slice pc ((enc op).map UInt8.toNat) then opsAt87 (pc + (enc op).length) P else none

theorem opsAt87_sound (E : Env3) (F : FwdCode87 E) :
    ∀ (P : List Op) (pc e : Nat), opsAt87 pc P = some e →
      CodeAt E.toEnv.code pc ((assemble P).map UInt8.toNat) ∧ pc + (assemble P).length = e
  | [], pc, e, h => by
    simp only [opsAt87, Option.some.injEq] at h
    subst h
    exact ⟨fun i hi => by simp [assemble] at hi, by simp [assemble]⟩
  | op :: P, pc, e, h => by
    simp only [opsAt87] at h
    split at h
    · rename_i hs
      obtain ⟨h1, h2⟩ := opsAt87_sound E F P _ e h
      have hc := F.at pc _ hs
      have ha : assemble (op :: P) = enc op ++ assemble P := by simp [assemble, List.flatMap_cons]
      rw [ha, List.map_append]
      refine ⟨L12e.codeAt_append _ _ _ _ hc (by rw [List.length_map]; exact h1), ?_⟩
      rw [List.length_append]; omega
    · cases h

set_option maxRecDepth 1000000 in
theorem body_code87 : opsAt87 3821 (L12e.bodyOps65 ++ L12e.retPre65) = some 19115 ∧
    fwd87Slice 3820 [0x5b] = true ∧ fwd87Slice 19115 [0xf3] = true := by decide +kernel

/-- **The NTT body of the generic ML-DSA-87 forward kernel** (forward65's), from its JUMPDEST to RETURN. -/
theorem fwd87_body (E : Env3) (F : FwdCode87 E) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (u : Nat → Nat)
    (v : Nat → Nat → Int) (hw : ∀ n, n < 64 → wordAt mem (32 * (n + 1)) = inWordOf v n)
    (hb : ∀ n, n < 64 → ∀ i, i < 4 → loRow.getD (n / 8) 0 ≤ v n i ∧ v n i ≤ hiRow.getD (n / 8) 0)
    (hu : ∀ n, n < 64 → ∀ i, i < 4 → v n i % 8380417 = (u (4 * n + i) : Int) % 8380417) :
    Reach E.toEnv (.run ⟨3820, S, mem, rds⟩) (.ret (L12e.fwdOut fun k => (transformE false u).getD k 0)) := by
  obtain ⟨c', hrun, hout⟩ := L12e.body65 E.toEnv.cd ⟨[], mem⟩ u v rfl hw hb hu
  obtain ⟨st', mem'⟩ := c'
  have hrun' := Inv.run_ext E.toEnv.cd L12e.bodyOps65 [] S mem st' mem' hrun
  have hfull : run E.toEnv.cd (L12e.bodyOps65 ++ L12e.retPre65) (.running ⟨S, mem⟩) =
      .running ⟨8 :: 3080 :: (st' ++ S), mem'⟩ := by
    rw [run_append, show run E.toEnv.cd L12e.bodyOps65 (.running ⟨S, mem⟩) = .running ⟨st' ++ S, mem'⟩ from hrun']
    exact L12e.run_retPre _ _ _
  obtain ⟨hops, hj, hr⟩ := body_code87
  have hseg := L12e.body_code65.2.1
  obtain ⟨hc, hlen⟩ := opsAt87_sound E F _ 3821 19115 hops
  have s0 := reach_step (st_jumpdest E.toEnv 3820 S mem rds (F.byte _ _ hj))
  have s1 := reach_seg E.toEnv (L12e.bodyOps65 ++ L12e.retPre65) (segOK_sound _ hseg) (3820 + 1) S mem rds _ _ hc hfull
  rw [show 3820 + 1 + (assemble (L12e.bodyOps65 ++ L12e.retPre65)).length = 19115 by omega] at s1
  have s2 := reach_step (st_return E.toEnv 19115 8 3080 (st' ++ S) mem' rds (F.byte _ _ hr))
  have e : readMem mem' 8 3080 = L12e.fwdOut fun k => (transformE false u).getD k 0 := hout
  rw [e] at s2
  exact reach_trans s0 (reach_trans s1 s2)

/-- **The generic ML-DSA-87 forward kernel on one polynomial of the response, from byte 0 to RETURN**: the forward
    NTT of the decoded coefficients when every field is in range (β = 120), the word 1 otherwise. -/
theorem fwd87_resp (E : Env3) (F : FwdCode87 E) (hsz : E.cdsize = 644) (hz : ∀ i, 644 ≤ i → E.toEnv.cd i = 0)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) :
    (ZRange87 E.toEnv.cd → ∃ m', Reach3 E (.run ⟨0, S, mem, rds⟩, 0)
      (.ret (L12e.fwdOut fun k => (transformE false (zcoef E.toEnv.cd)).getD k 0), m')) ∧
    (¬ ZRange87 E.toEnv.cd → ∃ m', Reach3 E (.run ⟨0, S, mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  obtain ⟨hyes, hno⟩ := fwd87_dec E F hsz hz S mem rds
  refine ⟨fun hr => ?_, hno⟩
  obtain ⟨h1, hw, hb, hu⟩ := hyes hr
  have h2 := fwd87_body E F (decStk87 S) (mstoreAll mem (decStores E.toEnv.cd)) rds (zcoef E.toEnv.cd)
    (vOf E.toEnv.cd) hw hb hu
  obtain ⟨m', h3⟩ := reach3_of_reach E _ 2080 _ h2 (fun h => by cases h)
  exact ⟨m', reach3_trans h1 h3⟩

/-- The same, with FIPS 204's decoding of the 640 response bytes after the first four (`zNoble .l87`). -/
theorem fwd87_resp_noble (E : Env3) (F : FwdCode87 E) (hsz : E.cdsize = 644)
    (hz : ∀ i, 644 ≤ i → E.toEnv.cd i = 0) (bs : Bytes) (j : Nat) (hp : PolyOf E.toEnv.cd bs j)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) :
    ((∀ k, k < 256 → zGoodNoble .l87 (fieldN Level.l87.zBits (little bs) (256 * j + k)) = true) →
      ∃ m', Reach3 E (.run ⟨0, S, mem, rds⟩, 0) (.ret (L12e.fwdOut fun k => (transformE false
        (fun k => (zNoble .l87 (fieldN Level.l87.zBits (little bs) (256 * j + k)) % (q : Int)).toNat)).getD k 0),
        m')) ∧
    (¬ (∀ k, k < 256 → zGoodNoble .l87 (fieldN Level.l87.zBits (little bs) (256 * j + k)) = true) →
      ∃ m', Reach3 E (.run ⟨0, S, mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  obtain ⟨hyes, hno⟩ := fwd87_resp E F hsz hz S mem rds
  have hz' := MLDSA.KS.L5g.zrange87_noble E.toEnv.cd bs j hp
  have hzc : ∀ k, k < 256 → zcoef E.toEnv.cd k =
      (zNoble .l87 (fieldN Level.l87.zBits (little bs) (256 * j + k)) % (q : Int)).toNat :=
    fun k hk => MLDSA.KS.L5g.zcoef87_noble E.toEnv.cd bs j hp k hk
  refine ⟨fun h => ?_, fun h => hno (fun h' => h (hz'.mp h'))⟩
  obtain ⟨m', hm⟩ := hyes (hz'.mpr h)
  refine ⟨m', ?_⟩
  rw [L12e.fwdOut_congr _ _ (fun k hk => L12e.coef_congr _ _ hzc k hk)] at hm
  exact hm

/-! ### `FwdSpec87` -/

/-- **The ML-DSA-87 forward kernel on a response polynomial** (the shape of L12g's `FwdSpec65`): every frame of
    the pinned 87 kernel on 644 bytes of calldata (zero past them) in range (β = 120) returns the KS output
    contract `FwdOut65` of the forward NTT of the decoded coefficients. -/
structure FwdSpec87 : Prop where
  dec : ∀ G : Env3, FwdCode87 G → G.cdsize = 644 → (∀ i, 644 ≤ i → G.toEnv.cd i = 0) →
    ZRange87 G.toEnv.cd →
    ∃ B m, Reach3 G (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret B, m) ∧
      L12g.FwdOut65 B (fun k => (transformE false (zcoef G.toEnv.cd)).getD k 0)

/-- **`FwdSpec87` is a theorem** (as L12h's `fwdSpec65`). -/
theorem fwdSpec87 : FwdSpec87 :=
  ⟨fun G FC hsz hz hr => by
    obtain ⟨m', h⟩ := (fwd87_resp G FC hsz hz [] (fun _ => 0) 0).1 hr
    exact ⟨_, m', h, L12h.fwdOut65_ntt _⟩⟩

/-- The rejection half of the response mode: a coefficient out of range gives the word 1. -/
theorem fwd87_resp_bad (G : Env3) (FC : FwdCode87 G) (hsz : G.cdsize = 644) (hz : ∀ i, 644 ≤ i → G.toEnv.cd i = 0)
    (hr : ¬ ZRange87 G.toEnv.cd) : ∃ m, Reach3 G (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret (wordBytes 1), m) :=
  (fwd87_resp G FC hsz hz [] (fun _ => 0) 0).2 hr

end L17d

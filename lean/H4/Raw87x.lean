/- SPDX-License-Identifier: MIT
   helper87x.hex on the 800 bytes of a state: the permutation of Keccak. The 25 lanes are spread over the bits 4 z of the
   words of the four-way permutation, and gathered again after it. -/
import H4.Run87x
import MLDSA.KS.Helper.S.ProgS
import H4.Link
import H4.SimM
import H4.Walk
set_option autoImplicit false

set_option linter.unusedSimpArgs false

namespace MLDSA.KS.H4
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host

/-- A segment that starts with words of the memory that are known to be 64-bit lanes. -/
def segLn (B : List Blk) (J : List Nat) (s : Sg) (A : List Nat) : Bool :=
  match exec B J s.stop s.fuel ⟨s.pc, (constV s.st, A.map fun a => (a, .l [⟨2 * a + 2, 256, 2^64 - 1⟩])), s.br, []⟩ with
  | none => false
  | some y => eqStk y.a.1 s.st' && tstEq y.hyp s.hyp && s.goals.all (goalOK y.a.2) && inR s.rng y.a.2

theorem segLn_sound (E : Env3) (B : List Blk) (J : List Nat) (C : Has E B J) (s : Sg) (A : List Nat) (h : segLn B J s A = true)
    (hz : Assume E.cdsize s.hyp) (m0 : Nat → Nat) (hm0 : ∀ x, m0 x < 256) (hA : ∀ a ∈ A, wordAt m0 a < 2^64)
    (S : List Nat) (rds : Nat) (buf : List Nat) :
    ∃ m', Run E ⟨s.pc, s.st ++ S, m0, rds⟩ buf ⟨s.stop, s.st' ++ S, m', rds⟩ buf ∧ (∀ x, m' x < 256) ∧
      ∀ g ∈ s.goals, ∀ p, p < 256 → (wordAt m' g.a).testBit p = xorS E.toEnv.cd m0 (g.e p) := by
  unfold segLn at h
  split at h
  · cases h
  rename_i y hy
  simp only [Bool.and_eq_true, List.all_eq_true] at h
  obtain ⟨⟨⟨h1, h2⟩, h3⟩, h5⟩ := h
  have h2 := tstEq_eq _ _ h2
  have H0 : SR E m0 S (constV s.st, A.map fun a => (a, V.l [⟨2 * a + 2, 256, 2^64 - 1⟩])) (s.st ++ S) m0 := by
    refine ⟨by rw [constV_val], ⟨hm0, ?_, fun _ _ => rfl⟩⟩
    intro p hp
    obtain ⟨a, ha, rfl⟩ := List.mem_map.mp hp
    show wordAt m0 a = ev (sig E.toEnv.cd m0) [⟨2 * a + 2, 256, 2^64 - 1⟩]
    have e : sig E.toEnv.cd m0 (2 * a + 2) = wordAt m0 a := by
      unfold sig; rw [if_neg (by omega), if_neg (by omega), show (2 * a + 2) / 2 - 1 = a by omega]
    simp only [ev, T.ev, Nat.xor_zero, Nat.shiftLeft_shiftRight]
    rw [Nat.and_two_pow_sub_one_eq_mod, e, Nat.mod_eq_of_lt (hA a ha)]
  obtain ⟨_, _, st', m', R, H⟩ := exec_sound E B J C m0 hm0 S rds buf s.stop s.fuel _ y hy (by rw [h2]; exact hz) _ _ H0
  obtain ⟨hst, hM⟩ := H
  rw [eqStk_map (V.val (sig E.toEnv.cd m0) E.cdsize) (fun _ => rfl) _ _ h1] at hst
  subst hst
  refine ⟨m', R, hM.lt, ?_⟩
  intro g hg p hp
  have := h3 g hg
  unfold goalOK at this
  split at this
  · rename_i v hv
    split at this
    · rename_i L hL
      rw [fL_eq] at this
      rw [← load_ev E.toEnv.cd m0 hm0 E.cdsize _ m' hM g.a v hv, ← toL_ev _ rfl _ v L hL]
      exact chk256_ev _ _ hm0 L g.e this p hp
    · cases this
  · cases this

namespace X87x
open MLDSA.KS.H4.Sim

/-- Spread: bit z of the lane i goes to the bit 4 z. -/
def sIn (K : List Nat) : Sg :=
  { pc := 346, st := 0 :: K, br := [], stop := 16974, st' := 557 :: K, hyp := []
    goals := (List.range 25).map fun i => ⟨160 + 32 * i, wordE fun k z => if k = 0 then [sMemW (2208 + 32 * i) z] else []⟩
    ors := [], rng := [(160, 960), (2208, 3008)] }

/-- Gather: the bits 4 z. -/
def sOut (K : List Nat) : Sg :=
  { pc := 558, st := K, br := [], stop := 780, st' := 2208 :: 800 :: K, hyp := []
    goals := (List.range 25).map fun i => ⟨2208 + 32 * i, fun p => if p < 64 then [sMemW (160 + 32 * i) (4 * p)] else []⟩
    ors := [], rng := [(2208, 3008)] }

theorem in_ok : segLn B J (sIn (natsV K)) ((List.range 25).map fun i => 2208 + 32 * i) = true := by decide +kernel

theorem out_ok : segLn B J (sOut (natsV K)) [] = true := by decide +kernel

def IR : Img := { N := N, n := size, win := [(0, size)], J := J, any := false, im := [], nf := 5 }

def wR : List Ev := [.pu 54 [], .pu 20 [.v 5, .c 64], .jz (.v 6) true, .pu 53 [.c 0], .pu 28 [.c 248, .v 7], .pu 20 [.c 2, .v 8], .jz (.v 9) true, .pu 20 [.c 1, .v 8], .jz (.v 10) true, .pu 54 [], .pu 24 [.v 11, .c 800], .jz (.v 12) true, .wr 55 [.c 2208, .c 0, .c 800]]

theorem wR_ok : walk IR 346 2000 0 [] 5 [true, true, true, true] =
    some (wR, 346, [.c 0, .c 108072616621495115728666252674775380663051985687931193103493745074052254330606, .c 7719472615821079694904732333912527190217998977709370935963838933860875309329, .c 38597363079105398474523661669562635951089994888546854679819194669304376546645, .c 23158417847463239084714197001737581570653996933128112807891516801582625927987, .c 6811299366900952671974763824040465167839410862684739061144563765171360567055, .c 450552876409790643671482431940419874915447411150352389258589821042463539455, .c 1766820105243087041267848467410591083712559083657179364930612997358944255, .c 26959946660873538060741835960174461801791452538186943042387869433855, .c 6277101735386680763495507056286727952657427581105975853055, .c 340282366920938463463374607431768211455]) := by decide +kernel


theorem IR_ok {E : Env3} (h : HCode E N size dests) : IR.Ok (fun _ => 0) E where
  code p hp := by
    refine h.code p ?_
    simp only [Img.has, IR, List.any_cons, List.any_nil, Bool.or_false, Bool.and_eq_true, Nat.ble_eq] at hp
    exact hp.2
  jd d hd := by
    refine h.jd d (List.mem_append_left _ ?_)
    simp only [Img.jd, show IR.any = false from rfl, Bool.false_or, List.any_eq_true] at hd
    obtain ⟨x, hx, e⟩ := hd
    rw [Nat.eq_of_beq_eq_true e]; exact hx
  imm := nofun

theorem enc_word (S : Nat → Nat) (hS : ∀ i, S i < 2^64) (a i : Nat) (hi : i < 25) (f : Nat → Nat)
    (hf : ∀ x, x < 800 → f (a + x) = (encState S).getD x 0) : wordAt f (a + 32 * i) = S i := by
  have e : wordAt f (a + 32 * i) = wordAt (mstore f (a + 32 * i) (S i)) (a + 32 * i) := by
    rw [wordAt_eq, wordAt_eq]
    apply wordN_congr
    intro j hj
    rw [Nat.add_assoc, hf _ (by omega), encState_getD S _ (by omega), show (32 * i + j) % 32 = j by omega,
      show (32 * i + j) / 32 = i by omega]
    unfold mstore Dec.bt
    rw [if_pos hj, if_pos (by omega), show a + 32 * i + 31 - (a + (32 * i + j)) = 31 - j by omega]
  rw [e, wordAt_eq, wordN_mstore_in 32 _ _ _ _ (Nat.le_refl _) (Nat.le_refl _)]
  have := hS i
  rw [show a + 32 * i + 32 - (a + 32 * i) - 32 = 0 by omega, Nat.pow_zero, Nat.div_one, Nat.mod_eq_of_lt (by omega)]

/-- **The permutation.** -/
theorem run87raw (E : Env3) (h : HCode E N size dests) (S : Nat → Nat) (hS : ∀ i, S i < 2^64) (hD : Cd E (encState S)) (rds : Nat) (buf : List Nat) :
    RunEnd E ⟨0, [], fun _ => 0, rds⟩ buf (.ret (encState (keccakF S))) := by
  have V := v87 E h
  have hz : E.cdsize = 800 := hD.size.trans (encState_length S)
  have hcd : ∀ x, x < 800 → (E.toEnv.cd (0 + x)).toNat = (encState S).getD x 0 := fun x _ => by rw [Nat.zero_add]; exact hD.byte x
  have h0 : wshr 248 (cdword E.toEnv.cd 0) = 0 := by
    have e : cdword E.toEnv.cd 0 = S 0 := enc_word S hS 0 0 (by decide) (fun a => (E.toEnv.cd a).toNat) hcd
    rw [e]; exact Nat.div_eq_of_lt (Nat.lt_of_lt_of_le (hS 0) (by decide))
  let m1 : Nat → Nat := writeMem (fun _ => 0) 2208 ((List.range 800).map fun i => (E.toEnv.cd (0 + i)).toNat)
  obtain ⟨ρ, m, r, b, ⟨em, er, eb⟩, R1⟩ := walk_run (T := []) (Q := fun _ m r b => m = m1 ∧ r = rds ∧ b = buf)
      (IR_ok h) _ _ _ _ _ _ _ _ wR_ok (Nat.le_refl 5) nofun (fun _ => 0) (fun _ => 0) rds buf (fun _ _ => rfl) (by
    play [wR, hz, h0, m1]; decide)
  rw [em, er, eb] at R1
  have hm1 : ∀ x, m1 x < 256 := MLDSA.KS.Helper.writeMem_lt _ (fun _ => by decide) _ _ fun v hv => by
    obtain ⟨i, -, rfl⟩ := List.mem_map.mp hv; exact UInt8.toNat_lt _
  have w1 : ∀ i, i < 25 → wordAt m1 (2208 + 32 * i) = S i := fun i hi => enc_word S hS 2208 i hi m1 fun x hx => by
    rw [← hcd x hx]
    show writeMem _ _ _ _ = _
    unfold writeMem
    rw [if_pos (by simp; omega), show 2208 + x - 2208 = x by omega, List.getD_eq_getElem?_getD, List.getElem?_map,
      List.getElem?_range hx]; rfl
  obtain ⟨m2, R2, hm2, G2⟩ := segLn_sound E B J V.has _ _ in_ok (by intro p hp; cases hp) m1 hm1 (by
    intro a ha
    obtain ⟨i, hi, rfl⟩ := List.mem_map.mp ha
    rw [w1 i (List.mem_range.mp hi)]; exact hS i) [] rds buf
  let F : Nat → State := fun k => if k = 0 then S else fun _ => 0
  have S2 : St4 m2 160 F := by
    intro i hi k hk
    have hF : F k i < 2^64 := by
      show (if k = 0 then S else fun _ => 0 : State) i < _
      split
      · exact hS i
      · exact Nat.two_pow_pos 64
    apply lane_ext _ _ (X4.lane4_lt _ _) hF
    intro z hz
    rw [X4.lane4_bit _ _ _ hz]
    refine Eq.trans (G2 _ (List.mem_map.mpr ⟨i, List.mem_range.mpr hi, rfl⟩) (4 * z + k) (by omega)) ?_
    show xorS _ _ (if (4 * z + k) % 4 = 0 then [sMemW (2208 + 32 * i) ((4 * z + k) / 4)] else []) =
      ((if k = 0 then S else fun _ => 0 : State) i).testBit z
    rw [show (4 * z + k) % 4 = k by omega, show (4 * z + k) / 4 = z by omega]
    split
    · rw [xorS_one, srcV_memW _ _ hm1 _ _ (by omega), w1 i hi]
    · rw [xorS_nil, Nat.zero_testBit]
  obtain ⟨m3, R3, hm3, S3, _⟩ := V.p 557 (by decide) (natsV K ++ []) m2 rds buf F hm2 S2
  obtain ⟨m4, R4, hm4, G4⟩ := segLn_sound E B J V.has _ _ out_ok (by intro p hp; cases hp) m3 hm3 (by intro a ha; cases ha) [] rds buf
  have RE := end_return E 780 2208 800 (natsV K ++ []) m4 rds buf (by rw [h.code _ (by decide)]; decide +kernel)
  have e : readMem m4 2208 800 = encState (keccakF S) := by
    apply stAt_read m4 hm4
    intro i hi
    have hw := Rec.wordAt_lt m4 (2208 + 32 * i) hm4
    apply Nat.eq_of_testBit_eq
    intro p
    by_cases hp : p < 256
    · refine Eq.trans (G4 _ (List.mem_map.mpr ⟨i, List.mem_range.mpr hi, rfl⟩) p hp) ?_
      show xorS _ _ (if p < 64 then [sMemW (160 + 32 * i) (4 * p)] else []) = _
      split
      · rename_i h64
        rw [xorS_one, srcV_memW _ _ hm3 _ _ (by omega)]
        have := S3 i hi 0 (by decide)
        have := congrArg (fun x => Nat.testBit x p) this
        dsimp only at this
        rw [X4.lane4_bit _ _ _ h64] at this
        exact this
      · rw [xorS_nil]
        exact (Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le (keccakF_lt S i) (Nat.pow_le_pow_right (by decide) (by omega)))).symm
    · rw [Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le hw (Nat.pow_le_pow_right (by decide) (by omega))),
        Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le (keccakF_lt S i) (Nat.pow_le_pow_right (by decide) (by omega)))]
  rw [← e]
  exact run_end R1 (run_end R2 (run_end R3 (run_end R4 RE)))

/-- The hypothesis `perm` of DFQ87X2H on helper87x.hex. -/
theorem perm87x {E : Env3} {a : Nat} {hf : List Nat → Env3} (X : HelperAt E a N size dests hf)
    (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) : PermEnv E a keccakF where
  perm S hS := by
    have hb := encState_lt S
    have hl : (encState S).length < 2^32 := by rw [encState_length]; decide
    exact X.ret _ _ hl (run87raw _ (X.code _) S hS (X.cdb _ hb hl) 0 [])
  lanes S _ i := keccakF_lt S i
  cdz := hcdz

end X87x
end MLDSA.KS.H4

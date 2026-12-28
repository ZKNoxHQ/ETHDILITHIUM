/- SPDX-License-Identifier: MIT
   L19f: the two creations of ZKNOX_ethdilithium, in the creation-frame model of L3 (`MLDSA.KS.Deploy`):

   * **the deployment** (`deploy_returns`, `deploy_exists`): the 26-byte constructor of tests/eth/ZKNOX_ethdilithium.bin
     (no constructor, no immutables) returns the pinned runtime `ethRt` when CALLVALUE is 0 and creates nothing;
     with a value it reverts;
   * **the key storage of `setKey`** (SSTORE2, lib/sstore2 0a28fe6): `SSTORE2.write(data)` creates a contract from
     `Bytecode.creationCodeFor(0x00 ‖ data)` = PUSH4 n DUP1 PUSH1 14 PUSH1 0 CODECOPY PUSH1 0 RETURN ‖ code;
     `sstore2_returns`: this init code returns `0x00 ‖ data` (for |data| + 1 < 2^32), so under `CreateOK` the pointer
     account's code is `0x00 ‖ data`, which `readPubKeyPacked` reads back with EXTCODECOPY from offset 1
     (`sstore2_code`). The run of `setKey` up to its CREATE (building this init code in memory) is not proved here:
     the message-frame models (Evm4/Evm5, L15's frames) have no CREATE.
   -/
import L19f.Image
import L3c.Ctor
set_option autoImplicit false
set_option linter.deprecated false

namespace L19f
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Deploy
open L3c (step_jumpi)

/-! ## The deployment of the contract -/

/-- The runtime as a byte list. -/
def ethRt : List Nat := (List.range ethLen).map ethByte

/-- The creation code (tests/eth/ZKNOX_ethdilithium.bin): the 26-byte constructor, then the runtime; 0 past it. -/
def ethInit (p : Nat) : Nat := if p < 26 then ethCtor.getD p 0 else if p < 26 + ethLen then ethByte (p - 26) else 0

def dm1 : Nat → Nat := writeMem (fun _ => 0) 0x40 (be32 0x80)
def dm2 : Nat → Nat := writeMem dm1 0x80 (codeBytes ethInit 0x1a 0x5ae1)

theorem ethLen_eq : ethLen = 0x5ae1 := rfl

theorem run_ret (size self : Nat) (ch : Nat → Nat) (kec : List Nat → Nat)
    (cr : Nat → List Nat → Option (Nat × List Nat)) :
    Reach FI ⟨ethInit, size, self, 0, ch, kec, cr⟩ Deploy.start (.ret (readMem dm2 0x80 0x5ae1) []) := by
  have s0 : Reach FI ⟨ethInit, size, self, 0, ch, kec, cr⟩ (.run ⟨0, [], fun _ => 0, []⟩) (.run ⟨2, [0x80], fun _ => 0, []⟩) := reach_step rfl
  have s1 : Reach FI ⟨ethInit, size, self, 0, ch, kec, cr⟩ (.run ⟨2, [0x80], fun _ => 0, []⟩) (.run ⟨3, [0x80, 0x80], fun _ => 0, []⟩) := reach_step rfl
  have s2 : Reach FI ⟨ethInit, size, self, 0, ch, kec, cr⟩ (.run ⟨3, [0x80, 0x80], fun _ => 0, []⟩) (.run ⟨5, [0x40, 0x80, 0x80], fun _ => 0, []⟩) := reach_step rfl
  have s3 : Reach FI ⟨ethInit, size, self, 0, ch, kec, cr⟩ (.run ⟨5, [0x40, 0x80, 0x80], fun _ => 0, []⟩) (.run ⟨6, [0x80], dm1, []⟩) := reach_step rfl
  have s4 : Reach FI ⟨ethInit, size, self, 0, ch, kec, cr⟩ (.run ⟨6, [0x80], dm1, []⟩) (.run ⟨7, [0, 0x80], dm1, []⟩) := reach_step rfl
  have s5 : Reach FI ⟨ethInit, size, self, 0, ch, kec, cr⟩ (.run ⟨7, [0, 0x80], dm1, []⟩) (.run ⟨9, [0x15, 0, 0x80], dm1, []⟩) := reach_step rfl
  have s6 : Reach FI ⟨ethInit, size, self, 0, ch, kec, cr⟩ (.run ⟨9, [0x15, 0, 0x80], dm1, []⟩) (.run ⟨10, [0x80], dm1, []⟩) := reach_step rfl
  have s7 : Reach FI ⟨ethInit, size, self, 0, ch, kec, cr⟩ (.run ⟨10, [0x80], dm1, []⟩) (.run ⟨13, [0x5ae1, 0x80], dm1, []⟩) := reach_step rfl
  have s8 : Reach FI ⟨ethInit, size, self, 0, ch, kec, cr⟩ (.run ⟨13, [0x5ae1, 0x80], dm1, []⟩) (.run ⟨14, [0x80, 0x5ae1], dm1, []⟩) := reach_step rfl
  have s9 : Reach FI ⟨ethInit, size, self, 0, ch, kec, cr⟩ (.run ⟨14, [0x80, 0x5ae1], dm1, []⟩) (.run ⟨15, [0x5ae1, 0x80, 0x5ae1], dm1, []⟩) := reach_step rfl
  have s10 : Reach FI ⟨ethInit, size, self, 0, ch, kec, cr⟩ (.run ⟨15, [0x5ae1, 0x80, 0x5ae1], dm1, []⟩) (.run ⟨18, [0x1a, 0x5ae1, 0x80, 0x5ae1], dm1, []⟩) := reach_step rfl
  have s11 : Reach FI ⟨ethInit, size, self, 0, ch, kec, cr⟩ (.run ⟨18, [0x1a, 0x5ae1, 0x80, 0x5ae1], dm1, []⟩) (.run ⟨19, [0x80, 0x1a, 0x5ae1, 0x80, 0x5ae1], dm1, []⟩) := reach_step rfl
  have s12 : Reach FI ⟨ethInit, size, self, 0, ch, kec, cr⟩ (.run ⟨19, [0x80, 0x1a, 0x5ae1, 0x80, 0x5ae1], dm1, []⟩) (.run ⟨20, [0x80, 0x5ae1], dm2, []⟩) := reach_step rfl
  have s13 : Reach FI ⟨ethInit, size, self, 0, ch, kec, cr⟩ (.run ⟨20, [0x80, 0x5ae1], dm2, []⟩) (.ret (readMem dm2 0x80 0x5ae1) []) := reach_step rfl
  exact reach_trans s0 (reach_trans s1 (reach_trans s2 (reach_trans s3 (reach_trans s4 (reach_trans s5
    (reach_trans s6 (reach_trans s7 (reach_trans s8 (reach_trans s9 (reach_trans s10 (reach_trans s11
    (reach_trans s12 s13))))))))))))

theorem run_rev (size self v : Nat) (hv : v ≠ 0) (ch : Nat → Nat) (kec : List Nat → Nat)
    (cr : Nat → List Nat → Option (Nat × List Nat)) :
    Reach FI ⟨ethInit, size, self, v, ch, kec, cr⟩ Deploy.start (.rev []) := by
  obtain ⟨w, rfl⟩ := Nat.exists_eq_succ_of_ne_zero hv
  have hj : isJD ethInit 0x15 = true := by decide +kernel
  have s0 : Reach FI ⟨ethInit, size, self, w + 1, ch, kec, cr⟩ (.run ⟨0, [], fun _ => 0, []⟩) (.run ⟨2, [0x80], fun _ => 0, []⟩) := reach_step rfl
  have s1 : Reach FI ⟨ethInit, size, self, w + 1, ch, kec, cr⟩ (.run ⟨2, [0x80], fun _ => 0, []⟩) (.run ⟨3, [0x80, 0x80], fun _ => 0, []⟩) := reach_step rfl
  have s2 : Reach FI ⟨ethInit, size, self, w + 1, ch, kec, cr⟩ (.run ⟨3, [0x80, 0x80], fun _ => 0, []⟩) (.run ⟨5, [0x40, 0x80, 0x80], fun _ => 0, []⟩) := reach_step rfl
  have s3 : Reach FI ⟨ethInit, size, self, w + 1, ch, kec, cr⟩ (.run ⟨5, [0x40, 0x80, 0x80], fun _ => 0, []⟩) (.run ⟨6, [0x80], dm1, []⟩) := reach_step rfl
  have s4 : Reach FI ⟨ethInit, size, self, w + 1, ch, kec, cr⟩ (.run ⟨6, [0x80], dm1, []⟩) (.run ⟨7, [w + 1, 0x80], dm1, []⟩) := reach_step rfl
  have s5 : Reach FI ⟨ethInit, size, self, w + 1, ch, kec, cr⟩ (.run ⟨7, [w + 1, 0x80], dm1, []⟩) (.run ⟨9, [0x15, w + 1, 0x80], dm1, []⟩) := reach_step rfl
  have e6 := step_jumpi ⟨ethInit, size, self, w + 1, ch, kec, cr⟩ 9 0x15 (w + 1) [0x80] dm1 [] (show ethInit 9 = 0x57 by decide)
  have s6 : Reach FI ⟨ethInit, size, self, w + 1, ch, kec, cr⟩ (.run ⟨9, [0x15, w + 1, 0x80], dm1, []⟩) (.run ⟨0x15, [0x80], dm1, []⟩) := reach_step (by dsimp only at e6; rw [e6, if_neg (Nat.succ_ne_zero w), if_pos hj])
  have s7 : Reach FI ⟨ethInit, size, self, w + 1, ch, kec, cr⟩ (.run ⟨0x15, [0x80], dm1, []⟩) (.run ⟨0x16, [0x80], dm1, []⟩) := reach_step rfl
  have s8 : Reach FI ⟨ethInit, size, self, w + 1, ch, kec, cr⟩ (.run ⟨0x16, [0x80], dm1, []⟩) (.run ⟨0x17, [0, 0x80], dm1, []⟩) := reach_step rfl
  have s9 : Reach FI ⟨ethInit, size, self, w + 1, ch, kec, cr⟩ (.run ⟨0x17, [0, 0x80], dm1, []⟩) (.run ⟨0x18, [0, 0, 0x80], dm1, []⟩) := reach_step rfl
  have s10 : Reach FI ⟨ethInit, size, self, w + 1, ch, kec, cr⟩ (.run ⟨0x18, [0, 0, 0x80], dm1, []⟩) (.rev []) := reach_step rfl
  exact reach_trans s0 (reach_trans s1 (reach_trans s2 (reach_trans s3 (reach_trans s4 (reach_trans s5
    (reach_trans s6 (reach_trans s7 (reach_trans s8 (reach_trans s9 s10)))))))))

theorem out_eq : readMem dm2 0x80 0x5ae1 = ethRt := by
  unfold readMem ethRt dm2
  rw [← ethLen_eq]
  apply List.map_congr_left
  intro i hi
  rw [List.mem_range] at hi
  unfold writeMem codeBytes
  rw [if_pos (by simp; omega), show 0x80 + i - 0x80 = i by omega, List.getD_eq_getElem?_getD, List.getElem?_map,
    List.getElem?_range hi]
  simp only [Option.map_some, Option.getD_some]
  unfold ethInit
  rw [if_neg (by omega), if_pos (by omega), show 0x1a + i - 26 = i by omega]

/-- **The deployment of ZKNOX_ethdilithium**: a creation frame running the creation code returns only with
    CALLVALUE 0, creates nothing and returns the pinned runtime. -/
theorem deploy_returns (C : Ctx) (hc : C.code = ethInit) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made) : C.value = 0 ∧ made = [] ∧ out = ethRt := by
  obtain ⟨code, size, self, value, ch, kec, cr⟩ := C
  simp only at hc
  subst hc
  by_cases hv : value = 0
  · subst hv
    have h := L3c.returns_of_reach _ out made _ (run_ret size self ch kec cr) trivial hret
    injection h with h1 h2
    exact ⟨rfl, h2.symm, h1 ▸ out_eq⟩
  · have h := L3c.returns_of_reach _ out made _ (run_rev size self value hv ch kec cr) trivial hret
    cases h

theorem deploy_exists (C : Ctx) (hc : C.code = ethInit) (hv : C.value = 0) : Returns C ethRt [] := by
  obtain ⟨code, size, self, value, ch, kec, cr⟩ := C
  simp only at hc hv
  subst hc hv
  obtain ⟨n, hn⟩ := run_ret size self ch kec cr
  exact ⟨n, by rw [hn, ← out_eq]⟩

/-! ## SSTORE2 (setKey) -/

/-- The 14-byte constructor of `Bytecode.creationCodeFor(code)` for a code of n bytes (PUSH4 n, big-endian). -/
def sstore2Hdr (n : Nat) : List Nat :=
  [0x63, n / 16777216 % 256, n / 65536 % 256, n / 256 % 256, n % 256, 0x80, 0x60, 0x0e, 0x60, 0x00, 0x39, 0x60, 0x00,
    0xf3]

/-- `Bytecode.creationCodeFor(0x00 ‖ data)`, the init code of `SSTORE2.write(data)`. -/
def sstore2Init (data : List Nat) : List Nat := sstore2Hdr (data.length + 1) ++ (0 :: data)

theorem hdr_len (n : Nat) : (sstore2Hdr n).length = 14 := rfl

theorem init_lo (data : List Nat) (p : Nat) (hp : p < 14) :
    codeOf (sstore2Init data) p = (sstore2Hdr (data.length + 1)).getD p 0 := by
  unfold codeOf sstore2Init
  rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_append_left (by rw [hdr_len]; exact hp)]

theorem init_hi (data : List Nat) (i : Nat) :
    codeOf (sstore2Init data) (14 + i) = (0 :: data).getD i 0 := by
  unfold codeOf sstore2Init
  rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_append_right (by rw [hdr_len]; omega),
    hdr_len, Nat.add_sub_cancel_left]

/-- The 32-bit length word read by PUSH4. -/
theorem push4_len (data : List Nat) (h : data.length + 1 < 2 ^ 32) :
    wordN 4 (codeOf (sstore2Init data)) 1 = data.length + 1 := by
  unfold wordN
  simp only [List.range_succ, List.range_zero, List.nil_append, List.foldl_append, List.foldl_cons, List.foldl_nil]
  rw [init_lo data _ (by decide), init_lo data _ (by decide), init_lo data _ (by decide), init_lo data _ (by decide)]
  simp only [sstore2Hdr, List.getD_cons_succ, List.getD_cons_zero]
  omega

theorem codeBytes_tail (data : List Nat) :
    codeBytes (codeOf (sstore2Init data)) 14 (data.length + 1) = 0 :: data := by
  unfold codeBytes
  apply List.ext_getElem
  · simp
  · intro i h1 h2
    simp only [List.getElem_map, List.getElem_range]
    rw [init_hi, List.getD_eq_getElem?_getD, List.getElem?_eq_getElem h2]
    rfl

theorem read_write (l : List Nat) : readMem (writeMem (fun _ => 0) 0 l) 0 l.length = l := by
  unfold readMem writeMem
  apply List.ext_getElem
  · simp
  · intro i h1 h2
    simp only [List.getElem_map, List.getElem_range, Nat.zero_add, Nat.sub_zero]
    rw [if_pos ⟨Nat.zero_le _, h2⟩, List.getD_eq_getElem?_getD, List.getElem?_eq_getElem h2]
    rfl

theorem sstore2_run (data : List Nat) (h : data.length + 1 < 2 ^ 32) (size self value : Nat) (ch : Nat → Nat)
    (kec : List Nat → Nat) (cr : Nat → List Nat → Option (Nat × List Nat)) :
    Reach FI ⟨codeOf (sstore2Init data), size, self, value, ch, kec, cr⟩ Deploy.start (.ret (0 :: data) []) := by
  have hl := push4_len data h
  have b : ∀ p, p < 14 → codeOf (sstore2Init data) p = (sstore2Hdr (data.length + 1)).getD p 0 := init_lo data
  have w1 : ∀ p, p < 14 → wordN 1 (codeOf (sstore2Init data)) p = (sstore2Hdr (data.length + 1)).getD p 0 := by
    intro p hp; unfold wordN; simp only [List.range_one, List.foldl_cons, List.foldl_nil]; rw [Nat.add_zero, b p hp]; omega
  let C : Ctx := ⟨codeOf (sstore2Init data), size, self, value, ch, kec, cr⟩
  have g : ∀ (s : Deploy.St (Nat → Nat)), gstep FI C (.run s) = gbody FI C s (C.code s.pc) := fun _ => rfl
  have s0 : Reach FI C Deploy.start (.run ⟨5, [data.length + 1], fun _ => 0, []⟩) := by
    refine reach_step ?_
    rw [Deploy.start, g]
    show gbody FI C _ (codeOf (sstore2Init data) 0) = _
    rw [b 0 (by decide)]
    show (Deploy.Res.run ⟨0 + 1 + 4, wordN 4 (codeOf (sstore2Init data)) (0 + 1) :: [], fun _ => 0, []⟩) = _
    rw [hl]
  have s1 : Reach FI C (.run ⟨5, [data.length + 1], fun _ => 0, []⟩)
      (.run ⟨6, [data.length + 1, data.length + 1], fun _ => 0, []⟩) := by
    refine reach_step ?_
    rw [g]; show gbody FI C _ (codeOf (sstore2Init data) 5) = _
    rw [b 5 (by decide)]; rfl
  have s2 : Reach FI C (.run ⟨6, [data.length + 1, data.length + 1], fun _ => 0, []⟩)
      (.run ⟨8, [14, data.length + 1, data.length + 1], fun _ => 0, []⟩) := by
    refine reach_step ?_
    rw [g]; show gbody FI C _ (codeOf (sstore2Init data) 6) = _
    rw [b 6 (by decide)]
    show (Deploy.Res.run ⟨6 + 1 + 1, wordN 1 (codeOf (sstore2Init data)) (6 + 1) :: _, fun _ => 0, []⟩) = _
    rw [w1 7 (by decide)]; rfl
  have s3 : Reach FI C (.run ⟨8, [14, data.length + 1, data.length + 1], fun _ => 0, []⟩)
      (.run ⟨10, [0, 14, data.length + 1, data.length + 1], fun _ => 0, []⟩) := by
    refine reach_step ?_
    rw [g]; show gbody FI C _ (codeOf (sstore2Init data) 8) = _
    rw [b 8 (by decide)]
    show (Deploy.Res.run ⟨8 + 1 + 1, wordN 1 (codeOf (sstore2Init data)) (8 + 1) :: _, fun _ => 0, []⟩) = _
    rw [w1 9 (by decide)]; rfl
  have s4 : Reach FI C (.run ⟨10, [0, 14, data.length + 1, data.length + 1], fun _ => 0, []⟩)
      (.run ⟨11, [data.length + 1], writeMem (fun _ => 0) 0 (0 :: data), []⟩) := by
    refine reach_step ?_
    rw [g]; show gbody FI C _ (codeOf (sstore2Init data) 10) = _
    rw [b 10 (by decide)]
    show (Deploy.Res.run ⟨10 + 1, _, writeMem (fun _ => 0) 0 (codeBytes (codeOf (sstore2Init data)) 14
      (data.length + 1)), []⟩) = _
    rw [codeBytes_tail]
  have s5 : Reach FI C (.run ⟨11, [data.length + 1], writeMem (fun _ => 0) 0 (0 :: data), []⟩)
      (.run ⟨13, [0, data.length + 1], writeMem (fun _ => 0) 0 (0 :: data), []⟩) := by
    refine reach_step ?_
    rw [g]; show gbody FI C _ (codeOf (sstore2Init data) 11) = _
    rw [b 11 (by decide)]
    show (Deploy.Res.run ⟨11 + 1 + 1, wordN 1 (codeOf (sstore2Init data)) (11 + 1) :: _, _, []⟩) = _
    rw [w1 12 (by decide)]; rfl
  have s6 : Reach FI C (.run ⟨13, [0, data.length + 1], writeMem (fun _ => 0) 0 (0 :: data), []⟩)
      (.ret (0 :: data) []) := by
    refine reach_step ?_
    rw [g]; show gbody FI C _ (codeOf (sstore2Init data) 13) = _
    rw [b 13 (by decide)]
    show (Deploy.Res.ret (readMem (writeMem (fun _ => 0) 0 (0 :: data)) 0 (data.length + 1)) []) = _
    rw [show data.length + 1 = (0 :: data).length from rfl, read_write]
  exact reach_trans s0 (reach_trans s1 (reach_trans s2 (reach_trans s3 (reach_trans s4 (reach_trans s5 s6)))))

/-- **SSTORE2 stores `0x00 ‖ data`**: the creation code returns it and creates nothing. -/
theorem sstore2_returns (data : List Nat) (h : data.length + 1 < 2 ^ 32) (C : Ctx)
    (hc : C.code = codeOf (sstore2Init data)) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made) : out = 0 :: data ∧ made = [] := by
  obtain ⟨code, size, self, value, ch, kec, cr⟩ := C
  simp only at hc
  subst hc
  have r := L3c.returns_of_reach _ out made _ (sstore2_run data h size self value ch kec cr) trivial hret
  injection r with h1 h2
  exact ⟨h1.symm, h2.symm⟩

/-- Under `CreateOK`, the account that a CREATE of `sstore2Init data` makes has the code `0x00 ‖ data`. -/
theorem sstore2_code (C : Ctx) (hC : CreateOK C) (v : Nat) (data : List Nat) (h : data.length + 1 < 2 ^ 32)
    (a : Nat) (c : List Nat) (hcr : C.create v (sstore2Init data) = some (a, c)) : c = 0 :: data := by
  obtain ⟨_, _, _, C', hc', _, made', hr⟩ := hC v _ a c hcr
  exact (sstore2_returns data h C' hc' c made' hr).1

end L19f

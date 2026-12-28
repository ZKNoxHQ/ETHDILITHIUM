/- SPDX-License-Identifier: MIT
   What the ML-DSA-87 slab terminal returns: the Z words of its records,
   read back from its final memory, given the forward kernel interface on
   its four inputs. The host calls it twice: once on responses 4-6 and the
   challenge, once on responses 0-3.

   A Z word has four lanes at a pitch of 49 bits, the top one at bit 147.
   Lane 0 is MULMOD(4K, W, q·2^194) shifted right by 47 bits and stored at
   the Z word; lanes 1 to 3 are MULMOD(4K, W·2^16, q·2^H), H = 210, 209,
   208, stored 14, 20 and 26 bytes after it. With the bounds checked by
   QTerm.ktOK (the multipliers are those of the 65 terminal), each residue is
   1, 1, 2 or 4 times phi times the output of the DFX terminal. -/
import L5.Term87
import L5.TSpec

set_option autoImplicit false

namespace MLDSA.KS.QT87
open MLDSA MLDSA.KS MLDSA.KS.Evm
open MLDSA.KS.Term (root sigma bound inOff inWord tvq lane)
open MLDSA.KS.QTerm (zOff kT uSum lowK lane_gen phi ktOK ktOK_all uSum_mod nmul_cong
  cdword_lt256 word_small cdword_shift2 range_split)
open MLDSA.KS.L5 (ForwardOutN term_transformN)
open MLDSA.KS.Q (cdOfL runCode runCode_of)

theorem wmulmod_comm (a b m : Nat) : wmulmod a b m = wmulmod b a m := by
  unfold wmulmod; rw [Nat.mul_comm]

def relOffs : List Nat :=
  [0, 14, 20, 26, 32, 46, 52, 58, 64, 78, 84, 90, 96, 110, 116, 122]

theorem relStores_offs (K w : Nat → Nat) (m : Nat → Nat) :
    (relStores K w m).map (·.1) = relOffs := rfl

theorem later_addr (cd : Nat → UInt8) (n : Nat) (X : List Nat) (hX : ∀ x ∈ X, n < x) (p : Nat × Nat)
    (hp : p ∈ allStores cd X) : recA n + 128 ≤ p.1 := by
  simp only [allStores, List.mem_flatMap] at hp
  obtain ⟨n', hn', h⟩ := hp
  simp only [stores, List.mem_map] at h
  obtain ⟨y, _, rfl⟩ := h
  have := hX n' hn'
  show recA n + 128 ≤ recA n' + y.1
  unfold recA; omega

/-- Bytes [o, o + k) of record n, from the store (a, V) that covers them last. -/
theorem read_rec (cd : Nat → UInt8) (n : Nat) (hn : n < 64) (i o k a V : Nat)
    (hc : covers relOffs i o k = true) (hok : o + k ≤ 128)
    (hget : (relStores (kP n) (ldW cd n) md).getD i (0, 0) = (a, V)) :
    wordN k (termMem cd) (recA n + o) = V / 256 ^ (a + 32 - o - k) % 256 ^ k := by
  obtain ⟨X, hX, hgt⟩ := range_split n 64 hn
  unfold termMem
  rw [hX]
  have e : allStores cd (List.range n ++ n :: X) = allStores cd (List.range n) ++
      (relStores (kP n) (ldW cd n) md).map (fun p => (recA n + p.1, p.2)) ++
      allStores cd X := by
    simp only [allStores, List.flatMap_append, List.flatMap_cons, stores, List.append_assoc]
  rw [e]
  have h := read_idx (mstoreAll (fun _ => 0) (allStores cd (List.range n))) (recA n)
    (relStores (kP n) (ldW cd n) md) [] (allStores cd X) i o k
    (by rw [relStores_offs]; exact hc)
    (fun p hp => Or.inr (by have := later_addr cd n X hgt p hp; omega))
  rw [hget] at h
  rw [← h, List.nil_append, ← mstoreAll_append, ← List.append_assoc]

theorem z_pieces (f : Nat → Nat) (a : Nat) :
    wordN 32 f a = wordN 14 f a * 256^18 + wordN 6 f (a + 14) * 256^12 + wordN 6 f (a + 20) * 256^6 +
      wordN 6 f (a + 26) := by
  have e1 := wordN_add 14 18 f a
  have e2 := wordN_add 6 12 f (a + 14)
  have e3 := wordN_add 6 6 f (a + 20)
  simp only [Nat.add_assoc, Nat.reduceAdd] at e1 e2 e3
  rw [show (32 : Nat) = 14 + 18 by rfl, e1, e2, e3]
  have p2 : (256 : Nat)^18 = 256^12 * 256^6 := by decide
  have p3 : (256 : Nat)^12 = 256^6 * 256^6 := by decide
  generalize wordN 14 f a = x0
  generalize wordN 6 f (a + 14) = x1
  generalize wordN 6 f (a + 20) = x2
  generalize wordN 6 f (a + 26) = x3
  omega

/-- The Z word as its four stored pieces. -/
def zLanes (k : Nat) (w : Nat → Nat) : Nat :=
  wshr 47 (wmulmod k (w 0) (md 0)) / 256^18 % 256^14 * 256^18 +
  wmulmod k (w 1) (md 1) / 256^26 % 256^6 * 256^12 +
  wmulmod k (w 2) (md 2) / 256^26 % 256^6 * 256^6 + wmulmod k (w 3) (md 3) / 256^26 % 256^6

theorem zv_read (cd : Nat → UInt8) (n idx : Nat) (hn : n < 64) (hi : idx < 4) :
    wordN 32 (termMem cd) (zA n idx) = zLanes (kP n idx) (ldW cd n) := by
  rcases (show idx = 0 ∨ idx = 1 ∨ idx = 2 ∨ idx = 3 by omega) with rfl | rfl | rfl | rfl
  · show wordN 32 (termMem cd) (recA n + 64) = _
    rw [z_pieces]
    simp only [Nat.add_assoc, Nat.reduceAdd]
    have r0 := read_rec cd n hn 8 64 14 64 _ (by decide +kernel) (by decide) rfl
    have r1 := read_rec cd n hn 9 78 6 78 _ (by decide +kernel) (by decide) rfl
    have r2 := read_rec cd n hn 10 84 6 84 _ (by decide +kernel) (by decide) rfl
    have r3 := read_rec cd n hn 11 90 6 90 _ (by decide +kernel) (by decide) rfl
    simp only [Nat.reduceAdd, Nat.reduceSub] at r0 r1 r2 r3
    rw [r0, r1, r2, r3]
    unfold zLanes
    simp only [Nat.add_assoc, wmulmod_comm (ldW cd n 3)]
  · show wordN 32 (termMem cd) (recA n + 0) = _
    rw [z_pieces]
    simp only [Nat.add_assoc, Nat.reduceAdd]
    have r0 := read_rec cd n hn 0 0 14 0 _ (by decide +kernel) (by decide) rfl
    have r1 := read_rec cd n hn 1 14 6 14 _ (by decide +kernel) (by decide) rfl
    have r2 := read_rec cd n hn 2 20 6 20 _ (by decide +kernel) (by decide) rfl
    have r3 := read_rec cd n hn 3 26 6 26 _ (by decide +kernel) (by decide) rfl
    simp only [Nat.reduceAdd, Nat.reduceSub] at r0 r1 r2 r3
    rw [r0, r1, r2, r3]
    unfold zLanes
    simp only [Nat.add_assoc, wmulmod_comm (ldW cd n 3)]
  · show wordN 32 (termMem cd) (recA n + 96) = _
    rw [z_pieces]
    simp only [Nat.add_assoc, Nat.reduceAdd]
    have r0 := read_rec cd n hn 12 96 14 96 _ (by decide +kernel) (by decide) rfl
    have r1 := read_rec cd n hn 13 110 6 110 _ (by decide +kernel) (by decide) rfl
    have r2 := read_rec cd n hn 14 116 6 116 _ (by decide +kernel) (by decide) rfl
    have r3 := read_rec cd n hn 15 122 6 122 _ (by decide +kernel) (by decide) rfl
    simp only [Nat.reduceAdd, Nat.reduceSub] at r0 r1 r2 r3
    rw [r0, r1, r2, r3]
    unfold zLanes
    simp only [Nat.add_assoc]
  · show wordN 32 (termMem cd) (recA n + 32) = _
    rw [z_pieces]
    simp only [Nat.add_assoc, Nat.reduceAdd]
    have r0 := read_rec cd n hn 4 32 14 32 _ (by decide +kernel) (by decide) rfl
    have r1 := read_rec cd n hn 5 46 6 46 _ (by decide +kernel) (by decide) rfl
    have r2 := read_rec cd n hn 6 52 6 52 _ (by decide +kernel) (by decide) rfl
    have r3 := read_rec cd n hn 7 58 6 58 _ (by decide +kernel) (by decide) rfl
    simp only [Nat.reduceAdd, Nat.reduceSub] at r0 r1 r2 r3
    rw [r0, r1, r2, r3]
    unfold zLanes
    simp only [Nat.add_assoc, wmulmod_comm (ldW cd n 3)]

section
variable (cd : Nat → UInt8) (u : Nat → Poly) (hf : ForwardOutN 4 cd u)
include hf

theorem fw_small (n j : Nat) (hn : n < 64) (hj : j < 4) : inWord cd n j < 2^240 := by
  have chk := ktOK_all n hn
  simp only [ktOK, Bool.and_eq_true, decide_eq_true_eq] at chk
  exact word_small _ _ (cdword_lt256 cd _) (hf.bounded j n 3 hj hn (by decide)) chk.1

theorem ldW_shift (n j : Nat) (hn : n < 64) (h1 : 1 ≤ j) (h3 : j ≤ 3) : ldW cd n j = inWord cd n j * 2^16 := by
  have hnext : cdword cd (inOff n j + 32) < 2^240 := by
    by_cases h : n < 63
    · have := fw_small cd u hf (n + 1) j (by omega) (by omega)
      rw [show inOff n j + 32 = inOff (n + 1) j by unfold inOff; omega]; exact this
    · by_cases hj : j < 3
      · have := fw_small cd u hf 0 (j + 1) (by omega) (by omega)
        rw [show inOff n j + 32 = inOff 0 (j + 1) by unfold inOff; omega]; exact this
      · have := hf.pad
        rw [show inOff n j + 32 = inOff 0 4 by unfold inOff; omega]; exact this
  have hs := cdword_shift2 cd (inOff n j) (fw_small cd u hf n j hn (by omega)) hnext
  rcases (show j = 1 ∨ j = 2 ∨ j = 3 by omega) with rfl | rfl | rfl <;> exact hs

end

/-- Lane 0: modulus q·2^194, shifted right by 47 bits, read from bit 144 of the shifted word. -/
theorem lane_v0 (K W bd : Nat) (hK : K < 2^256) (hW : W < 2^256) (hb : ∀ l, l < 4 → lane W l ≤ bd)
    (hlow : bd * lowK K < 2^188) :
    wshr 47 (wmulmod (4 * K) W (md 0)) / 256^18 % 256^14 = 8 * ((1 * uSum K W) % 8380417) := by
  have h := lane_gen K W 4 (2^194) 1 (2^191) 8 bd (by decide) (by decide) (by decide) (by decide) hK hW hb
    (by generalize bd * lowK K = x at *; omega)
  have hr : (1 * uSum K W) % 8380417 < 8380417 := Nat.mod_lt _ (by decide)
  unfold wshr wmulmod; rw [md.eq_1]
  rw [if_pos (by decide), if_neg (by decide), Nat.mul_assoc 4 K W, Nat.div_div_eq_div_mul,
    show (2 : Nat)^47 * 256^18 = 2^191 by decide, h]
  generalize (1 * uSum K W) % 8380417 = r at *
  omega

/-- Lanes 1 to 3: the word is shifted by 16 bits, modulus q·2^H, read from bit 208. -/
theorem lane_vj (K W bd MH G R : Nat) (hc : 4 * 2^16 * (2^64 * 2^64 * 2^64) = MH * G) (hM : MH = 2^208 * R)
    (hR : 0 < R) (hR8 : R ≤ 8) (hK : K < 2^256) (hW : W < 2^256) (hb : ∀ l, l < 4 → lane W l ≤ bd)
    (hlow : bd * lowK K < 2^188) :
    (4 * K * (W * 2^16)) % (8380417 * MH) / 256^26 % 256^6 = R * ((G * uSum K W) % 8380417) := by
  have h := lane_gen K W (4 * 2^16) MH G (2^208) R bd hc hM (by decide) hR hK hW hb
    (by generalize bd * lowK K = x at *; omega)
  have hr : (G * uSum K W) % 8380417 < 8380417 := Nat.mod_lt _ (by decide)
  have e : 4 * K * (W * 2^16) = 4 * 2^16 * (K * W) := by
    rw [Nat.mul_assoc 4 K, ← Nat.mul_assoc K W, Nat.mul_comm (K * W), ← Nat.mul_assoc]
  rw [e, show (256 : Nat)^26 = 2^208 by decide, h]
  have : R * ((G * uSum K W) % 8380417) ≤ 8 * 8380416 :=
    Nat.mul_le_mul hR8 (by omega)
  generalize R * ((G * uSum K W) % 8380417) = y at *
  omega

/-- Kronecker word of the 87 slab layout: four lanes, column j at bit 49(3 - j). -/
def kron4 (f : Nat → Nat) : Nat := f 3 + 2^49 * f 2 + 2^98 * f 1 + 2^147 * f 0

/-- Factor of lane j of a 87 Z word: 1, 1, 2, 4. -/
def gain : Nat → Nat
  | 0 => 1 | 1 => 1 | 2 => 2 | _ => 4

theorem zLanes_val (K bd : Nat) (w W : Nat → Nat) (hK : K < 2^256) (hlow : bd * lowK K < 2^188)
    (hW : ∀ j, j < 4 → W j < 2^256) (hb : ∀ j, j < 4 → ∀ l, l < 4 → lane (W j) l ≤ bd)
    (h0 : w 0 = W 0) (hs : ∀ j, 1 ≤ j → j ≤ 3 → w j = W j * 2^16) :
    zLanes (4 * K) w = kron4 (fun j => (gain j * uSum K (W j)) % 8380417) := by
  unfold zLanes
  rw [h0, hs 1 (by decide) (by decide), hs 2 (by decide) (by decide), hs 3 (by decide) (by decide)]
  rw [lane_v0 K (W 0) bd hK (hW 0 (by decide)) (hb 0 (by decide)) hlow]
  have v1 := lane_vj K (W 1) bd (2^210) 1 4 (by decide) (by decide) (by decide) (by decide) hK
    (hW 1 (by decide)) (hb 1 (by decide)) hlow
  have v2 := lane_vj K (W 2) bd (2^209) 2 2 (by decide) (by decide) (by decide) (by decide) hK
    (hW 2 (by decide)) (hb 2 (by decide)) hlow
  have v3 := lane_vj K (W 3) bd (2^208) 4 1 (by decide) (by decide) (by decide) (by decide) hK
    (hW 3 (by decide)) (hb 3 (by decide)) hlow
  have u1 : wmulmod (4 * K) (W 1 * 2^16) (md 1) = (4 * K * (W 1 * 2^16)) % (8380417 * 2^210) := by
    unfold wmulmod; rw [if_neg (by decide)]; rfl
  have u2 : wmulmod (4 * K) (W 2 * 2^16) (md 2) = (4 * K * (W 2 * 2^16)) % (8380417 * 2^209) := by
    unfold wmulmod; rw [if_neg (by decide)]; rfl
  have u3 : wmulmod (4 * K) (W 3 * 2^16) (md 3) = (4 * K * (W 3 * 2^16)) % (8380417 * 2^208) := by
    unfold wmulmod; rw [if_neg (by decide)]; rfl
  rw [u1, u2, u3, v1, v2, v3]
  unfold kron4
  simp only [gain]
  have r0 : (1 * uSum K (W 0)) % 8380417 < 8380417 := Nat.mod_lt _ (by decide)
  have r1 : (1 * uSum K (W 1)) % 8380417 < 8380417 := Nat.mod_lt _ (by decide)
  have r2 : (2 * uSum K (W 2)) % 8380417 < 8380417 := Nat.mod_lt _ (by decide)
  have r3 : (4 * uSum K (W 3)) % 8380417 < 8380417 := Nat.mod_lt _ (by decide)
  generalize (1 * uSum K (W 0)) % 8380417 = a0 at *
  generalize (1 * uSum K (W 1)) % 8380417 = a1 at *
  generalize (2 * uSum K (W 2)) % 8380417 = a2 at *
  generalize (4 * uSum K (W 3)) % 8380417 = a3 at *
  omega

/-- The values carried by the records of one call of the 87 terminal: lane j
    of the Z word of coefficient k = 4n + idx is gain j · phi k times
    coefficient k of the NTT of forward input j. -/
theorem record_z (cd : Nat → UInt8) (u : Nat → Poly) (hf : ForwardOutN 4 cd u) (n idx : Nat)
    (hn : n < 64) (hi : idx < 4) :
    wordN 32 (termMem cd) (zA n idx) =
      kron4 (fun j => gain j * (phi (4*n + idx) * (transformE false (u j)).getD (4*n + idx) 0) % q) := by
  have chk := ktOK_all n hn
  simp only [ktOK, List.all_eq_true, List.mem_range, Bool.and_eq_true, decide_eq_true_eq] at chk
  obtain ⟨⟨hK, hlow⟩, _⟩ := chk.2 idx hi
  rw [zv_read cd n idx hn hi]
  show zLanes (4 * kT n idx) (ldW cd n) = _
  rw [zLanes_val (kT n idx) (bound n) (ldW cd n) (inWord cd n) hK hlow (fun j _ => cdword_lt256 cd _)
    (fun j hj l hl => hf.bounded j n l (by omega) hn hl) rfl
    (fun j h1 h3 => ldW_shift cd u hf n j hn h1 h3)]
  have key (j : Nat) (hj : j < 4) : (gain j * uSum (kT n idx) (inWord cd n j)) % 8380417 =
      gain j * (phi (4*n + idx) * (transformE false (u j)).getD (4*n + idx) 0) % q := by
    have h := uSum_mod n idx (inWord cd n j) hn hi (cdword_lt256 cd _)
      (fun l hl => hf.bounded j n l (by omega) hn hl)
    rw [term_transformN 4 cd u hf j n idx hj hn hi] at h
    exact nmul_cong _ _ _ h
  unfold kron4
  dsimp only
  rw [key 0 (by decide), key 1 (by decide), key 2 (by decide), key 3 (by decide)]

/-- The terminal answers a call on input I with the 8,192 bytes of its records. -/
theorem term_out (I : List Nat) :
    runCode termImage I = some (termOut (cdOfL I)) :=
  runCode_of _ _ _ (term_exec _)

end MLDSA.KS.QT87

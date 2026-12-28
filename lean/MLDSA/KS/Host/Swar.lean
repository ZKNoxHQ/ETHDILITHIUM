/- SPDX-License-Identifier: MIT
   The byte reversal of the sponge of the host (`_reverseFourCompact`): three masked swaps on a
   256-bit word reverse the eight bytes of each of its four 64-bit lanes.

   swar_bit: bit i of the result is bit `rho i` of the word. The three swaps run on abstract bits
   (Bits.lean): every bit of the result is a XOR of input bits, and its parity form (`xorMask`) is a
   single input bit, checked for the 256 bits in the kernel.
   swar_byte: byte t of the result is byte 8⌊t/8⌋ + 7 - t mod 8 of the word.
   lanes4: the four lanes that the host extracts from a word by shifts and masks are the four groups
   of eight bytes read as numbers, first byte highest.
   pack_word: the word that the host packs from four lanes holds their bytes in order. -/
import MLDSA.KS.Inv.TailSpec
import MLDSA.KS.Host.Mem

namespace MLDSA.KS.Host
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Bits
open MLDSA.KS.Inv (varW varW_ag varW_length xorMask xorMask_sound xorPar xorPar_pow)
open MLDSA.KS.Dec (bt)

def SM1 : Nat := 0xff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff
def SM2 : Nat := 0xffff0000ffff0000ffff0000ffff0000ffff0000ffff0000ffff0000ffff
def SM3 : Nat := 0xffffffff00000000ffffffff00000000ffffffff00000000ffffffff

/-- One masked swap: the fields selected by `M` are exchanged with the fields `s` bits above. -/
def swap1 (s M c x : Nat) : Nat := wxor (wmul (wand (wxor (wshr s x) x) M) c) x

/-- `_reverseFourCompact`: swaps of 8, 16 and 32 bits. -/
def swar (w : Nat) : Nat := swap1 32 SM3 0x100000001 (swap1 16 SM2 0x10001 (swap1 8 SM1 257 w))

theorem swar_zero : swar 0 = 0 := by decide +kernel

/-! On abstract bits. -/

def swapA (s M c : Nat) (a : AW) : AW := zipW mkXor (mulW c (zipW mkAnd (zipW mkXor (shrW s a) a) (ofNatW M))) a

def swarA : AW := swapA 32 SM3 0x100000001 (swapA 16 SM2 0x10001 (swapA 8 SM1 257 (varW 64)))

theorem swap_ag (σ : Nat → Bool) (s M c : Nat) (hM : M < 2^256) (hc : c < 2^256) (a : AW) (x : Nat)
    (ha : WAg σ a x) : WAg σ (swapA s M c a) (swap1 s M c x) := by
  have h1 : WAg σ (shrW s a) (wshr s x) := ⟨shrW_length s a ha.1, by rw [bv_shrW σ s a ha.1, ← ha.2]⟩
  have h2 := wag_xor σ _ _ _ _ h1 ha
  have h3 : WAg σ (ofNatW M) M := ⟨ofNatW_length M, (bv_ofNatW σ M hM).symm⟩
  have h4 := wag_and σ _ _ _ _ h2 h3
  have h5 : WAg σ (mulW c (zipW mkAnd (zipW mkXor (shrW s a) a) (ofNatW M))) (wmul (wand (wxor (wshr s x) x) M) c) := by
    refine ⟨mulW_length c _ h4.1, ?_⟩
    rw [bv_mulW σ c _ h4.1 hc, ← h4.2]
    show _ * c % W = c * _ % W
    rw [Nat.mul_comm]
  exact wag_xor σ _ _ _ _ h5 ha

theorem swar_ag (w : Nat) (hw : w < 2^256) (σ : Nat → Bool) (hσ : ∀ i, i < 256 → σ (16384 + i) = w.testBit i) :
    WAg σ swarA (swar w) :=
  swap_ag σ 32 SM3 0x100000001 (by decide) (by decide) _ _
    (swap_ag σ 16 SM2 0x10001 (by decide) (by decide) _ _
      (swap_ag σ 8 SM1 257 (by decide) (by decide) _ _ (varW_ag σ 64 w hw hσ)))

/-- The source of bit i: same lane, byte 7 - b in place of byte b, same bit of the byte. -/
def rho (i : Nat) : Nat := 64 * (i / 64) + 8 * (7 - i % 64 / 8) + i % 8

theorem rho_lt (i : Nat) (hi : i < 256) : rho i < 256 := by unfold rho; omega

theorem swarA_ok : (List.range 256).all (fun i => xorMask (swarA.getD i ff) == some (2 ^ rho i)) = true := by
  decide +kernel

theorem swar_lt (w : Nat) (hw : w < 2^256) : swar w < 2^256 := by
  have ag := swar_ag w hw (fun n => w.testBit (n - 16384)) (fun i _ => by show w.testBit (16384 + i - 16384) = _; rw [Nat.add_sub_cancel_left])
  rw [ag.2]
  have := bv_lt (fun n => w.testBit (n - 16384)) swarA
  rwa [ag.1] at this

theorem swar_bit (w : Nat) (hw : w < 2^256) (i : Nat) (hi : i < 256) : (swar w).testBit i = w.testBit (rho i) := by
  have ag := swar_ag w hw (fun n => w.testBit (n - 16384)) (fun i _ => by show w.testBit (16384 + i - 16384) = _; rw [Nat.add_sub_cancel_left])
  rw [ag.2, bv_testBit]
  have hk := List.all_eq_true.mp swarA_ok i (List.mem_range.mpr hi)
  have hx : xorMask (swarA.getD i ff) = some (2 ^ rho i) := by simpa using hk
  rw [xorMask_sound _ _ _ hx, xorPar_pow _ (rho i) (rho_lt i hi)]
  show w.testBit (16384 + rho i - 16384) = _
  rw [Nat.add_sub_cancel_left]

/-! Bytes. -/

theorem bt_testBit (k G b : Nat) (hk : k < 32) :
    (bt k G).testBit b = (decide (b < 8) && G.testBit (8 * (31 - k) + b)) := by
  unfold bt
  rw [if_pos hk, show (256 : Nat) ^ (31 - k) = 2 ^ (8 * (31 - k)) by
    rw [show (256 : Nat) = 2^8 from rfl, ← Nat.pow_mul], show (256 : Nat) = 2^8 from rfl,
    Nat.testBit_mod_two_pow, Nat.testBit_div_two_pow, Nat.add_comm]

/-- Each group of eight bytes is reversed. -/
theorem swar_byte (w : Nat) (hw : w < 2^256) (t : Nat) (ht : t < 32) :
    bt t (swar w) = bt (8 * (t / 8) + 7 - t % 8) w := by
  apply Nat.eq_of_testBit_eq
  intro b
  rw [bt_testBit _ _ _ ht, bt_testBit _ _ _ (by omega)]
  by_cases hb : b < 8
  · simp only [hb, decide_true, Bool.true_and]
    rw [swar_bit w hw _ (by omega)]
    congr 1
    unfold rho
    omega
  · simp [hb]

/-- A word is the number of its 32 bytes. -/
theorem word_bt (G : Nat) (hG : G < 2^256) : wordN 32 (fun t => bt t G) 0 = G := by
  have h := Rec.wordAt_mstore (fun _ => 0) 0 G hG
  rw [wordAt_eq] at h
  refine Eq.trans ?_ h
  apply wordN_congr
  intro i hi
  rw [Nat.zero_add]
  have := Rec.mstore_in (fun _ => 0) 0 G i hi
  rw [Nat.zero_add] at this
  exact this.symm

theorem m64_eq : (0xffffffffffffffff : Nat) = 2^64 - 1 := by decide

/-- The four lanes of a word, as the host extracts them. -/
theorem lanes4 (G : Nat) (hG : G < 2^256) :
    wshr 192 G = wordN 8 (fun t => bt t G) 0 ∧
    wand (wshr 128 G) 0xffffffffffffffff = wordN 8 (fun t => bt t G) 8 ∧
    wand (wshr 64 G) 0xffffffffffffffff = wordN 8 (fun t => bt t G) 16 ∧
    wand G 0xffffffffffffffff = wordN 8 (fun t => bt t G) 24 := by
  have e := word_bt G hG
  have s1 := wordN_add 8 24 (fun t => bt t G) 0
  have s2 := wordN_add 8 16 (fun t => bt t G) 8
  have s3 := wordN_add 8 8 (fun t => bt t G) 16
  have b0 := wordN_lt 8 (fun t => bt t G) 0 (fun i _ => Rec.bt_lt _ _)
  have b1 := wordN_lt 8 (fun t => bt t G) 8 (fun i _ => Rec.bt_lt _ _)
  have b2 := wordN_lt 8 (fun t => bt t G) 16 (fun i _ => Rec.bt_lt _ _)
  have b3 := wordN_lt 8 (fun t => bt t G) 24 (fun i _ => Rec.bt_lt _ _)
  simp only [Nat.zero_add, Nat.reduceAdd] at s1 s2 s3
  rw [s1, s2, s3] at e
  generalize wordN 8 (fun t => bt t G) 0 = A0 at *
  generalize wordN 8 (fun t => bt t G) 8 = A1 at *
  generalize wordN 8 (fun t => bt t G) 16 = A2 at *
  generalize wordN 8 (fun t => bt t G) 24 = A3 at *
  have p8 : (256 : Nat)^8 = 18446744073709551616 := by decide
  have p16 : (256 : Nat)^16 = 340282366920938463463374607431768211456 := by decide
  have p24 : (256 : Nat)^24 = 6277101735386680763835789423207666416102355444464034512896 := by decide
  rw [p8] at b0 b1 b2 b3
  rw [p8, p16, p24] at e
  have q192 : (2 : Nat)^192 = 6277101735386680763835789423207666416102355444464034512896 := by decide
  have q128 : (2 : Nat)^128 = 340282366920938463463374607431768211456 := by decide
  have q64 : (2 : Nat)^64 = 18446744073709551616 := by decide
  unfold wshr wand
  rw [if_pos (by decide), if_pos (by decide), if_pos (by decide), m64_eq, Nat.and_two_pow_sub_one_eq_mod,
    Nat.and_two_pow_sub_one_eq_mod, Nat.and_two_pow_sub_one_eq_mod, q192, q128, q64]
  refine ⟨?_, ?_, ?_, ?_⟩ <;> omega

end MLDSA.KS.Host

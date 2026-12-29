/- SPDX-License-Identifier: MIT
   L19c: the copy stubs that install a runtime image.

   `stub10 n` = `PUSH2 n DUP1 PUSH1 0x0a PUSH0 CODECOPY PUSH0 RETURN`: the initializer that the generic verifiers'
   constructors put in front of each kernel image (`_createKernel65` and its 44/87 analogues).
   `stub11 n` = `PUSH2 n DUP1 PUSH2 0x000b PUSH0 CODECOPY PUSH0 RETURN`: the initializer of the helper's deployment
   script (script/DeployF1600Helper.s.sol: `abi.encodePacked(hex"61", uint16(runtime.length), hex"8061000b5f395ff3",
   runtime)`).

   `stub10_returns`, `stub11_returns`: in any creation frame whose code is the stub followed by an image of n bytes
   (n < 2^16), the frame returns the image and creates nothing (7 instructions). `bytesOf_split`: the bytes of a
   number made of two parts. -/
import L19c.Img
set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L19c
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3
open MLDSA.KS.Deploy (E Val ev getB segN nthB Ctx St Res start codeOf codeBytes)

def stub10 (n : Nat) : List Nat := [0x61, n / 256, n % 256, 0x80, 0x60, 0x0a, 0x5f, 0x39, 0x5f, 0xf3]

def stub11 (n : Nat) : List Nat := [0x61, n / 256, n % 256, 0x80, 0x61, 0x00, 0x0b, 0x5f, 0x39, 0x5f, 0xf3]

theorem codeOf_append_lt (A B : List Nat) (p : Nat) (h : p < A.length) : codeOf (A ++ B) p = A.getD p 0 := by
  unfold codeOf
  rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_append_left h]

theorem codeOf_append_ge (A B : List Nat) (p : Nat) (h : A.length ≤ p) : codeOf (A ++ B) p = B.getD (p - A.length) 0 := by
  unfold codeOf
  rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_append_right h]

theorem codeBytes_append (A B : List Nat) : codeBytes (codeOf (A ++ B)) A.length B.length = B := by
  unfold codeBytes
  apply List.ext_getElem
  · simp
  · intro i h1 h2
    simp only [List.getElem_map, List.getElem_range]
    rw [codeOf_append_ge _ _ _ (by omega), show A.length + i - A.length = i by omega, List.getD_eq_getElem?_getD,
      List.getElem?_eq_getElem h2]
    rfl

theorem readMem_writeMem0 (L : List Nat) : readMem (writeMem (fun _ => 0) 0 L) 0 L.length = L := by
  unfold readMem writeMem
  apply List.ext_getElem
  · simp
  · intro i h1 h2
    simp only [List.getElem_map, List.getElem_range, Nat.zero_add]
    rw [if_pos ⟨Nat.zero_le _, h2⟩, Nat.sub_zero, List.getD_eq_getElem?_getD, List.getElem?_eq_getElem h2]
    rfl

theorem xbody_push (C : Ctx) (s : St (Nat → Nat)) (o : Nat) (h : 0x5f ≤ o ∧ o ≤ 0x7f) :
    xbody C s o = .run ⟨s.pc + 1 + (o - 0x5f), wordN (o - 0x5f) C.code (s.pc + 1) :: s.stack, s.mem, s.made⟩ := by
  unfold xbody
  rw [if_neg (by omega), if_neg (by omega)]
  unfold Deploy.gbody
  rw [if_pos h]
  rfl

theorem xbody_np (C : Ctx) (s : St (Nat → Nat)) (o : Nat) (h : ¬(0x5f ≤ o ∧ o ≤ 0x7f)) (h1 : o ≠ 0x1a)
    (h2 : o ≠ 0x53) :
    xbody C s o = match Deploy.stackOp o s.stack with
      | some st => .run ⟨s.pc + 1, st, s.mem, s.made⟩
      | none => Deploy.ctl Deploy.FI C s o := by
  unfold xbody
  rw [if_neg h1, if_neg h2]
  unfold Deploy.gbody
  rw [if_neg h]
  rfl

theorem wordN_one (f : Nat → Nat) (off : Nat) : wordN 1 f off = f off := by
  simp [wordN]

theorem wordN_two (f : Nat → Nat) (off : Nat) : wordN 2 f off = f off * 256 + f (off + 1) := by
  simp [wordN, List.range_succ, List.foldl_append]

theorem hi_lo (n : Nat) : n / 256 * 256 + n % 256 = n := by omega

/-- The common shape of both stubs: PUSH2 n, DUP1, PUSHk off, PUSH0, CODECOPY, PUSH0, RETURN, where the PUSHk
    is at pc 4 and has k = q bytes (q = 1 or 2). -/
theorem stub_returns (C : Ctx) (img : List Nat) (q off : Nat) (hq : q = 1 ∨ q = 2)
    (c0 : C.code 0 = 0x61) (c1 : C.code 1 = img.length / 256) (c2 : C.code 2 = img.length % 256)
    (c3 : C.code 3 = 0x80) (c4 : C.code 4 = 0x5f + q) (cw : wordN q C.code 5 = off)
    (c5 : C.code (5 + q) = 0x5f) (c6 : C.code (6 + q) = 0x39) (c7 : C.code (7 + q) = 0x5f)
    (c8 : C.code (8 + q) = 0xf3) (hb : codeBytes C.code off img.length = img) : ReturnsX C img [] := by
  refine ⟨7, ?_⟩
  have s1 : xstep C start = .run ⟨3, [img.length], fun _ => 0, []⟩ := by
    show xbody C _ (C.code 0) = _
    rw [c0, xbody_push _ _ _ (by decide)]
    show Deploy.Res.run ⟨3, [wordN 2 C.code 1], _, _⟩ = _
    rw [wordN_two, c1, c2, hi_lo]
  have s2 : xstep C (.run ⟨3, [img.length], fun _ => 0, []⟩) =
      .run ⟨4, [img.length, img.length], fun _ => 0, []⟩ := by
    show xbody C _ (C.code 3) = _
    rw [c3, xbody_np _ _ _ (by decide) (by decide) (by decide)]
    rfl
  have s3 : xstep C (.run ⟨4, [img.length, img.length], fun _ => 0, []⟩) =
      .run ⟨5 + q, [off, img.length, img.length], fun _ => 0, []⟩ := by
    show xbody C _ (C.code 4) = _
    rw [c4, xbody_push _ _ _ (by omega)]
    rw [show 0x5f + q - 0x5f = q by omega, show 4 + 1 = 5 by rfl, cw, show 4 + 1 + q = 5 + q by omega]
  have s4 : xstep C (.run ⟨5 + q, [off, img.length, img.length], fun _ => 0, []⟩) =
      .run ⟨6 + q, [0, off, img.length, img.length], fun _ => 0, []⟩ := by
    show xbody C _ (C.code (5 + q)) = _
    rw [c5, xbody_push _ _ _ (by decide)]
    rw [show (0x5f : Nat) - 0x5f = 0 by rfl, show 5 + q + 1 + 0 = 6 + q by omega]
    rfl
  have s5 : xstep C (.run ⟨6 + q, [0, off, img.length, img.length], fun _ => 0, []⟩) =
      .run ⟨7 + q, [img.length], writeMem (fun _ => 0) 0 img, []⟩ := by
    show xbody C _ (C.code (6 + q)) = _
    rw [c6, xbody_np _ _ _ (by decide) (by decide) (by decide)]
    show Deploy.Res.run ⟨6 + q + 1, [img.length], writeMem (fun _ => 0) 0 (codeBytes C.code off img.length), []⟩ = _
    rw [hb, show 6 + q + 1 = 7 + q by omega]
  have s6 : xstep C (.run ⟨7 + q, [img.length], writeMem (fun _ => 0) 0 img, []⟩) =
      .run ⟨8 + q, [0, img.length], writeMem (fun _ => 0) 0 img, []⟩ := by
    show xbody C _ (C.code (7 + q)) = _
    rw [c7, xbody_push _ _ _ (by decide)]
    rw [show (0x5f : Nat) - 0x5f = 0 by rfl, show 7 + q + 1 + 0 = 8 + q by omega]
    rfl
  have s7 : xstep C (.run ⟨8 + q, [0, img.length], writeMem (fun _ => 0) 0 img, []⟩) = .ret img [] := by
    show xbody C _ (C.code (8 + q)) = _
    rw [c8, xbody_np _ _ _ (by decide) (by decide) (by decide)]
    show Deploy.Res.ret (readMem (writeMem (fun _ => 0) 0 img) 0 img.length) [] = _
    rw [readMem_writeMem0]
  show xrun C 6 (xstep C start) = _
  rw [s1]
  show xrun C 5 (xstep C _) = _
  rw [s2]
  show xrun C 4 (xstep C _) = _
  rw [s3]
  show xrun C 3 (xstep C _) = _
  rw [s4]
  show xrun C 2 (xstep C _) = _
  rw [s5]
  show xrun C 1 (xstep C _) = _
  rw [s6]
  show xrun C 0 (xstep C _) = _
  rw [s7]
  rfl

/-- **The kernel initializer returns the kernel.** -/
theorem stub10_returns (C : Ctx) (img : List Nat) (hl : img.length < 65536)
    (hc : C.code = codeOf (stub10 img.length ++ img)) : ReturnsX C img [] := by
  have c : ∀ p, p < 10 → C.code p = (stub10 img.length).getD p 0 := fun p hp => by
    rw [hc, codeOf_append_lt _ _ _ (by simp [stub10]; omega)]
  refine stub_returns C img 1 10 (Or.inl rfl) (c 0 (by decide)) (c 1 (by decide)) (c 2 (by decide))
    (c 3 (by decide)) (c 4 (by decide)) ?_ (c 6 (by decide)) (c 7 (by decide)) (c 8 (by decide)) (c 9 (by decide)) ?_
  · rw [wordN_one, c 5 (by decide)]; simp [stub10]
  · rw [hc]; exact codeBytes_append (stub10 img.length) img

/-- **The helper's initializer returns the helper.** -/
theorem stub11_returns (C : Ctx) (img : List Nat) (hl : img.length < 65536)
    (hc : C.code = codeOf (stub11 img.length ++ img)) : ReturnsX C img [] := by
  have c : ∀ p, p < 11 → C.code p = (stub11 img.length).getD p 0 := fun p hp => by
    rw [hc, codeOf_append_lt _ _ _ (by simp [stub11]; omega)]
  refine stub_returns C img 2 11 (Or.inr rfl) (c 0 (by decide)) (c 1 (by decide)) (c 2 (by decide))
    (c 3 (by decide)) (c 4 (by decide)) ?_ (c 7 (by decide)) (c 8 (by decide)) (c 9 (by decide)) (c 10 (by decide)) ?_
  · rw [wordN_two, c 5 (by decide), c 6 (by decide)]; simp [stub11]
  · rw [hc]; exact codeBytes_append (stub11 img.length) img

/-! The bytes of a number made of two parts. -/

theorem bytesOf_split (a b x y : Nat) (hy : y < 2 ^ (8 * b)) :
    bytesOf (a + b) (x * 2 ^ (8 * b) + y) = bytesOf a x ++ bytesOf b y := by
  apply List.ext_getElem
  · simp [bytesOf]
  · intro i h1 h2
    simp only [bytesOf, List.length_map, List.length_range] at h1
    simp only [bytesOf, List.getElem_map, List.getElem_range]
    by_cases hi : i < a
    · rw [List.getElem_append_left (by simp [hi])]
      simp only [List.getElem_map, List.getElem_range]
      unfold nthB
      rw [show 8 * (a + b - 1 - i) = 8 * b + 8 * (a - 1 - i) by omega, Nat.pow_add, ← Nat.div_div_eq_div_mul,
        Nat.mul_comm x, Nat.mul_add_div (Nat.two_pow_pos _), Nat.div_eq_of_lt hy, Nat.add_zero]
    · rw [List.getElem_append_right (by simp; omega)]
      simp only [List.getElem_map, List.getElem_range, List.length_map, List.length_range]
      unfold nthB
      have hj : i - a < b := by omega
      have e : 8 * (a + b - 1 - i) = 8 * (b - 1 - (i - a)) := by omega
      rw [e]
      have hk : 8 * (b - 1 - (i - a)) + 8 ≤ 8 * b := by omega
      obtain ⟨r, hr⟩ : ∃ r, 8 * b = 8 * (b - 1 - (i - a)) + 8 + r := ⟨8 * b - (8 * (b - 1 - (i - a)) + 8), by omega⟩
      rw [hr, Nat.pow_add, Nat.pow_add]
      have : x * (2 ^ (8 * (b - 1 - (i - a))) * 2 ^ 8 * 2 ^ r) + y =
          y + (x * 2 ^ 8 * 2 ^ r) * 2 ^ (8 * (b - 1 - (i - a))) := by
        rw [Nat.add_comm]; congr 1; ac_rfl
      rw [this, Nat.add_mul_div_right _ _ (Nat.two_pow_pos _), Nat.add_mod]
      rw [show x * 2 ^ 8 * 2 ^ r = (x * 2 ^ r) * 256 by rw [Nat.mul_assoc, Nat.mul_comm (2 ^ 8), ← Nat.mul_assoc],
        Nat.mul_mod_left, Nat.add_zero, Nat.mod_mod]

/-- The init code of a kernel is the stub followed by the kernel's bytes. -/
theorem kinit_bytes (n N : Nat) (hN : N < 2 ^ (8 * n)) (hs : bytesOf 10 (stubN n) = stub10 n) :
    bytesOf (n + 10) (kinit n N) = stub10 n ++ bytesOf n N := by
  rw [Nat.add_comm n 10, kinit, bytesOf_split 10 n _ _ hN, hs]

end L19c

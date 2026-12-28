# Copyright (C) 2026 - ZKNOX
# SPDX-License-Identifier: MIT
"""Gas of a whole transaction, from its calldata and its execution gas.

Three rule sets, each transcribed from the EIP texts (ethereum/EIPs at 255a0b1,
2026-12-22) and kept apart from revm so that txbench can be checked against it:

  osaka      EIP-7623: 21,000 + max(4/16 per byte + execution, 10/40 per byte)
  amsterdam  Glamsterdam, which Hegota inherits. EIP-2780 replaces the 21,000 by
             TX_BASE_COST and the access of the recipient, EIP-7976 raises the
             floor to 64 gas per byte, zero or not.
  frame      EIP-8141 frame transaction (type 0x06, scheduled for Hegota), with
             the signature and the key in the proof of a PROOF frame.

Execution gas is an input: opcode prices do not change in Glamsterdam (EIP-7904
ended as an analysis), cold account accesses do (EIP-8038) and are measured.
"""

# EIP-2780, EIP-8038
TX_BASE_COST = 12_000
COLD_ACCOUNT_ACCESS = 3_000
TX_VALUE_COST = 6_000
# EIP-7623, EIP-7976
STANDARD_TOKEN_COST = 4
FLOOR_PER_TOKEN_OSAKA = 10
FLOOR_GAS_PER_BYTE = 64
# EIP-8037
CPSB = 1_530
STATE_BYTES_PER_NEW_ACCOUNT = 120
# EIP-8141
FRAME_TX_INTRINSIC_COST = 9_000
FRAME_TX_PER_FRAME_COST = 475
PROOF_FLOOR_GAS_PER_BYTE = 48
DEFAULT, VERIFY, SENDER, PROOF = 0, 1, 2, 3
SECP256K1_VERIFIER = bytes(18) + bytes.fromhex("81a1")
LEANSPHINCS_VERIFIER = bytes(18) + bytes.fromhex("81a3")
PROTOCOL_VERIFIERS = (SECP256K1_VERIFIER, LEANSPHINCS_VERIFIER)


def standard(length, zeros):
    """4 gas per zero byte, 16 per other byte."""
    return STANDARD_TOKEN_COST * (zeros + 4 * (length - zeros))


def osaka(length, zeros, execution):
    floor = 21_000 + FLOOR_PER_TOKEN_OSAKA * (zeros + 4 * (length - zeros))
    return max(21_000 + standard(length, zeros) + execution, floor), floor


def amsterdam(length, zeros, execution, value=False):
    """Call of another account. Returns (gas used, floor)."""
    base = TX_BASE_COST + COLD_ACCOUNT_ACCESS + (TX_VALUE_COST if value else 0)
    floor = base + FLOOR_GAS_PER_BYTE * length
    return max(base + standard(length, zeros) + execution, floor), floor


def code_deposit(code_bytes, new_account=True):
    """State gas of a creation under EIP-8037."""
    return CPSB * (code_bytes + (STATE_BYTES_PER_NEW_ACCOUNT if new_account else 0))


# ---- EIP-8141 ----

def rlp(item):
    if isinstance(item, int):
        item = b"" if item == 0 else item.to_bytes((item.bit_length() + 7) // 8, "big")
    if isinstance(item, (bytes, bytearray)):
        if len(item) == 1 and item[0] < 0x80:
            return bytes(item)
        return _prefix(len(item), 0x80) + bytes(item)
    body = b"".join(rlp(x) for x in item)
    return _prefix(len(body), 0xC0) + body


def _prefix(length, offset):
    if length < 56:
        return bytes([offset + length])
    size = length.to_bytes((length.bit_length() + 7) // 8, "big")
    return bytes([offset + 55 + len(size)]) + size


def frame(mode, target, execution, data, flags=0, state=0, value=0):
    """A frame as the transaction encodes it: [mode, flags, target, [execution, state], value, data]."""
    return dict(mode=mode, flags=flags, target=target, execution=execution, state=state, value=value,
                data=bytes(data))


def _claim_length(data):
    k, m = data[0], data[1]
    assert 32 <= k <= 64 and 32 <= m <= 64 and len(data) >= 2 + k + m
    return 2 + k + m


def frame_tx(frames, used=None):
    """Gas of a frame transaction whose frames spend `used` execution gas each.

    A PROOF frame is charged its whole limit. A proof is priced as non-zero bytes
    on the standard side. On the floor side every byte of an encoded frame costs
    64 gas, but the proof of a protocol verifier, which costs 48.
    Returns (gas used, floor, standard side).
    """
    used = list(used) if used is not None else [f["execution"] for f in frames]
    data_cost = 0
    floor = FRAME_TX_INTRINSIC_COST
    spent = 0
    for f, u in zip(frames, used):
        d = f["data"]
        if f["mode"] == PROOF:
            end = _claim_length(d)
            tokens = d[:end].count(0) + 4 * (end - d[:end].count(0)) + 4 * (len(d) - end)
            u = f["execution"]
        else:
            tokens = d.count(0) + 4 * (len(d) - d.count(0))
        assert u <= f["execution"]
        data_cost += STANDARD_TOKEN_COST * tokens
        encoded = rlp([f["mode"], f["flags"], f["target"] if f["target"] is not None else b"",
                       [f["execution"], f["state"]], f["value"], d])
        proof = len(d) - _claim_length(d) if f["mode"] == PROOF and f["target"] in PROTOCOL_VERIFIERS else 0
        floor += FLOOR_GAS_PER_BYTE * (len(encoded) - proof) + PROOF_FLOOR_GAS_PER_BYTE * proof
        spent += u
        if f["value"] and f["target"] is not None:
            data_cost += TX_VALUE_COST
    intrinsic = FRAME_TX_INTRINSIC_COST + len(frames) * FRAME_TX_PER_FRAME_COST + data_cost
    return max(intrinsic + spent, floor), floor, intrinsic + spent


def _selftest():
    # EIP-8483: "A registration sent in its own transaction costs at least 174,216 gas,
    # the EIP-7976 floor of its 2,394 bytes of calldata" (it carries the fee as value).
    assert amsterdam(2394, 0, 0, value=True)[1] == 174_216
    # EIP-8483: "a 128-byte consolidation has a floor of only 29,192 gas"
    assert amsterdam(128, 0, 0, value=True)[1] == 29_192
    # EIP-2780 reference cases
    assert amsterdam(0, 0, 0)[0] == 15_000 and amsterdam(0, 0, 0, value=True)[0] == 21_000
    # EIP-8037: a new account is 120 state bytes
    assert code_deposit(0) == 183_600
    # EIP-8141, Data Efficiency: the three frames of the basic transfer occupy 164, 11 and 36 bytes.
    proof = frame(PROOF, SECP256K1_VERIFIER, 3100,
                  bytes([32, 32]) + bytes(12) + b"\x11" * 20 + bytes(32) + b"\x22" * 65)
    verify = frame(VERIFY, None, 50_000, b"", flags=3)
    send = frame(SENDER, b"\x33" * 20, 10_000, b"", value=10**12)
    sizes = [len(rlp([f["mode"], f["flags"], f["target"] if f["target"] is not None else b"",
                      [f["execution"], f["state"]], f["value"], f["data"]])) for f in (proof, verify, send)]
    assert sizes == [164, 11, 36], sizes


_selftest()

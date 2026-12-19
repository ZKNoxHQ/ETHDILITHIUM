"""Cross-check full transaction costs on a private ephemeral Osaka Anvil node.
Called by upgrade65.py. The endpoint is always a new local process.
"""

from contextlib import contextmanager
from http.client import HTTPConnection
from pathlib import Path
from subprocess import Popen
from time import sleep
import csv
import json
import socket
import os
from warm65 import v7_image, helper_code, payloads as digest_payloads
from eth_abi import encode


@contextmanager
def anvil():
    with socket.socket() as sock:
        sock.bind(("127.0.0.1", 0))
        port = sock.getsockname()[1]
    node = Popen(
        [
            "anvil",
            "--hardfork",
            "osaka",
            "--host",
            "127.0.0.1",
            "--port",
            str(port),
            "--prune-history",
            "8",
            "--transaction-block-keeper",
            "16",
            "--quiet",
        ]
    )
    http = HTTPConnection("127.0.0.1", port, timeout=90)

    def rpc(method, *params):
        body = json.dumps(dict(jsonrpc="2.0", id=1, method=method, params=params))
        http.request("POST", "/", body, {"Content-Type": "application/json"})
        reply = json.loads(http.getresponse().read())
        assert "result" in reply, (method, reply.get("error"))
        return reply["result"]

    def send(data, to=None):
        tx = {"from": sender, "data": "0x" + data.hex(), "gas": hex(15_000_000)}
        if to is not None:
            tx["to"] = to
        txhash = rpc("eth_sendTransaction", tx)
        for _ in range(500):
            receipt = rpc("eth_getTransactionReceipt", txhash)
            if receipt is not None:
                assert receipt["status"] == "0x1", txhash
                return receipt
            sleep(0.01)
        raise TimeoutError(txhash)

    try:
        for _ in range(250):
            assert node.poll() is None, "Anvil exited"
            try:
                http.connect()
                break
            except OSError:
                sleep(0.02)
        else:
            raise TimeoutError("Anvil startup")
        version = rpc("web3_clientVersion")
        assert "anvil" in version.lower() and rpc("eth_chainId") == "0x7a69"
        print(version, "Osaka local receipt cross-check")
        sender = rpc("eth_accounts")[0]
        yield rpc, send
    finally:
        http.close()
        node.terminate()
        node.wait(timeout=10)


def receipts(output, versions, helpers, proxy, target, slot, payloads, predicted, level=65):
    def check_proxy_limits(impl):
        # Exercise the actual CREATE addresses with a cold implementation
        # and slot. The first calldata word is the requested STATICCALL gas.
        from limit65 import checked_limit
        from warm65 import PROBES

        meter = "0x" + "65" * 20
        wrapper = ("602036038060206060376020604082606073" + target[2:]
                   + "5f35fa5f523d60205260605ff3")
        rpc("anvil_setCode", meter, "0x" + wrapper)
        for family in ("Wallet32", "Digest32"):
            peak = count = 0
            passed = {p: 0 for p in PROBES[level]}
            hint = None
            for label, data, expected in payloads:
                if not label.startswith(family + " "):
                    continue

                def succeeds(gas):
                    args = "0x" + format(gas, "064x") + data.hex()
                    result = rpc("eth_call", {"to": meter, "data": args, "gas": hex(7000000)}, "latest")
                    ok, size, word = (int(result[i:i+64], 16) for i in (2, 66, 130))
                    assert len(result) == 194 and ok in (0, 1)
                    if ok:
                        assert size == 32 and word == int.from_bytes(expected, "big")
                    return bool(ok)

                used = predicted(impl, data, expected, True)[1]
                cap, probes = checked_limit(used, succeeds, hint, level)
                hint = cap - used - used//63
                peak = max(peak, cap)
                for p, ok in probes.items():
                    passed[p] += ok
                count += 1
            assert count == 100
            for p, hits in passed.items():
                print("Osaka fresh proxy", family, "max forwarded", peak, f"success at {p}", hits, "/", count)

    with anvil() as (rpc, send):
        for helper, runtime in helpers.values():
            rpc("anvil_setCode", helper, "0x" + runtime.hex())
        rpc("anvil_setCode", target, "0x" + proxy.hex())
        sentinel = "0x" + format(0x6517, "064x")
        rpc("anvil_setStorageAt", target, "0x0", sentinel)
        rows = [[label] for label, _, _ in payloads]
        columns = ["input"]
        for impl, name, initcode in versions:
            receipt = send(initcode + encode(["address"], [helpers[impl][0]]))
            contract = receipt["contractAddress"]
            print(name, "creation gas", int(receipt["gasUsed"], 16))
            rpc("anvil_setStorageAt", target, hex(slot), "0x" + contract[2:].zfill(64))
            for proxied in [False, True]:
                to = target if proxied else contract
                columns.append(name + ("_proxy" if proxied else "_direct"))
                for row, (label, data, expected) in zip(rows, payloads):
                    got = rpc("eth_call", {"to": to, "data": "0x" + data.hex()}, "latest")
                    assert got == "0x" + expected.hex(), (name, label)
                    cost = int(send(data, to)["gasUsed"], 16)
                    _, execution, projected = predicted(impl, data, expected, proxied)
                    if label == "Wallet32 0" or label.endswith(".rsp count 0"):
                        trace = rpc(
                            "debug_traceCall",
                            {"to": to, "data": "0x" + data.hex(), "gas": hex(6000000)},
                            "latest",
                            {"disableStorage": True, "disableStack": True, "enableMemory": False},
                        )
                        steps = trace["structLogs"]
                        gas = steps[0]["gas"] - steps[-1]["gas"] + steps[-1]["gasCost"]
                        assert gas == execution, (gas, execution)
                        print(
                            "Osaka", label,
                            name,
                            "proxy" if proxied else "direct",
                            "execution from trace",
                            gas,
                        )
                    assert cost == projected, (name, label, proxied, cost, projected)
                    row.append(cost)
            assert rpc("eth_getStorageAt", target, "0x0", "latest") == sentinel
            assert int(rpc("eth_getStorageAt", target, hex(slot), "latest"), 16) == int(
                contract, 16
            )
        # Run both constructor transactions as well. Unlike the preinstalled
        # fixture above, these helpers have ordinary CREATE addresses.
        if len(set(helpers.values())) > 1:
            sample = next((data, result) for label, data, result in payloads if label == "Wallet32 0")
            for impl, name, initcode in versions:
                runtime = helpers[impl][1]
                init = b"\x61" + len(runtime).to_bytes(2, "big") + bytes.fromhex("8061000b5f395ff3")
                image = init + runtime
                compressed = runtime == bytes.fromhex(Path("test/f1600_65.hex").read_text())
                previous_v7 = name == "previous" and os.getenv("MLDSA_BASE_V7") == "1"
                current_v7 = name == "current" and os.getenv("MLDSA65_PACKED") == "v7"
                if previous_v7 or current_v7:
                    assert runtime == v7_image()
                    image = v7_image(init=True)
                elif compressed:
                    image = bytes.fromhex(Path("test/f1600_65_init.hex").read_text())
                helper_receipt = send(image)
                deployed = helper_receipt["contractAddress"]
                assert rpc("eth_getCode", deployed, "latest") == "0x" + runtime.hex()
                receipt = send(initcode + encode(["address"], [deployed]))
                contract = receipt["contractAddress"]
                rpc("anvil_setStorageAt", target, hex(slot), "0x" + contract[2:].zfill(64))
                for to in (contract, target):
                    got = rpc("eth_call", {"to": to, "data": "0x" + sample[0].hex()}, "latest")
                    assert got == "0x" + sample[1].hex()
                assert rpc("eth_getStorageAt", target, "0x0", "latest") == sentinel
                h, v = (int(r["gasUsed"], 16) for r in (helper_receipt, receipt))
                print(name, "fresh CREATE helper", h, "verifier", v, "total", h + v)
                if name == "current" and (compressed or current_v7):
                    check_proxy_limits(impl)
        with Path(output).open("w", newline="") as stream:
            writer = csv.writer(stream, lineterminator="\n")
            writer.writerow(columns)
            writer.writerows(rows)
        print(
            "Matched", len(rows) * (len(columns) - 1), "transaction receipts and eth_call results"
        )

def shared_deployment(previous, current, output):
    """Measure all three verifier CREATE transactions with one shared helper."""
    from eth_utils import keccak

    assert os.getenv("MLDSA_BASE_V7") == "1"
    assert os.getenv("MLDSA65_PACKED") in ("1", "v7")
    with output.open("w", newline="") as stream:
        writer = csv.writer(stream, lineterminator="\n")
        writer.writerow(["version", "helper_address", "helper", "verifier44", "verifier65",
                         "verifier87", "all_verifiers", "including_helper_once"])
        for name, folder in (("previous", previous), ("current", current)):
            with anvil() as (rpc, send):
                use_v7 = name == "previous" or os.getenv("MLDSA65_PACKED") == "v7"
                image = v7_image(init=True) if use_v7 else bytes.fromhex(Path("test/f1600_65_init.hex").read_text())
                receipt = send(image)
                helper = receipt["contractAddress"]
                helper_gas = int(receipt["gasUsed"], 16)
                runtime = rpc("eth_getCode", helper, "latest")
                argument = encode(["address"], [helper])
                costs = []
                for level, suffix in ((44, ""), (65, "65"), (87, "87")):
                    assert runtime == "0x" + helper_code(level, previous=name == "previous").hex()
                    image = bytes.fromhex((folder / f"ZKNOX_dilithium{suffix}.bin").read_text())
                    receipt = send(image + argument)
                    costs.append(int(receipt["gasUsed"], 16))
                    verifier = receipt["contractAddress"]
                    getter = keccak(text="f1600Helper()")[:4]
                    _, data, expected = next(digest_payloads(level))
                    for query, answer in ((getter, argument), (data, expected)):
                        got = rpc("eth_call", {"to": verifier, "data": "0x" + query.hex()}, "latest")
                        assert got == "0x" + answer.hex(), (name, level)
                writer.writerow([name, helper, helper_gas, *costs, sum(costs), helper_gas + sum(costs)])
                print(name, "shared SHAKE deployment", helper_gas, "three verifiers", sum(costs),
                      "total", helper_gas + sum(costs))


if __name__ == "__main__":
    import sys

    if not __debug__:
        raise RuntimeError("Run without -O so assertions are enabled")
    shared_deployment(*map(Path, sys.argv[1:]))

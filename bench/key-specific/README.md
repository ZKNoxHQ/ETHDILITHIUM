# Key-specific ML-DSA-65

For the other parameter sets see [DFX44 and DFX87](levels/README.md). For layouts that touch fewer accounts per verification, X on Osaka and G in the Bogota profile, see [glam](glam/README.md). For the same layouts with the end of the verification run in the host frame, compact rows and one account less on Osaka, see [tail](tail/README.md). For the key compiled as slabs, which evaluate all the rows together inside the tail layouts, for the three levels, see [slab](slab/README.md). For the Bogota profile with the forward kernels kept on the stack through EIP-8024 (G3), see [deep](deep/README.md). For ML-DSA-44 in the Bogota profile with words of four coefficients 64 apart, one MULMOD per matrix entry and transforms whose roots rotate the lanes (S), see [sring](sring/README.md). For the DFQ and DFS verifiers with a final SHAKE256 cut in parallel chains by a 600-byte hint, 55,986 to 82,915 gas less per transaction with the same key contracts, see [hinted](hinted/README.md).

DFX reuses the DF row programs and registers their root in slot zero. It embeds the forward and inverse kernels in the implementation and keeps a separate terminal kernel and SHAKE helper. The runtime occupies 24,417 of the 24,576 bytes allowed by EIP-170. Production sources under the repository root are unchanged.

Run `python3 bench/key-specific/crossover.py` from the repository root to verify the crossover counts from the committed receipts without rebuilding. [Gas results](fast/logs/crossover.txt) · [Precomposition](METHOD.md) · [Detailed profile in French](DETAILS.fr.md)

## Costs and scope

The shared implementation includes the terminal kernel. Each installation adds six row contracts for one key. Proxy creation, writing the key pointer and governance transactions are excluded. Rows are executable code, so applications must authenticate the complete key registration, including the directory and transcript hash.

| Gas | Osaka | Bogota |
|---|---:|---:|
| Shared DFX implementation | 10,116,507 | 73,740,071 |
| Shared SHAKE helper | 3,587,563 | 26,588,135 |
| Mean DFX installation per key | 23,642,275.56 | 170,675,013.56 |
| DFX deployment including one key | 37,346,345.56 | 271,003,219.56 |

[Reference sources](reference/src) come from [742604e](https://github.com/ZKNoxHQ/ETHDILITHIUM/tree/742604e45d4e9a39e958f25e248a9d227130c10e/src), which retains V22 for ML-DSA-65. The comparison uses the same deterministic test keys, signed 32-byte digests and minimal proxy bytecode. The primary metric is the first transaction count where cumulative mean gas with DFX is no higher than the alternative. If the generic verifier is already deployed and the DFX shared contracts are still needed, charge the full DFX deployment to the first key. That yields 49 transactions on Osaka and 130 on Bogota. Gas prices, key rotation and bundling can change the economics.

The additional KF comparison uses archived measurements in `logs/`. The replay refreshes V22, DF and DFX. It checks matching DF receipts and row installation costs against those archives. [Osaka](fast/logs/Osaka.csv) and [Bogota](fast/logs/Bogota.csv) contain individual DFX receipts. The corresponding `*-generic.json` files contain V22 receipts.

## Replay

Use Linux amd64, Python 3.12, Node 24, npm, native solc 0.8.30+commit.73712a01 and [Geth evm b3564aed](https://gethstore.blob.core.windows.net/builds/geth-alltools-linux-amd64-1.17.12-unstable-b3564aed.tar.gz). Port 8559 must be available.

```bash
cd bench/key-specific
python3 -m venv .venv
source .venv/bin/activate
python3 -m pip install eth-utils==6.0.0 'eth-hash[pycryptodome]==0.8.0' pyrevm==0.3.7
EVM=/absolute/path/to/evm bash replay-x.sh
```

**Build DFX with fast/build.py.** The Solidity intermediate needs the two kernels linked into the generated Yul. The final creation image is `artifacts/DFX.bin` before appending the ABI-encoded helper address. The replay checks hashes, both verification overloads, rejection cases and simulated upgrades and rollbacks. It writes the implementation slot directly. It does not test upgrade authorization. The compiled prototype has no end-to-end Lean equivalence proof or audit.
